extends SceneTree

const Recipe := preload("res://data/art_recipe.gd")
const Gallery := preload("res://scenes/a04.gd")
var failures := 0
var images: Dictionary[String, Image] = {}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("A04 Fehler ", label)


func _run() -> void:
	var total := 0
	var out := OS.get_cmdline_user_args()
	for group: String in DirAccess.get_directories_at("res://assets"):
		if group in ["a01", "a02", "a03"]:
			continue
		for file: String in DirAccess.get_files_at("res://assets/" + group):
			if not file.ends_with(".png"):
				continue
			var path := "res://assets/" + group + "/" + file
			var tex := load(path) as Texture2D
			if tex == null:
				_check(false, path)
				continue
			var src := Image.new()
			_check(src.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK, path)
			var actual := tex.get_image()
			src.convert(Image.FORMAT_RGBA8)
			actual.convert(Image.FORMAT_RGBA8)
			_check(src.get_size() == actual.get_size(), path)
			# Godot can extend RGB beneath transparent pixels. Compare over opaque black.
			var expected := Image.create_empty(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
			var imported := expected.duplicate() as Image
			var rect := Rect2i(Vector2i.ZERO, src.get_size())
			expected.fill(Color.BLACK)
			imported.fill(Color.BLACK)
			expected.blend_rect(src, rect, Vector2i.ZERO)
			imported.blend_rect(actual, rect, Vector2i.ZERO)
			_check(expected.get_data() == imported.get_data(), path)
			total += 1
	_check(total == 985, "PNG %d" % total)
	var count := 0
	var unique: Dictionary[int, String] = {}
	for group: String in ["buildings", "interiors", "people", "actions", "views", "town"]:
		var list := DirAccess.get_files_at("res://data/" + group)
		for file: String in list:
			if not file.ends_with(".tres"):
				continue
			var recipe := load("res://data/" + group + "/" + file) as Recipe
			if not recipe or recipe.textures.is_empty():
				_check(false, file)
				continue
			_check(recipe.code == file.get_basename(), file)
			var picture := recipe.render()
			_check(picture.get_used_rect().has_area(), file)
			var fingerprint := hash(picture.get_data())
			_check(not unique.has(fingerprint), file + " identisch mit " + str(unique.get(fingerprint, "")))
			unique[fingerprint] = recipe.code
			images[recipe.code] = picture
			if group == "actions":
				for d: int in range(4):
					var seen: Array[int] = []
					for f: int in range(int(recipe.details.frames)):
						var sample := recipe.render(f, d)
						images["poses_%d_%d_%d" % [d, int(file.left(-5).right(2)), f]] = sample
						var signature := hash(sample.get_data())
						_check(not seen.has(signature), file + " Doppelbild %d %d" % [d, f])
						seen.append(signature)
			if group == "buildings":
				_check(recipe.render(2).get_data() != picture.get_data(), file + " Tür")
			if group == "views":
				for viewport: Vector2i in [Vector2i(320, 180), Vector2i(600, 360)]:
					var panel := recipe.layout(viewport)
					_check(panel.get_size() == viewport and panel.get_used_rect().size == picture.get_used_rect().size * (2 if viewport.x == 600 else 1), file)
			count += 1
		if out.size() > 0:
			_contact(group, out[0])
	if out.size() > 0:
		_contact("poses", out[0])
	_check(count == 105, "Montagen %d" % count)
	for n: int in range(1, 31):
		var path := "res://audio/audio_%02d.ogg" % n
		var sound := load(path) as AudioStreamOggVorbis
		_check(sound != null and sound.get_length() > 0.1 and sound.loop == (n <= 7 or n in [9, 17, 18]), path)
	_gallery()
	print("A04 Fehler ", failures)
	quit(0 if failures == 0 else 1)


func _gallery() -> void:
	var gallery := (load("res://scenes/a04.tscn") as PackedScene).instantiate() as Gallery
	root.add_child(gallery)
	var paths: Dictionary[String, bool] = {}
	for g: int in range(gallery.groups.size()):
		for i: int in range(gallery.groups[g].size()):
			gallery.select(g, i)
			var path: String = gallery.data.path
			_check(not paths.has(path) and gallery.display.texture != null, path)
			paths[path] = true
			if path.ends_with(".png"):
				_check(gallery.texture != null, path)
			elif path.ends_with(".tres"):
				_check(gallery.recipe != null, path)
			else:
				_check(gallery.audio.stream != null, path)
	_check(paths.size() == 1120, "Galerie")
	gallery.free()


func _contact(group: String, folder: String) -> void:
	var keys: Array[String] = []
	var cell := Vector2i.ZERO
	for key: String in images:
		if key.begins_with(group + "_"):
			keys.append(key)
			cell = cell.max(images[key].get_size())
	if keys.is_empty():
		return
	keys.sort()
	var cols := mini(keys.size(), 5)
	if group == "views":
		cols = 3
	if group == "people":
		cols = 9
	if group == "poses":
		cols = 11
	var rows := ceili(float(keys.size()) / cols)
	cell += Vector2i(4, 4)
	var sheet := Image.create_empty(cell.x * cols, cell.y * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("342d3f"))
	for i: int in range(keys.size()):
		var picture := images[keys[i]]
		var at := Vector2i(i % cols, floori(float(i) / cols)) * cell
		at += Vector2i((cell.x - picture.get_width()) >> 1, cell.y - picture.get_height() - 2)
		sheet.blend_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), at)
	if group in ["people", "actions", "poses"]:
		sheet.resize(sheet.get_width() * 3, sheet.get_height() * 3, Image.INTERPOLATE_NEAREST)
	_check(sheet.save_png(folder.path_join(group + ".png")) == OK, group)
