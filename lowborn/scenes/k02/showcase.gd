extends "res://scenes/day.gd"
## Shared 2.5D view. Only the F6 study opts into style and lighting overrides.
const MarketHud := preload("res://scenes/markttag_hud.gd")
@export var study := false
const Setting := preload("res://scenes/k02/setting.gd")
const Actor := preload("res://scenes/k02/actor.gd")
const Look := Actor.Look
const Fitting := preload("res://scenes/k02/wardrobe.gd")
const SIZES := [Vector2i(496,336), Vector2i(992,672), Vector2i(496,336), Vector2i(992,672)]
const ANGLES := [30.0, 39.0, 34.0, 39.0]
const TURNS := [-14.0, 23.0, -30.0, 23.0]
const SPANS := [13.7, 15.3, 14.1, 15.3]
const SUN := [Color("ffdcad"), Color("fff3db"), Color("aebeff"), Color("ffe6be")]
const SKY := [Color("a7b3d5"), Color("cfdbf9"), Color("8494ec"), Color("c5d3fa")]
const NIGHT := Color("6374bc")
const BG := [Color("312339"), Color("63433c"), Color("17132e"), Color("282232")]
var style := Setting.SELECTED
var zoom := 1.0
var extra_turn := 0
var night_test := false
var dusk_test := false
var fill := DirectionalLight3D.new()
var view := Camera3D.new()
var sun := DirectionalLight3D.new()
var sky := Environment.new()
var cache: Dictionary[String, Setting] = {}
var place: Setting
var actors := Node3D.new()
var hero := Actor.new()
var smith := Actor.new()
var dressing := Fitting.new()
var last_layer := ""
var last_smith := ""
var hero_shadow: MeshInstance3D
var smith_shadow: MeshInstance3D
var marker := MeshInstance3D.new()
var caption := Label.new()
var hud_layer: CanvasLayer
var last_style := -1
var build_us := 0
var preview := false
var aimed_at := Vector2.INF
var aimed_turn := 0
var aimed_zoom := -1.0
var lit_darkness := -1.0
var lit_evening := false
var lit_turn := -1
var lamp_gain := 0.0


func _make_hud() -> PanelView:
	return PanelView.new() if study else MarketHud.new()


func _ready() -> void:
	if study:
		get_window().title = "LOWBORN    /    K02    •    1–4 Stil    K Anprobe    Q/R Blick    Mausrad Zoom    G Abend    T Nacht    F4 Anzeige"
	else:
		get_window().title = "LOWBORN    /    Schiefer & Glut"
	get_window().content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	sky.background_mode = Environment.BG_COLOR
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_energy = 0.62
	view.environment = sky
	view.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.far = 110
	add_child(view)
	view.current = true
	sun.rotation_degrees = Vector3(-46, -33, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 51.0
	sun.shadow_bias = 0.045
	sun.shadow_normal_bias = 1.1
	add_child(sun)
	fill.light_cull_mask = 2
	add_child(fill)
	add_child(actors)
	actors.add_child(hero)
	actors.add_child(smith)
	hero.dress(Look.new(1))
	smith.dress(Look.new(3))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffc059")
	marker.material_override = mat
	var needle := PrismMesh.new()
	needle.size = Vector3(0.24,0.12,0.3)
	marker.mesh = needle
	add_child(marker)
	# Let P02 create its input, audio and HUD state. Hide its 2D presentation.
	world.visible = false
	world.camera.enabled = false
	world.light.visible = false
	super._ready()
	hud_layer = hud.get_parent() as CanvasLayer
	caption.add_theme_color_override("font_color", Color("ffe6bb"))
	caption.add_theme_color_override("font_outline_color", Color("110f1c"))
	hud_layer.add_child(caption)
	hud_layer.add_child(dressing)
	caption.visible = study
	if study:
		day.tell("1-4 Stil   K Anprobe   G Abend   T Nacht", 0)
	else:
		day.tell("WASD  Gehen     Q / R  Drehen     Mausrad  Zoom", 0)
	refresh()


func _make_setting(layer: String, scene: Node3D) -> Setting:
	return Setting.new(day.t.map, layer, style, scene)


func _rebuild() -> void:
	var begin := Time.get_ticks_usec()
	if place:
		place.body.visible = false
	if style != last_style:
		for old in cache.values():
			old.body.queue_free()
		cache.clear()
	var layer := day.t.map.layer(day.t.room)
	if not cache.has(layer):
		var scene := Node3D.new()
		add_child(scene)
		cache[layer] = _make_setting(layer,scene)
	aimed_at = Vector2.INF
	lit_darkness = -1.0
	place = cache[layer]
	place.body.visible = true
	if not hero_shadow:
		hero_shadow = place.contact(Vector3.ZERO, 0.88, 0.52, actors)
		smith_shadow = place.contact(Vector3.ZERO, 1.14, 0.63, actors)
	if not day.t.map.outside(layer):
		extra_turn = 0
	var res: Vector2i = SIZES[style]
	get_window().content_scale_size = res
	get_viewport().msaa_3d = Viewport.MSAA_4X if style in [1,Setting.SELECTED] else Viewport.MSAA_DISABLED
	var scale_factor := res.x / 248
	hud.scale = Vector2.ONE * scale_factor if study else Vector2.ONE
	caption.add_theme_font_size_override("font_size", 5 * scale_factor)
	caption.add_theme_constant_override("outline_size", scale_factor)
	caption.position = Vector2(5, 35)*scale_factor
	last_style = style
	build_us = Time.get_ticks_usec() - begin


func _environment(dark: float, evening: bool) -> void:
	var inside := not day.t.map.outside(place.room) and not day.t.map.yard(place.room)
	var power := [0.85, 0.63, 0.55, 0.73][style] as float
	sky.background_color = BG[style].lerp(Color("0e1020"),dark)
	fill.visible = style == Setting.SELECTED
	if fill.visible:
		# Sunset and moonlight are presentation only. The watch reads Day, never a lamp.
		var dusk := sin(PI*dark) if evening else 0.0
		var moon := smoothstep(0.55,1.0,dark)
		sun.rotation_degrees = Vector3(-46+19*dusk,-33-23*dusk,0)
		sun.light_color = SUN[style].lerp(Color("ff9c52"),dusk).lerp(Color("94adf2"),moon)
		sun.light_energy = (0.24 if inside else 0.73) * lerpf(power+0.19*dusk,0.28,dark)
		sky.ambient_light_color = SKY[style].lerp(Color("7d91d0"),dark)
		sky.ambient_light_energy = lerpf(0.53,0.4,dark)-0.055*dusk
		lamp_gain = (0.84 if inside else 0.31)+smoothstep(0.1,0.86,dark)*(0.44 if inside else 1.42)
		if place.room == Map.WORK:
			sky.ambient_light_energy *= 0.76
			lamp_gain += 0.22
		fill.basis = Basis.looking_at((-view.basis.z+view.basis.x*0.68).normalized(),Vector3.UP)
		fill.light_color = Color("fff0da").lerp(Color("ccdfff"),dark)
		fill.light_energy = 0.08+dark*0.33
	else:
		sun.rotation_degrees = Vector3(-46,-33,0)
		sun.light_energy = (0.25 if inside else 0.73) * lerpf(power, 0.21, dark)
		sun.light_color = SUN[style].lerp(NIGHT, dark)
		sky.ambient_light_color = SKY[style].lerp(NIGHT, dark)
		sky.ambient_light_energy = lerpf(0.59 if style != 2 else 0.48, 0.38, dark)
		lamp_gain = maxf(dark, 0.88 if style == 2 else (0.75 if inside else 0.34))


func _light() -> void:
	var dark := 1.0 if night_test else day.darkness()
	if dusk_test:
		dark = 0.5
	var evening := dusk_test or day.minute() >= 12*60
	if dark != lit_darkness or evening != lit_evening or extra_turn != lit_turn:
		_environment(dark, evening)
		lit_darkness = dark
		lit_turn = extra_turn
		lit_evening = evening
	for light in place.lanterns:
		var strength: float = light.get_meta("power")
		light.light_energy = strength * lamp_gain * (1.0 + 0.048*sin(9*world.anim + light.position.x))
	for i in range(place.embers.size()):
		var ember := place.embers[i]
		var at: Vector3 = ember.get_meta("start")
		var t := fposmod(world.anim*0.68 + i/11.0, 1)
		ember.position = at + Vector3(t*(0.6+0.38*cos(i)), t*2.7, sin(i*1.7+t*2)*0.38)
		ember.scale = Vector3.ONE * (1-t)
		ember.rotation.y = t*2+i
		ember.visible = not place.roof_group or place.roof_group.visible


func _actor() -> void:
	var t := day.t
	var pos := Setting.at(t.foot,_altitude())
	hero.position = pos + Vector3.UP*0.034
	hero_shadow.position = pos + Vector3.UP*0.052
	if place.room != last_layer:
		var facing: Vector2 = [Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT][t.face]
		hero.reset_motion(facing,day.loaded())
		last_layer = place.room
	hero.set_load(day.loaded())
	smith.visible = t.room == t.npc_room
	smith_shadow.visible = smith.visible
	marker.visible = smith.visible and not day.watch.asleep
	if smith.visible:
		if last_smith != t.npc_room:
			smith.reset_motion(t.npc_face)
		smith.position = Setting.at(t.npc,0.034)
		smith_shadow.position = Setting.at(t.npc,0.052)
		var marker_mat := marker.material_override as StandardMaterial3D
		marker_mat.albedo_color = Color("fc6846") if day.watch.recognized else Color("ffc059")
		marker.position = Setting.at(t.npc+t.npc_face*12,0.16)
		marker.rotation.y = atan2(t.npc_face.x, t.npc_face.y)
	last_smith = t.npc_room if smith.visible else ""
	if place.iron:
		place.iron.visible = day.iron == Day.Iron.STOCK
	for id in place.bolts:
		place.bolts[id].visible = t.latched.get(id, false)


func _altitude() -> float:
	var t := day.t
	return Map.Land.height(t.foot,t.elevated) if t.map.land and t.map.outside(t.room) else 0.0


func _aim() -> void:
	if aimed_at == day.t.foot and aimed_turn == extra_turn and aimed_zoom == zoom:
		return
	aimed_at = day.t.foot
	aimed_turn = extra_turn
	aimed_zoom = zoom
	var outside := day.t.map.outside(day.t.room)
	var angle := deg_to_rad(ANGLES[style] if outside else 42.0)
	var yaw := deg_to_rad(TURNS[style] + extra_turn*(45 if outside else 22))
	var ray := Vector3(sin(yaw)*cos(angle), sin(angle), cos(yaw)*cos(angle))
	var at := Setting.at(day.t.foot,_altitude())
	var focus := at + Vector3.UP*(1.12 + 2.36*clampf((zoom-0.31)/0.69,0,1) if outside else 1.2)
	if not outside:
		var center := Setting.at(day.t.map.size(day.t.room)*0.5)
		focus.x = lerpf(at.x, center.x, 0.19*minf(zoom,1))
		focus.z = lerpf(at.z, center.z, 0.31*minf(zoom,1))
	view.size = (SPANS[style] if outside else 12.0)*zoom
	view.position = focus + ray*36
	view.look_at(focus)
	if place.roof_group:
		var bounds := AABB(Vector3(11.07,0,7.51), Vector3(8.86,8.7,9.05))
		var feet := at + Vector3.UP*0.68
		var eaves := AABB(Vector3(10.43,2.38,6.87),Vector3(10.14,6.64,10.94))
		var chest := at + Vector3.UP*1.25
		place.roof_group.visible = bounds.intersects_segment(feet,feet+ray*20)==null and \
			eaves.intersects_segment(chest,chest+ray*20)==null
		place.cutaway.visible = not place.roof_group.visible
	for house in place.neighbours:
		var chest := at+Vector3.UP*0.68
		house.visible = place.neighbours[house].intersects_segment(chest,chest+ray*20)==null
	for mesh in place.obstructions:
		var box := mesh.get_aabb()
		var feet := at + Vector3.UP*0.4
		var eye := at + Vector3.UP*1.68
		var fade := box.intersects_segment(feet, feet + ray*13) != null
		fade = fade or box.intersects_segment(eye, eye + ray*13) != null
		var transparent := place.leaves if place.trees.has(mesh) else place.faded
		mesh.material_override = transparent if fade else place.material


func refresh() -> void:
	if not hud_layer or dressing.visible:
		return
	if style != last_style or not place or place.room != day.t.map.layer(day.t.room):
		_rebuild()
	_aim()
	_actor()
	_light()
	# The P02 controller owns all game rules and menu choices.
	super.refresh()
	if study:
		var probe := "   ·   Lichtprobe Nacht" if night_test else ("   ·   Lichtprobe Abend" if dusk_test else "")
		caption.text = Setting.TITLES[style]+"   "+Setting.NAMES[style]+"    ·    K  Anprobe"+probe
		caption.visible = menu.is_empty()
	hud_layer.visible = not preview or menu != ""


func _physics_process(delta: float) -> void:
	if dressing.visible:
		dressing.advance(delta)
		return
	if menu:
		return
	var dir := Vector2(_held(KEY_D,KEY_RIGHT)-_held(KEY_A,KEY_LEFT),_held(KEY_S,KEY_DOWN)-_held(KEY_W,KEY_UP))
	var step := Vector2(view.basis.x.x,view.basis.x.z)
	var motion := step*dir.x + Vector2(-step.y,step.x)*dir.y
	var t := day.t
	var start := t.foot
	var npc_start := t.npc
	day.tick(delta, motion, Input.is_key_pressed(KEY_CTRL), Input.is_key_pressed(KEY_SHIFT))
	if absf(motion.y) > absf(motion.x):
		day.t.face = 0 if motion.y > 0 else 2
	var moved := (t.foot-start)/16.0
	if moved.length() > 7.0*delta:
		# Recovery or a teleport is not a step.
		last_layer = ""
	else:
		hero.advance(delta,moved,moved if t.moving else motion,day.sneak,day.running,day.loaded())
	if t.npc_room == t.room:
		var step_npc := (t.npc-npc_start)/16.0
		if step_npc.length() > 2.0*delta:
			step_npc = Vector2.ZERO
		smith.advance(delta,step_npc,t.npc_face,false,false,false,day.watch.asleep)
	world.anim += delta
	refresh()


func _fitting_key(k: Key) -> void:
	if k in [KEY_ESCAPE,KEY_K,KEY_ENTER,KEY_KP_ENTER]:
		if k in [KEY_ENTER,KEY_KP_ENTER]:
			hero.dress(dressing.draft)
			day.tell("Anprobe übernommen - K zum Ändern", 0)
		dressing.close()
		if menu:
			_show()
		get_window().content_scale_size = SIZES[style]
		hud.visible = true
		refresh()
	else:
		dressing.key(k)


func _key(k: Key) -> void:
	if dressing.visible:
		_fitting_key(k)
		return
	if menu:
		super._key(k)
		return
	match k:
		KEY_K:
			get_window().content_scale_size = Fitting.SIZE
			hud_layer.visible = true
			hud.visible = false
			caption.visible = false
			dressing.open(hero.appearance)
		KEY_F1, KEY_F2, KEY_F3, KEY_1, KEY_2, KEY_3, KEY_4:
			if not study:
				return
			style = k - KEY_F1 if k >= KEY_F1 else k - KEY_1
			extra_turn = 0
		KEY_Q, KEY_R:
			var turn := extra_turn + (1 if k == KEY_Q else -1)
			extra_turn = posmod(turn, 8) if day.t.map.outside(day.t.room) else clampi(turn, -1, 1)
		KEY_T, KEY_G:
			if not study:
				return
			night_test = k == KEY_T and not night_test
			dusk_test = k == KEY_G and not dusk_test
			var label := "Nacht" if night_test else "Abend"
			day.tell(label+" nur zur Ansicht" if night_test or dusk_test else "Tageslicht folgt Uhr", 0)
		KEY_F4:
			preview = not preview
		KEY_MINUS, KEY_KP_SUBTRACT:
			zoom = minf(1.48,zoom+0.11)
		KEY_PLUS, KEY_KP_ADD, KEY_EQUAL:
			zoom = maxf(0.31,zoom-0.11)
		_:
			super._key(k)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and dressing.visible:
		dressing.dragging = false


func _input(event: InputEvent) -> void:
	if dressing.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			_fitting_key(event.keycode)
		elif event is InputEventMouse:
			_fitting_key(dressing.mouse(event))
		return
	if event is InputEventMouseButton and event.pressed and not menu:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_key(KEY_PLUS if event.button_index == MOUSE_BUTTON_WHEEL_UP else KEY_MINUS)
			refresh()
			return
	if event is InputEventMouse:
		event = event.duplicate()
		event.position /= hud.scale
	super._input(event)
