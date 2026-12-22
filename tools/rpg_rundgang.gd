extends Node
## R02. Als externes Skript am unveränderten Paket. P21-Strecke und Zeitbudget.
const Game := preload("res://scenes/frei.gd")
# COURSE
var scene: Game
var course: Course
var folder: String
var duration := 0
var ready_at := 0
var begin := 0
var last := 0
var frames := PackedInt32Array()
var spans: Array[Array] = []
var previous := ""
var peak := 0
var finished := false
var returns: Array[Dictionary] = []
var gates := 0
var full := 0
var longest := 0
var hold := 0
var warm := false
var sync_tick := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	duration = args[1].to_int()*1000000
	warm = folder.get_file()=="warm"
	setup.call_deferred()


func _write(name: String,data: Dictionary) -> void:
	var file := FileAccess.open(folder.path_join(name),FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func _end(problem := "") -> void:
	if finished:
		return
	finished = true
	var file := FileAccess.open(folder.path_join("frames.us"),FileAccess.WRITE)
	file.store_buffer(frames.to_byte_array())
	file.close()
	_write("run.json",{"error":problem,"laps":returns.size(),"gates":gates,"frames":frames.size(),
		"spans":spans,"video_bytes":peak,"tail_us":0,"elapsed_us":last-begin,
		"metres":course.metres if course else 0,"complete_us":full,"returns":returns,
		"peak_tiles":longest,"minute":scene.walker.minute})
	get_tree().quit(0 if not problem else 1)


func setup() -> void:
	await RenderingServer.frame_post_draw
	scene = get_tree().current_scene as Game
	if not scene or not scene.book.boot or not scene.book.visible or not scene.release_game:
		get_tree().quit(1)
		return
	scene.set_physics_process(false)
	await RenderingServer.frame_post_draw
	ready_at = Time.get_ticks_usec()
	_write("ready.json",{"engine":Engine.get_version_info().string,"release":OS.has_feature("release"),
		"window":[get_window().size.x,get_window().size.y],"internal":[get_window().content_scale_size.x,get_window().content_scale_size.y],
		"driver":RenderingServer.get_current_rendering_driver_name(),"gpu":RenderingServer.get_video_adapter_name(),
		"vsync":DisplayServer.window_get_vsync_mode(),"ready_us":ready_at})
	if not duration and not warm:
		await get_tree().create_timer(0.35).timeout
		_end()
		return
	scene._book_action("sys.new",0)
	var w := scene.walker
	w.local = w.book.point(w.book.entries["B-001.front"],w.room)
	if not w.cross() or w.room or w.pos!=scene.plan.doors["B-001.front"].landing:
		_end("Ausgang")
		return
	# Der Sonnenuntergang fällt in die Runde. Die Uhr läuft anschließend ohne Sprung.
	scene.game.elapse(1090-scene.walker.minute)
	scene.refresh()
	if warm and not scene._save_slot(0):
		_end("Vorbereitung "+scene.book.notice)
		return
	for i in 120:
		await RenderingServer.frame_post_draw
	_start()
	last = Time.get_ticks_usec()
	begin = last
	RenderingServer.frame_post_draw.connect(_drawn)
	get_tree().physics_frame.connect(_tick)


func _start() -> void:
	if not returns.is_empty():
		var old := scene.walker
		scene._load_slot(0)
		if old==scene.walker or scene.walker.room or scene.walker.minute!=1090:
			_end("Wiederaufnahme")
			return
	course = Course.new(scene.walker)
	hold = 0


func _drawn() -> void:
	if finished:
		return
	var now := Time.get_ticks_usec()
	frames.append(now-last)
	last = now
	var video := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	peak = maxi(peak,video)
	if warm and hold and now-hold>=750000:
		returns.append({"time_us":now-ready_at-350000,"metres":course.metres,"west":course.visits,
			"tiles":scene.sectors.size(),"video_bytes":video})
		if returns.size()==6:
			_end()
		else:
			_start()
	elif not warm and now-begin>=duration:
		_end("Strecke unvollständig" if duration>=600000000 and (not full or gates!=17) else "")


func _tick() -> void:
	if finished or hold:
		return
	var dt := 1.0/Engine.physics_ticks_per_second
	var w := scene.walker
	var section := str(Course.Atlas.cell(w.pos))+" "+w.layer
	if section!=previous:
		previous = section
		spans.append([frames.size(),section])
	var old := w.pos
	var i := course.index
	if i<course.points.size():
		var label := course.labels[i]
		course.step(dt)
		if course.problem:
			_end(course.problem)
			return
		if i!=course.index:
			if label=="Oben":
				scene.yaw = 0
				scene.zoom = 28
			if label=="Hinab":
				scene.yaw = 7
				scene.zoom = 20
			if label in ["Ost unten","Ost zurück","West unten","West zurück"]:
				gates += 1
			if label.begins_with("Ring "):
				for id: String in Course.Atlas.GATES:
					if w.pos.distance_to(w.map.gates[id].at)<0.2:
						gates += 1
			if not warm and label=="Wiederkehr":
				returns.append({"time_us":Time.get_ticks_usec()-ready_at,"metres":course.metres})
	var tick := scene.life.tick
	scene.game.step(Vector2.ZERO,dt,false,true)
	scene.hero.advance(dt,w.pos-old,w.facing,false,true,w.loaded)
	scene.activity.advance(dt,w,false)
	scene.refresh()
	if tick!=scene.life.tick or sync_tick%8==0:
		scene._facts()
	sync_tick += 1
	longest = maxi(longest,scene.sectors.size())
	if course.index==course.points.size() and not hold and (warm or not full):
		if w.pos.distance_to(w.map.points["03"])>0.06 or w.layer!=Course.Atlas.GROUND:
			_end("Rückkehr")
			return
		full = Time.get_ticks_usec()-begin
		if warm:
			hold = Time.get_ticks_usec()
