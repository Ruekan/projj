extends SceneTree
const Game := preload("res://scenes/aschenfurt.gd")
var scene: Game
var out: String
var errors := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("Stadtprobe ",label)
		errors += 1


func key(code: Key) -> void:
	for down: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func photo(label: String) -> void:
	scene.refresh()
	for i in range(3):
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.get_size()==Vector2i(992,672) and image.save_png(out.path_join(label+".png"))==OK,label)


func run() -> void:
	out = OS.get_cmdline_user_args()[0]
	var t := Time.get_ticks_msec()
	scene = (load("res://scenes/aschenfurt.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	print("Aufbau ms ",Time.get_ticks_msec()-t)
	await photo("Start")
	key(KEY_M)
	await photo("Karte")
	key(KEY_M)
	var w := scene.walker
	for id: String in ["33","35","72","71","03"]:
		w.pos = scene.plan.points[id]
		await photo(id)
	scene.queue_free()
	await process_frame
	print("Aschenfurt Fehler ",errors)
	quit(1 if errors else 0)
