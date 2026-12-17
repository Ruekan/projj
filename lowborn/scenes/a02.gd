extends Node2D

const NAMES: Array[String] = ["Schiefergasse", "Apfelhof", "Abendwacht", "Schieferlicht (A + C)"]
const REFERENCE := 3
const YARDS: Array[Texture2D] = [
	preload("res://assets/a02/schiefer_hof.png"),
	preload("res://assets/a02/apfelhof_hof.png"),
	preload("res://assets/a02/abendwacht_hof.png"),
	preload("res://assets/a02/schieferlicht_hof.png"),
]
const PEOPLE: Array[Texture2D] = [
	preload("res://assets/a02/schiefer_figuren.png"),
	preload("res://assets/a02/apfelhof_figuren.png"),
	preload("res://assets/a02/abendwacht_figuren.png"),
	preload("res://assets/a02/schieferlicht_figuren.png"),
]
const CELL := Vector2(32, 40)
const FEET := Vector2(16, 36)
const SMITH := Vector2(157, 136)
const PATH: Array[Vector2] = [
	Vector2(99, 144), Vector2(99, 156), Vector2(133, 156),
	Vector2(133, 144), Vector2(99, 144),
]
const TIMES: Array[float] = [0.9, 1.5, 2.7, 3.3, 4.5]
const PERIOD := 4.5

var style: int = REFERENCE
var automatic: bool = false
var frozen: bool = false
var elapsed: float = 0.0
var position_on_path: Vector2 = PATH[0]
var cell: Vector2i = Vector2i.ZERO

func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--style="):
			style = clampi(arg.get_slice("=", 1).to_int(), 0, NAMES.size() - 1)
			automatic = false
	_refresh()

func _refresh() -> void:
	var mode: String = "Pause" if frozen else ("Auto" if automatic else "Einzelansicht")
	get_window().title = "LOWBORN   ·   %d/%d  %s   ·   %s   ·   1–4 Stil   ·   Leertaste Pause   ·   R Automatik" % [
		style + 1, NAMES.size(), NAMES[style], mode]
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			style = key.keycode - KEY_1
			automatic = false
		KEY_LEFT, KEY_RIGHT:
			style = posmod(style + (1 if key.keycode == KEY_RIGHT else -1), NAMES.size())
			automatic = false
		KEY_SPACE:
			frozen = not frozen
		KEY_R:
			automatic = true
			frozen = false
			style = 0
			sample_walk(0.0)
		_:
			return
	_refresh()

func _process(delta: float) -> void:
	if frozen:
		return
	var next: float = elapsed + delta
	if next >= PERIOD and automatic:
		style = (style + floori(next / PERIOD)) % NAMES.size()
		_refresh()
	sample_walk(fmod(next, PERIOD))

func sample_walk(seconds: float) -> void:
	elapsed = seconds
	cell = Vector2i.ZERO
	position_on_path = PATH[0]
	for direction: int in range(4):
		var start: float = TIMES[direction]
		var finish: float = TIMES[direction + 1]
		if seconds + 0.000001 >= start and seconds + 0.000001 < finish:
			position_on_path = PATH[direction].lerp(PATH[direction + 1],
				(seconds - start) / (finish - start)).round()
			cell = Vector2i(floori((seconds - start + 0.000001) * 10.0) % 6, direction + 1)
			break
	queue_redraw()

func _actor(at: Vector2, frame: Vector2i, radius: int) -> void:
	var shadow := Color("180f2766")
	draw_rect(Rect2(at + Vector2(-radius, -1), Vector2(radius * 2, 4)), shadow)
	draw_rect(Rect2(at + Vector2(-radius + 2, 3), Vector2(radius * 2 - 4, 1)), shadow)
	draw_texture_rect_region(PEOPLE[style], Rect2(at - FEET, CELL),
		Rect2(Vector2(frame) * CELL, CELL))

func _draw() -> void:
	draw_texture(YARDS[style], Vector2.ZERO)
	_actor(SMITH, Vector2i(1, 0), 11)
	_actor(position_on_path, cell, 8)
