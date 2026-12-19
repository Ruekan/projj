extends Node

const Quarter := preload("res://scenes/quarter.gd")
const PanelView := preload("res://scenes/day_hud.gd")
const Day := preload("res://game/day.gd")
const Map := Day.Map
const STEP_DB := -26.0
const STEP_PITCH: Array[float] = [0.98, 0.95, 1.0, 0.97, 0.99, 0.94]
var day := Day.new()
var world := Quarter.new()
var hud: PanelView
var menu := ""
var choices := {}
var selection := 0
var pending := ""
var channels: Array[AudioStreamPlayer] = []
var channel := 0
var _step_index := 0
var sounds: Dictionary[int, AudioStream] = {}


func _make_hud() -> PanelView:
	return PanelView.new()


func _ready() -> void:
	hud = _make_hud()
	world.travel = day.t
	add_child(world)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.state = day
	hud.world = world
	layer.add_child(hud)
	for i in range(4):
		var player := AudioStreamPlayer.new()
		add_child(player)
		channels.append(player)
	day.tell("WASD bewegen   E benutzen   H Hilfe", 0)
	refresh()


func refresh() -> void:
	world.stealth = day.sneak
	world.running = day.running
	world.loaded = day.loaded()
	world.stock = day.iron == Day.Iron.STOCK
	world.darkness = day.darkness()
	world.investigating = day.watch.search > 0
	world.sleeping = day.watch.asleep
	if world.visible:
		world.refresh()
	hud.menu = menu
	hud.choices = choices
	hud.selection = selection
	hud.update_display()
	if day.audio:
		var id := day.audio
		day.audio = 0
		if not sounds.has(id):
			sounds[id] = load("res://audio/audio_%02d.ogg" % id)
		var player := channels[channel]
		player.stream = sounds[id]
		# Nur die Wiedergabe variiert. Die Wachen hören weiterhin jeden Schritt.
		if id in [10, 11, 12]:
			player.volume_db = STEP_DB - 2.0 * (_step_index % 2)
			player.pitch_scale = STEP_PITCH[_step_index]
			_step_index = (_step_index + 1) % STEP_PITCH.size()
		else:
			player.volume_db = -14.0 if id < 10 else -6.0
			player.pitch_scale = 1.0
		player.play()
		channel = (channel + 1) % channels.size()


func _held(a: Key, b: Key) -> int:
	return int(Input.is_key_pressed(a) or Input.is_key_pressed(b))


func _physics_process(delta: float) -> void:
	if menu:
		return
	var dir := Vector2(_held(KEY_D, KEY_RIGHT) - _held(KEY_A, KEY_LEFT),
		_held(KEY_S, KEY_DOWN) - _held(KEY_W, KEY_UP))
	day.tick(delta, dir, Input.is_key_pressed(KEY_CTRL), Input.is_key_pressed(KEY_SHIFT))
	world.anim += delta
	refresh()


func _show(title: String = "", items: Dictionary = {}) -> void:
	menu = title
	choices = items
	selection = 0
	if title:
		day.t.moving = false


func _use() -> void:
	var id := day.t.near()
	day.fast = false
	if id.is_empty():
		day.reject("Nichts in Reichweite. Geh näher heran.", 0)
		return
	var options := day.options()
	if day.t.map.edges.has(id):
		var p := day.t.map.edges[id]
		if options.size() == 1 and day.legal(p):
			day.act("cross")
			return
	_show(day.label(id), options)


func _choose(index: int) -> void:
	if index < 0 or index >= choices.size():
		return
	var action: String = choices.keys()[index]
	if action == "steal" or action == "keep":
		pending = action
		_show("Fremdes Eisen - Diebstahl!", {"cancel":"Zurück", "confirm":"Trotzdem behalten"})
		return
	if action == "confirm":
		action = pending
	_show()
	if action != "cancel":
		day.act(action)


func _key(k: Key) -> void:
	if menu:
		if k in [KEY_ESCAPE, KEY_H, KEY_TAB, KEY_I]:
			_show()
		elif choices.is_empty():
			if k in [KEY_E, KEY_ENTER, KEY_SPACE]:
				_show()
		elif k in [KEY_W, KEY_UP, KEY_S, KEY_DOWN]:
			selection = posmod(selection + (-1 if k in [KEY_W, KEY_UP] else 1), choices.size())
		elif k in [KEY_E, KEY_ENTER, KEY_SPACE]:
			_choose(selection)
		elif k >= KEY_1 and k <= KEY_9:
			_choose(k - KEY_1)
		return
	match k:
		KEY_H, KEY_ESCAPE, KEY_TAB, KEY_I:
			_show("Pause")
		KEY_E, KEY_ENTER:
			_use()
		KEY_B:
			day.act("eat")
		KEY_SPACE:
			day.fast = not day.fast


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_key(event.keycode)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_show() if menu else _show("Pause")
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if not menu:
				_use()
			elif choices.is_empty():
				_show()
			else:
				_choose(hud.row(event.position))
	elif event is InputEventMouseMotion and menu:
		var index := hud.row(event.position)
		if index >= 0:
			selection = index
	else:
		return
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not menu:
		_show("Pause")
		refresh()
