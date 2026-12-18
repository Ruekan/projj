extends SceneTree
## Exercise the preview via the same input path as the main game.
const Game := preload("res://scenes/k02/showcase.gd")
const Map := Game.Map
const Iron := Game.Day.Iron
var count := 0
var errors := 0
var game: Game


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		errors += 1
		printerr("K02 " if not game or game.study else "Markttag ", label)


func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tap(code: Key) -> void:
	key(code, true)
	key(code, false)


func approach(room: String, id: String) -> void:
	var t := game.day.t
	check(t.room == room, "Route nach " + room)
	t.foot = t.map.points[room][id]
	check(t.near() == id and t.map.clear(room,t.foot), "Anker " + id)
	game.refresh()


func _direction() -> void:
	var d := game.day
	var t := d.t
	var selected := Game.Setting.SELECTED
	var sun := game.sun.light_color
	var start := d.now
	var foot := t.foot
	var surface := game.place
	var face := game.hero.appearance.parts.duplicate()
	check(game.style==selected and surface.style==selected and game.fill.visible,"Start in D")
	check(game.SIZES[selected]==game.SIZES[1] and root.content_scale_size==game.SIZES[1] and
			root.msaa_3d==Viewport.MSAA_4X,"Auflösung und Kantenglättung")
	check(game.ANGLES[selected]==game.ANGLES[1] and game.TURNS[selected]==game.TURNS[1] and
			game.SPANS[selected]==game.SPANS[1],"Kamera wie B")
	check(game.fill.light_cull_mask==2 and game.hero.cargo.layers==3 and
			game.smith.cargo.layers==3,"Aufhellung nur für Figuren")
	check(not _faded(), "Brunnen am Start vollständig")
	t.foot = Vector2(214,322)
	game.refresh()
	check(_faded(),"Brunnen verdeckt sonst den Spieler")
	t.foot = foot
	game.refresh()
	tap(KEY_G)
	var evening := game.sun.light_color
	check(game.dusk_test and not game.night_test and evening!=sun and evening.r>evening.b,"Abend")
	tap(KEY_T)
	var night := game.sun.light_color
	check(not game.dusk_test and game.night_test and night.b>night.r and game.fill.light_energy>0.3,"Nacht")
	tap(KEY_T)
	check(not game.dusk_test and not game.night_test and game.sun.light_color==sun,"Zurück zur Uhr")
	tap(KEY_G)
	tap(KEY_G)
	check(not game.dusk_test and game.sun.light_color==sun and game.place==surface,"Licht ohne Neuaufbau")
	check(d.now==start and t.foot==foot and d.darkness()==0.0 and game.world.darkness==0.0 and
			d.watch.exposure==0 and not d.watch.recognized,"Lichttest lässt Uhr und Wahrnehmung in Ruhe")
	d.now = 1105
	game.refresh()
	check(game.sun.light_color.is_equal_approx(evening),"Automatisches Abendlicht")
	d.now = 1170
	game.refresh()
	check(game.sun.light_color.is_equal_approx(night),"Automatisches Nachtlicht")
	d.now = start
	game.refresh()
	tap(KEY_2)
	check(not game.fill.visible and game.style==1,"Vergleich ohne Zusatzlicht")
	tap(KEY_4)
	tap(KEY_K)
	tap(KEY_G)
	tap(KEY_T)
	tap(KEY_ESCAPE)
	check(game.style==selected and not game.night_test and not game.dusk_test and
			game.hero.appearance.parts==face and not game.dressing.visible,"Anprobe vor Lichtwechsel")
	tap(KEY_H)
	tap(KEY_1)
	tap(KEY_G)
	check(game.style==selected and game.menu!="" and not game.dusk_test,"Menü hat Vorrang")
	tap(KEY_H)


func _faded() -> bool:
	for mesh in game.place.obstructions:
		if mesh.material_override==game.place.faded:
			return true
	return false


func _controls() -> void:
	var t := game.day.t
	var now := game.day.now
	for i in range(3):
		tap(KEY_F1 + i)
		check(game.place.style == i and game.view.current, "Stil %d" % i)
		check(t.foot == Map.START and not game.smith.visible, "Standort")
		check(game.place.roof_group.visible and not game.place.cutaway.visible, "Fassade")
		check(root.content_scale_size == Game.SIZES[i], "Auflösung")
	tap(KEY_T)
	tap(KEY_Q)
	tap(KEY_PLUS)
	tap(KEY_F4)
	check(game.night_test and game.extra_turn == 1 and game.zoom < 1 and not game.hud_layer.visible, "Ansicht")
	check(game.day.now == now and game.day.darkness() < 1, "Lichtprobe ist rein visuell")
	tap(KEY_T)
	tap(KEY_F4)
	tap(KEY_H)
	key(KEY_W,true)
	game._physics_process(0.1)
	key(KEY_W,false)
	check(t.foot == Map.START and game.menu != "", "Pause")
	tap(KEY_H)
	var x := Vector2(game.view.basis.x.x,game.view.basis.x.z)
	key(KEY_D,true)
	game._physics_process(0.05)
	key(KEY_D,false)
	check((t.foot - Map.START).normalized().dot(x)>0.99, "Bewegung nach Kameradrehung")
	tap(KEY_R)
	tap(KEY_MINUS)
	tap(KEY_2)
	check(game.style == 1 and game.extra_turn == 0, "Alternative Tasten")
	t.foot = Vector2(214,322)
	game.refresh()
	var faded := false
	for mesh in game.place.obstructions:
		if mesh.material_override == game.place.faded:
			faded = true
	check(faded and game.place.faded.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA and
			game.place.faded.albedo_color.a<0.25 and game.hero.rig.is_visible_in_tree(), "Brunnen wird transparent")
	t.foot = Map.START
	tap(KEY_E)
	var mouse := InputEventMouseButton.new()
	mouse.position = Vector2(70,68)*game.hud.scale
	mouse.pressed = true
	mouse.button_index = MOUSE_BUTTON_LEFT
	game._input(mouse)
	check(game.menu.is_empty() and game.day.water == 100, "Mausauswahl bei 992 × 672")


func _shift() -> void:
	var d := game.day
	var square := game.place
	approach(Map.MARKET,"jobs")
	tap(KEY_E)
	tap(KEY_1)
	check(d.copper == 12 and game.style == 1, "Menü vor Stilwahl")
	approach(Map.MARKET,Map.FRONT)
	tap(KEY_E)
	approach(Map.SHOP,Map.DESK)
	check(not square.body.visible and game.place.room == Map.SHOP, "Verkauf")
	tap(KEY_E)
	tap(KEY_1)
	check(d.shift() and not d.key.is_empty(), "Aushilfe")
	approach(Map.SHOP,"05.shop_work")
	tap(KEY_E)
	approach(Map.WORK,Map.INNER)
	check(game.place.room == Map.WORK and game.place.embers.size() > 0, "Werkstatt")
	var work := game.place
	tap(KEY_E)
	approach(Map.STORE,Map.IRON)
	check(game.place.room == Map.STORE and game.place.iron.visible, "Lagerbestand")
	tap(KEY_E)
	tap(KEY_1)
	check(d.iron == Iron.LOAN and not game.place.iron.visible and game.hero.cargo.is_visible_in_tree(), "Last")
	approach(Map.STORE,Map.INNER)
	tap(KEY_E)
	tap(KEY_1)
	check(game.place == work and game.place.body.visible, "Werkstatt wiederverwendet")
	tap(KEY_3)
	check(d.iron == Iron.LOAN and d.shift() and d.copper == 12 and game.cache.size() == 1, "Wechsel mit Last")
	tap(KEY_4)
	check(game.style==Game.Setting.SELECTED and d.iron==Iron.LOAN and game.hero.cargo.visible and
			game.place.room==Map.WORK and d.shift(),"Mit Barren nach D")
	approach(Map.WORK,Map.ANVIL)
	tap(KEY_E)
	tap(KEY_1)
	check(d.iron == Iron.DELIVERED and d.copper == 16, "Einmaliger Lohn")


func _theft() -> void:
	game.day = Game.Day.new()
	var d := game.day
	game.hud.state = d
	game.world.travel = d.t
	d.t.room = Map.LANE
	approach(Map.LANE,Map.GATE)
	check(game.place.cutaway.visible and not game.place.roof_group.visible, "Hintereingang")
	tap(KEY_4)
	tap(KEY_T)
	check(game.style==Game.Setting.SELECTED and game.place.cutaway.visible and not game.smith.visible,"Liefergasse bei Nacht")
	tap(KEY_E)
	tap(KEY_1)
	check(d.t.room == Map.YARD and d.trespass, "Unerlaubter Zutritt")
	check(game.night_test and game.style==Game.Setting.SELECTED and d.darkness()==0 and not game.smith.visible,"Hof in D")
	tap(KEY_T)
	approach(Map.YARD,Map.BACK)
	tap(KEY_E)
	tap(KEY_1)
	check(d.t.room == Map.YARD and d.iron == Iron.STOCK, "Hintertür verschlossen")
	# Fixture inside the store. No lock picking in this prototype.
	d.t.room = Map.STORE
	approach(Map.STORE,Map.IRON)
	check(game.smith.visible and game.place.iron.visible, "Schmied und Eisen")
	tap(KEY_1)
	tap(KEY_E)
	tap(KEY_1)
	tap(KEY_1)
	check(d.iron == Iron.STOCK and game.place.iron.visible, "Abbruch")
	tap(KEY_E)
	tap(KEY_1)
	tap(KEY_2)
	tap(KEY_1)
	check(game.style == 0 and d.iron == Iron.STOLEN and not game.place.iron.visible and
			game.hero.cargo.is_visible_in_tree(), "Bestätigte Entnahme")


func _run() -> void:
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/markttag.tscn","F5 Markttag")
	game = preload("res://scenes/k02.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game._show()
	_direction()
	_controls()
	_shift()
	_theft()
	for player in game.channels:
		player.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(300)
	await process_frame
	print("K02 Prüfungen ", count)
	print("K02 Fehler ", errors)
	quit(1 if errors else 0)
