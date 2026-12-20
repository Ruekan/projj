extends SceneTree
const Game := preload("res://scenes/stadtspaziergang.gd")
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
		printerr("Stadtprobe ",label)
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



func routes() -> void:
	var plan := scene.plan
	var w := Game.Walk.new(plan,scene.walker.book)
	w.street_blocked = scene.walker.street_blocked
	check(plan.houses.size()==252 and plan.roads.size()==501,"Umfang")
	for piece in scene.street.layout.pieces:
		check(not w.clear(piece.center),piece.kind+" ohne Kollision")
	for r: Game.Atlas.Road in plan.roads.values():
		var line := r.line.duplicate()
		if r.a.begins_with("B-"):
			var id := r.a if "." in r.a else r.a+".front"
			line[0] = plan.doors[id].landing
		for i in range(1,line.size()):
			var n := maxi(1,ceili(line[i-1].distance_to(line[i])/0.22))
			for j in range(n+1):
				if not w.clear(line[i-1].lerp(line[i],float(j)/n)):
					check(false,r.id+" blockiert")
					break
	for door: Game.Atlas.Door in plan.doors.values():
		check(w.clear(door.landing) and w.door_near(door.landing)==door,door.id)
	for key_id: String in Game.Atlas.GATES:
		var g := plan.gates[key_id]
		w.pos = g.base
		check(w.clear(w.pos) and w.enter_ramp(),key_id+" Aufgang")
		w.walk(g.top-g.base,3.55)
		check(w.layer==Game.Atlas.WALL and w.enter_ramp(),key_id+" Abstieg")
		w.walk(g.base-g.top,3.55)
		check(w.layer==Game.Atlas.GROUND,key_id+" unten")
	w.pos = plan.doors["B-001.front"].landing
	var course := Course.new(w)
	var frames := 0
	while course.index<course.points.size() and frames<45000 and not course.problem:
		course.step(1.0/60)
		w.advance(1.0/60)
		frames += 1
	check(course.index==course.points.size() and course.visits==6,"R02 "+course.problem+" "+str(w.pos))
	print("Wege ",plan.roads.size()," Zugänge ",plan.doors.size()," Kontrollorte ",course.visits)


func inputs() -> void:
	var w := scene.walker
	check(not scene.activity.enabled and scene.activity.layers[2].stream==null,"Still beim Start")
	key(KEY_J)
	await physics_frame
	await physics_frame
	check(scene.activity.enabled and scene.activity.layers[2].playing,"Umgebung")
	key(KEY_J)
	key(KEY_H)
	check(scene.hud.help,"Hilfe")
	await photo("Hilfe")
	key(KEY_ESCAPE)
	key(KEY_M)
	check(scene.hud.show_plan and not scene.hud.help,"Plan")
	await photo("Plan")
	key(KEY_M)
	key(KEY_Q)
	check(scene.yaw==6,"Links")
	key(KEY_R)
	check(scene.yaw==7,"Rechts")
	key(KEY_E)
	check(not w.room.is_empty(),"Haustür")
	await photo("Stube")
	var room := w.room
	key(KEY_V)
	key(KEY_P)
	key(KEY_E)
	check(w.room.is_empty(),"Ausgang")
	key(KEY_E)
	check(w.room.is_empty(),"Verriegelt")
	key(KEY_O)
	check(scene.walker!=w and scene.walker.room==room and scene.walker.street_blocked.is_valid(),"Laden")
	key(KEY_V)
	key(KEY_E)
	check(scene.walker.room.is_empty(),"Wieder draußen")
	check(not scene.activity.layers[2].playing,"Stumm nach Abschalten")
	print("Eingabe max. µs | P ",write_us," | O ",read_us)


func run() -> void:
	out = OS.get_cmdline_user_args()[0]
	var t := Time.get_ticks_msec()
	scene = (load("res://scenes/stadtspaziergang.tscn") as PackedScene).instantiate()
	check(scene.storage.folder=="user://aschenfurt/spaziergang","Eigener Speicher")
	scene.storage = Game.CitySave.new(OS.get_cmdline_user_args()[1])
	root.add_child(scene)
	current_scene = scene
	print("Aufbau ms ",Time.get_ticks_msec()-t)
	print("Grundriss ",scene.street.layout.counts)
	await photo("Start")
	routes()
	await inputs()
	key(KEY_F4)
	for i in range(8):
		key((KEY_1+i) as Key)
		await photo("Ort"+str(i+1))
		check(not scene.hud.visible and scene.walker.room.is_empty(),"Freier Blick")
		check(scene.walker.pos==scene.destination(i) and scene.walker.clear(scene.walker.pos),"Ort "+str(i+1))
		if i==1:
			check(scene.activity.roles.size()>2,"Marktbetrieb")
	key(KEY_2)
	key(KEY_N)
	check(scene.walker.minute==1170,"Nacht")
	await photo("Marktnacht")
	key(KEY_N)
	check(scene.walker.minute==510,"Morgen")
	await photo("Morgen")
	key(KEY_1)
	scene.walker.pos = scene.plan.points["06"]
	await photo("ArmeGasse")
	key(KEY_Y)
	check(scene.panorama,"Blickhöhe")
	scene.zoom = 31
	scene.walker.pos = scene.plan.points["33"]
	await photo("Panorama")
	key(KEY_Y)
	key(KEY_N)
	scene.walker.pos = scene.plan.gates["south"].at
	await photo("Tor")
	key(KEY_3)
	var before := scene.walker.pos
	scene.yaw = 0
	var motion := InputEventKey.new()
	motion.keycode = KEY_S
	motion.pressed = true
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	for j in range(18):
		await physics_frame
	motion.pressed = false
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	check(scene.walker.pos.distance_to(before)>0.88,"Laufen auf der Brücke")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	var zoom := scene.zoom
	Input.parse_input_event(wheel)
	Input.flush_buffered_events()
	check(is_equal_approx(scene.zoom,zoom-2.0),"Zoom")
	scene.queue_free()
	await process_frame
	print("Rundgang Fehler ",errors)
	quit(1 if errors else 0)
