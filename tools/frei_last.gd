extends "res://p23_load.gd"
## Temporäres Mess-Autoload. Nur der Prüfexport enthält die Sprünge.
const Free := preload("res://scenes/frei.gd")


func run() -> void:
	await RenderingServer.frame_post_draw
	scene = get_tree().current_scene as Game
	if not scene or not scene.life:
		get_tree().quit(1)
		return
	scene.set_physics_process(false)
	baseline = scene.life
	var play := scene as Free
	scene.storage = Free.Save.new(folder.path_join("save"))
	(scene.storage as Free.Save).active = play.game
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
	for index in range(8):
		_label("Viertel "+str(index))
		play.visit(index)
		for j in range(90):
			if j%30==0:
				play.yaw = (play.yaw+1)%8
				play.zoom = 12 if j==30 else 38
				play.refresh()
			play.cast.advance(1.0/60,play.walker,false)
			await RenderingServer.frame_post_draw
	play.visit(1)
	play._facts()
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
	for i in range(80):
		play.game.elapse(6)
		await RenderingServer.frame_post_draw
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
