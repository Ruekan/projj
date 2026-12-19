extends Node
## Nur in der temporären Win64-Messfassung. Videobilder in Echtzeit, keine feste Bildrate.
const Game := preload("res://scenes/aschenfurt.gd")
const Course := preload("res://city_circuit.gd")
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
var stamp := 0
var finished := false
var returns: Array[Array] = []
var gates := 0
var full := 0
var pace := 4
var longest := 0
var visited := {}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	duration = args[1].to_int()*1000000
	if folder.get_file()=="run-4":
		pace = 3
	RenderingServer.frame_post_draw.connect(_drawn)


func _write(name: String, data: Dictionary) -> void:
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
	_write("run.json",{"error":problem,"laps":course.visits,"gates":gates,"frames":frames.size(),
		"spans":spans,"video_bytes":peak,"elapsed_us":last-begin,"tail_us":0,
		"metres":course.metres,"pace":pace,"complete_us":full,"returns":returns,
		"sector_us":scene.peak_sector_us,"peak_tiles":longest,"sectors":visited.size()})
	get_tree().quit(0 if not problem else 1)


func _drawn() -> void:
	if finished:
		return
	var now := Time.get_ticks_usec()
	if not scene:
		scene = get_tree().current_scene as Game
		if not scene or not scene.is_node_ready():
			scene = null
			return
		scene.set_physics_process(false)
		scene.walker.seconds_per_minute = pace
		course = Course.new(scene.walker)
		ready_at = now
		_write("ready.json",{"engine":Engine.get_version_info().string,"release":OS.has_feature("release"),
			"window":[get_window().size.x,get_window().size.y],
			"internal":[get_window().content_scale_size.x,get_window().content_scale_size.y],
			"driver":RenderingServer.get_current_rendering_driver_name(),
			"gpu":RenderingServer.get_video_adapter_name(),"vsync":DisplayServer.window_get_vsync_mode(),
			"ready_us":ready_at})
		return
	if not begin:
		if duration==0 and now-ready_at>250000:
			_end()
		elif now-ready_at>2000000:
			begin = now
			last = now
			scene.peak_sector_us = 0
			spans.append([0,"Start"])
		return
	frames.append(now-last)
	last = now
	if now-stamp>250000:
		peak = maxi(peak,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
		stamp = now
	if now-begin>=duration:
		_end("Ziel verfehlt" if duration>=600000000 and (not full or gates!=17) else "")


func _physics_process(dt: float) -> void:
	if not begin or finished or full:
		return
	var w := scene.walker
	var section := str(Game.Atlas.cell(w.pos))+" "+w.layer
	if section!=previous:
		previous = section
		spans.append([frames.size(),section])
		visited[section] = true
	var old := w.pos
	var i := course.index
	var label := course.labels[i]
	course.step(dt)
	if course.problem:
		_end(course.problem)
		return
	w.advance(dt)
	if i!=course.index:
		if label=="Oben":
			w.minute = 1170
			scene.yaw = 0
			scene.zoom = 28
		if label=="Hinab":
			w.minute = 500
			scene.yaw = 7
			scene.zoom = 20
		if label in ["Ost unten","Ost zurück","West unten","West zurück"]:
			gates += 1
		if label.begins_with("Ring "):
			for id: String in Game.Atlas.GATES:
				if w.pos.distance_to(w.map.gates[id].at)<0.2:
					gates += 1
		if label=="Wiederkehr":
			returns.append([Time.get_ticks_usec()-ready_at,RenderingServer.get_rendering_info(
				RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),scene.sectors.size()])
	scene.hero.advance(dt,w.pos-old,w.facing,false,true,w.loaded)
	scene.refresh()
	longest = maxi(longest,scene.sectors.size())
	if course.index==course.points.size():
		full = Time.get_ticks_usec()-begin
