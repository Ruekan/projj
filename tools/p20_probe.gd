extends Node
## Autoload ausschließlich in der temporären Messkopie von P04.3.
const Game := preload("res://scenes/markttag.gd")
const Store := Game.Store
const Motion := preload("res://p20_motion.gd")
var game: Game
var out: String
var route: Array
var index := 0
var lap := 0
var gates := 0
var frame_start := 0
var last_frame := 0
var duration := 0
var ready_at := 0
var frames := PackedInt32Array()
var spans: Array[Array] = []
var holds: Array[Key] = []
var ticks := 0
var ending := false
var actions: Array[Dictionary] = []
var mem := 0
var last_sample := 0
var code := ""
var window_closed := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	duration = args[1].to_int()*1000000
	route = JSON.parse_string(FileAccess.get_file_as_string("res://p20_route.json"))
	process_physics_priority = -100
	RenderingServer.frame_post_draw.connect(_drawn)


func _write(name: String, data: Variant) -> void:
	var file := FileAccess.open(out.path_join(name),FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func _end(problem := "") -> void:
	if ending:
		return
	ending = true
	var file := FileAccess.open(out.path_join("frames.us"),FileAccess.WRITE)
	file.store_buffer(frames.to_byte_array())
	file.close()
	_write("run.json",{"error":problem,"laps":lap,"gates":gates,"frames":frames.size(),
		"spans":spans,"actions":actions,"video_bytes":mem,"elapsed_us":last_frame-frame_start,
		"tail_us":Time.get_ticks_usec()-last_frame if window_closed else 0})
	_close.call_deferred(0 if not problem else 1)


func _close(status: int) -> void:
	_move(Vector2.ZERO)
	if is_instance_valid(game):
		for player in game.channels:
			player.stop()
		game.queue_free()
	await get_tree().process_frame
	await get_tree().create_timer(0.35,true,false,true).timeout
	get_tree().quit(status)


func _drawn() -> void:
	if ending:
		return
	var now := Time.get_ticks_usec()
	if not game:
		game = get_tree().current_scene as Game
		if not game or not game.is_node_ready():
			game = null
			return
		game.storage.folder = out.path_join("saves")
		if game.menu == "Pause":
			game._show()
		if game.menu or game.day.t.foot != Game.Map.START or not OS.has_feature("release"):
			_end("Kein sauberer Release-Start")
			return
		ready_at = now
		_write("ready.json",{"engine":Engine.get_version_info().string,"release":OS.has_feature("release"),
			"window":[get_window().size.x,get_window().size.y],
			"internal":[get_window().content_scale_size.x,get_window().content_scale_size.y],
			"driver":RenderingServer.get_current_rendering_driver_name(),
			"gpu":RenderingServer.get_video_adapter_name(),"vsync":DisplayServer.window_get_vsync_mode(),
			"ready_us":ready_at})
		return
	if not frame_start:
		if duration == 0:
			if now-ready_at<250000:
				return
			_end()
			return
		if now-ready_at < 2000000:
			return
		if not game.storage.write_slot(Store.MANUAL,game._snapshot()):
			_end("Startspeicherung "+game.storage.problem)
			return
		frame_start = Time.get_ticks_usec()
		last_frame = frame_start
		return
	if window_closed:
		if lap>=2:
			_end()
		elif now-last_frame>30000000:
			_end("Nachtweg mehr als 30 Sekunden über dem Messfenster")
		return
	frames.append(now-last_frame)
	last_frame = now
	if now-last_sample >= 250000:
		mem = maxi(mem,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
		last_sample = now
	if now-frame_start>=duration:
		# Zehn Minuten reine Messzeit. Den letzten Weg auch nach Messende zu Fuß abschließen.
		if duration>=600000000 and lap<2:
			window_closed = true
		else:
			_end()


func _event(k: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _move(dir: Vector2) -> void:
	var keys: Array[Key] = []
	if absf(dir.x)>0.38268:
		keys.append(KEY_D if dir.x>0 else KEY_A)
	if absf(dir.y)>0.38268:
		keys.append(KEY_S if dir.y>0 else KEY_W)
	for k in holds:
		if not k in keys:
			_event(k,false)
	for k in keys:
		if not k in holds:
			_event(k,true)
	holds = keys


func _gate() -> void:
	var t := game.day.t
	var pos := t.foot
	var room := t.room
	var elevated := t.elevated
	var turn := game.extra_turn
	_event(KEY_Q,true)
	_event(KEY_Q,false)
	if game.extra_turn==turn:
		_end("Kamera")
		return
	var start := Time.get_ticks_usec()
	var ok := game.storage.write_slot(Store.MANUAL,game._snapshot())
	var saved := Time.get_ticks_usec()
	game._load_slot(Store.MANUAL)
	var loaded := Time.get_ticks_usec()
	if not ok or game.menu or game.day.t==t or game.day.t.foot!=pos or game.day.t.room!=room or game.day.t.elevated!=elevated:
		_end("Tor-Rückkehr "+game.storage.problem)
		return
	_event(KEY_R,true)
	_event(KEY_R,false)
	if game.extra_turn!=turn:
		_end("Blick nach Rückkehr")
		return
	gates += 1
	actions.append({"frame":frames.size(),"gate":gates,"x":pos.x,"z":pos.y,"deck":elevated,
		"minute":game.day.minute(),"save_us":saved-start,"load_us":loaded-saved})


func _physics_process(_dt: float) -> void:
	if not frame_start or ending:
		return
	if game.menu=="Pause":
		game._show()
	if game.menu or game.day.recoveries:
		_end("Unterbrechung "+game.menu)
		return
	var t := game.day.t
	var row: Dictionary = route[index]
	var diff := Vector2(row.x,row.y)-t.foot
	var area := str(lap)+"/"+str(row.target)
	if not window_closed and code!=area:
		code = area
		spans.append([frames.size(),code])
	ticks += 1
	if ticks>60*41:
		_end("Blockiert %s %s bei %s, Ziel %s" % [index,code,t.foot,t.foot+diff])
		return
	if diff.length()<1.25:
		_move(Vector2.ZERO)
		if t.elevated!=row.deck or (str(row.action).contains(".") and t.near()!=row.action):
			_end("Falscher Anker "+code+" "+t.near()+" "+str(t.foot))
			return
		if row.action=="Tor":
			_gate()
			if ending:
				return
		index += 1
		ticks = 0
		if index==route.size():
			_expect_return()
		return
	var right := Vector2(game.view.basis.x.x,game.view.basis.x.z)
	_move(Motion.keys(diff,right))


func _expect_return() -> void:
	if game.day.t.foot.distance_to(Game.Map.START)>1.25 or game.day.t.elevated or gates!=4*(lap+1):
		_end("Rückweg")
		return
	lap += 1
	index = 0
	if lap==1:
		game.day.advance(1170-game.day.minute(),true)
		game.refresh()
