extends Node2D
## Street and room renderer. All collisions and sight tests use the shared layout.
const Travel := preload("res://game/travel.gd")
const Map := Travel.Map
const Recipe := preload("res://data/art_recipe.gd")
const Light := preload("res://scenes/a03_light.gd")
const SHADOW := Color("100f1c79")
var textures: Dictionary[String, Texture2D] = {}
var travel: Travel
var loaded := false
var stealth := false
var running := false
var stock := true
var darkness := 0.0
var anim := 0.0
var investigating := false
var sleeping := false
var camera := Camera2D.new()
var light := Light.new()
var lit_room := ""


func _ready() -> void:
	add_child(camera)
	add_child(light)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func refresh() -> void:
	camera.position = travel.camera_center()
	camera.force_update_scroll()
	_lighting()
	queue_redraw()


func _lighting() -> void:
	var room := travel.map.layer(travel.room)
	if lit_room != room:
		lit_room = room
		for old in light.lamps:
			old.queue_free()
		light.lamps.clear()
		if room == Map.MARKET:
			for x: int in [166, 331]:
				for y: int in [94, 249]:
					light.lamp(Vector2(x, y), 84, 1.1)
			light.lamp(Vector2(174, 358), 100, 1.05)
			light.lamp(Vector2(312, 365), 110, 0.95)
			light.lamp(Vector2(240, 216), 54, 0.9)
		else:
			for x: int in [38, int(travel.map.size(room).x - 37)]:
				light.lamp(Vector2(x, 35), 105, 0.72)
			if room == Map.WORK:
				light.lamp(Vector2(194, 44), 119, 1.35)
			if room == Map.SHOP:
				light.lamp(Vector2(87, 49), 85, 0.65)
	var outdoors := room == Map.MARKET or room == Map.YARD
	light.color = (Light.DAY if outdoors else Color("cdc2c2")).lerp(Light.NIGHT, darkness)
	for lamp in light.lamps:
		var intensity: float = lamp.get_meta("strength")
		lamp.energy = intensity * ((0.09 if outdoors else 0.32) + 0.68 * darkness) * (1.0 + 0.05 * sin(anim * 8 + lamp.position.x))


func tex(code: String, frame: int = 0, face: int = 0) -> Texture2D:
	var key := "%s/%d/%d" % [code, frame, face]
	if not textures.has(key):
		var group := code.get_slice("_", 0)
		if group in ["buildings", "people", "town", "actions"]:
			var recipe: Recipe = load("res://data/%s/%s.tres" % [group, code])
			if code == "actions_01":
				# Keep the original load pose and palms. Replace the crate on a private copy.
				recipe = recipe.duplicate() as Recipe
				var carried := Image.create_empty(32, 40, false, Image.FORMAT_RGBA8)
				var bar := tex("raw_09").get_image()
				bar.resize(20, 20, Image.INTERPOLATE_NEAREST)
				carried.blit_rect(bar, Rect2i(0, 0, 20, 20), Vector2i(6, 14))
				recipe.textures[1] = ImageTexture.create_from_image(carried)
			textures[key] = ImageTexture.create_from_image(recipe.render(frame, face))
		else:
			textures[key] = load("res://assets/%s/%s.png" % [group, code])
	return textures[key]


func _floor() -> void:
	var room := travel.room
	var outside := travel.map.outside(room)
	var extent := travel.map.size(room)
	draw_rect(Rect2(camera.position - Vector2(130, 90), Vector2(260, 180)), Color("100f1c"))
	for x in range(0, int(extent.x), 16):
		for y in range(0, int(extent.y), 16):
			var at := Vector2(x, y)
			if absf(x - camera.position.x) > 144 or absf(y - camera.position.y) > 102:
				continue
			var noise := absi(hash(Vector2i(x, y))) % 101
			var tile := "room_01" if room in [Map.SHOP, Map.STORE] else "room_03"
			if outside or room == Map.YARD:
				tile = "terrain_02"
				if outside:
					if y >= 272 and y < 384 and x > 64 and x < 384 or x in [128, 144, 336, 352]:
						tile = "terrain_05"
					elif x < 64 or x >= 416 or y >= 400 or y < 48:
						tile = "terrain_01"
					elif noise < 12:
						tile = "terrain_05"
			var variant := "_v%d" % (1 + noise % 2) if noise < (12 if tile.begins_with("room") else 54) else ""
			draw_texture(tex(tile + variant), at)
			if tile == "terrain_01" and noise < 30:
				draw_texture(tex("flora_01" if noise < 25 else "flora_03"), at)
	if outside:
		return
	for x in range(0, int(extent.x), 16):
		draw_texture(tex("room_08"), Vector2(x, 0))
		draw_rect(Rect2(x, 16, 16, 10), SHADOW)
		draw_texture(tex("room_10"), Vector2(x, extent.y - 9))
	for y in range(0, int(extent.y), 16):
		draw_texture(tex("room_09"), Vector2(-7, y))
		draw_texture(tex("room_09"), Vector2(extent.x - 9, y))
	draw_rect(Rect2(Vector2.ZERO, extent), Color("362134"), false, 2)
	if room == Map.SHOP:
		draw_texture(tex("decor_01"), Vector2(87, 100))
		draw_texture(tex("decor_14"), Vector2(75, -9))
	if room != Map.YARD:
		for x: int in [38, int(extent.x - 37)]:
			draw_texture(tex("decor_04"), Vector2(x - 16, -3))
	for id: String in travel.map.points[room]:
		if not travel.map.edges.has(id):
			continue
		var point: Vector2 = travel.map.points[room][id]
		var normal := Vector2.RIGHT if point.x > extent.x - 34 else Vector2.LEFT
		if point.x > 34 and point.x < extent.x - 34:
			normal = Vector2.UP if point.y < 34 else Vector2.DOWN
		var middle := point + normal * 19
		var across := normal.orthogonal()
		draw_line(middle - across * 14, middle + across * 14, Color("171421"), 15)
		for n in range(-1, 2):
			draw_line(middle - across * 12 + normal * n * 4, middle + across * 12 + normal * n * 4, Color("945d41"), 3)
		for signum: int in [-1, 1]:
			var bar := middle + across * signum * 14
			draw_rect(Rect2(bar - Vector2(3, 5), Vector2(6, 10)), Color("cd8f50"))
		if travel.latched.get(id, false):
			draw_texture(tex("status_18"), middle - Vector2(8, 8))


func _shade(at: Vector2, width: float) -> void:
	draw_set_transform(at, 0, Vector2(width, 3))
	draw_circle(Vector2.ZERO, 1, SHADOW)
	draw_set_transform(Vector2.ZERO)


func _object(item: Map.Prop) -> void:
	var at := item.foot
	var pic := tex(item.art)
	var size := pic.get_size()
	var frame := 0
	if item.art == "storage_01":
		size.x /= 3
		if travel.room == Map.STORE and not stock:
			frame = 2
	var origin := at - Vector2(size.x * 0.5, size.y - 2)
	if item.art == "buildings_05":
		origin.y += 10
	var tint := Color.WHITE
	if Rect2(origin, size).has_point(travel.foot - Vector2(0, 14)) and travel.foot.y < at.y:
		tint.a = 0.32
	if item.base.has_area():
		_shade(at, item.base.size.x * 0.61)
	draw_texture_rect_region(pic, Rect2(origin, size), Rect2(Vector2(frame * size.x, 0), size), tint)
	if item.art == "buildings_05" and travel.room == Map.LANE:
		for x in range(176, 320, 16):
			for y in range(104, 151, 16):
				draw_texture(tex("room_08"), Vector2(x, y))
		draw_texture_rect_region(tex("doors_03"), Rect2(228, 86, 24, 40),
			Rect2(0 if travel.latched[Map.GATE] else 48, 0, 24, 40), tint)


func _actor(player: bool) -> void:
	var at := (travel.foot if player else travel.npc).round()
	_shade(at, 9)
	var pos := at - Vector2(16, 36)
	if not player:
		draw_texture(tex("people_02"), pos)
		var d := travel.npc_face
		if not sleeping:
			var tip := at + d * 14
			for signum: int in [-1, 1]:
				draw_line(tip - d * 4 + d.orthogonal() * signum * 3, tip, Color("ffd87a"), 1)
		if investigating or sleeping:
			draw_texture(tex("status_17" if investigating else "status_03"), pos + Vector2(8, -9))
		return
	if loaded:
		var frame := int(anim * 6) % 4 if travel.moving else 0
		draw_texture(tex("actions_01", frame, travel.face), pos)
		return
	var index := 1
	if travel.moving:
		index = 4 if stealth else (3 if running else 2)
	var pic := tex("motion_%02d" % index)
	var f := int(anim * [0, 2, 9, 13, 6][index]) % (pic.get_width() / 32)
	draw_texture_rect_region(pic, Rect2(pos, Vector2(32, 40)), Rect2(f * 32, travel.face * 40, 32, 40))


func _before(a: Map.Prop, b: Map.Prop) -> bool:
	return a.foot.y < b.foot.y


func _draw() -> void:
	if not travel:
		return
	_floor()
	var items: Array = travel.map.props[travel.map.layer(travel.room)].duplicate()
	var hero := Map.Prop.new()
	hero.foot = travel.foot
	items.append(hero)
	var smith := Map.Prop.new()
	if travel.room == travel.npc_room:
		smith.foot = travel.npc
		items.append(smith)
	items.sort_custom(_before)
	for item: Map.Prop in items:
		if item == hero or item == smith:
			_actor(item == hero)
		else:
			_object(item)
	if travel.room == Map.STORE and stock:
		draw_texture(tex("raw_09"), Vector2(135, 32))
