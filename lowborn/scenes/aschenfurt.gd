extends Node3D
## F6-Stadtprobe mit eigener Simulation. Der Start von P04.3 bleibt unangetastet.
const Atlas := preload("res://rules/city_atlas.gd")
const Walk := preload("res://game/city_walk.gd")
const Scenery := preload("res://scenes/city_scenery.gd")
const CitySave := preload("res://game/city_save.gd")
const Interior := preload("res://scenes/city_room.gd")
const Actor := preload("res://scenes/k02/actor.gd")
const Hud := preload("res://scenes/city_hud.gd")
const Surface := preload("res://scenes/city.gdshader")
var storage := CitySave.new()
var room_view := MeshInstance3D.new()
var shown := ""
var remaining := 0.0
var plan: Atlas
var walker: Walk
var hero := Actor.new()
var view := Camera3D.new()
var hud := Hud.new()
var material := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var shapes: Dictionary[Vector2i,ArrayMesh] = {}
var ahead: Array[Vector2i] = []
var peak_sector_us := 0
var sectors: Dictionary[Vector2i,MeshInstance3D] = {}
var yaw := 7
var zoom := 20.0
var focus_cell := Vector2i(-200,-200)


func _scenery() -> Scenery:
	return Scenery.new()


func _offset() -> Vector3:
	return Vector3(0,54,40)


func _ready() -> void:
	get_window().content_scale_size = Vector2i(992,672)
	plan = load(Atlas.FILE) as Atlas
	if not plan.prepare():
		push_error("Aschenfurt "+plan.problem)
		set_physics_process(false)
		return
	walker = Walk.new(plan)
	if not walker.book.errors.is_empty():
		push_error(str(walker.book.errors))
		set_physics_process(false)
		return
	room_view.visible = false
	room_view.material_override = material
	add_child(room_view)
	material.shader = Surface
	var scenery := _scenery()
	scenery.build(plan)
	for id in scenery.batches:
		shapes[id] = scenery.batches[id].mesh()
	add_child(hero)
	hero.dress(Actor.Look.new(1))
	hero.reset_motion(walker.facing)
	sun.rotation_degrees = Vector3(-54,-33,0)
	add_child(sun)
	view.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.far = 170
	view.environment = Environment.new()
	view.environment.background_mode = Environment.BG_COLOR
	view.environment.background_color = Color("7a8775")
	view.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	view.environment.ambient_light_color = Color("ffeedb")
	view.environment.ambient_light_energy = 0.65
	add_child(view)
	view.current = true
	var overlay := CanvasLayer.new()
	add_child(overlay)
	overlay.add_child(hud)
	hud.walker = walker
	refresh()


func _activate(id: Vector2i) -> void:
	if not shapes.has(id) or sectors.has(id):
		return
	var part := MeshInstance3D.new()
	part.mesh = shapes[id]
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.visible = false
	add_child(part)
	sectors[id] = part


func _focus() -> void:
	var cell := Atlas.cell(walker.pos)
	if cell==focus_cell:
		return
	var start := Time.get_ticks_usec()
	focus_cell = cell
	ahead.clear()
	for id: Vector2i in sectors.keys():
		var delta := (id-cell).abs()
		var ring := maxi(delta.x,delta.y)
		if ring>2:
			sectors[id].queue_free()
			sectors.erase(id)
		else:
			sectors[id].visible = ring<=1
	for y in range(-2,3):
		for x in range(-2,3):
			var key := cell+Vector2i(x,y)
			if not shapes.has(key):
				continue
			if maxi(absi(x),absi(y))<=1:
				_activate(key)
				sectors[key].visible = true
			elif not sectors.has(key) and Vector2(x,y).dot(walker.facing)>=0:
				ahead.append(key)
	peak_sector_us = maxi(peak_sector_us,Time.get_ticks_usec()-start)


func _process(_dt: float) -> void:
	if not ahead.is_empty():
		var start := Time.get_ticks_usec()
		_activate(ahead.pop_back())
		peak_sector_us = maxi(peak_sector_us,Time.get_ticks_usec()-start)


func _interior() -> ArrayMesh:
	return Interior.make(walker)


func _room() -> void:
	var indoors := not walker.room.is_empty()
	if room_view.visible!=indoors:
		room_view.visible = indoors
		view.environment.background_color = Color("252537") if indoors else Color("7a8775")
		for id in sectors:
			sectors[id].visible = false
		focus_cell = Vector2i(-200,-200)
	if indoors and shown!=walker.room:
		room_view.mesh = _interior()
		shown = walker.room
	elif not indoors:
		shown = ""
		_focus()


func _caption() -> void:
	hud.labels.clear()
	hud.hint = ""
	var p := walker.pos
	var book := walker.book
	if walker.room:
		var r := book.rooms[walker.room]
		var floor_name := "Keller" if r.level<0 else ("EG" if r.level==0 else "%d. OG" % r.level)
		hud.location = floor_name+"    ·    "+r.title
		for key in r.passages:
			var pair := book.passages[key]
			if walker.threshold()==pair:
				continue
			var at := book.point(pair,walker.room)
			var pos3 := Vector3(at.x,walker.level()+1.1,at.y)
			var text := walker.target(pair)
			if walker.latched.get(key,false):
				text = "× "+text
			var at_screen := view.unproject_position(pos3)
			var gap := at_screen-Vector2(0,33)-view.unproject_position(hero.position+Vector3.UP)
			if absf(gap.x)>103 or absf(gap.y)>68:
				hud.labels[at_screen] = text
		var desk := book.bounds[walker.room].get_center()
		if walker.local.distance_to(desk)<1.9:
			hud.hint = book.furnishing[walker.room]
	else:
		hud.location = plan.district(p)
		if plan.points["33"].distance_to(p)<9:
			hud.hint = "Kornmarkt    ·    Marktbrunnen"
		var door := walker.door_near(p)
		if door and walker.layer==Atlas.GROUND:
			var detail := "Fenster" if door.kind=="Fenster" else "Rohbau"
			hud.hint = door.house+"    "+plan.houses[door.house].title+"    ·    "+detail
		if walker.layer==Atlas.WALL:
			hud.location = "Wehrgang    ·    "+hud.location
		if walker.layer in plan.gates:
			hud.hint = "Rampe    ·    In Laufrichtung weitergehen"
		elif not walker.ramp_near().is_empty():
			hud.hint = "E    Abstieg zur Stadt" if walker.layer==Atlas.WALL else "E    Hinauf zum Wehrgang"
	var passage := walker.threshold()
	if passage:
		var nameplate := walker.target(passage)
		if walker.room.is_empty():
			nameplate = plan.houses[book.houses[passage.b]].title+"    ·    "+nameplate
		var status := ""
		if walker.latched.get(passage.id,false):
			status = "    ·    verriegelt"
		if passage.b==walker.room and walker.latched.has(passage.id):
			status += "    V    Riegel"
		hud.hint = "E    "+nameplate+status
	hud.queue_redraw()


func _notice(text: String) -> void:
	hud.message = text
	remaining = 2.3


func _resume() -> void:
	var result := storage.read(walker)
	if not result:
		_notice(storage.problem)
		return
	walker = result.walker
	hud.walker = walker
	yaw = result.turn
	zoom = result.zoom
	hero.reset_motion(walker.facing,walker.loaded)
	shown = ""
	_notice("Reserve geladen." if storage.recovered else "Prüfstand geladen.")


func _action(code: Key) -> void:
	match code:
		KEY_E:
			if walker.enter_ramp():
				return
			var pair := walker.threshold()
			if not pair:
				_notice("Hier gibt es keinen begehbaren Übergang.")
			elif not walker.cross():
				if walker.loaded and walker.room=="" and plan.doors[pair.entrance].kind=="Balkon":
					_notice("Mit Last bleibt nur der Weg durch das Haus.")
				else:
					_notice("Verriegelt. K wechselt den Prüfschlüssel.")
			else:
				hero.reset_motion(walker.facing,walker.loaded)
		KEY_V:
			if walker.toggle():
				shown = ""
				_notice("Riegel umgelegt.")
			else:
				_notice("Der Riegel wird von der Innenseite bedient.")
		KEY_P:
			_notice("Prüfstand gespeichert." if storage.write(walker,yaw,zoom) else storage.problem)
		KEY_O: _resume()
		KEY_K:
			walker.inspection_key = not walker.inspection_key
			_notice("Prüfschlüssel an" if walker.inspection_key else "Prüfschlüssel aus")


func refresh() -> void:
	_room()
	var p := walker.current()
	hero.position = Vector3(p.x,walker.level()+0.16,p.y)
	view.size = zoom if not walker.room else clampf(zoom*0.59,9.5,17.0)
	var target := hero.position+Vector3.UP*0.8
	if walker.room:
		var mid := Vector2(walker.book.rooms[walker.room].size)/32
		view.size = maxf(view.size,mid.length()*2.23)
		target = Vector3(mid.x,walker.level()+0.55,mid.y)
	view.position = target+_offset().rotated(Vector3.UP,yaw*PI/4)
	view.look_at(target)
	var night := 1.0-smoothstep(310,450,walker.minute%1440)+smoothstep(1020,1170,walker.minute%1440)
	material.set_shader_parameter("focus",hero.position)
	material.set_shader_parameter("night",night)
	sun.light_energy = 1.1-night*0.76
	hud.bearing = yaw
	_caption()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_H,KEY_ESCAPE:
				if hud.show_plan:
					hud.show_plan = false
				else:
					hud.help = not hud.help
			KEY_M:
				hud.show_plan = not hud.show_plan
				hud.help = false
			_:
				if hud.help or hud.show_plan:
					return
				match event.keycode:
					KEY_E,KEY_V,KEY_K,KEY_P,KEY_O:
						hud.message = ""
						_action(event.keycode)
					KEY_T: walker.seconds_per_minute = 7-walker.seconds_per_minute
					KEY_L: walker.loaded = not walker.loaded
					KEY_N: walker.minute = 480 if walker.minute%1440>=1080 else 1170
					KEY_Q: yaw = posmod(yaw-1,8)
					KEY_R: yaw = posmod(yaw+1,8)
		refresh()
	if event is InputEventMouseButton and event.pressed and not hud.show_plan and not hud.help:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom+(2 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -2),12,38)
			refresh()


func _direction() -> Vector2:
	var right := int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
	var left := int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var up := int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var down := int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	return Vector2(right-left,down-up).rotated(-yaw*PI/4)


func _physics_process(dt: float) -> void:
	if hud.show_plan or hud.help:
		return
	if remaining>0:
		remaining -= dt
		if remaining<=0:
			hud.message = ""
			hud.queue_redraw()
	var old := walker.current()
	var time := walker.minute
	var quiet := Input.is_key_pressed(KEY_CTRL)
	var running := Input.is_key_pressed(KEY_SHIFT)
	walker.walk(_direction(),dt,quiet,running)
	walker.advance(dt)
	hero.advance(dt,walker.current()-old,walker.facing,quiet,running,walker.loaded)
	if old!=walker.current() or time!=walker.minute:
		refresh()
