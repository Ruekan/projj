extends SceneTree

const Preview = preload("res://scenes/a02.gd")
var failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func _press(node: Preview, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	node._unhandled_key_input(event)

func _run() -> void:
	var scene := preload("res://scenes/a02.tscn")
	var node := scene.instantiate() as Preview
	root.add_child(node)
	node.set_process(false)
	_check(node.style == 3 and not node.automatic, "Schieferlicht als Startansicht")
	for i: int in range(Preview.NAMES.size()):
		var yard: Image = Preview.YARDS[i].get_image()
		var actors: Image = Preview.PEOPLE[i].get_image()
		_check(yard.get_size() == Vector2i(248, 168) and yard.detect_alpha() == Image.ALPHA_NONE, "Hof %d" % i)
		_check(actors.get_size() == Vector2i(192, 200), "Bogen %d" % i)
		for row: int in range(5):
			var seen: Array[String] = []
			for col: int in range(2 if row == 0 else 6):
				var frame: Image = actors.get_region(Rect2i(32 * col, 40 * row, 32, 40))
				var used := frame.get_used_rect()
				_check(used.has_area() and used.position.x > 0 and used.position.y > 0
					and used.end.x < 32 and used.end.y < 40, "Rand %d/%d/%d" % [i,row,col])
				var signature: String = frame.get_data().hex_encode().sha256_text()
				_check(not seen.has(signature), "Doppelbild %d/%d/%d" % [i,row,col])
				seen.append(signature)
	_press(node, KEY_R)
	for tick: int in range(90):
		node.sample_walk(tick * 0.05)
		var row: int = 0 if tick < 18 else (1 if tick < 30 else (2 if tick < 54 else (3 if tick < 66 else 4)))
		var col: int = 0 if row == 0 else floori((tick - 18) * 0.5) % 6
		_check(node.cell == Vector2i(col, row), "Zeitpunkt %d" % tick)
		_check(Rect2(99,144,35,13).has_point(node.position_on_path), "Weg %d" % tick)
	for idx: int in [1,2,3,0]:
		node._process(0.06)
		_check(node.style == idx and node.cell == Vector2i.ZERO, "Automatik %d" % idx)
		node.sample_walk(4.45)
	node.sample_walk(2.15)
	var point := node.position_on_path
	var pose := node.cell
	_press(node, KEY_SPACE)
	for key: Key in [KEY_1, KEY_2, KEY_3, KEY_4]:
		_press(node, key)
		node._process(0.5)
		_check(node.style == key - KEY_1 and node.frozen and node.cell == pose
			and node.position_on_path == point, "Vergleich in Pause")
	_press(node, KEY_RIGHT)
	_check(node.style == 0, "Pfeil rechts")
	_press(node, KEY_LEFT)
	_press(node, KEY_SPACE)
	node._process(4.6)
	_check(node.style == Preview.REFERENCE and not node.frozen and node.position_on_path != point, "Einzelansicht")
	_press(node, KEY_R)
	_check(node.style == 0 and node.automatic and node.elapsed == 0.0, "Neustart")
	node.free()
	print("A02 Fehler ", failures)
	quit(0 if failures == 0 else 1)
