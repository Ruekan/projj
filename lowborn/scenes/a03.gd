extends Node2D

const Lighting := preload("res://scenes/a03_light.gd")
const MARKET := preload("res://assets/a03/markt.png")
const FLOOR := preload("res://assets/a03/pflaster.png")
const FORGE := preload("res://assets/a03/schmiede.png")
const CAST := preload("res://assets/a02/schieferlicht_figuren.png")
const ROOM := Vector2(600, 0)
const START := Vector2(195, 146)
const LAMP := Rect2(84, 192, 32, 64)
const TREE := Rect2(144, 0, 104, 128)
const BARREL := Rect2(54, 192, 20, 24)
const CHEST := Rect2(54, 218, 28, 20)

var light := Lighting.new()
var camera := Camera2D.new()
var objects := Node2D.new()
var player := CharacterBody2D.new()
var actor: Sprite2D
var npcs: Array[Sprite2D] = []
var occluders: Array[Sprite2D] = []
var well: Sprite2D
var hint := Node2D.new()
var embers: Array[Polygon2D] = []
var inside := false
var stride := 0.0
var facing := 1


func _ready() -> void:
	get_window().title = "LOWBORN   ·   WASD / Pfeile   ·   E Tür   ·   T Licht   ·   R zurücksetzen"
	add_child(light)
	add_child(camera)
	objects.y_sort_enabled = true
	add_child(objects)
	_square()
	_workshop()
	player.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	objects.add_child(player)
	var feet := CircleShape2D.new()
	feet.radius = 4
	var collider := CollisionShape2D.new()
	collider.shape = feet
	player.add_child(collider)
	_shadow(player, 9)
	actor = _sprite(player, CAST, Rect2(0, 0, 32, 40), Vector2(16, 36))
	_make_hint()
	_place(false, START)


func _sprite(parent: Node2D, tex: Texture2D, rect: Rect2, anchor: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.region_enabled = true
	sprite.region_rect = rect
	sprite.centered = false
	sprite.offset = -anchor
	parent.add_child(sprite)
	return sprite


func _shadow(parent: Node2D, radius: float) -> void:
	var shadow := Polygon2D.new()
	shadow.color = Color("100f1c85")
	shadow.z_index = -1
	var vertices := PackedVector2Array()
	for i: int in range(16):
		var angle := TAU * i / 16.0
		vertices.append(Vector2(roundf(radius * cos(angle)), roundf(minf(7, radius * 0.3) * sin(angle))))
	shadow.polygon = vertices
	parent.add_child(shadow)


func _block(rect: Rect2) -> void:
	var wall := StaticBody2D.new()
	wall.position = rect.get_center()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	wall.add_child(collider)
	add_child(wall)


func _prop(at: Vector2, region: Rect2, anchor: Vector2, base: Vector2, tex := MARKET) -> Sprite2D:
	var sprite := _sprite(objects, tex, region, anchor)
	sprite.position = at
	if region.size.y >= 50:
		occluders.append(sprite)
	_shadow(sprite, base.x * 0.6 + 3)
	_block(Rect2(at - base * Vector2(0.5, 0.75), base))
	return sprite


func _square() -> void:
	for x: int in [0, 200]:
		for y: int in [0, 136]:
			var floor_tile := _sprite(self, FLOOR, Rect2(0, 0, 200, 136), Vector2.ZERO)
			floor_tile.position = Vector2(x, y)
			floor_tile.z_index = -2
	var backdrop := ColorRect.new()
	backdrop.size = Vector2(400, 108)
	backdrop.color = Color("142135bb")
	backdrop.z_index = -1
	add_child(backdrop)
	_block(Rect2(-10, -10, 420, 128))
	_block(Rect2(-10, 118, 10, 154))
	_block(Rect2(400, 118, 10, 154))
	_block(Rect2(0, 270, 400, 10))
	for x: int in [-18, 141, 283]:
		var house := _sprite(objects, MARKET, Rect2(0, 0, 144, 124), Vector2(0, 120))
		house.position = Vector2(x, 120)
		if x != 141:
			house.modulate = Color("a99bab")
			house.flip_h = true
			house.region_rect = Rect2(0, 0, 124, 124)
			house.position.x += 20
		for pos: Vector2 in [Vector2(42, 32), Vector2(53, 57), Vector2(110, 57),
				Vector2(28, 93), Vector2(85, 93), Vector2(73, 91)]:
			var px := pos.x if x == 141 else 144.0 - pos.x
			light.lamp(Vector2(x + px, pos.y), 30, 0.85)
		light.lamp(Vector2(x + 73, 118), 54, 0.62)
	for at: Vector2 in [Vector2(126, 128), Vector2(289, 114), Vector2(9, 224),
			Vector2(387, 199), Vector2(49, 316), Vector2(370, 335)]:
		_prop(at, TREE, Vector2(52, 122), Vector2(16, 9))
	var stalls: Array[Vector2] = [Vector2(82, 161), Vector2(315, 162), Vector2(320, 234)]
	for i: int in range(3):
		_prop(stalls[i], Rect2(i * 80, 128, 76, 64), Vector2(38, 60), Vector2(62, 16))
		light.lamp(stalls[i] - Vector2(0, 27), 38, 0.58)
	for at: Vector2 in [Vector2(148, 161), Vector2(248, 193), Vector2(61, 245), Vector2(362, 151)]:
		_prop(at, LAMP, Vector2(10, 60), Vector2(8, 6))
		light.lamp(at + Vector2(11, -35), 63, 1.65)
		light.lamp(at + Vector2(10, 0), 43, 0.65)
	light.lamp(Vector2(111, 153), 44, 0.74)
	well = _prop(Vector2(201, 214), Rect2(0, 192, 54, 64), Vector2(27, 59), Vector2(38, 17))
	light.lamp(Vector2(211, 182), 39, 0.95)
	for at: Vector2 in [Vector2(256, 124), Vector2(270, 132), Vector2(107, 218),
			Vector2(92, 223), Vector2(364, 236)]:
		_prop(at, BARREL, Vector2(10, 21), Vector2(14, 9))
	_prop(Vector2(168, 126), CHEST, Vector2(14, 18), Vector2(22, 10))
	npcs.append(_prop(Vector2(235, 138), Rect2(32, 0, 32, 40), Vector2(16, 36), Vector2(12, 7), CAST))
	for i: int in range(2):
		var at := Vector2(114, 181) if i == 0 else Vector2(277, 183)
		npcs.append(_prop(at, Rect2(192 + i * 32, 190, 32, 33), Vector2(16, 32), Vector2(12, 7)))


func _workshop() -> void:
	var room := _sprite(self, FORGE, Rect2(0, 0, 248, 168), Vector2.ZERO)
	room.position = ROOM
	room.z_index = -2
	_block(Rect2(600, 0, 248, 63))
	_block(Rect2(680, 62, 82, 9))
	_block(Rect2(600, 62, 20, 100))
	_block(Rect2(828, 62, 20, 100))
	_block(Rect2(600, 148, 248, 20))
	_prop(ROOM + Vector2(102, 106), Rect2(116, 217, 36, 36), Vector2(20, 33), Vector2(20, 10))
	_prop(ROOM + Vector2(193, 81), Rect2(156, 224, 70, 30), Vector2(35, 27), Vector2(59, 12))
	_prop(ROOM + Vector2(44, 80), CHEST, Vector2(14, 18), Vector2(22, 10))
	for at: Vector2 in [Vector2(31, 127), Vector2(47, 134)]:
		_prop(ROOM + at, BARREL, Vector2(10, 21), Vector2(14, 9))
	for i: int in range(12):
		var ember := Polygon2D.new()
		ember.polygon = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
		ember.color = Color("ff9f3c") if i % 2 else Color("ffdf85")
		ember.z_index = -1
		add_child(ember)
		embers.append(ember)
	light.lamp(ROOM + Vector2(121, 55), 84, 1.35)
	light.lamp(ROOM + Vector2(121, 87), 67, 0.75)
	for x: int in [71, 166]:
		light.lamp(ROOM + Vector2(x, 34), 47, 1.1)
	light.lamp(ROOM + Vector2(47, 34), 55, 1.1, Color("a0dfff"))
	light.lamp(ROOM + Vector2(124, 151), 48, 0.8, Color("a0dfff"))


func _make_hint() -> void:
	add_child(hint)
	hint.z_index = 2
	hint.light_mask = 0
	var ink := CanvasItemMaterial.new()
	ink.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for rect: Rect2 in [Rect2(-7, -7, 14, 14), Rect2(-6, -6, 12, 12), Rect2(-5, -5, 10, 10),
			Rect2(-2, -3, 1, 7), Rect2(-2, -3, 5, 1), Rect2(-2, 0, 4, 1), Rect2(-2, 3, 5, 1)]:
		var tile := ColorRect.new()
		tile.material = ink
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.position = rect.position
		tile.size = rect.size
		tile.color = Color("19192b") if rect.size.x in [14.0, 10.0] else Color("ffdb86")
		hint.add_child(tile)


func _place(indoor: bool, at: Vector2) -> void:
	inside = indoor
	player.position = at
	player.velocity = Vector2.ZERO
	facing = 3 if inside else 1
	_pose(Vector2.ZERO, 0.0)
	_view(0.0)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_E:
			if hint.visible:
				_place(not inside, START if inside else ROOM + Vector2(124, 132))
		KEY_T:
			if light.phase < 0.20 or light.phase >= 0.80:
				light.phase = 0.25
			elif light.phase < 0.38 or light.phase > 0.62:
				light.phase = 0.5
			else:
				light.phase = 0.0
			light.advance(0.0, inside)
		KEY_R:
			light.phase = 0.25
			_place(false, START)


func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	direction += Vector2(int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W)))
	player.velocity = direction.limit_length() * 58.0
	player.move_and_slide()
	_pose(direction, delta)
	_view(delta)


func _pose(direction: Vector2, delta: float) -> void:
	var frame := 0
	if direction != Vector2.ZERO:
		if absf(direction.x) > absf(direction.y):
			facing = 2 if direction.x > 0 else 4
		else:
			facing = 1 if direction.y > 0 else 3
		stride = fposmod(stride + delta, 0.6)
		frame = floori(stride * 10)
	else:
		stride = 0.0
	actor.position = player.position.round() - player.position
	actor.region_rect = Rect2(frame * 32, facing * 40, 32, 40)


func _view(delta: float) -> void:
	light.advance(delta, inside)
	camera.position = ROOM + Vector2(124, 84) if inside else (
		player.position - Vector2(0, 44)).round().clamp(Vector2(124, 84), Vector2(276, 188))
	camera.force_update_scroll()
	hint.position = ROOM + Vector2(124, 154) if inside else Vector2(195, 72)
	hint.visible = (Rect2(708, 125, 33, 22) if inside else Rect2(180, 118, 31, 31)).has_point(player.position)
	for i: int in range(npcs.size()):
		npcs[i].offset.y = (-36 if i == 0 else -32) + int(sin(light.elapsed * 2.6 + i * 2) > 0.8)

	if inside:
		for i: int in range(embers.size()):
			var t := fposmod(light.elapsed * (0.8 + i * 0.04) + i * 0.53, 1.0)
			embers[i].position = ROOM + Vector2(104 + (i * 13) % 35 + sin(t * 7 + i) * 2, 57 - 26 * t).round()
			embers[i].modulate.a = 1.0 - t
	# Keep the player legible behind large foreground objects, without changing draw order.
	for prop: Sprite2D in occluders:
		var head := player.position - Vector2(0, 22) - prop.position
		var behind := player.position.y < prop.position.y and prop.get_rect().has_point(head)
		prop.self_modulate.a = 0.60 if behind else 1.0
