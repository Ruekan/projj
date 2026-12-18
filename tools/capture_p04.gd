extends "res://tests/markttag.gd"
const Plan := Game.Day.City.Plan
const CitySetting := preload("res://scenes/city_setting.gd")
var out: String
var seen := {}
var sheet: Image


func _shot(label: String) -> void:
	game.refresh()
	for i in range(4):
		await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	var digest := hash(pic.get_data())
	check(pic.get_size()==Vector2i(992,672) and not seen.has(digest),"Bild "+label)
	check(pic.save_png(out.path_join("P04-"+label+".png"))==OK,"Ausgabe "+label)
	pic.resize(496,336,Image.INTERPOLATE_LANCZOS)
	pic.convert(Image.FORMAT_RGBA8)
	sheet.blit_rect(pic,Rect2i(0,0,496,336),Vector2i(seen.size()%3*496,seen.size()/3*336))
	seen[digest] = label


func _enter(room: String) -> void:
	tap(KEY_E)
	if game.menu:
		tap(KEY_1)
	check(game.day.t.room==room,"Eingang "+room+" von "+game.day.t.room+" "+game.day.notice)


func _walk_to(id: String) -> void:
	var t := game.day.t
	var point: Vector2 = t.map.points[t.room][id]
	_walk(point.x,point.y)
	check(t.near()==id,"Anker "+id)


func _town() -> void:
	var d := game.day
	_walk(234,366)
	_walk(104,369)
	var surface := game.place
	_walk(92,379)
	await _shot("Wegweiser")
	_walk(7,369)
	_walk(-248,372)
	check(d.t.room==Plan.SQUARE and surface==game.place and not game.menu,"Rathaus zu Fuß")
	await _shot("Rathaus")
	var clock := game.place as CitySetting
	check(is_equal_approx(clock.minute_hand.rotation.z,-TAU*(d.minute()%60)/60.0),"Rathausuhr")
	_walk_to(Plan.CITY_HALL)
	_enter(Plan.HALL)
	await _shot("Halle")
	_walk(270,166)
	_walk(321,166)
	_walk_to("01.wache")
	_enter(Plan.GUARD)
	_walk(111,107)
	await _shot("Wache")
	_walk_to(Plan.CHECKPOINT)
	_enter(Plan.DUTY)
	await _shot("Dienstflur")
	_walk(62,157)
	_walk(62,64)
	_walk_to(Plan.UP)
	_enter(Plan.GALLERY)
	await _shot("Galerie")
	_walk_to(Plan.UP)
	_enter(Plan.DUTY)
	_walk(182,46)
	_walk_to(Plan.DOWN)
	_enter(Plan.ARCHIVE)
	await _shot("Archiv")
	_walk_to(Plan.DOWN)
	_enter(Plan.DUTY)
	_walk(52,47)
	_walk_to(Plan.FILES)
	_enter(Plan.CLERK)
	await _shot("Schreibstube")
	_walk(92,105)
	_walk_to("01.postgang")
	_enter(Plan.MAIL)
	await _shot("Post")
	_walk(115,100)
	_walk(115,33)
	_walk_to(Plan.POST)
	_enter(Plan.SQUARE)
	await _shot("Seitengasse")
	_walk(-350,71)
	_walk(-350,246)
	_walk(-290,254)
	_walk_to(Plan.CITY_HALL)
	await _shot("Eingang")
	_walk(-351,251)
	_walk(-351,70)
	_walk(-292,70)
	_walk_to(Plan.POST)
	_enter(Plan.MAIL)
	_walk(116,34)
	_walk(116,102)
	_walk_to("01.postgang")
	_enter(Plan.CLERK)
	_walk(101,102)
	_walk_to(Plan.FILES)
	_enter(Plan.DUTY)
	_walk(56,112)
	_walk(58,157)
	_walk_to(Plan.CHECKPOINT)
	_enter(Plan.GUARD)
	_walk(116,101)
	_walk_to("01.wache")
	_enter(Plan.HALL)
	_walk(320,167)
	_walk_to(Plan.CITY_HALL)
	_enter(Plan.SQUARE)
	check(d.now<600,"Rundgang ohne Wartezeit")
	d.advance(720-d.now,true)
	for i in range(90):
		game._physics_process(1.0/30)
	var noon := game.place as CitySetting
	check(is_equal_approx(noon.hour_hand.rotation.z,-TAU*(d.minute()%720)/720.0),"Uhr nach Wechsel")
	_enter(Plan.HALL)
	_walk(313,165)
	_walk_to("01.wache")
	_enter(Plan.GUARD)
	_walk(121,98)
	_walk_to(Plan.CHECKPOINT)
	_enter(Plan.DUTY)
	await _shot("Wechsel")


func _view(room: String, pos: Vector2, label: String, scale: float = 1.0) -> void:
	var t := game.day.t
	t.room = room
	t.foot = pos
	game.day.trespass = false
	game.day.watch.leave()
	game.day.city.leave()
	game.day.timeout = 0
	game.zoom = scale
	game.extra_turn = 0
	check(t.map.clear(room,pos),"Standpunkt "+label)
	await _shot(label)


func _districts() -> void:
	await _view(Plan.TRADE,Vector2(648,366),"Handel",1.33)
	await _view("06.eg.1",Vector2(111,118),"Backstube")
	await _view("12.og.0",Vector2(108,105),"Mietshaus")
	await _view(Plan.SHRINE,Vector2(52,753),"Kirchplatz",1.42)
	await _view(Plan.WALL,Vector2(-678,380),"Tor",1.39)
	await _view(Plan.LAND,Vector2(1824,311),"Umland",1.46)


func _all_rooms() -> void:
	var t := game.day.t
	var rendered := 0
	var max_us := 0
	var worst := ""
	var start := Time.get_ticks_usec()
	var samples := 0
	game.zoom = 1.0
	for room: String in t.map.rooms:
		t.room = room
		var point: Vector2 = t.map.points[room].values()[0]
		t.foot = point
		game.refresh()
		if game.build_us>max_us:
			max_us = game.build_us
			worst = room
		check(game.place.room==t.map.layer(room) and game.cache.size()<=9,"Raumwechsel "+room)
		check(game.place.rendered==t.map.props[game.place.room].size(),"Ausstattung "+room)
		if t.map.outside(room):
			check(game.get("landscape").rendered==t.map.surroundings.size(),"Außenmodelle "+room)
		await RenderingServer.frame_post_draw
		rendered += 1
		game.preview = true
		for id: String in t.map.rooms[room].passages:
			t.foot = t.map.points[room][id]
			game.refresh()
			await RenderingServer.frame_post_draw
			var center := Vector2i(game.view.unproject_position(game.hero.position+Vector3.UP*1.25))
			var pic := root.get_texture().get_image().get_region(Rect2i(center-Vector2i(9,12),Vector2i(18,24)))
			game.hero.hide()
			await RenderingServer.frame_post_draw
			var empty := root.get_texture().get_image().get_region(Rect2i(center-Vector2i(9,12),Vector2i(18,24)))
			game.hero.show()
			var visible := 0
			for y in range(24):
				for x in range(18):
					var diff := pic.get_pixel(x,y)-empty.get_pixel(x,y)
					if maxf(absf(diff.r),maxf(absf(diff.g),absf(diff.b)))>0.08:
						visible += 1
			samples += 1
			check(visible>=200,"Verdeckt %s %s %d" % [room,id,visible])
	print("VISUAL Stadt ",rendered," Bereiche ",samples," Schwellen, Aufbau max_us=",max_us," ",worst," Zeit ",Time.get_ticks_usec()-start)


func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	sheet = Image.create_empty(1488,2016,false,Image.FORMAT_RGBA8)
	game = (load("res://scenes/markttag.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game._show()
	await _town()
	if not errors:
		await _districts()
		await _all_rooms()
	sheet.save_png(out.path_join("P04.png"))
	for player in game.channels:
		player.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(300)
	await process_frame
	print("VISUAL P04 ",errors," / ",count," Bilder ",seen.size())
	quit(1 if errors else 0)
