extends SceneTree
const Game := preload("res://scenes/k02/showcase.gd")
const Map := Game.Map
const FRAMES := 120
var out: String
var seen := {}
var game: Game


func _initialize() -> void:
	_run.call_deferred()


func _measure() -> void:
	for i in range(12):
		await RenderingServer.frame_post_draw
	var samples: Array[int] = []
	var last := Time.get_ticks_usec()
	for i in range(FRAMES):
		game._physics_process(1.0/60)
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append(now - last)
		last = now
	samples.sort()
	print("VISUAL Markttag frames=", FRAMES, " median_us=", samples[FRAMES/2],
		" p95_us=", samples[ceili(0.95 * FRAMES)-1]," build_us=",game.build_us,
		" triangles=",game.place.triangles)


func _shot(label: String) -> void:
	game.refresh()
	for i in range(4):
		await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	var digest := hash(pic.get_data())
	if pic.get_size() != Vector2i(992,672) or seen.has(digest):
		push_error("Doppeltes Bild oder Auflösung " + label)
		return
	if pic.save_png(out.path_join("Markttag-"+label+".png")) == OK:
		seen[digest] = label


func _visibility() -> bool:
	# Test all interaction anchors plus high-risk locations around the street edges.
	game.preview = true
	var t := game.day.t
	var all := 0
	var low := 432
	for room: String in [Map.MARKET,Map.LANE,Map.SHOP,Map.WORK,Map.YARD,Map.STORE]:
		t.room = room
		var points: Dictionary = t.map.points[room].duplicate()
		if room==Map.MARKET:
			points.merge({"west":Vector2(32,321),"east":Vector2(438,292),"south":Vector2(316,406),"start":Map.START})
		if room==Map.LANE:
			points.merge({"rear":Vector2(282,48),"east":Vector2(436,99),"west":Vector2(34,84)})
		for id: String in points:
			t.foot = points[id]
			if not t.map.clear(room,t.foot):
				push_error("Sichtpunkt blockiert "+room+" "+id)
				return false
			game.refresh()
			for turn in (range(8) if t.map.outside(room) else range(-1,2)):
				game.extra_turn = turn
				game.refresh()
				var n := await _visible_pixels()
				all += 1
				low = mini(n,low)
				if n < 200:
					push_error("Verdeckt %s %s Blick %d, Pixel %d" % [room,id,turn,n])
					return false
	print("VISUAL Markttag Sicht ",all," Minimum ",low)
	return all >= 151


func _visible_pixels() -> int:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	var center := Vector2i(game.view.unproject_position(game.hero.position+Vector3.UP*1.25))
	if not Rect2i(12,12,968,648).has_point(center):
		return 0
	game.hero.hide()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var empty := root.get_texture().get_image()
	game.hero.show()
	var n := 0
	for y in range(center.y-12,center.y+12):
		for x in range(center.x-9,center.x+9):
			var diff := shot.get_pixel(x,y)-empty.get_pixel(x,y)
			if maxf(absf(diff.r),maxf(absf(diff.g),absf(diff.b)))>0.08:
				n += 1
	return n


func _failed_purchase() -> bool:
	game._key(KEY_E)
	game._key(KEY_1)
	game.refresh()
	for i in range(4):
		await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	var red := 0
	# Interior of the notice, excluding the outline and the exclamation mark.
	for y in range(570,592):
		for x in range(435,586):
			var pixel := pic.get_pixel(x,y)
			if pixel.r>0.94 and absf(pixel.g-0.54)<0.05 and absf(pixel.b-0.42)<0.05:
				red += 1
	print("VISUAL Markttag Fehlkauf rot=",red)
	return game.day.notice_failed and red>50 and pic.save_png(out.path_join("Fehlkauf.png"))==OK


func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game._show()
	await _measure()
	var visible := await _visibility()
	game.day.t.room = Map.MARKET
	game.day.t.foot = Map.START
	game.preview = false
	game.extra_turn = 0
	game.refresh()
	await _shot("Start")
	game._key(KEY_H)
	await _shot("Hilfe")
	game._key(KEY_ESCAPE)
	var d := game.day
	var t := d.t
	var places := {
		"Brot":[Map.MARKET,Vector2(124,365),0.66,540],
		"Stroh":[Map.MARKET,Vector2(370,357),0.62,550],
		"Tor":[Map.MARKET,Vector2(256,295),0.71,580],
		"Verkauf":[Map.SHOP,Vector2(104,96),0.84,620],
		"Esse":[Map.WORK,Vector2(174,109),0.68,735],
		"Schliff":[Map.WORK,Vector2(301,128),0.78,765],
		"Kohle":[Map.WORK,Vector2(85,132),0.71,810],
		"Hof":[Map.YARD,Vector2(97,100),0.97,905],
		"Eisen":[Map.STORE,Vector2(143,67),0.9,930],
		"Abend":[Map.MARKET,Map.START,1.0,1105],
		"Gasse":[Map.LANE,Vector2(226,94),0.66,1175],
		"Nacht":[Map.STORE,Vector2(81,123),0.91,1200]
	}
	for label: String in places:
		if label == "Abend":
			d = Game.Day.new()
			d.enable_world()
			t = d.t
			game.day = d
			game.hud.state = d
			game.world.travel = t
		var data: Array = places[label]
		t.room = data[0]
		t.foot = data[1]
		if not t.map.clear(t.room,t.foot):
			push_error("Ungültige Position "+label)
			quit(1)
			return
		game.zoom = data[2]
		d.now = data[3]
		d.watch.schedule(d.minute())
		d.trespass = label in ["Hof","Eisen","Nacht"]
		d.timeout = 0
		game.refresh()
		game.hero.reset_motion(Vector2(0.35,1).normalized())
		for j in range(24):
			game._physics_process(1.0/60)
		await _shot(label)
		if label == "Brot" and not await _failed_purchase():
			push_error("Roter Hinweis am Brotstand fehlt")
			quit(1)
			return
		if label == "Eisen":
			game._key(KEY_E)
			game._key(KEY_1)
			await _shot("Warnung")
			game._key(KEY_2)
			game.refresh()
			if d.iron != Game.Day.Iron.STOLEN or not game.hero.cargo.visible or game.place.iron.visible:
				push_error("Ungültige Aufnahme der Last")
				quit(1)
				return
			for j in range(24):
				game._physics_process(1.0/60)
			await _shot("Last")
	for player in game.channels:
		player.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(300)
	await process_frame
	print("VISUAL Markttag OK ",seen.size())
	quit(0 if visible and seen.size() == places.size()+4 else 1)
