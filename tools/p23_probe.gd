extends SceneTree
const Game := preload("res://scenes/stadtleben.gd")
const Course := preload("res://tests/circuit.gd")
var scene: Game
var out: String
var errors := 0
var write_us := 0
var read_us := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("Stadtleben ",label)
		errors += 1


func key(code: Key) -> void:
	var start := Time.get_ticks_usec()
	for down: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	if code==KEY_P:
		write_us = maxi(write_us,Time.get_ticks_usec()-start)
	elif code==KEY_O:
		read_us = maxi(read_us,Time.get_ticks_usec()-start)


func photo(label: String) -> void:
	scene.refresh()
	for i in range(3):
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.get_size()==Vector2i(992,672) and image.save_png(out.path_join(label+".png"))==OK,label)



func run() -> void:
	out = OS.get_cmdline_user_args()[0]
	var start := Time.get_ticks_msec()
	scene = (load("res://scenes/stadtleben.tscn") as PackedScene).instantiate()
	check(scene.storage.folder=="user://aschenfurt/stadtleben","Eigener Speicher")
	scene.storage = Game.Store.new(OS.get_cmdline_user_args()[1])
	root.add_child(scene)
	current_scene = scene
	print("Aufbau ms ",Time.get_ticks_msec()-start)
	if OS.get_cmdline_user_args().size()==3:
		key(KEY_O)
		check(scene.panel.tracked==Game.Life.VEIT and scene.life.residents[Game.Life.VEIT].trail!=null,"Neustart")
		await photo("Wiedersehen")
		check(scene.cast.on_stage.has(Game.Life.VEIT) and scene.life.residents.size()==420,"Veit nach Neustart")
		scene.queue_free()
		await process_frame
		print("Stadtleben Fehler ",errors)
		quit(1 if errors else 0)
		return
	await photo("Start")
	key(KEY_B)
	check(scene.walker.minute==1079,"Termin Lenz")
	await photo("Laden")
	key(KEY_H)
	var now := scene.life.tick
	await photo("Hilfe")
	check(scene.life.tick==now,"Hilfe hält Zeit")
	key(KEY_ESCAPE)
	key(KEY_M)
	await photo("Plan")
	key(KEY_M)
	scene.life.jump(11)
	await photo("Aufbruch")
	check(scene.cast.on_stage.has(Game.Life.LENZ),"Lenz auf der Straße")
	key(KEY_T)
	check(scene.walker.fast,"Zeitraffer")
	for i in range(91):
		await physics_frame
	key(KEY_T)
	key(KEY_F)
	await photo("Verfolgung")
	key(KEY_P)
	var pos := scene.walker.pos
	var old := scene.life
	var path := scene.life.residents[Game.Life.LENZ].edge(scene.life.tick)
	key(KEY_8)
	await photo("Burg")
	check(not scene.cast.on_stage.has(Game.Life.LENZ),"Außer Sicht")
	key(KEY_N)
	key(KEY_O)
	check(scene.life!=old and scene.life.walker==scene.walker and scene.walker.pos==pos,"Neu geladen "+scene.storage.problem)
	check(scene.life.residents[Game.Life.LENZ].edge(scene.life.tick)==path,"Wegkante")
	key(KEY_F)
	check(scene.life.residents.size()==scene.population,"Keine Kopie")
	scene.life.jump(6)
	await photo("Taverne")
	var p := scene.plan.doors["B-054.front"]
	scene.walker.pos = p.landing
	key(KEY_E)
	await photo("Treffen")
	check(scene.walker.room=="b054.saal" and scene.cast.on_stage.has(Game.Life.LENZ) and scene.cast.on_stage.has(Game.Life.RIKA),"Treffen in der Schänke")
	key(KEY_C)
	await photo("Rika")
	scene.life.jump(3)
	key(KEY_F)
	await photo("Botengang")
	key(KEY_G)
	scene.life.jump(3)
	key(KEY_F)
	await photo("Veit")
	key(KEY_P)
	key(KEY_B)
	key(KEY_U)
	scene.life.jump(12)
	await photo("Warten")
	check(scene.life.residents[Game.Life.LENZ].mode==Game.Life.Mode.EXIT,"Warten")
	scene.life.jump(4)
	key(KEY_F)
	await photo("Umweg")
	check(scene.life.residents[Game.Life.LENZ].at=="B-051.back","Hoftür")
	key(KEY_X)
	await photo("Nacht")
	print("Eingaben P/O µs ",write_us," / ",read_us)
	print("Personen ",scene.life.residents.size()," Uhrenfehler ",scene.life.failed)
	scene.queue_free()
	await process_frame
	print("Stadtleben Fehler ",errors)
	quit(1 if errors else 0)
