extends SceneTree
## Render only disposable test saves. No access to the user's save slots.
const Game := preload("res://scenes/markttag.gd")
const Map := Game.Map
var out: String
var saves: Game.Store
var game: Game
var seen := {}


func _initialize() -> void:
	_run.call_deferred()


func _open() -> void:
	game = load("res://scenes/markttag.tscn").instantiate()
	game.storage = saves
	root.add_child(game)
	game.set_physics_process(false)


func _tap(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game._input(event)


func _click(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = true
	game._input(event)


func _shot(label: String, menu: String) -> void:
	game.refresh()
	for i in range(4):
		await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	var digest := hash(pic.get_data())
	if pic.get_size()!=Vector2i(992,672) or seen.has(digest) or game.menu!=menu:
		push_error("P03 Bild oder Menü unerwartet "+label+" "+game.menu)
		return
	if pic.save_png(out.path_join("P03-"+label+".png"))==OK:
		seen[digest] = label


func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	var folder := OS.get_user_data_dir().path_join("p03-visual-"+str(Time.get_ticks_usec()))
	saves = Game.Store.new(Game.Look.OPTIONS,Game.Look.SETS[1],folder)
	_open()
	_tap(KEY_H)
	await _shot("Pause","Pause")
	_click(Game.MarketHud.BOOK_BUTTON.get_center())
	_click(Vector2(400,224))
	game.day.t.foot = game.day.t.map.points[Map.MARKET]["jobs"]
	game.refresh()
	_tap(KEY_E)
	_tap(KEY_1)
	await _shot("Autosave","")
	game.day.t.room = Map.SHOP
	game.day.t.foot = game.day.t.map.points[Map.SHOP][Map.DESK]
	game.refresh()
	_tap(KEY_E)
	_tap(KEY_1)
	_tap(KEY_P)
	await _shot("Auswahl",Game.BOOK)
	_tap(KEY_1)
	await _shot("Ersetzen",Game.CONFIRM)
	game.free()
	_open()
	await _shot("Start",Game.START)
	_tap(KEY_E)
	if not game.day.shift() or game.day.t.room!=Map.SHOP:
		push_error("Falscher Spielstand")
	await _shot("Fortgesetzt","")
	game.free()
	# Damage the newest generation, leaving the earlier checkpoint at the jobs board.
	var file := FileAccess.open(saves._file(Game.Store.AUTO,1),FileAccess.WRITE)
	file.store_string("defekt")
	file.close()
	_open()
	await _shot("Sicherung",Game.START)
	_tap(KEY_2)
	if game.day.shift() or game.day.t.room!=Map.MARKET or not game.day.notice.contains("Sicherung"):
		push_error("Sicherung nicht wiederhergestellt")
	await _shot("Ersatz","")
	game.free()
	await process_frame
	OS.delay_msec(200)
	await process_frame
	print("VISUAL P03 OK ",seen.size())
	quit(0 if seen.size()==8 else 1)
