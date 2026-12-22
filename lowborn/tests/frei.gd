extends SceneTree
## P24–38. Durchgängige Tests des Spiels ohne Darstellungs- und Eingabeabkürzungen.
const Game := preload("res://game/freies_leben.gd")
const Save := preload("res://game/frei_save.gd")
const Life := Game.Life
const Walk := Life.Walk
const Atlas := Walk.Atlas
const Interior := Game.Area.Record
var atlas: Atlas
var week: Life.Book
var rooms: Interior
var layout: Game.Area.Layout
var g: Game
var w: Walk
var count := 0
var failures := 0
var checks := {}


func check(ok: bool,reason: String) -> void:
	count += 1
	if not ok:
		failures += 1
		if failures<=24:
			print("FEHLER ",reason)


func start(size := 420,minute := 420) -> void:
	w = Walk.new(atlas,rooms)
	w.street_blocked = layout.blocked
	w.minute = minute
	g = Game.new(Life.new(w,week,size,minute))
	g.area.layout = layout
	g.start()
	check(g.life.failed.is_empty() and g.life.residents.size()==size,"Besetzung %d" % size)


func at(key: String) -> void:
	w.room = ""
	w.local = Vector2.ZERO
	w.entry = ""
	w.pos = atlas.doors[key].landing
	g.area.current_room = "-"
	g.area.target = ""
	check(w.threshold()==rooms.entries[key],"Schwelle "+key)


func act(id: String) -> bool:
	var ok := g.act(id)
	check(ok,"%s %s %d %s %s" % [id,w.room,w.minute,g.message,w.pos])
	return ok


func ids() -> Array[String]:
	var list: Array[String] = []
	for row: Dictionary in g.actions(g.context()):
		if not row.has("disabled"):
			list.append(row.id)
	return list


func room_at(id: String) -> void:
	var house := rooms.houses[id]
	at(house+".front")
	w.entry = house+".front"
	w.room = id
	w.local = rooms.bounds[id].get_center()+Vector2(1.35,0)
	check(rooms.clear(id,w.local) and g.context(false).desk,"Möbel "+id)


func _estate() -> void:
	check(rooms.errors.is_empty(),str(rooms.errors.slice(0,6)))
	check(rooms.sites.size()==252 and rooms.entries.size()==atlas.doors.size(),"Häuser und Eingänge")
	check(rooms.beds.size()==421 and rooms.places.size()==421,"Schlafplätze")
	for person in week.people.values():
		var bed := rooms.places[person.id]
		var row: Dictionary = rooms.mats.get(bed,{})
		check(row.has(person.id),"Schlafstelle im Raum · "+person.id)
		if row.has(person.id):
			var p: Vector2 = row[person.id]
			var mat := Rect2(p-Vector2(1.09,0.38),Vector2(2.18,0.76))
			var clear := rooms.clear(bed,p) and not rooms.bounds[bed].intersects(mat)
			for other: String in row:
				if other!=person.id:
					var v: Vector2 = (p-Vector2(row[other])).abs()
					clear = clear and (v.x>=2.18 or v.y>=0.76)
			for k in rooms.rooms[bed].passages:
				clear = clear and not mat.grow(0.39).has_point(rooms.point(rooms.passages[k],bed))
			check(clear,"Möbel, Nachbarn und Durchgänge am Schlafplatz · "+person.id)
		check(rooms.houses[rooms.beds[person.bed]]==person.home,"Bett "+person.id)
		check(rooms.register.ties.has(person.id),"Bindung "+person.id)
	var detailed := 0
	var royal := 0
	var cases := 0
	var entrances := 0
	var sides := 0
	for block: String in rooms.register.blocks:
		var record := {"houses":0,"visits":0,"beds":0,"doors":0,"night":0,"failure":0,"risks":0}
		for key: String in rooms.register.blocks[block]:
			var h := atlas.houses[key]
			var row: Dictionary = rooms.register.houses[key]
			record.houses += 1
			record.beds += int(row.beds)
			royal += int(h.district=="burg")
			detailed += int(row.deep)
			var stash := rooms.deposit[key]
			check(stash.owner in row.users and rooms.houses[stash.room]==key,"Eigentümer und Ort "+key)
			var floors := {}
			for id in row.users:
				check(id=="npc.player" or g.life.residents.has(id),"Nutzer "+id)
				record.visits += 1
			check(h.block==block and h.doors.size()==row.entrances.size(),key+" Hausbuch")
			for door in h.doors:
				entrances += 1
				check(door.id in row.entrances,key+" ID")
				at(door.id)
				check(w.clear(w.pos),key+" Landung frei")
				var ctx := g.context(false)
				if h.access in ["privat","Hofdienst"] and key not in ["B-001","B-108","B-163","B-017"]:
					check(not ctx.allowed,key+" Ablehnung")
				g.life.hold(door.id,1)
				check(g.context(false).blocked and "pass" not in ids(),"Belegte Schwelle "+door.id)
				g.life.held.erase(door.id)
				record.failure += 1
				record.doors += 1
				# Geometrie aller Schwellen mit passendem Schlüssel unabhängig vom Rollenrecht.
				w.inspection_key = true
				check(w.cross() and w.threshold()==rooms.entries[door.id] and w.cross() and not w.room,"Rückweg "+door.id)
				w.inspection_key = false
			var start_room := rooms.entries[key+".front"].b
			var queue: Array[String] = [start_room]
			var used := {}
			while not queue.is_empty():
				var id: String = queue.pop_front()
				if used.has(id):
					continue
				used[id] = true
				var r := rooms.rooms[id]
				floors[r.level] = true
				for pid in r.passages:
					var p := rooms.passages[pid]
					w.room = id
					w.local = rooms.point(p,id)
					var to := rooms.other(p,id)
					w.inspection_key = true
					check(w.threshold()==p and w.cross() and w.room==to and w.cross() and w.room==id,"Übergang "+pid+" "+id)
					w.inspection_key = false
					if to:
						queue.append(to)
					sides += 1
			check(floors.size()==h.floors+int(h.cellar),key+" Geschosse")
			if row.deep:
				check(used.size()>=3,key+" vertiefter Ort")
			cases += used.size()
			room_at(start_room)
			var choices := ids()
			check(not choices.is_empty(),key+" Tagesangebot")
			if key not in ["B-001","B-002","B-003","B-051","B-052","B-054","B-078","B-108","B-109","B-138","B-158","B-173"]:
				room_at(stash.room)
				var item := "find."+key
				var c := g.context()
				var result := g.day.act("a.search/"+item,c)
				check(not result.get("blocked",false) and g.day.data.items.get(item,{}).get("owner")==stash.owner,"Eigentum "+key)
				if g.day.data.job:
					g.day.act("a.cancel",c)
				check(g.day.data.job.is_empty() and g.day.weight()==0,"Abbruch "+key)
			record.risks += 1
		checks[block] = record
	check(royal==22 and detailed==43 and checks.size()==63,"Hof und Lose")
	check(cases==rooms.rooms.size()-252,"Erreichbarkeit aller Innenräume")
	at("B-001.front")
	g.elapse(800)
	for key in atlas.houses:
		at(key+".front")
		var c := g.context(false)
		check(c.dark,"Nacht "+key)
		var h := atlas.houses[key]
		if h.access.begins_with("Kunden"):
			check(not c.allowed,"Nach Ladenschluss "+key)
		checks[h.block].night += 1
	print("R12 Lose ",checks.size()," Innenräume ",cases," Außenseiten ",entrances," Innenseiten ",sides)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var file := FileAccess.open(args[0].path_join("lose.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify(checks,"  "))
		file.close()


func _gate(key: String,allow: bool) -> void:
	var gate := atlas.gates[key]
	at("B-001.front")
	w.pos = gate.at-gate.inside*0.1
	check(w.clear(w.pos),"Torvorfeld "+key)
	g.step(gate.inside,0.15,false,false)
	check(((w.pos-gate.at).dot(gate.inside)>0.0)==allow,key+" Recht "+str(allow))
	w.pos = gate.at+gate.inside*0.1
	g.step(-gate.inside,0.15,false,false)
	check((w.pos-gate.at).dot(gate.inside)<0,"Rückweg "+key)


func _court() -> void:
	start(420,500)
	for k: String in ["61","72"]:
		_gate(k,false)
	at("B-064.front")
	act("a.courier")
	for k: String in ["61","72"]:
		_gate(k,true)
	for key: String in ["B-172","B-176"]:
		at(key+".front")
		check("pass" not in ids(),"Schatz und Krone")
	for key: String in ["B-173","B-184"]:
		at(key+".front")
		act("pass")
		if key=="B-184":
			act("a.report")
		act("pass")
	check(g.day.data.cash==3 and not w.room,"Abgabe")
	_gate("72",false)
	at("B-158.front")
	act("pass")
	act("pass")


func _io(label: String) -> void:
	var store := Save.new("user://abnahme/"+label)
	store.active = g
	store.current = g.life
	var before := g.day.weight()
	var tick := g.life.tick
	var saved := store.write(w,7,18)
	check(saved,label+" speichern "+store.problem)
	if not saved:
		return
	var restored := store.read(w)
	check(restored!=null,label+" laden")
	if not restored:
		return
	var copy: Game = store.candidates[restored]
	check(copy.life.tick==tick and copy.day.weight()==before and copy.day.data.cash==g.day.data.cash,label+" gleiche Uhr und Last")
	check(copy.w.room==w.room and copy.w.local==w.local and copy.w.pos==w.pos,label+" gleicher Ort")
	check(copy.day.data.job.size()==g.day.data.job.size(),label+" Reservierung")
	var bad := store._state(w,7,18).duplicate(true)
	bad.serial = 1
	bad.play.daily.cash = -1
	check(store._decode(bad,w)==null,label+" ungültiges Geld")
	var path := store.path_at(0)
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string("abgebrochen")
	file.close()
	var backup := store.read(w)
	check(backup!=null and store.recovered,label+" Rückfall")
	g = copy
	w = g.w
	g.area.layout = layout


func _story(size: int,stolen: bool) -> void:
	start(size)
	check(g.day.data.cash==0 and g.day.weight()==0,"Start zu Hause")
	if size==420:
		check(g.day.data.supply.stock.annets==10,"Annet trägt beim Spielstart den Ersatz")
	at("B-001.front")
	act("pass")
	act("pass")
	if stolen:
		at("B-002.front")
		act("a.soup")
		g.elapse(504-w.minute)
		at("B-051.front")
		act("pass")
		check(w.room=="b051.laden","Laden")
		room_at("b051.laden")
		act("a.search/cloth.01")
		act("a.cancel")
		check(g.day.weight()==0,"Rückzug")
		act("a.search/cloth.01")
		_io("griff"+str(size))
		act("a.confirm")
		at("B-017.front")
		g.elapse(998-w.minute)
		var sale := "a.offer/npc.fence.fenna/cloth.01"
		if sale not in ids():
			print("Fenna ",size," ",g.life.residents[Game.Alltag.FENNA].at," ",ids())
		act(sale)
		act("a.confirm")
		check(g.day.data.cash==5,"Erlös bei Fenna")
	else:
		at("B-005.front")
		act("a.work")
		at("B-002.front")
		act("a.deliver")
		g.elapse(505-w.minute)
		at("B-039.front")
		act("a.bread")
		act("a.eat")
		check(g.day.data.cash==1,"Arbeit und Mahlzeit")
	room_at("b001.boden")
	g.elapse(1110-w.minute)
	act("a.sleep")
	check(w.minute>1440 and g.day.data.supply.close[0].money==0,"Erste Nacht")
	if stolen:
		check(g.day.data.cloth_loss>=0,"Fehlendes Tuch")
	_io("morgen"+str(size)+str(stolen))
	g.elapse(2970-w.minute)
	check(g.day.data.supply.close.size()==2 and g.life.failed.is_empty(),"Zwei Tage")
	if size==40 or size==420 and not stolen:
		g.elapse(10080-w.minute)
		check(g.day.data.supply.close.size()==7,"Woche "+str(size))
		if size==420:
			check(g.day.data.supply.close[2].table=="11:55 · Kalte Tafel" and g.day.data.supply.close[3].table=="11:50 · Warme Tafel","Tafel mit Torstörung und Wiederanlauf")
		for row: Dictionary in g.day.data.supply.close:
			check(row.goods==0 and row.money==0,"Abschluss "+str(row.day))
		_io("woche"+str(size))
	print("R11 ",size," Diebstahl ",stolen," Minute ",w.minute," Ereignisse ",g.life.events)


func _setback() -> void:
	start(420,545)
	w.pos = atlas.points["41"]
	g.watch.crime({"kind":"entry","owner":Life.LENZ,"noise":1},g.context())
	act("watch.give")
	check(w.minute==567 and g.watch.data.hearing.stage=="review","S04 Anmarsch und Geleit")
	g.elapse(719-w.minute)
	check(g.day.data.jail and w.room=="b163.fach" and w.minute==719,"S04 Haft vor Ablauf")
	_io("haft")
	g.elapse(1)
	check(not g.day.data.jail and w.room=="b163.stube" and g.watch.data.releases==1,"S04 einmalige Entlassung")
	w.local = rooms.point(rooms.entries["B-163.front"],w.room)
	act("pass")
	at("B-002.front")
	act("a.soup")
	start(420,1335)
	at("B-051.side")
	check(not g.act("a.cross") and not w.room and g.context().latched,"Nachtversuch scheitert am Riegel")
	at("B-003.front")
	check("a.sleep" not in ids() and "a.rest" not in ids(),"Keine Betten auf der Straße")
	act("pass")
	check("a.sleep" not in ids() and "a.soup" in ids(),"Ausgabe in der Wärmestube")
	var count_before: int = g.watch.data.files.size()
	var link := rooms.passages["b003.stube.werk"]
	w.local = rooms.point(link,w.room)
	check(g.context().allowed and "a.cross" not in ids(),"Schlafsaal ist auch nachts erlaubt")
	act("pass")
	check(w.room=="b003.werk" and "a.rest" in ids(),"Freies Bett im Saal")
	act("a.sleep")
	check(w.minute>1440 and g.day.data.cash==0,"Nacht im Obdach")
	check(g.watch.data.files.size()==count_before,"Keine Meldung für Übernachtung")
	w.local = rooms.point(rooms.passages["b003.werk.fach"],w.room)
	check(not g.context().allowed and "pass" not in ids(),"Wäschekammer bleibt gesichert")
	w.local = rooms.point(link,w.room)
	act("pass")
	w.local = rooms.point(rooms.entries["B-003.front"],w.room)
	act("pass")
	check(w.room.is_empty(),"Rückweg nach der Nacht")


func _services() -> void:
	start(420,490)
	for door in atlas.doors:
		at(door)
		var options := ids()
		check("a.sleep" not in options and "a.rest" not in options,"Schlafstelle im Gebäude "+door)
		if not door.ends_with(".front"):
			check("a.work" not in options and "a.courier" not in options and "a.rent" not in options,"Kein Schalter am Nebenzugang "+door)
			if not door.begins_with("B-001."):
				check("pass" not in options,"Kein allgemeines Wegerecht durch Nebenzugang "+door)
	room_at("b003.werk")
	var sleeper := "npc.stadt.009"
	var position: Vector2 = rooms.mats[w.room][sleeper]
	check(g.area.asleep(sleeper) and g.context(false).coords[sleeper]==position,"Berta ruht auf ihrem Platz")
	var side := Vector2.RIGHT if position.x<3.0 else Vector2.LEFT
	w.local = position+side*1.08
	var from := w.local
	w.local -= side*0.06
	g._barrier(from)
	check(w.local==from,"Keine Schritte durch die Schlafende")
	at("B-051.front")
	check("pass" in ids(),"Lenz öffnet")
	g.watch.absent(Life.LENZ,w.minute+3)
	g._assign()
	check("pass" not in ids(),"Abwesender Lenz bedient keinen Laden")
	g.elapse(4)
	check("pass" in ids(),"Nach Rückkehr wieder offen")
	at("B-005.front")
	act("a.work")
	g.elapse(620)
	check(g.day.weight()==0 and g.day.data.cash==0,"Überfällige Last einmal zurück")
	at("B-002.front")
	check("a.deliver" not in ids() and "a.soup" in ids(),"Keine zweite Auszahlung und weiter Essen")
	at("B-001.front")
	w.layer = Atlas.WALL
	check(not g.context().target and g.cycle().contains("Höhe"),"Keine Interaktion vom Wehrgang")
	w.layer = Atlas.GROUND


func _time_routes() -> void:
	var result := []
	for mode in range(3):
		start(40,755)
		if mode==0:
			g.elapse(12)
		else:
			w.fast = mode==2
			for i in range(240 if w.fast else 2880):
				g.step(Vector2.ZERO,1.0/60,false,false)
		result.append([g.day.data.window.duplicate(),g.day.data.supply.stock.duplicate(),g.life.tick])
	check(result[0]==result[1] and result[0]==result[2],"S01 1× 12× Sprung "+str([result[0][2],result[1][2],result[2][2]]))


func _initialize() -> void:
	atlas = load(Atlas.FILE)
	week = load(Life.Book.FILE)
	if not atlas.prepare() or not week.prepare(atlas):
		quit(1)
		return
	rooms = Interior.new(atlas)
	layout = Game.Area.Layout.new(atlas)
	start(420,525)
	_estate()
	_court()
	_setback()
	_services()
	_time_routes()
	_story(10,true)
	_story(40,false)
	_story(420,true)
	_story(420,false)
	print("Freies Leben Fehler ",failures," / ",count)
	quit(1 if failures else 0)
