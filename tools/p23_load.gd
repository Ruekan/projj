extends Node
## Ausschließlich als temporäres Autoload der Windows-Messung, nie in der Spielszene.
const Game := preload("res://scenes/stadtleben.gd")
const Life := Game.Life
var scene: Game
var folder: String
var baseline: Life
var result := {}
var frames := PackedInt32Array()
var spans: Array[Array] = []
var last := 0
var peak := 0
var quick := false


func _ready() -> void:
	folder = OS.get_cmdline_user_args()[0]
	quick = OS.get_cmdline_user_args()[1]=="0"
	run.call_deferred()


func _write(name: String,data: Dictionary) -> void:
	var file := FileAccess.open(folder.path_join(name),FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func _stamp() -> void:
	var now := Time.get_ticks_usec()
	if last:
		frames.append(now-last)
	last = now
	if frames.size()%30==0:
		peak = maxi(peak,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))


func _label(key: String) -> void:
	spans.append([frames.size(),key])


func _routes() -> void:
	var net := Life.Routes.new(scene.plan)
	net.close("71.72",true)
	var ids := scene.plan.houses.keys()
	ids.sort()
	var timings := PackedInt32Array()
	var batches := PackedInt32Array()
	var begin := Time.get_ticks_usec()
	var block := begin
	var success := 0
	for j in range(1000):
		var a: String = ids[(j*19)%ids.size()]
		var b: String = ids[(j*41+73+j/252)%ids.size()]
		if a==b:
			b = ids[(j*19+1)%ids.size()]
		var t := Time.get_ticks_usec()
		var p := net.find(a,b,true)
		timings.append(Time.get_ticks_usec()-t)
		if p and p.nodes[0]==a and p.nodes[-1]==b and "71.72" not in p.edges:
			success += 1
		var cost := Time.get_ticks_usec()-block
		if cost>=2600 or j==999:
			batches.append(cost)
			if j!=999:
				await RenderingServer.frame_post_draw
				block = Time.get_ticks_usec()
	result.paths = {"us":Array(timings),"batches":Array(batches),"elapsed_us":Time.get_ticks_usec()-begin,"ok":success}


func _pressure() -> void:
	# Synthetischer Ansturm auf 33 mit echten IDs, vom Wochenstand getrennt.
	var stage := Life.new(scene.walker,baseline.book,420,0,true)
	scene.visit(1)
	scene.zoom = 34
	scene.refresh()
	scene._bind(stage,Life.LENZ)
	var keys := stage.residents.keys()
	keys.sort()
	var counts := []
	for size: int in [20,40,80,100]:
		_label("Aufbau "+str(size))
		for j in range(size):
			var r := stage.residents[keys[j]]
			r.at = "33"
			r.target = "33"
		var first := Time.get_ticks_usec()
		scene.cast.advance(1.0/60,scene.walker,false)
		var init := Time.get_ticks_usec()-first
		await RenderingServer.frame_post_draw
		_label("Markt "+str(size))
		for j in range(120):
			scene.cast.advance(1.0/60,scene.walker,false)
			await RenderingServer.frame_post_draw
		counts.append([size,scene.cast.local_count,scene.cast.on_stage.size(),scene.cast.overflow,
			stage.residents.size(),init])
	result.market = counts
	scene._bind(baseline,Life.LENZ)
	scene.cast.advance(1.0/60,scene.walker,false)


func _save() -> void:
	var t := Time.get_ticks_usec()
	var ok := scene.storage.write(scene.walker,scene.yaw,scene.zoom)
	var save := Time.get_ticks_usec()-t
	await RenderingServer.frame_post_draw
	t = Time.get_ticks_usec()
	var loaded := scene.storage.read(scene.walker)
	var read := Time.get_ticks_usec()-t
	result.io = {"written":ok,"read":loaded!=null,"save_us":save,"load_us":read}
	if loaded:
		var sim := loaded.simulation as Life
		result.io.equal = Game.Store.state(sim)==Game.Store.state(scene.life)


func run() -> void:
	await RenderingServer.frame_post_draw
	scene = get_tree().current_scene as Game
	if not scene or not scene.life:
		get_tree().quit(1)
		return
	scene.set_physics_process(false)
	baseline = scene.life
	scene.storage = Game.Store.new(folder.path_join("save"))
	(scene.storage as Game.Store).current = baseline
	_write("ready.json",{"engine":Engine.get_version_info().string,"release":OS.has_feature("release"),
		"window":[get_window().size.x,get_window().size.y],
		"internal":[get_window().content_scale_size.x,get_window().content_scale_size.y],
		"driver":RenderingServer.get_current_rendering_driver_name(),
		"gpu":RenderingServer.get_video_adapter_name(),"cpu":OS.get_processor_name(),
		"vsync":DisplayServer.window_get_vsync_mode(),"ready_us":Time.get_ticks_usec()})
	for i in range(30):
		await RenderingServer.frame_post_draw
	last = Time.get_ticks_usec()
	RenderingServer.frame_post_draw.connect(_stamp)
	_label("Wege")
	await _routes()
	await _pressure()
	_label("Speichern")
	await RenderingServer.frame_post_draw
	await _save()
	await RenderingServer.frame_post_draw
	_label("Speichern 2")
	await _save()
	await RenderingServer.frame_post_draw
	_label("Speichern 3")
	await _save()
	await RenderingServer.frame_post_draw
	_label("Schlaf")
	var t := Time.get_ticks_usec()
	baseline.jump(480)
	result.sleep_us = Time.get_ticks_usec()-t
	scene.refresh()
	await RenderingServer.frame_post_draw
	_label("Zeitraffer")
	var span := 12 if quick else 600
	var start := scene.walker.minute
	scene.walker.fast = true
	scene.set_physics_process(true)
	t = Time.get_ticks_usec()
	while scene.walker.minute<start+span:
		await RenderingServer.frame_post_draw
	result.speed = {"minutes":scene.walker.minute-start,"us":Time.get_ticks_usec()-t,
		"missed":baseline.missed,"error":baseline.failed,"population":baseline.residents.size()}
	scene.set_physics_process(false)
	RenderingServer.frame_post_draw.disconnect(_stamp)
	var file := FileAccess.open(folder.path_join("frames.us"),FileAccess.WRITE)
	file.store_buffer(frames.to_byte_array())
	file.close()
	result.merge({"frames":frames.size(),"spans":spans,"tail_us":0,"laps":0,"gates":0,
		"video_bytes":peak,"sector_us":scene.peak_sector_us})
	_write("run.json",result)
	get_tree().quit()
