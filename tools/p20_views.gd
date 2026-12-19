extends SceneTree
## Bilder nur aus der isolierten Prüfkopie. F5 und jedes F6 mit eigenem Prozess.
const Game := preload("res://scenes/markttag.gd")


func _initialize() -> void:
	_show.call_deferred()


func _picture(path: String) -> bool:
	for i in range(5):
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.is_empty() or image.get_width()<240:
		return false
	return image.save_png(path)==OK


func _show() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=3:
		quit(2)
		return
	var dir := args[0]
	var label := args[1]
	var scene := "res://scenes/"+label+".tscn"
	var f5 := label in ["new","resume"]
	if f5:
		scene = ProjectSettings.get_setting("application/run/main_scene")
	var current := (load(scene) as PackedScene).instantiate()
	var test := current as Game
	if f5:
		var store := Game.Store.new(Game.Look.OPTIONS,Game.Look.SETS[1],args[2])
		test.storage = store
	root.add_child(current)
	current_scene = current
	current.set_physics_process(false)
	await process_frame
	var ok := current.is_node_ready()
	if f5:
		if test.menu=="Pause":
			test._show()
		if label=="new":
			ok = ok and test.menu=="" and test.day.t.foot==Game.Map.START and test.day.now==480
		else:
			ok = ok and test.menu==Game.START and await _picture(dir.path_join("book.png"))
			var ev := InputEventKey.new()
			ev.pressed = true
			ev.keycode = KEY_E
			test._input(ev)
			ok = ok and not test.menu and test.day.t.elevated and test.day.t.foot==Vector2(-752,376)
	ok = ok and await _picture(dir.path_join(label+".png"))
	if current is Game:
		for player in test.channels:
			player.stop()
	current.queue_free()
	await process_frame
	OS.delay_msec(300)
	await process_frame
	print("P20 Ansicht ",label," ",ok)
	quit(0 if ok else 1)
