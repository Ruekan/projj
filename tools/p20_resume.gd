extends Node
## Separater kurzer Release-Lauf. Zwei künstliche Generationen im Messordner.
const Game := preload("res://scenes/markttag.gd")
var out: String
var chosen := 0
var finished := false


func _enter_tree() -> void:
	out = OS.get_cmdline_user_args()[0]
	get_tree().node_added.connect(_attach)
	RenderingServer.frame_post_draw.connect(_drawn)


func _attach(node: Node) -> void:
	if node is Game:
		node.storage = Game.Store.new(Game.Look.OPTIONS,Game.Look.SETS[1],out.path_join("saves"))


func _write(name: String, data: Dictionary) -> void:
	var file := FileAccess.open(out.path_join(name),FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func _drawn() -> void:
	if finished:
		return
	var current := get_tree().current_scene as Game
	if not current or not current.is_node_ready():
		return
	if chosen==0:
		if current.menu!=Game.START or current.selection!=0:
			printerr("P20 Menü [",current.menu,"] Index ",current.selection," Testordner ",
				current.storage.folder==out.path_join("saves")," Platz ",current._panel.manual)
			get_tree().quit(2)
			return
		chosen = Time.get_ticks_usec()
		for value: bool in [true,false]:
			var key := InputEventKey.new()
			key.keycode = KEY_E
			key.pressed = value
			Input.parse_input_event(key)
			Input.flush_buffered_events()
		return
	var now := Time.get_ticks_usec()
	if current.menu or not current.day.t.elevated or current.day.t.foot!=Vector2(-752,376) or current.day.now!=1170:
		printerr("P20 nach E [",current.menu,"] ",current.day.t.foot," Zeit ",current.day.now)
		get_tree().quit(3)
		return
	finished = true
	_write("ready.json",{"engine":Engine.get_version_info().string,"release":OS.has_feature("release"),
		"window":[get_window().size.x,get_window().size.y],
		"internal":[get_window().content_scale_size.x,get_window().content_scale_size.y],
		"driver":RenderingServer.get_current_rendering_driver_name(),
		"gpu":RenderingServer.get_video_adapter_name(),"vsync":DisplayServer.window_get_vsync_mode(),
		"ready_us":now,"menu_us":chosen,"resume_us":now-chosen})
	_write("run.json",{"error":"","laps":0,"gates":0,"frames":0,"tail_us":0,
		"video_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)})
	var file := FileAccess.open(out.path_join("frames.us"),FileAccess.WRITE)
	file.close()
	_finish.call_deferred(current)


func _finish(current: Game) -> void:
	for player in current.channels:
		player.stop()
	current.queue_free()
	await get_tree().process_frame
	await get_tree().create_timer(0.35,true,false,true).timeout
	get_tree().quit()
