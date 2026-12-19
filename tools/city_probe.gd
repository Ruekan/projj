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


func motion() -> void:
	var w := scene.walker
	var original := scene.yaw
	key(KEY_Q)
	check(scene.yaw!=original,"Q")
	key(KEY_R)
	check(scene.yaw==original,"R")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_WHEEL_UP
	mouse.pressed = true
	var before := scene.zoom
	Input.parse_input_event(mouse)
	Input.flush_buffered_events()
	check(scene.zoom==before-2,"Rad")
	scene.zoom = before
	key(KEY_N)
	for id: String in Game.Atlas.GATES:
		var g := scene.plan.gates[id]
		w.pos = g.at
		w.layer = Game.Atlas.GROUND
		scene.yaw = 0
		await photo(id+"-unten")
		w.pos = g.base
		key(KEY_E)
		check(w.layer==id,"E Aufstieg "+id)
		var heading := g.base.direction_to(g.top)
		var button := KEY_W if heading.y< -0.5 else (KEY_S if heading.y>0.5 else KEY_D)
		var event := InputEventKey.new()
		event.keycode = button
		event.pressed = true
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		for i in range(310):
			await physics_frame
			if i==95 and id=="west":
				await photo("Stufen")
			if w.layer==Game.Atlas.WALL:
				break
		event.pressed = false
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		check(w.layer==Game.Atlas.WALL,"Tastenaufstieg "+id+" "+str(heading))
		w.pos = g.at
		await photo(id+"-oben")
		w.pos = g.top
		key(KEY_E)
		check(w.layer==id,"E Abstieg "+id)
		w.walk(-heading,3.55)
		check(w.layer==Game.Atlas.GROUND,"Abstieg "+id)
	key(KEY_N)
	scene.yaw = original
	var live := InputEventKey.new()
	live.keycode = KEY_D
	live.pressed = true
	w.pos = scene.plan.points["33"]
	var start := w.pos
	Input.parse_input_event(live)
	Input.flush_buffered_events()
	for i in range(12):
		await physics_frame
	live.pressed = false
	Input.parse_input_event(live)
	Input.flush_buffered_events()
	check(w.pos.distance_to(start)>0.42,"Bewegung relativ zur Kamera")
	check(scene.sectors.size()<=25,"Sektorgrenze")


func inside() -> void:
	var w := scene.walker
	for id: String in Game.Walk.Interiors.SAMPLES:
		w.pos = scene.plan.doors[id+".front"].landing
		key(KEY_E)
		check(w.room!="" and w.book.houses.get(w.room,"")==id,"Haustür "+id)
		await photo(id)
		key(KEY_V)
		key(KEY_E)
		check(not w.room,"Freier Ausgang "+id)
		key(KEY_E)
		check(not w.room,"Riegel bleibt zu "+id)
		key(KEY_K)
		key(KEY_E)
		key(KEY_K)
		key(KEY_V)
		key(KEY_E)
		check(not w.room and not w.inspection_key,"Ausgang "+id)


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
	await motion()
	await inside()
	scene.queue_free()
	await process_frame
	print("Aschenfurt Fehler ",errors)
	quit(1 if errors else 0)
