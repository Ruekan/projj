extends SceneTree

const Gallery := preload("res://scenes/a04.gd")
const Recipe := preload("res://data/art_recipe.gd")
const Face := preload("res://data/lettering.gd")
var failures := 0
var output := ""


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("A05 Fehler ", label)


func _run() -> void:
	output = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(output.path_join("montages"))
	var gallery := (load("res://scenes/a04.tscn") as PackedScene).instantiate() as Gallery
	root.add_child(gallery)
	gallery.set_process(false)
	var animated := 0
	var cycles := 0
	var doors := 0
	for g: int in range(gallery.groups.size()):
		for i: int in range(gallery.groups[g].size()):
			var entry: Dictionary = gallery.groups[g][i]
			var path: String = entry.path
			if path.ends_with(".tres"):
				var recipe := load(path) as Recipe
				_sheet(recipe, entry)
				for part: Array in recipe.parts:
					var rect := Rect2i(part[1], part[2], part[3], part[4])
					_check(Rect2i(Vector2i.ZERO, recipe.size).encloses(rect), recipe.code + " Zuschnitt")
				if recipe.code.begins_with("buildings_"):
					_door(recipe)
					doors += 1
			if int(entry.frames) <= 1:
				continue
			gallery.select(g, i)
			var n := int(entry.frames)
			var ms := float(entry.ms)
			var directions := int(entry.get("dirs", 1))
			for d: int in range(directions):
				gallery.direction = d
				gallery._paint()
				var start := gallery.display.texture.get_image().get_data()
				var seen: Array[int] = []
				for j: int in range(n):
					var signature := hash(gallery.display.texture.get_image().get_data().slice(13 * 248 * 4, 155 * 248 * 4))
					_check(not seen.has(signature), path + " Standbild")
					seen.append(signature)
					gallery._process(ms / 1000.0)
					animated += 1
				_check(gallery.index == 0 and gallery.display.texture.get_image().get_data() == start, path + " Zyklus %d Bild %d" % [d, gallery.index])
				cycles += 1
			gallery._process((n + 0.25) * ms / 1000.0)
			_check(gallery.index == 0 and is_equal_approx(gallery.elapsed, ms * 0.25), path + " Zeitversatz")
			gallery.paused = true
			var before := gallery.index
			gallery._process(0.75)
			_check(gallery.index == before, path + " Pause")
	_check(doors == 25 and animated == 402 and cycles == 113, "Vollständigkeit")
	print("A05 Bilder ", animated, " Zyklen ", cycles, " Türen ", doors)
	gallery.free()
	var label := Image.create_empty(40, 8, false, Image.FORMAT_RGBA8)
	var control := label.duplicate() as Image
	Face.write(label, 0, 0, "Fußbank")
	Face.write(control, 0, 0, "FUSSBANK")
	_check(label.get_data() == control.get_data(), "Schrift ß")
	_audio()
	_street()
	_transitions()
	print("A05 Fehler ", failures)
	quit(0 if failures == 0 else 1)


func _door(recipe: Recipe) -> void:
	var entrance: Array = recipe.details.entrance
	var at := Vector2i(entrance[0], entrance[1])
	var region := Rect2i(at - Vector2i(12, 40), Vector2i(24, 40))
	var last := -1
	var outside: PackedByteArray
	for f: int in range(3):
		var img := recipe.render(f)
		var dark := 0
		for x: int in range(at.x - 9, at.x + 9):
			for y: int in range(at.y - 22, at.y - 6):
				if img.get_pixel(x, y) == Color("100f1c"):
					dark += 1
		_check(dark > last, recipe.code + " Öffnung")
		last = dark
		img.fill_rect(region, Color.TRANSPARENT)
		if f:
			_check(img.get_data() == outside, recipe.code + " Türanker")
		outside = img.get_data()


func _audio() -> void:
	var rate := int(AudioServer.get_mix_rate())
	var highest := 0.0
	var seams := 0
	var seconds := 0.0
	for n: int in range(1, 31):
		var path := "res://audio/audio_%02d.ogg" % n
		var sound := load(path) as AudioStreamOggVorbis
		var playback := sound.instantiate_playback()
		playback.start()
		var peak := 0.0
		var energy := 0.0
		var length := roundi(sound.get_length() * rate)
		var frames := 0
		var previous := 0.0
		var jump := 0.0
		var seam := 0.0
		seconds += sound.get_length()
		while frames < length + 4096:
			var block := playback.mix_audio(1.0, 2048)
			if block.is_empty():
				break
			for sample: Vector2 in block:
				var change := absf(sample.x - previous)
				if absi(frames - length) < 16:
					seam = maxf(seam, change)
				else:
					jump = maxf(jump, change)
				previous = sample.x
				peak = maxf(peak, absf(sample.x))
				energy += sample.x * sample.x
				frames += 1
		_check(frames >= length - 512 and peak < 0.999 and is_finite(energy) and energy / frames > 0.000004, path + " Pegel")
		if sound.loop:
			seams += 1
			_check(playback.get_loop_count() == 1 and playback.is_playing(), path + " Schleife")
			_check(seam <= jump + 0.01, path + " Sprung an der Naht")
		else:
			_check(not playback.is_playing(), path + " Ausklang")
		highest = maxf(highest, peak)
		playback.stop()
	_check(seams == 10, "Schleifen")
	print("A05 Audio %d Hz, %.2f s, Peak %.4f, %d Schleifen" % [rate, seconds, highest, seams])


func _sheet(recipe: Recipe, data: Dictionary) -> void:
	var size := recipe.size
	var cols := int(data.frames)
	var rows := int(data.get("dirs", 1))
	var sheet := Image.create_empty(size.x * cols, size.y * rows, false, Image.FORMAT_RGBA8)
	for y: int in range(rows):
		for x: int in range(cols):
			sheet.blit_rect(recipe.render(x, y), Rect2i(Vector2i.ZERO, size), size * Vector2i(x, y))
	_check(sheet.save_png(output.path_join("montages/" + recipe.code + ".png")) == OK, recipe.code)


func _sprite(id: String, frame: int = 0, facing: int = 0) -> Image:
	var group := id.get_slice("_", 0)
	var res := "res://data/%s/%s.tres" % [group, id]
	if ResourceLoader.exists(res):
		return (load(res) as Recipe).render(frame, facing)
	var source := (load("res://assets/%s/%s.png" % [group, id]) as Texture2D).get_image()
	if group == "motion":
		return source.get_region(Rect2i(32 * frame, 40 * facing, 32, 40))
	return source


func _place(canvas: Image, id: String, x: int, y: int, frame: int = 0, facing: int = 0) -> void:
	var image := _sprite(id, frame, facing)
	canvas.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(x, y))


func _street() -> void:
	var scene := Image.create_empty(480, 272, false, Image.FORMAT_RGBA8)
	for y: int in range(17):
		for x: int in range(30):
			var t := "terrain_01" if y < 9 or y > 15 else "terrain_05"
			var variant := posmod(x * 13 + y * 31 + x * y, 4)
			var suffix := "" if not variant else "_v%d" % variant
			_place(scene, t + suffix, x * 16, y * 16)
			if y == 16 and x in [2, 3, 10, 23, 27]:
				_place(scene, "flora_03" if x % 2 else "flora_01", x * 16, y * 16)
	for x: int in range(0, 480, 72):
		_place(scene, "wood_02", x - 5, 0)
	for x: int in range(0, 480, 16):
		_place(scene, "fence_01", x, 125)
	_place(scene, "buildings_05", 2, 0, 2)
	_place(scene, "buildings_02", 155, 0)
	_place(scene, "buildings_06", 341, 0, 1)
	_place(scene, "wood_01", 282, 89)
	_place(scene, "street_04", 118, 127)
	_place(scene, "people_02", 56, 144)
	_place(scene, "street_07", 99, 142)
	_place(scene, "people_04", 178, 176)
	_place(scene, "town_03", 145, 143)
	_place(scene, "street_01", 316, 161)
	_place(scene, "people_05", 413, 160)
	_place(scene, "street_06", 376, 162)
	_place(scene, "actions_01", 88, 189, 1, 1)
	_place(scene, "people_09", 280, 181)
	_place(scene, "motion_02", 246, 202, 2, 3)
	_place(scene, "people_01", 147, 212)
	_place(scene, "street_04", 41, 183)
	_place(scene, "street_03", 354, 201)
	for x: int in [-25, 436]:
		_place(scene, "wood_03", x, 170)
	scene.resize(1440, 816, Image.INTERPOLATE_NEAREST)
	_check(scene.save_png(output.path_join("A05.png")) == OK, "Marktstraße")


func _transitions() -> void:
	# Connected examples include corners, crossings, termini and isolated patches.
	var map := ["..#..#...", "###..###.", "..#.##...", ".####..#.", "....#...."]
	var result := Image.create_empty(576, 160, false, Image.FORMAT_RGBA8)
	var sides := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for i: int in range(8):
		var origin := Vector2i(i % 4 * 144, (i >> 2) * 80)
		for y: int in range(5):
			for x: int in range(9):
				var tile := "terrain_%02d" % [1, 1, 1, 1, 1, 10, 2, 2][i]
				if map[y][x] == "#":
					var mask := 0
					for j: int in range(4):
						var p: Vector2i = Vector2i(x, y) + sides[j]
						if Rect2i(0, 0, 9, 5).has_point(p) and map[p.y][p.x] == "#":
							mask |= 1 << j
					tile = "edges_%02d" % (i + 1)
					if mask:
						tile += "_v%d" % mask
				_place(result, tile, origin.x + x * 16, origin.y + y * 16)
	result.resize(1152, 320, Image.INTERPOLATE_NEAREST)
	_check(result.save_png(output.path_join("A05-Wege.png")) == OK, "Wege")
