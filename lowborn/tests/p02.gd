extends SceneTree

const Game := preload("res://scenes/day.gd")
const Day := Game.Day
const Map := Day.Map
const Iron := Day.Iron
var count := 0
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		errors += 1
		printerr("P02 ", label)


func place(d: Day, room: String, target: String) -> void:
	d.t.room = room
	d.t.foot = d.t.map.points[room][target]
	check(d.t.near() == target and d.t.map.clear(room, d.t.foot), "Standort " + target)


func _economy() -> void:
	var d := Day.new()
	place(d, Map.MARKET, "bread")
	d.act("buy")
	check(d.loaves == 0 and d.copper == 0, "Mittellos")
	place(d, Map.MARKET, "jobs")
	for i in range(3):
		d.act("work")
	check(d.copper == 24 and d.minute() == 720 and d.jobs == 2, "Tagelohn gedeckelt")
	place(d, Map.MARKET, "bread")
	for i in range(7):
		d.act("buy")
	check(d.copper == 12 and d.loaves == 6 and d.bread_stock == 0, "Brotbestand")
	place(d, Map.SHOP, Map.DESK)
	d.act("sale")
	d.act("sale")
	check(d.copper == 4 and d.iron == Iron.OWN, "Kauf genau einmal")
	place(d, Map.MARKET, "bed")
	d.act("stash")
	d.act("sleep")
	check(d.stashed and not d.loaded() and d.iron == Iron.OWN, "Ablage")
	check(d.jobs == 0 and d.bread_stock == 6 and d.number() == 2, "Nacht")
	d.act("stash")
	check(d.loaded() and d.iron == Iron.OWN, "Gleicher Barren")
	d = Day.new()
	d.food = 0
	place(d, Map.MARKET, "well")
	d.act("relief")
	d.act("eat")
	d.food = 0
	d.act("relief")
	check(d.loaves == 0 and d.relief_day == 1, "Begrenzte Hilfe")
	d.health = 0.1
	check(not d.advance(10) and d.recoveries == 1 and d.t.foot == Map.START, "Ohnmacht")
	place(d, Map.MARKET, "jobs")
	d.act("work")
	check(d.copper == 12, "Wiedereinstieg")


func _feedback() -> void:
	var d := Day.new()
	place(d, Map.MARKET, "bread")
	d.bread_stock = 0
	d.act("buy")
	check(d.notice_failed and d.notice.contains("ausverkauft"), "Vorrat vor Preis")
	d.now = Day.CLOSE
	d.act("buy")
	check(d.notice_failed and d.notice.contains("geschlossen"), "Öffnungszeit vor Vorrat")
	place(d, Map.SHOP, Map.DESK)
	d.act("sale")
	check(d.notice_failed and d.notice.contains("geschlossen") and d.iron==Iron.STOCK, "Verkauf geschlossen")
	d.now = Day.OPEN
	d.copper = Day.PRICE
	d.act("sale")
	check(not d.notice_failed and d.iron==Iron.OWN, "Kauf erfolgreich")
	d.act("sale")
	check(d.notice_failed and d.notice.contains("auf Lager") and d.iron==Iron.OWN, "Eisen vergriffen")
	place(d, Map.MARKET, "jobs")
	d.act("work")
	check(d.notice_failed and d.notice.contains("Hände"), "Last verhindert Arbeit")
	d = Day.new()
	place(d, Map.MARKET, "jobs")
	d.water = 5
	d.act("work")
	check(d.notice_failed and d.notice.contains("durstig") and d.jobs==0 and d.now==Day.OPEN, "Durst")
	d.act("eat")
	check(d.notice_failed and d.notice.contains("Brot"), "Leere Tasche")
	place(d, Map.YARD, Map.BACK)
	d.act("locked")
	check(d.notice_failed and d.notice.contains("Schlüssel") and d.t.room==Map.YARD, "Tür verriegelt")


func _hired() -> Day:
	var d := Day.new()
	place(d, Map.SHOP, Map.DESK)
	d.act("hire")
	check(d.shift() and d.key == "05.lager_key", "Dienstschlüssel")
	place(d, Map.WORK, Map.INNER)
	check(d.legal(d.t.map.edges[Map.INNER]) and not d.allowed("unlock", Map.BACK), "Nur Werkstatttür freigegeben")
	d.act("cross")
	check(d.t.room == Map.STORE and not d.trespass, "Dienstweg")
	place(d, Map.STORE, Map.IRON)
	d.act("loan")
	check(d.iron == Iron.LOAN, "Anvertraut")
	return d


func _ownership() -> void:
	var d := _hired()
	d.act("return")
	check(d.copper == 0 and d.iron == Iron.STOCK, "Rückgabe")
	d.act("loan")
	place(d, Map.WORK, Map.ANVIL)
	d.act("deliver")
	d.act("deliver")
	place(d, Map.STORE, Map.IRON)
	d.act("loan")
	d.act("steal")
	place(d, Map.SHOP, Map.DESK)
	d.copper += 12
	d.act("sale")
	check(d.copper == 16 and d.iron == Iron.DELIVERED, "Keine Doppelzahlung oder Duplikate")
	d = _hired()
	d.act("keep")
	check(d.iron == Iron.STOLEN, "Unterschlagung")
	place(d, Map.WORK, Map.ANVIL)
	d.act("deliver")
	check(d.iron == Iron.STOLEN and d.copper == 0, "Kein Lohn für Diebesgut")
	d = _hired()
	d.advance(570)
	check(d.notice.contains("30 Min") and d.shift(), "Vorwarnung")
	d.advance(30)
	check(not d.shift() and d.key != "" and d.iron == Iron.LOAN, "Schichtende")
	place(d, Map.STORE, Map.BACK)
	d.act("cross")
	check(d.t.room == Map.YARD and not d.trespass, "Ausgang nach Dienst")
	place(d, Map.YARD, Map.GATE)
	d.act("cross")
	check(d.t.room == Map.LANE and not d.trespass, "Gasse nach Dienst")
	place(d, Map.MARKET, "box")
	d.act("resign")
	check(not d.key.is_empty(), "Material zuerst")
	d.act("return")
	place(d, Map.WORK, Map.INNER)
	check(not d.legal(d.t.map.edges[Map.INNER]) and not d.blocked(d.t.map.edges[Map.INNER]), "Schlüssel passt weiter")
	d.act("cross")
	check(d.t.room == Map.STORE and d.trespass, "Schlüssel ohne Recht")
	place(d, Map.STORE, Map.IRON)
	d.act("loan")
	check(d.iron == Iron.STOCK, "Keine Entnahme nach Dienst")
	place(d, Map.MARKET, "box")
	d.act("resign")
	check(d.key.is_empty() and d.copper == 0, "Schlüssel zurück")
	d = _hired()
	d.advance(600)
	place(d, Map.WORK, Map.ANVIL)
	d.act("deliver")
	check(d.copper == 0 and d.iron == Iron.STOCK, "Späte Ablage")


func _stealth() -> void:
	var d := Day.new()
	var w := d.watch
	d.t.room = Map.STORE
	d.t.foot = Vector2(100, 118)
	d.t.npc = Vector2(100, 71)
	d.t.npc_face = Vector2.DOWN
	for i in range(60):
		w.tick(1.0 / 60, d.now, 0)
	check(not w.in_sight and w.last_room == "", "Hoher Schrank")
	w.incident("Verdeckt", d.now)
	check(w.event_left == 0, "Verdeckte Tat wird nicht nachträglich erkannt")
	var before := d.t.npc
	check(w.sound(170) and w.search > 0 and w.heard == d.t.foot, "Lärm gehört")
	for i in range(210):
		w.tick(1.0 / 60, d.now, 0)
		if not d.t.map.clear(d.t.room, d.t.npc):
			check(false, "Suche durch Möbel")
			break
	check(w.witnessed.is_empty() and d.t.npc.distance_to(before) > 20, "Suche ohne Tat")
	check(w.last_room == Map.STORE, "Sicht nach Umweg")
	d = Day.new()
	w = d.watch
	place(d, Map.STORE, Map.IRON)
	d.t.npc_face = Vector2.LEFT
	w.tick(1, d.now, 0)
	check(not w.in_sight, "Abgewandt")
	d.t.npc_face = Vector2.RIGHT
	w.tick(0.65, d.now, 1)
	check(w.in_sight and not w.recognized, "Im Dunkeln verzögert")
	w.tick(0.85, d.now, 1)
	check(w.recognized, "Erkannt")
	d.act("steal")
	check(w.witnessed == "Diebstahl" and w.witnessed_at == d.now, "Beobachtete Tat")
	var seen := w.last_seen
	place(d, Map.STORE, Map.INNER)
	d.act("cross")
	w.tick(1, d.now, 0)
	check(not w.in_sight and w.last_seen == seen and w.witnessed == "Diebstahl", "Letzter Sichtkontakt")
	d = Day.new()
	place(d, Map.WORK, Map.INNER)
	check(not d.watch.sound(100), "Schalldämpfung")
	d.advance(240)
	check(d.t.npc_room == Map.WORK, "Mittagswechsel")
	d.advance(360)
	check(d.watch.asleep and d.t.npc_room == Map.STORE, "Ruhe")
	place(d, Map.STORE, Map.BACK)
	check(not d.watch.sound(58) and d.watch.asleep, "Leises Geräusch")
	d.act("bolt")
	check(not d.watch.asleep and d.watch.search > 0 and not d.watch.recognized, "Aufgewacht ohne Sicht")
	d = Day.new()
	d.tick(0.5, Vector2.UP, true, false)
	var low := d.watch.noise
	d.tick(0.2, Vector2.DOWN, false, true)
	check(d.watch.noise > low, "Sprint lauter")
	d = Day.new()
	d.advance(600)
	place(d, Map.MARKET, Map.FRONT)
	check(not d.legal(d.t.map.edges[Map.FRONT]) and d.blocked(d.t.map.edges[Map.FRONT]), "Geschlossener Laden")
	place(d, Map.SHOP, Map.FRONT)
	d.act("cross")
	check(not d.legal(d.t.map.edges[Map.FRONT]) and not d.blocked(d.t.map.edges[Map.FRONT]), "Offen ohne Erlaubnis")
	d.advance(750, true)
	place(d, Map.YARD, Map.BACK)
	check(not d.blocked(d.t.map.edges[Map.BACK]) and not d.legal(d.t.map.edges[Map.BACK]), "Lieferzeit")


func key(code: Key, down: bool = true) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func tap(code: Key) -> void:
	key(code)
	key(code, false)


func go(game: Game, code: Key, to: float) -> void:
	var axis := 0 if code in [KEY_A, KEY_D] else 1
	var signum := 1 if code in [KEY_D, KEY_S] else -1
	key(code)
	for i in range(560):
		if signum * (to - game.day.t.foot[axis]) <= 0.5:
			break
		game._physics_process(1.0 / 60)
	key(code, false)
	check(absf(to - game.day.t.foot[axis]) < 2, "Weg %d %d bei %s" % [code, to, game.day.t.foot])


func _route(game: Game) -> void:
	var d := game.day
	tap(KEY_H)
	var now := d.now
	game._physics_process(5.0)
	check(game.menu == "Pause" and now == d.now, "Pause")
	tap(KEY_ESCAPE)
	go(game, KEY_S, 362)
	go(game, KEY_D, 292)
	tap(KEY_E)
	tap(KEY_1)
	check(d.copper == 12 and d.now >= 600, "Arbeit über Tastatur")
	go(game, KEY_A, 120)
	tap(KEY_E)
	tap(KEY_1)
	tap(KEY_B)
	check(d.copper == 10 and d.food == 100 and d.loaves == 0, "Kauf und Essen")
	go(game, KEY_D, 210)
	tap(KEY_E)
	tap(KEY_1)
	check(d.water == 100, "Trinken")
	go(game, KEY_D, 240)
	go(game, KEY_W, 280)
	tap(KEY_E)
	check(d.t.room == Map.SHOP, "Laden betreten")
	go(game, KEY_W, 95)
	tap(KEY_E)
	tap(KEY_2)
	check(d.iron == Iron.OWN and d.copper == 2, "Legal erworben")
	go(game, KEY_S, 167)
	tap(KEY_E)
	tap(KEY_1)
	go(game, KEY_D, 355)
	go(game, KEY_W, 82)
	go(game, KEY_A, 240)
	check(d.t.near() == Map.GATE, "Zweiter Zugang mit Last")
	tap(KEY_E)
	tap(KEY_1)
	check(d.t.room == Map.YARD and d.trespass, "Bewusster Übertritt")
	tap(KEY_E)
	tap(KEY_2)
	check(d.t.latched[Map.GATE] and d.watch.search > 0 and not d.watch.recognized, "Hofriegel hörbar")
	tap(KEY_E)
	tap(KEY_1)
	check(d.t.room == Map.LANE and not d.trespass, "Rückzug")
	go(game, KEY_D, 344)
	go(game, KEY_S, 364)
	go(game, KEY_D, 374)
	tap(KEY_E)
	tap(KEY_1)
	check(d.number() == 2 and d.minute() == 480 and d.iron == Iron.OWN and d.energy == 100, "Schlaf")
	place(d, Map.STORE, Map.IRON)
	d.iron = Iron.STOCK
	tap(KEY_E)
	tap(KEY_1)
	tap(KEY_E)
	check(d.iron == Iron.STOCK, "Keine versehentliche Entnahme")
	tap(KEY_E)
	tap(KEY_1)
	tap(KEY_2)
	check(d.iron == Iron.STOLEN, "Bestätigte Entnahme")


func _delivery(game: Game) -> void:
	var d := game.day
	go(game, KEY_D, 240)
	go(game, KEY_W, 280)
	tap(KEY_E)
	go(game, KEY_W, 95)
	tap(KEY_E)
	tap(KEY_1)
	go(game, KEY_A, 25)
	tap(KEY_E)
	check(d.t.room == Map.WORK and d.shift() and not d.trespass, "Aushilfe durch Verkauf")
	go(game, KEY_A, 295)
	go(game, KEY_W, 32)
	tap(KEY_E)
	check(d.t.room == Map.STORE and not d.trespass, "Schlüssel benutzt")
	go(game, KEY_W, 120)
	go(game, KEY_D, 140)
	go(game, KEY_W, 72)
	tap(KEY_E)
	tap(KEY_1)
	check(d.iron == Iron.LOAN, "Transport vom Fach")
	go(game, KEY_S, 119)
	go(game, KEY_A, 104)
	go(game, KEY_S, 166)
	tap(KEY_E)
	tap(KEY_1)
	go(game, KEY_S, 111)
	go(game, KEY_A, 200)
	tap(KEY_E)
	tap(KEY_1)
	check(d.iron == Iron.DELIVERED and d.copper == 4, "Transport am Amboss abgeschlossen")


func _run() -> void:
	_economy()
	_feedback()
	_ownership()
	_stealth()
	var start: String = ProjectSettings.get_setting("application/run/main_scene")
	check(start == "res://scenes/markttag.tscn", "Startszene K02.4")
	if errors:
		quit(1)
		return
	var game: Game = preload("res://scenes/day.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	_route(game)
	game.day = Day.new()
	game.world.travel = game.day.t
	game.hud.state = game.day
	_delivery(game)
	for player in game.channels:
		player.stop()
	game.queue_free()
	await process_frame
	# Mixer drains in real time, independently of the simulated fixed step.
	OS.delay_msec(300)
	await process_frame
	print("P02 Prüfungen ", count)
	print("P02 Fehler ", errors)
	quit(1 if errors else 0)
