extends "res://scenes/day.gd"
## F6 only. Shares P02 state, commands, sounds and HUD. No project settings written.
const Setting := preload("res://scenes/k02/setting.gd")
const SIZES := [Vector2i(496,336), Vector2i(992,672), Vector2i(496,336)]
const ANGLES := [30.0, 39.0, 34.0]
const TURNS := [-14.0, 23.0, -30.0]
const SPANS := [13.7, 15.3, 14.1]
const SUN := [Color("ffdcad"), Color("fff3db"), Color("aebeff")]
const SKY := [Color("a7b3d5"), Color("cfdbf9"), Color("8494ec")]
const NIGHT := Color("6374bc")
const BG := [Color("312339"), Color("63433c"), Color("17132e")]
var style := 0
var zoom := 1.0
var extra_turn := 0
var night_test := false
var view := Camera3D.new()
var sun := DirectionalLight3D.new()
var sky := Environment.new()
var cache: Dictionary[String, Setting] = {}
var place: Setting
var actors := Node3D.new()
var hero := Sprite3D.new()
var smith := Sprite3D.new()
var hero_shadow: MeshInstance3D
var smith_shadow: MeshInstance3D
var marker := MeshInstance3D.new()
var caption := Label.new()
var hud_layer: CanvasLayer
var last_style := -1
var build_us := 0
var preview := false


func _ready() -> void:
	get_window().title = "LOWBORN    /    K02    •    F1–F3 Stil    Q/R Blick    Mausrad Zoom    T Lichtprobe    F4 Anzeige"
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
	add_child(actors)
	for actor: Sprite3D in [hero, smith]:
		actor.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		actor.pixel_size = 0.062
		actor.offset = Vector2(0,16)
		actor.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		actor.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		actor.double_sided = true
		actors.add_child(actor)
	# Draw only the player through unavoidable foreground overlaps.
	hero.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	hero.no_depth_test = true
	hero.render_priority = 2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffc059")
	marker.material_override = mat
	var needle := PrismMesh.new()
	needle.size = Vector3(0.24,0.12,0.3)
	marker.mesh = needle
	add_child(marker)
	# Let P02 create its input, audio and HUD state. Only use the 2D world for textures.
	super._ready()
	world.visible = false
	world.camera.enabled = false
	world.light.visible = false
	hud_layer = hud.get_parent() as CanvasLayer
	caption.add_theme_color_override("font_color", Color("ffe6bb"))
	caption.add_theme_color_override("font_outline_color", Color("110f1c"))
	hud_layer.add_child(caption)
	day.tell("1-3 Stil   Q/R drehen   T Licht   H Hilfe", 0)
	refresh()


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
		cache[layer] = Setting.new(day.t.map, layer, style, scene)
	place = cache[layer]
	place.body.visible = true
	if not hero_shadow:
		hero_shadow = place.contact(Vector3.ZERO, 1.14, 0.63, actors)
		smith_shadow = place.contact(Vector3.ZERO, 1.14, 0.63, actors)
	if not day.t.map.outside(layer):
		extra_turn = 0
	var res: Vector2i = SIZES[style]
	get_window().content_scale_size = res
	get_viewport().msaa_3d = Viewport.MSAA_4X if style == 1 else Viewport.MSAA_DISABLED
	var scale_factor := res.x / 248
	hud.scale = Vector2.ONE * scale_factor
	caption.add_theme_font_size_override("font_size", 5 * scale_factor)
	caption.add_theme_constant_override("outline_size", scale_factor)
	caption.position = Vector2(5, 33)*scale_factor
	caption.text = "K02   /   " + Setting.TITLES[style] + "   " + Setting.NAMES[style]
	last_style = style
	build_us = Time.get_ticks_usec() - begin


func _light() -> void:
	var dark := 1.0 if night_test else day.darkness()
	var inside := place.room not in [Map.MARKET, Map.YARD]
	var power := [0.85, 0.63, 0.55][style] as float
	sun.light_energy = (0.25 if inside else 0.73) * lerpf(power, 0.21, dark)
	sun.light_color = SUN[style].lerp(NIGHT, dark)
	sky.background_color = BG[style].lerp(Color("0e1020"),dark)
	sky.ambient_light_color = SKY[style].lerp(NIGHT, dark)
	sky.ambient_light_energy = lerpf(0.59 if style != 2 else 0.48, 0.38, dark)
	var glow := maxf(dark, 0.88 if style == 2 else (0.75 if inside else 0.34))
	for light in place.lanterns:
		var strength: float = light.get_meta("power")
		light.light_energy = strength * glow * (1.0 + 0.048*sin(9*world.anim + light.position.x))
	for i in range(place.embers.size()):
		var ember := place.embers[i]
		var at: Vector3 = ember.get_meta("start")
		var t := fposmod(world.anim*0.68 + i/11.0, 1)
		ember.position = at + Vector3(t*(0.6+0.38*cos(i)), t*2.7, sin(i*1.7+t*2)*0.38)
		ember.scale = Vector3.ONE * (1-t)
		ember.rotation.y = t*2+i
		ember.visible = not place.roof_group or place.roof_group.visible
	hero.modulate = Color.WHITE.lerp(Color("b4b1df"), dark*0.54)
	smith.modulate = hero.modulate


func _actor() -> void:
	var t := day.t
	var pos := Setting.at(t.foot)
	hero.position = pos + Vector3.UP*0.08
	hero_shadow.position = pos + Vector3.UP*0.052
	var face := t.face
	var dir: Vector2 = [Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT][face]
	var dx := Vector3(dir.x,0,dir.y).dot(view.basis.x)
	var dy := Vector3(dir.x,0,dir.y).dot(view.basis.z) / cos(view.rotation.x)
	face = (1 if dx>0 else 3) if absf(dx)>absf(dy) else (0 if dy>0 else 2)
	if day.loaded():
		var frame := int(world.anim*6)%4 if t.moving else 0
		hero.region_enabled = false
		hero.texture = world.tex("actions_01", frame, face)
	else:
		var index := 1
		if t.moving:
			index = 4 if day.sneak else (3 if day.running else 2)
		var pic := world.tex("motion_%02d" % index)
		var f := int(world.anim*[0,2,9,13,6][index]) % (pic.get_width()/32)
		hero.texture = pic
		hero.region_enabled = true
		hero.region_rect = Rect2(f*32, face*40, 32,40)
	smith.visible = t.room == t.npc_room
	smith_shadow.visible = smith.visible
	marker.visible = smith.visible and not day.watch.asleep
	if smith.visible:
		smith.texture = world.tex("people_02")
		smith.position = Setting.at(t.npc,0.08)
		smith_shadow.position = Setting.at(t.npc,0.052)
		marker.position = Setting.at(t.npc+t.npc_face*12,0.16)
		marker.rotation.y = atan2(t.npc_face.x, t.npc_face.y)
	if place.iron:
		place.iron.visible = day.iron == Day.Iron.STOCK
	for id in place.bolts:
		place.bolts[id].visible = t.latched.get(id, false)


func _aim() -> void:
	var outside := day.t.map.outside(day.t.room)
	var angle := deg_to_rad(ANGLES[style] if outside else 42.0)
	var yaw := deg_to_rad(TURNS[style] + extra_turn*(45 if outside else 22))
	var ray := Vector3(sin(yaw)*cos(angle), sin(angle), cos(yaw)*cos(angle))
	var at := Setting.at(day.t.foot)
	var focus := at + Vector3.UP*(3.48 if outside else 1.2)
	if not outside:
		var center := Setting.at(day.t.map.size(day.t.room)*0.5)
		focus.x = lerpf(at.x, center.x, 0.19)
		focus.z = lerpf(at.z, center.z, 0.31)
	view.size = (SPANS[style] if outside else 12.0)*zoom
	view.position = focus + ray*36
	view.look_at(focus)
	if place.roof_group:
		var bounds := AABB(Vector3(11.07,0,7.51), Vector3(8.86,8.7,9.05))
		var feet := at + Vector3.UP*0.68
		place.roof_group.visible = bounds.intersects_segment(feet, feet + ray*20) == null
		place.cutaway.visible = not place.roof_group.visible
	for mesh in place.obstructions:
		var box := mesh.get_aabb()
		var feet := at + Vector3.UP*0.4
		var eye := at + Vector3.UP*1.68
		var fade := box.intersects_segment(feet, feet + ray*13) != null
		fade = fade or box.intersects_segment(eye, eye + ray*13) != null
		mesh.material_override = place.faded if fade else place.material


func refresh() -> void:
	if not hud_layer:
		return
	if style != last_style or not place or place.room != day.t.map.layer(day.t.room):
		_rebuild()
	_aim()
	_actor()
	_light()
	# The P02 controller owns all game rules and menu choices.
	super.refresh()
	caption.visible = menu.is_empty()
	hud_layer.visible = not preview or menu != ""


func _physics_process(delta: float) -> void:
	if menu:
		return
	var dir := Vector2(_held(KEY_D,KEY_RIGHT)-_held(KEY_A,KEY_LEFT),_held(KEY_S,KEY_DOWN)-_held(KEY_W,KEY_UP))
	var step := Vector2(view.basis.x.x,view.basis.x.z)
	var motion := step*dir.x + Vector2(-step.y,step.x)*dir.y
	day.tick(delta, motion, Input.is_key_pressed(KEY_CTRL), Input.is_key_pressed(KEY_SHIFT))
	if absf(motion.y) > absf(motion.x):
		day.t.face = 0 if motion.y > 0 else 2
	world.anim += delta
	refresh()


func _key(k: Key) -> void:
	if menu:
		super._key(k)
		return
	match k:
		KEY_F1, KEY_F2, KEY_F3, KEY_1, KEY_2, KEY_3:
			style = k - KEY_F1 if k >= KEY_F1 else k - KEY_1
			extra_turn = 0
		KEY_Q, KEY_R:
			var turn := extra_turn + (1 if k == KEY_Q else -1)
			extra_turn = posmod(turn, 8) if day.t.map.outside(day.t.room) else clampi(turn, -1, 1)
		KEY_T:
			night_test = not night_test
			day.tell("Lichtprobe - Uhr und Wahrnehmung unverändert" if night_test else "Tageslicht folgt Uhr", 0)
		KEY_F4:
			preview = not preview
		KEY_MINUS, KEY_KP_SUBTRACT:
			zoom = minf(1.48,zoom+0.11)
		KEY_PLUS, KEY_KP_ADD, KEY_EQUAL:
			zoom = maxf(0.62,zoom-0.11)
		_:
			super._key(k)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not menu:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_key(KEY_PLUS if event.button_index == MOUSE_BUTTON_WHEEL_UP else KEY_MINUS)
			refresh()
			return
	if event is InputEventMouse:
		event = event.duplicate()
		event.position /= hud.scale
	super._input(event)
