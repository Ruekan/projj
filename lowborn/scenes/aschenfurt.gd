extends Node3D
## F6-Stadtprobe mit eigener Simulation. Der Start von P04.3 bleibt unangetastet.
const Atlas := preload("res://rules/city_atlas.gd")
const Walk := preload("res://game/city_walk.gd")
const Scenery := preload("res://scenes/city_scenery.gd")
const Actor := preload("res://scenes/k02/actor.gd")
const Hud := preload("res://scenes/city_hud.gd")
const Surface := preload("res://scenes/city.gdshader")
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


func _ready() -> void:
	get_window().content_scale_size = Vector2i(992,672)
	plan = load(Atlas.FILE) as Atlas
	if not plan.prepare():
		push_error("Aschenfurt "+plan.problem)
		set_physics_process(false)
		return
	walker = Walk.new(plan)
	material.shader = Surface
	var scenery := Scenery.new()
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


func refresh() -> void:
	_focus()
	var p := walker.pos
	hero.position = Vector3(p.x,walker.level()+0.16,p.y)
	view.size = zoom
	var target := hero.position+Vector3.UP*0.8
	view.position = target+Vector3(0,54,40).rotated(Vector3.UP,yaw*PI/4)
	view.look_at(target)
	var night := 1.0-smoothstep(310,450,walker.minute%1440)+smoothstep(1020,1170,walker.minute%1440)
	material.set_shader_parameter("focus",hero.position)
	material.set_shader_parameter("night",night)
	sun.light_energy = 1.1-night*0.76
	hud.bearing = yaw
	hud.location = plan.district(p)
	hud.hint = ""
	if plan.points["33"].distance_to(p)<9:
		hud.hint = "Kornmarkt    ·    Marktbrunnen"
	var door := walker.door_near(p)
	if door:
		hud.hint = door.house+"    "+plan.houses[door.house].title+"    ·    "+door.kind
	if walker.layer==Atlas.WALL:
		hud.location = "Wehrgang    ·    "+hud.location
	if walker.layer in plan.gates:
		hud.hint = "Rampe    ·    In Laufrichtung weitergehen"
	elif not walker.ramp_near().is_empty():
		hud.hint = "E    Abstieg zur Stadt" if walker.layer==Atlas.WALL else "E    Hinauf zum Wehrgang"
	hud.queue_redraw()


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
					KEY_E: walker.enter_ramp()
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
	var old := walker.pos
	var time := walker.minute
	var quiet := Input.is_key_pressed(KEY_CTRL)
	var running := Input.is_key_pressed(KEY_SHIFT)
	walker.walk(_direction(),dt,quiet,running)
	walker.advance(dt)
	hero.advance(dt,walker.pos-old,walker.facing,quiet,running,walker.loaded)
	if old!=walker.pos or time!=walker.minute:
		refresh()
