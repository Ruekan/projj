extends Node2D
## F6 inspection only. No world, player state or save files.

const Recipe := preload("res://data/art_recipe.gd")
const Face := preload("res://data/lettering.gd")
const ORDER := ["SUED", "OST", "NORD", "WEST"]
const SIZE := Vector2i(248, 168)
var groups: Array
var group := 0
var item := 0
var direction := 0
var index := 0
var elapsed := 0.0
var paused := false
var caption := true
var bright := false
var audio := AudioStreamPlayer.new()
var display := Sprite2D.new()
var data: Dictionary
var recipe: Recipe
var texture: Texture2D


func _ready() -> void:
	groups = JSON.parse_string(FileAccess.get_file_as_string("res://data/gallery.json"))
	display.centered = false
	add_child(display)
	audio.volume_db = -8
	add_child(audio)
	audio.finished.connect(_paint)
	select(0, 0)


func select(section: int, number: int) -> void:
	group = posmod(section, groups.size())
	item = posmod(number, groups[group].size())
	index = 0
	direction = 0
	elapsed = 0.0
	paused = false
	audio.stop()
	audio.stream = null
	recipe = null
	texture = null
	data = groups[group][item]
	var asset := load(data.path)
	if asset is AudioStream:
		audio.stream = asset
	elif asset is Recipe:
		recipe = asset
	else:
		texture = asset as Texture2D
	_paint()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key or not key.pressed:
		return
	match key.keycode:
		KEY_LEFT: select(group, item - 1)
		KEY_RIGHT: select(group, item + 1)
		KEY_UP: select(group - 1, 0)
		KEY_DOWN: select(group + 1, 0)
		KEY_HOME: select(0, 0)
		KEY_END: select(6, 0)
		KEY_D: direction = posmod(direction + 1, int(data.get("dirs", 1)))
		KEY_H: caption = not caption
		KEY_B: bright = not bright
		KEY_F:
			paused = true
			index = posmod(index + 1, int(data.frames))
		KEY_SPACE:
			if key.echo:
				return
			if audio.stream:
				if audio.playing:
					audio.stop()
				else:
					audio.play()
			else:
				paused = not paused
		_: return
	_paint()


func _process(delta: float) -> void:
	if paused or int(data.frames) <= 1:
		return
	elapsed += delta * 1000.0
	var ms := float(data.get("ms", 130))
	var steps := floori((elapsed + 0.000001) / ms)
	if steps > 0:
		elapsed = maxf(0.0, elapsed - steps * ms)
		index = posmod(index + steps, int(data.frames))
		_paint()


func _paint() -> void:
	var page := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	page.fill(Color("a7bec9" if bright else "19192b"))
	var picture: Image
	if recipe:
		picture = recipe.render(index, direction)
	elif texture:
		var frame := Vector2i(roundi(float(texture.get_width()) / int(data.frames)),
			roundi(float(texture.get_height()) / int(data.get("dirs", 1))))
		picture = texture.get_image().get_region(Rect2i(Vector2i(index, direction) * frame, frame))
	elif audio.stream:
		page.fill_rect(Rect2i(24, 55, 200, 58), Color("21304a"))
		Face.write(page, 36, 66, "KLANG / %02d" % (item + 1), Face.ICE)
		Face.write(page, 36, 81, data.name, Face.GOLD)
		Face.write(page, 36, 96, "%.2f S   LEERTASTE   %s" % [audio.stream.get_length(), "STOPP" if audio.playing else "START"])
	if picture:
		var used := Rect2i(Vector2i.ZERO, picture.get_size())
		if recipe and recipe.code.begins_with("buildings_") and caption:
			used = picture.get_used_rect()
		var view := Vector2i(248, 142 if caption else 168)
		var zoom := clampi(floori(minf(float(view.x) / used.size.x, float(view.y) / used.size.y)), 1, 5)
		var dest := used.size * zoom
		var crop := picture.get_region(used)
		crop.resize(dest.x, dest.y, Image.INTERPOLATE_NEAREST)
		# Tall buildings retain their roof and entrance with proportional reduction.
		if (dest.y > view.y or dest.x > view.x) and not (recipe and recipe.code.begins_with("views_")):
			var ratio := minf(float(view.x) / dest.x, float(view.y) / dest.y)
			dest = Vector2i(Vector2(dest) * ratio)
			crop.resize(dest.x, dest.y, Image.INTERPOLATE_NEAREST)
		var origin := Vector2i((SIZE.x - dest.x) >> 1, (SIZE.y - dest.y) >> 1)
		page.blend_rect(crop, Rect2i(Vector2i.ZERO, dest), origin)
	if caption:
		page.fill_rect(Rect2i(0, 0, 248, 13), Color("100f1c"))
		page.fill_rect(Rect2i(0, 155, 248, 13), Color("100f1c"))
		Face.write(page, 5, 4, "A04 / %02d-%02d" % [group + 1, groups.size()], Face.ICE)
		Face.write(page, 62, 4, data.name, Face.GOLD)
		Face.write(page, 211, 4, "%03d/%03d" % [item + 1, groups[group].size()])
		Face.write(page, 5, 159, "HOCH/TIEF GRUPPE   LINKS/RECHTS MOTIV   H INFO", Face.ICE)
		if int(data.frames) > 1:
			Face.write(page, 201, 159, "%s %d/%d" % [ORDER[direction] if data.has("dirs") and int(data.dirs) == 4 else "", index + 1, int(data.frames)], Face.GOLD)
	display.texture = ImageTexture.create_from_image(page)
