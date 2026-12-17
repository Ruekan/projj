extends SceneTree

const SIZE := Vector2i(248, 168)
const TOLERANCE := 1 # Maximaler Fehler je RGB-Kanal (8 Bit), auch im Schatten.
const TILE := Vector2i(252, 340)
var sheet := Image.create_empty(5 * TILE.x, 2 * TILE.y, false, Image.FORMAT_RGB8)
var tmp: String
var out: String

func _read(path: String, scale: int) -> Image:
	var image := Image.load_from_file(path)
	if image == null or image.get_size() != SIZE * scale:
		push_error("Bild fehlt oder hat falsche Maße: " + path.get_file())
		return null
	image.convert(Image.FORMAT_RGB8)
	if scale != 1:
		image.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_NEAREST)
	return image

func _compare(actual: Image, expected: Image, mark: bool, phase: String) -> int:
	if actual.get_data() == expected.get_data():
		return 0
	var bad: int = 0
	var mask: Image = actual.duplicate() as Image if mark else null
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			var a := actual.get_pixel(x, y)
			var b := expected.get_pixel(x, y)
			if maxi(absi(a.r8 - b.r8), maxi(absi(a.g8 - b.g8), absi(a.b8 - b.b8))) > TOLERANCE:
				bad += 1
				if mark:
					mask.set_pixel(x, y, Color.MAGENTA)
	if mark and bad and mask.save_png(out.path_join(phase + "-diff.png")) != OK:
		push_error("Differenzbild konnte nicht gespeichert werden")
	return bad

func _tile(frame: Image, column: int, row: int) -> void:
	var pos := Vector2i(column, row) * TILE + Vector2i(2, 1)
	sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, SIZE), pos)
	var crop := frame.get_region(Rect2i(88, 105, 82, 56))
	crop.resize(246, 168, Image.INTERPOLATE_NEAREST)
	sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), pos + Vector2i(1, 170))

func _check(phase: String, count: int, samples: Array[int], row: int) -> bool:
	var seen: Dictionary[PackedByteArray, PackedByteArray] = {}
	var repeats: int = 0
	var deviations: int = 0
	var detail: String = ""
	var expected: Image
	for tick: int in count:
		var path := tmp.path_join("%s-ref-%d.png" % [phase, tick])
		if FileAccess.file_exists(path):
			expected = _read(path, 4)
		var frame := _read(tmp.path_join("%s%08d.png" % [phase, tick]), 1)
		if expected == null or frame == null:
			return false
		var pixels := frame.get_data()
		# Stand und Loop dürfen sich wiederholen, wenn die Referenz es ebenfalls tut.
		if seen.has(pixels) and seen[pixels] != expected.get_data():
			repeats += 1
		seen[pixels] = expected.get_data()
		var bad := _compare(frame, expected, deviations == 0, phase)
		if tick == 0:
			var still := _read(tmp.path_join(phase + "-still.png"), 4)
			if still == null:
				return false
			bad = maxi(bad, _compare(frame, still, bad == 0, phase))
		if bad:
			if deviations == 0:
				detail = " (zuerst bei Tick %d, %d Pixel)" % [tick, bad]
			deviations += 1
		if tick in samples:
			_tile(frame, samples.find(tick), row)
	print("VISUAL ", phase, " Frames ", count, " Wiederholungen ", repeats,
		" Abweichungen ", deviations, detail)
	return deviations == 0 and repeats == 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	tmp = args[0]
	out = args[1]
	sheet.fill(Color("141320"))
	# Stand, Süd, Ost, Nord, West. Darunter jeweils der Weg in 3x.
	var first := _check("A01", 105, [0, 27, 47, 69, 92], 0)
	var second := _check("A02", 90, [0, 24, 42, 60, 78], 1)
	if sheet.save_png(out.path_join("contact.png")) != OK or not first or not second:
		quit(1)
		return
	print("VISUAL OK")
	quit()
