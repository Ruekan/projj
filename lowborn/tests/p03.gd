extends SceneTree
## P03. Only ever use disposable test directories, including across two Godot processes.
const Game := preload("res://scenes/markttag.gd")
const Store := Game.Store
const State := Store.State
const Look := Game.Look
const Day := Game.Day
const Map := Game.Map
const Iron := Day.Iron
var count := 0
var errors := 0
var folder: String
var store: Store
var game: Game


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		errors += 1
		printerr("P03 ",label)


func _place(d: Day, room: String, id: String) -> void:
	d.t.room = room
	d.t.foot = d.t.map.points[room][id]


func _capture(d: Day) -> Dictionary:
	var parts: Array[int] = []
	parts.assign(Look.SETS[0])
	return State.capture(d,parts,0.78,1,1.8)


func _same(a: Day, b: Day) -> bool:
	return JSON.stringify(_capture(a),"",true,true)==JSON.stringify(_capture(b),"",true,true)


func _roundtrip(d: Day, label: String) -> Day:
	var saved := store.write_slot(Store.MANUAL,_capture(d))
	check(saved,label+" schreiben "+store.problem)
	var result := store.read_slot(Store.MANUAL)
	check(result!=null and _same(d,result.day),label+" laden "+store.problem)
	return result.day if result else Day.new()


func _shift() -> void:
	var d := Day.new()
	_place(d,Map.MARKET,"jobs")
	d.act("work")
	_place(d,Map.MARKET,"bread")
	d.act("buy")
	d = _roundtrip(d,"Tagelohn und Brot")
	check(d.copper==10 and d.jobs==1 and d.bread_stock==5 and d.loaves==1,"Marktbestände")
	_place(d,Map.SHOP,Map.DESK)
	d.act("hire")
	_place(d,Map.WORK,Map.INNER)
	var copy := _roundtrip(d,"vor der Tür")
	check(copy.shift() and copy.key!="" and copy.t.latched[Map.INNER],"Schicht und Schlüssel")
	d.act("cross")
	copy.act("cross")
	check(copy.t.room==Map.STORE and _same(d,copy),"Türwechsel mit Schlüssel")
	copy = _roundtrip(copy,"hinter der Tür")
	_place(copy,Map.STORE,Map.IRON)
	copy.act("loan")
	copy = _roundtrip(copy,"anvertrautes Eisen")
	check(copy.iron==Iron.LOAN and copy.loaded(),"Leihgabe")
	_place(copy,Map.STORE,Map.INNER)
	copy.act("cross")
	_place(copy,Map.WORK,Map.ANVIL)
	copy.advance(Day.CLOSE-copy.now-1)
	d = _roundtrip(copy,"17.59")
	check(d.shift() and d.allowed("use",Map.ANVIL),"Rechte bis 18 Uhr")
	d.act("deliver")
	d = _roundtrip(d,"Lohn verbucht")
	d.act("deliver")
	check(d.iron==Iron.DELIVERED and d.copper==14,"keine doppelte Zahlung")
	d = _roundtrip(copy,"kurz vor Schichtende")
	d.advance(1)
	copy.advance(1)
	check(_same(d,copy) and not d.shift() and not d.allowed("use",Map.ANVIL),"Rechte abgelaufen")
	d = _roundtrip(d,"18.00")
	check(d.key!="" and d.watch.asleep and not d.shift(),"Schlüssel ohne Recht")
	d.act("deliver")
	check(d.copper==10 and d.iron==Iron.STOCK,"Rückgabe ohne Lohn")
	d.advance(Day.DAY-Day.CLOSE+Day.OPEN,true)
	d = _roundtrip(d,"Tageswechsel")
	check(not d.hired_today and d.jobs==0 and d.bread_stock==6 and not d.shift(),"neuer Tag")


func _theft() -> Day:
	var d := Day.new()
	_place(d,Map.STORE,Map.IRON)
	d.tick(0.16,Vector2.ZERO,true,false)
	d.act("steal")
	d.watch.sound(158)
	d.tick(1.0/60,Vector2.ZERO,true,false)
	return d


func _observation() -> void:
	var d := _theft()
	check(d.iron==Iron.STOLEN and d.watch.in_sight and not d.watch.recognized,"Beobachtung beginnt")
	check(d.watch.event_left>0 and d.watch.path.size()>1,"Suche und offenes Zeitfenster")
	var copy := _roundtrip(d,"laufende Beobachtung")
	for frame in range(90):
		d.tick(1.0/60,Vector2.ZERO,true,false)
		copy.tick(1.0/60,Vector2.ZERO,true,false)
		if frame in [18,25,26,30,59,89]:
			check(_same(d,copy),"Reaktion im Frame "+str(frame))
	check(d.watch.witnessed=="Diebstahl" and d.last_incident=="Diebstahl","Tat erkannt")
	copy = _roundtrip(copy,"Zeugnis")
	copy.watch.leave()
	_place(copy,Map.SHOP,Map.DESK)
	copy = _roundtrip(copy,"abseits der Suche")
	check(copy.watch.witnessed=="Diebstahl" and copy.watch.search>0,"Beweis und Suche bleiben")
	d = _theft()
	d.watch.leave()
	_place(d,Map.SHOP,Map.DESK)
	d = _roundtrip(d,"Sicht abgerissen")
	for frame in range(90):
		d.tick(1.0/60,Vector2.ZERO,false,false)
	check(d.watch.witnessed=="" and d.watch.event_left==0,"kein nachträgliches Zeugnis")


func _put(path: String, text: String) -> void:
	var f := FileAccess.open(path,FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _files() -> void:
	store = Store.new(Look.OPTIONS,Look.SETS[1],folder.path_join("files"))
	var d := Day.new()
	check(not store.read_slot(Store.AUTO) and not store.present,"leerer Platz")
	check(store.write_slot(Store.AUTO,_capture(d)),"erste Sicherung")
	var first := store._file(Store.AUTO,0)
	var second := store._file(Store.AUTO,1)
	check(FileAccess.get_file_as_bytes(first)==FileAccess.get_file_as_bytes(second),"erste Kopie")
	d.advance(60)
	check(store.write_slot(Store.AUTO,_capture(d)),"zweite Generation")
	_put(first+".tmp","abgebrochener Schreibvorgang")
	var loaded := store.read_slot(Store.AUTO)
	check(loaded!=null and loaded.day.now==540,"neueste intakte Generation")
	_put(second,FileAccess.get_file_as_string(second).replace("540","541"))
	loaded = store.read_slot(Store.AUTO)
	check(loaded!=null and loaded.day.now==480 and store.recovered,"Prüfsumme und Rückfall")
	var old := FileAccess.get_file_as_bytes(first)
	check(store.write_slot(Store.AUTO,_capture(d)) and FileAccess.get_file_as_bytes(first)==old,"Reparatur")
	var bad := _capture(d)
	bad.day.loaves = -1
	check(not store.write_slot(Store.AUTO,bad),"fehlerhafte Daten nicht übernehmen")
	loaded = store.read_slot(Store.AUTO)
	check(loaded!=null and loaded.day.now==540 and not store.recovered,"gültige Dateien erhalten")
	var data := _capture(d)
	data.serial = 9
	data.version = State.VERSION+1
	_put(second,Store.envelope(data))
	loaded = store.read_slot(Store.AUTO)
	check(loaded!=null and store.protected_version and not store.write_slot(Store.AUTO,_capture(d)),"Versionsschutz")
	_put(first,"")
	_put(second,"LOWBORN")
	check(not store.read_slot(Store.AUTO) and store.present and store.problem!="","beide defekt")
	data.version = 1
	data.erase("view")
	_put(second,Store.envelope(data))
	loaded = store.read_slot(Store.AUTO)
	check(loaded!=null and loaded.migrated and loaded.zoom==1 and _same(d,loaded.day),"Migration")
	store = Store.new(Look.OPTIONS,Look.SETS[1],first)
	check(not store.write_slot(Store.AUTO,_capture(d)) and store.problem!="","Schreibfehler")


func _invalid() -> void:
	var data: Dictionary = JSON.parse_string(JSON.stringify(_capture(Day.new())))
	data.serial = 1
	for entry: Array in [["travel","room","fremd"],["travel","foot",[-1,0]],["day","jobs",0.5],
		["day","key","fremd"],["day","health","000000000000f87f"],["day","food",null],
		["watch","witnessed","erfunden"],["watch","search","-000000000000000"],
		["doors",Map.INNER,0],["view","outfit",[]],["view","zoom",9]]:
		var bad := data.duplicate(true)
		bad[entry[0]][entry[1]] = entry[2]
		var state := State.new()
		check(not state.restore(bad,Look.OPTIONS,Look.SETS[1]) and not state.day,"ungültig "+entry[1])


func _key(k: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.pressed = true
	game._input(ev)


func _open() -> void:
	game = load("res://scenes/markttag.tscn").instantiate()
	game.storage = Store.new(Look.OPTIONS,Look.SETS[1],folder.path_join("ui"))
	root.add_child(game)
	game.set_physics_process(false)


func _ui() -> void:
	_open()
	check(game.menu=="" and not game.storage.present,"direkter Erststart")
	_key(KEY_Q)
	_key(KEY_PLUS)
	_key(KEY_P)
	game._physics_process(3)
	check(game.menu==Game.BOOK and game.day.now==480,"Pause im Buch")
	_key(KEY_1)
	check(game.menu=="" and game.storage.read_slot(Store.MANUAL)!=null,"manuell gespeichert")
	_key(KEY_R)
	_key(KEY_MINUS)
	game.day.advance(60)
	game._physics_process(1.0/60)
	var auto := game.storage.read_slot(Store.AUTO)
	check(auto!=null and auto.day.now==540,"stündlicher Autosave")
	_key(KEY_H)
	_key(KEY_P)
	_key(KEY_1)
	check(game.menu==Game.CONFIRM,"Überschreiben bestätigen")
	_key(KEY_1)
	_key(KEY_2)
	_key(KEY_2)
	check(game.menu=="" and game.day.now==480 and game.extra_turn==1 and is_equal_approx(game.zoom,0.89),"Abbruch und Laden")
	check(game.world.travel==game.day.t and game.hud.state==game.day,"HUD und Welt neu verbunden")
	_place(game.day,Map.SHOP,Map.DESK)
	game.refresh()
	_key(KEY_E)
	_key(KEY_1)
	auto = game.storage.read_slot(Store.AUTO)
	check(auto!=null and auto.day.shift() and auto.day.t.room==Map.SHOP,"Autosave nach Anstellung")
	_key(KEY_P)
	_key(KEY_2)
	var running := game.day
	for i in range(2):
		_put(game.storage._file(Store.MANUAL,i),"defekt")
	_key(KEY_2)
	check(game.day==running and game.menu==Game.BOOK and game._panel.message!="","Fehler ohne Zustandsverlust")
	_key(KEY_1)
	_key(KEY_2)
	check(game.menu=="" and game.storage.read_slot(Store.MANUAL)!=null,"erneut speichern")
	game.free()
	_open()
	check(game.menu==Game.START and game.selection==0,"neuester Stand vorausgewählt")
	_key(KEY_E)
	check(game.menu=="" and game.day.shift() and game.place.room==Map.SHOP,"Fortsetzen im Innenraum")
	_key(KEY_R)
	_place(game.day,Map.SHOP,Map.FRONT)
	_key(KEY_E)
	_key(KEY_1)
	auto = game.storage.read_slot(Store.AUTO)
	check(auto!=null and auto.day.t.room==Map.MARKET and auto.turn==7,"gedreht durch die Vordertür")
	_key(KEY_K)
	_key(KEY_TAB)
	_key(KEY_P)
	check(game.dressing.visible and not game.menu,"kein Speichern eines Entwurfs")
	_key(KEY_ENTER)
	auto = game.storage.read_slot(Store.AUTO)
	check(auto!=null and auto.outfit==game.hero.appearance.parts and game.hero.appearance.hooded(),"Anprobe gesichert")
	game.hero.dress(Look.new(1))
	_key(KEY_P)
	_key(KEY_3)
	_key(KEY_2)
	check(game.hero.appearance.hooded() and game.extra_turn==7 and game.day.shift(),"Anprobe und Winkel geladen")
	game.free()
	_open()
	_key(KEY_3)
	_key(KEY_2)
	check(game.day.key=="" and game.menu=="" and game.storage.read_slot(Store.MANUAL)!=null,"Neustart ohne Löschen")
	game.storage = Store.new(Look.OPTIONS,Look.SETS[1],game.storage._file(Store.MANUAL,0))
	game.day.advance(60)
	game._physics_process(1.0/60)
	check(game.day.notice_failed and game.day.notice.contains("Speicherordner"),"Autosave-Fehler im HUD "+game.day.notice)
	_key(KEY_P)
	_key(KEY_1)
	check(game.menu==Game.BOOK and game._panel.message.contains("Speicherordner"),"Speicherfehler im Buch "+game._panel.message)
	game.free()
	_open()
	_key(KEY_3)
	_key(KEY_ESCAPE)
	check(game.menu==Game.START,"Abbruch des Neustarts")
	game.free()


func _routes() -> void:
	var d := Day.new()
	for id: String in d.t.map.edges:
		var edge := d.t.map.edges[id]
		for room: String in [edge.a,edge.b]:
			d = Day.new()
			_place(d,room,id)
			if d.t.latched.has(id):
				d.t.latched[id] = false
			var other := _roundtrip(d,"vor "+id+" in "+room)
			d.act("cross")
			other.act("cross")
			check(_same(d,other) and other.t.room!=room,"Übergang "+id+" aus "+room)
			other = _roundtrip(other,"nach "+id)
			for i in range(60):
				d.tick(1.0/60,Vector2.DOWN,true,false)
				other.tick(1.0/60,Vector2.DOWN,true,false)
			check(_same(d,other),"Bewegung nach "+id)
	d = Day.new()
	d.copper = 8
	_place(d,Map.SHOP,Map.DESK)
	d.act("sale")
	_place(d,Map.MARKET,"bed")
	d.act("stash")
	d = _roundtrip(d,"Eisen im Strohlager")
	check(d.stashed and d.iron==Iron.OWN and not d.loaded(),"Besitz im Stroh")
	d.health = 0.1
	d.water = 0
	d.advance(1)
	d = _roundtrip(d,"Ohnmacht")
	check(d.recoveries==1 and d.t.foot==Map.START,"Aufwachen am Brunnen")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = OS.get_user_data_dir().path_join("p03-test-"+str(Time.get_ticks_usec()))
	var label := "P03"
	if args.size()==2 and args[0] in ["write03","read03"] and args[1].get_file()=="restart03":
		folder = args[1]
		store = Store.new(Look.OPTIONS,Look.SETS[1],folder)
		if args[0]=="write03":
			label = "P03-Speichern"
			check(store.write_slot(Store.MANUAL,_capture(_theft())),"Prozess 1 "+store.problem)
		else:
			label = "P03-Laden"
			var loaded := store.read_slot(Store.MANUAL)
			check(loaded!=null and _same(_theft(),loaded.day),"Prozess 2 "+store.problem)
	else:
		store = Store.new(Look.OPTIONS,Look.SETS[1],folder)
		_shift()
		_observation()
		_routes()
		_invalid()
		_files()
		_ui()
		await process_frame
		OS.delay_msec(200)
		await process_frame
	print(label," Fehler ",errors," / ",count)
	quit(1 if errors else 0)
