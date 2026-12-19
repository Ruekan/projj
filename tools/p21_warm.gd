extends Node
## Sechs vollständige Umläufe in derselben F6-Szene. Nur für den Speichervergleich.
const Game := preload("res://scenes/aschenfurt.gd")
const Course := preload("res://city_circuit.gd")
var scene: Game
var course: Course
var folder: String
var ready_at := 0
var finished_at := 0
var rows: Array[Dictionary] = []
var sector_max := 0
var peak := 0
var done := false
var started := false
var gates := 0
var last := 0
var frames := PackedInt32Array()


func _ready() -> void:
	folder = OS.get_cmdline_user_args()[0]
	RenderingServer.frame_post_draw.connect(_drawn)


func _write(name: String,data: Dictionary) -> void:
	var file := FileAccess.open(folder.path_join(name),FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func _end(problem := "") -> void:
	done = true
	_write("run.json",{"error":problem,"laps":rows.size(),"gates":gates,"frames":frames.size(),"video_bytes":peak,
		"tail_us":0,"returns":rows,"peak_tiles":sector_max})
	var file := FileAccess.open(folder.path_join("frames.us"),FileAccess.WRITE)
	file.store_buffer(frames.to_byte_array())
	file.close()
	get_tree().quit(1 if problem else 0)


func _start() -> void:
	if not rows.is_empty():
		var old := scene.walker
		scene._action(KEY_O)
		scene.refresh()
		if old==scene.walker or scene.walker.room!="b001.stube" or scene.walker.entry!="B-001.front":
			_end("Wiederaufnahme")
			return
	scene._action(KEY_E)
	scene.refresh()
	if scene.walker.room or scene.walker.pos!=scene.plan.doors["B-001.front"].landing:
		_end("Ausgang")
		return
	course = Course.new(scene.walker)
	started = true
	finished_at = 0


func _drawn() -> void:
	if done:
		return
	var now := Time.get_ticks_usec()
	if not scene:
		scene = get_tree().current_scene as Game
		if not scene or not scene.is_node_ready():
			scene = null
			return
		scene.set_physics_process(false)
		scene.storage = Game.CitySave.new(folder.path_join("start"))
		scene._action(KEY_E)
		scene.refresh()
		if scene.walker.room!="b001.stube" or not scene.storage.write(scene.walker,scene.yaw,scene.zoom):
			_end("Start")
			return
		ready_at = now
		_write("ready.json",{"engine":Engine.get_version_info().string,"release":OS.has_feature("release"),
			"window":[get_window().size.x,get_window().size.y],
			"internal":[get_window().content_scale_size.x,get_window().content_scale_size.y],
			"driver":RenderingServer.get_current_rendering_driver_name(),
			"gpu":RenderingServer.get_video_adapter_name(),"vsync":DisplayServer.window_get_vsync_mode(),
			"ready_us":ready_at})
		return
	if last:
		frames.append(now-last)
	last = now
	var video := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	peak = maxi(peak,video)
	sector_max = maxi(sector_max,scene.sectors.size())
	if not started:
		_start()
	elif finished_at>0 and now-finished_at>=750000:
		rows.append({"time_us":now-ready_at-350000,"metres":course.metres,"west":course.visits,
			"tiles":scene.sectors.size(),"video_bytes":video})
		if rows.size()==6:
			_end()
		else:
			_start()


func _physics_process(dt: float) -> void:
	if not started or done or finished_at:
		return
	var w := scene.walker
	var old := w.pos
	var i := course.index
	var label := course.labels[i]
	course.step(dt)
	if course.problem:
		_end(course.problem)
		return
	w.advance(dt)
	if i!=course.index:
		if label in ["Ost unten","Ost zurück","West unten","West zurück"]:
			gates += 1
		if label.begins_with("Ring "):
			for id: String in Game.Atlas.GATES:
				if w.pos.distance_to(w.map.gates[id].at)<0.2:
					gates += 1
		if label=="Oben":
			w.minute = 1170
			scene.yaw = 0
			scene.zoom = 28
		if label=="Hinab":
			w.minute = 500
			scene.yaw = 7
			scene.zoom = 20
	scene.hero.advance(dt,w.pos-old,w.facing,false,true,w.loaded)
	scene.refresh()
	if course.index==course.points.size():
		if w.pos.distance_to(w.map.points["03"])>0.06 or w.layer!=Game.Atlas.GROUND:
			_end("Rückkehr")
			return
		finished_at = Time.get_ticks_usec()
