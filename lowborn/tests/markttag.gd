extends "res://tests/k02.gd"
## F5 uses the same keys as the study, with a permanent style and a distinct HUD.


func _click(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.position = at
	ev.pressed = true
	game._input(ev)


func _walk(x: float, y: float) -> void:
	# Pick the closest of eight screen directions. Only simulated key events move the actor.
	var t := game.day.t
	var target := Vector2(x,y)
	var right := Vector2(game.view.basis.x.x,game.view.basis.x.z)
	var down := Vector2(-right.y,right.x)
	var held: Array[Key] = []
	for frame in range(240):
		var delta := target-t.foot
		if delta.length() < 1.65:
			break
		var dir := Vector2(delta.dot(right),delta.dot(down)).normalized()
		var next: Array[Key] = []
		if absf(dir.x) > 0.38268:
			next.append(KEY_D if dir.x>0 else KEY_A)
		if absf(dir.y) > 0.38268:
			next.append(KEY_S if dir.y>0 else KEY_W)
		for k in held:
			if k not in next:
				key(k,false)
		for k in next:
			if k not in held:
				key(k,true)
		held = next
		game._physics_process(1.0/30)
	for k in held:
		key(k,false)
	check(t.foot.distance_to(target)<1.65, "Weg %s statt %s in %s" % [t.foot,target,t.room])


func _start() -> void:
	var d := game.day
	var square := game.place
	check(not game.study and not game.caption.visible and game.view.current,"Hauptspiel")
	check(not game.world.visible and not game.world.camera.enabled and game.world.lit_room.is_empty(),"Kein 2D-Licht")
	check(root.content_scale_size==Vector2i(992,672) and game.hud.scale==Vector2.ONE,"HUD bei 992 × 672")
	check(game.hud is Game.MarketHud and game.style==Game.Setting.SELECTED,"Schiefer & Glut")
	check(square.triangles < 146000 and square.triangles>0,"Geometriebudget Markt")
	for k: Key in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_F1,KEY_F2,KEY_F3,KEY_T,KEY_G]:
		tap(k)
		check(game.place==square and not game.night_test and not game.dusk_test,"Keine Probe %s" % k)
	tap(KEY_H)
	game._physics_process(10.0)
	check(game.menu=="Pause" and d.now==480,"Hilfe pausiert")
	tap(KEY_ESCAPE)
	tap(KEY_F4)
	check(not game.hud_layer.visible,"Anzeige aus")
	tap(KEY_E)
	check(game.menu=="Brunnen" and game.hud_layer.visible,"Menü bleibt sichtbar")
	_click(Vector2(24,337))
	check(game.menu=="Brunnen","Klick daneben")
	_click(Vector2(403,327))
	check(not game.menu and d.water==100 and not game.hud_layer.visible,"Trinken per Maus")
	tap(KEY_F4)
	_click(Vector2.ZERO,MOUSE_BUTTON_WHEEL_UP)
	check(game.zoom<1.0,"Zoom")
	tap(KEY_MINUS)
	tap(KEY_Q)
	check(game.extra_turn==1 and game.place==square,"Kameradrehung")
	_walk(234,362)
	_walk(292,362)
	tap(KEY_E)
	tap(KEY_1)
	check(d.copper==12 and d.jobs==1 and not game.menu,"Tagelohn")
	_walk(120,362)
	tap(KEY_E)
	tap(KEY_1)
	tap(KEY_B)
	check(d.copper==10 and d.food==100,"Brot")
	tap(KEY_R)
	_walk(240,362)
	_walk(240,280)
	tap(KEY_E)
	check(d.t.room==Map.SHOP and not square.body.visible,"Verkauf betreten")


func _carry() -> void:
	var d := game.day
	_walk(104,95)
	tap(KEY_E)
	tap(KEY_1)
	_walk(25,101)
	tap(KEY_E)
	check(d.shift() and d.key!="" and d.t.room==Map.WORK and not d.trespass,"Dienstweg")
	var workshop := game.place
	tap(KEY_R)
	tap(KEY_R)
	check(game.extra_turn==-1,"Innenwinkel")
	_walk(295,104)
	_walk(295,32)
	tap(KEY_E)
	check(d.t.room==Map.STORE and game.extra_turn==0 and game.smith.visible,"Lagerschlüssel")
	_walk(104,120)
	_walk(140,120)
	_walk(140,72)
	tap(KEY_E)
	tap(KEY_1)
	check(d.iron==Iron.LOAN and game.hero.cargo.visible and not game.place.iron.visible,"Anvertraute Last")
	var now := d.now
	tap(KEY_K)
	tap(KEY_TAB)
	game._physics_process(4.0)
	check(d.now==now and game.dressing.visible,"Anprobe pausiert")
	tap(KEY_ENTER)
	check(game.hero.appearance.hooded() and game.hero.cargo.visible and d.shift() and d.iron==Iron.LOAN,"Last in Anprobe")
	_walk(140,119)
	_walk(104,119)
	_walk(104,166)
	tap(KEY_E)
	tap(KEY_1)
	check(game.place==workshop and game.place.body.visible,"Werkstatt wiederverwendet")
	_walk(296,111)
	_walk(200,111)
	tap(KEY_E)
	tap(KEY_1)
	check(d.copper==14 and d.iron==Iron.DELIVERED and not game.hero.cargo.visible,"Lohn am Amboss")
	d.advance(720-d.now)
	game.refresh()
	check(game.smith.visible and game.marker.visible,"Schmied in der Werkstatt")


func _break_in() -> void:
	# Second day fixture. From the market, walk the delivery route at the opening of the back gate.
	game.day = Game.Day.new()
	game.day.enable_world()
	var d := game.day
	game.hud.state = d
	game.world.travel = d.t
	d.advance(22*60,true)
	game.refresh()
	check(d.minute()==360 and d.number()==2 and not d.t.latched[Map.BACK],"Lieferfenster")
	_walk(347,361)
	_walk(347,86)
	_walk(240,86)
	check(game.place.cutaway.visible and d.t.near()==Map.GATE,"Hintereingang")
	tap(KEY_E)
	tap(KEY_1)
	check(d.t.room==Map.YARD and d.trespass,"Lieferhof")
	_walk(104,104)
	_walk(165,104)
	tap(KEY_E)
	tap(KEY_1)
	check(d.t.room==Map.STORE and d.trespass and not d.key,"Lager ohne Schlüssel")
	_walk(25,70)
	_walk(143,70)
	tap(KEY_E)
	tap(KEY_1)
	check(game.choices.has("confirm") and d.iron==Iron.STOCK,"Warnung vor Diebstahl")
	tap(KEY_ENTER)
	check(not game.menu and d.iron==Iron.STOCK and game.place.iron.visible,"Abbruch")
	tap(KEY_E)
	tap(KEY_1)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(463,343)
	game._input(motion)
	check(game.selection==1,"Maus über Bestätigung")
	_click(motion.position)
	check(d.iron==Iron.STOLEN and game.hero.cargo.visible and not game.place.iron.visible,"Diebstahl")
	d.advance(1170-d.minute(),true)
	for i in range(24):
		game._physics_process(1.0/60)
	check(d.darkness()==1 and game.sun.light_color.b>game.sun.light_color.r,"Nacht nach Uhr")
	check(game.smith.resting>0.95 and not game.marker.visible and not d.watch.in_sight,"Schlafender Schmied")
	check(game.world.lit_room.is_empty() and not game.world.light.visible,"Keine zweite Beleuchtung")
	check(game.cache.size()==5,"Gemeinsamer Außenbereich")
	for place in game.cache.values():
		check(place.rendered==d.t.map.props[place.room].size(),"Ausstattung " + place.room)
		check(place.body.visible==(place==game.place),"Aktiver Raum "+place.room)


func _feedback() -> void:
	var d := Game.Day.new()
	d.enable_world()
	game.day = d
	game.hud.state = d
	game.world.travel = d.t
	d.t.foot = Vector2(124,365)
	game.refresh()
	tap(KEY_E)
	tap(KEY_1)
	check(d.notice_failed and d.notice.contains("2 Kupfer") and d.timeout>0, "Fehlbetrag am Brotstand")
	check(not game.menu and d.copper==0 and d.loaves==0 and d.bread_stock==6, "Fehlkauf ohne Buchung")
	game._physics_process(1.0)
	check(d.timeout>0, "Lesedauer")
	d.copper = 2
	tap(KEY_E)
	_click(Vector2(400,326))
	check(not d.notice_failed and d.loaves==1 and d.copper==0 and d.bread_stock==5, "Kauf ersetzt Fehler")
	d.t.room = Map.SHOP
	approach(Map.SHOP,Map.DESK)
	d.copper = 7
	tap(KEY_E)
	tap(KEY_2)
	check(d.notice_failed and d.notice=="Dir fehlt 1 Kupfer." and d.iron==Iron.STOCK and d.copper==7, "Fehlbetrag beim Schmied")
	game._physics_process(4.0)
	check(d.timeout==0, "Hinweis endet von selbst")
	d.t.foot = Vector2(90,135)
	tap(KEY_E)
	check(d.notice_failed and d.timeout>0 and d.notice.contains("Reichweite"), "Kein Ziel")


func _step_mix() -> void:
	# Auch beim Übergang auf Stein darf ein Schritt keinen anderen Ton verdrängen.
	for id: int in [13,10,12,10,11,22,9,13]:
		var channel := game.channel
		var player := game.channels[channel]
		var previous := player.stream
		game.day.audio = id
		game.refresh()
		check(game.day.audio==0, "Ton verarbeitet %d" % id)
		if id in [10,11,12]:
			check(not game.sounds.has(id), "Schritt nicht geladen %d" % id)
			check(game.channel==channel and player.stream==previous, "Kanal bleibt frei %d" % id)
		else:
			var expected := -14.0 if id==9 else -6.0
			check(player.stream==game.sounds[id] and player.playing, "Ton abgespielt %d" % id)
			check(player.volume_db==expected and player.pitch_scale==1.0, "Originalpegel %d" % id)
			player.stop()


func _run() -> void:
	var scene: String = ProjectSettings.get_setting("application/run/main_scene")
	check(scene=="res://scenes/markttag.tscn","F5-Ziel")
	game = (load(scene) as PackedScene).instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game._show()
	_start()
	if not errors:
		_carry()
	if not errors:
		_break_in()
	if not errors:
		_feedback()
		_step_mix()
	for player in game.channels:
		player.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(300)
	await process_frame
	print("Markttag Prüfungen ", count)
	print("Markttag Fehler ", errors)
	quit(1 if errors else 0)
