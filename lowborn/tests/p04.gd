extends SceneTree
const Game := preload("res://scenes/markttag.gd")
const Day := Game.Day
const Map := Game.Map
const Plan := Day.City.Plan
const State := Game.State
const Validator := preload("res://rules/validator.gd")
var errors := 0
var count := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		errors += 1
		printerr("P04 ",label)


func _capture(d: Day) -> Dictionary:
	var data := State.capture(d,Game.Look.new().parts,1,0,0)
	data.serial = 1
	return data


func _restore(d: Day) -> Day:
	var state := State.new()
	var text := JSON.stringify(_capture(d),"",true,true)
	check(state.restore(JSON.parse_string(text),Game.Look.OPTIONS,Game.Look.SETS[1]),"Laden "+d.t.room+" "+state.problem)
	return state.day if state.day else Day.new()


func _at(d: Day, room: String, edge: String) -> void:
	d.t.room = room
	d.t.foot = d.t.map.points[room][edge]
	d.watch.leave()
	d.city.leave()


func _walk(d: Day, n: int) -> void:
	for i in range(n):
		d.tick(1.0/60,Vector2.ZERO,true,false)


func _hall() -> void:
	var d := Day.new()
	d.enable_city()
	_at(d,Plan.SQUARE,Plan.CITY_HALL)
	d.act("cross")
	check(d.t.room==Plan.HALL and not d.trespass,"öffentliche Halle")
	_at(d,Plan.SQUARE,Plan.POST)
	d.act("cross")
	check(d.t.room==Plan.MAIL and not d.trespass,"zweiter Zugang")
	_at(d,Plan.MAIL,"01.postgang")
	check(not d.legal(d.t.map.edges["01.postgang"]),"Dienstbereich erkennbar")
	d.act("cross")
	check(d.t.room==Plan.CLERK and d.trespass,"Dienstweg betreten")
	_at(d,Plan.CLERK,Plan.FILES)
	d.act("cross")
	check(d.t.room==Plan.DUTY,"Postweg ohne Bürgerhalle")
	var guard := d.city.staff[0]
	check(guard.t.npc_room==Plan.GUARD,"Frühdienst")
	d.advance(240,true)
	_walk(d,540)
	check(guard.t.npc_room==Plan.DUTY and d.city.staff[1].t.npc_room==Plan.GUARD,"Ablösung um 12")
	_at(d,Plan.DUTY,Plan.UP)
	d.t.foot = Vector2(136,56)
	_walk(d,54)
	check(guard.t.npc.distance_to(Vector2(136,144))<9,"Wache am Posten")
	check(not guard.sense.in_sight and not guard.sense.witnessed,"Deckung hinter Akten")
	check(d.city.sound(190)!="" and guard.sense.search>0 and not guard.sense.witnessed,"hörbar ohne Identifikation")
	_walk(d,29)
	var copy := _restore(d)
	_walk(d,280)
	_walk(copy,280)
	check(guard.sense.witnessed=="Zutritt" and not d.city.staff[1].sense.witnessed,"erst nach Umrunden erkannt")
	check(JSON.stringify(_capture(d),"",true,true)==JSON.stringify(_capture(copy),"",true,true),"laufende Suche nach Laden")
	_at(d,Plan.DUTY,Plan.DOWN)
	d.act("cross")
	check(d.t.room==Plan.ARCHIVE,"Keller")
	_at(d,Plan.ARCHIVE,Plan.VAULT)
	check(not d.blocked(d.t.map.edges[Plan.VAULT]) and not d.legal(d.t.map.edges[Plan.VAULT]),"Kassenfenster kein Zutrittsrecht")
	d.advance(360,true)
	check(d.blocked(d.t.map.edges[Plan.VAULT]),"Kasse verschlossen")
	d.act("locked")
	check(d.t.room==Plan.ARCHIVE and d.notice_failed,"Schloss blockiert")
	_at(d,Plan.SQUARE,Plan.POST)
	d.act("locked")
	check(d.t.room==Plan.SQUARE and d.notice_failed,"Post nachts verschlossen")
	_at(d,Plan.HALL,Plan.CITY_HALL)
	d.act("cross")
	check(d.t.room==Plan.SQUARE and d.t.latched[Plan.CITY_HALL],"Ausgang trotz Sperre")
	var old := Day.new()
	old.advance(610,true)
	var loaded := _restore(old)
	loaded.enable_city()
	check(loaded.t.latched[Plan.POST] and loaded.now==old.now,"P03-Zeit übernommen")


func _anchors(d: Day, room: String) -> void:
	var t := d.t
	var points := t.map.points[room]
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO,Vector2i(t.map.size(room)/8))
	grid.cell_size = Vector2(8,8)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for y in range(grid.region.end.y):
		for x in range(grid.region.end.x):
			var cell := Vector2i(x,y)
			var pos := Vector2(cell)*8
			if not t.map.clear(room,pos):
				grid.set_point_solid(cell)
	var start := Vector2i(-1,-1)
	for id: String in points:
		var point: Vector2 = points[id]
		var label := room+" · "+id+" "+str(point)
		check(t.map.clear(room,point),"Schwelle blockiert "+label)
		check(t.map.nearest(room,point)==id,"falsche Auswahl "+label)
		if t.map.old_street(room):
			check((room==Map.LANE)==(point.y<190),"Straßenhälfte "+label)
		var cell := Vector2i((point/8).round())
		if grid.is_point_solid(cell):
			for off: Vector2i in [Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP]:
				if grid.region.has_point(cell+off) and not grid.is_point_solid(cell+off):
					cell += off
					break
		if start.x<0:
			start = cell
		var path := grid.get_point_path(start,cell)
		check(not path.is_empty(),"kein Fußweg "+label)
		for j in range(1,path.size()):
			if not t.map.clear(room,(path[j]+path[j-1])/2):
				check(false,"Engstelle "+label)
				break


func _reachable(d: Day, night: bool) -> Dictionary:
	# Walk backwards from the well. Only exits that can really be used count after closing.
	var pending: Array[String] = [Map.MARKET,Map.LANE]
	var seen := {Map.MARKET:true,Map.LANE:true}
	while pending:
		var room: String = pending.pop_front()
		for id in d.t.map.rooms[room].passages:
			var p := d.t.map.edges[id]
			var other := d.t.map.other(room,p)
			if seen.has(other):
				continue
			d.t.room = other
			if night and (d.blocked(p) or (d.t.map.outside(other) and not d.legal(p))):
				continue
			seen[other] = true
			pending.append(other)
	return seen


func _city(d: Day) -> void:
	var plan := d.city.plan
	var upstairs := {}
	var basements := {}
	check(plan.houses.size()==25,"25 Häuser")
	for i in range(1,26):
		var id := "%02d" % i
		check(d.t.map.edges.has(id+".front"),"fehlende Haustür "+id)
	for room in d.t.map.rooms:
		_anchors(d,room)
		if ".og." in room:
			upstairs[room.left(2)] = true
		if ".ug." in room:
			basements[room.left(2)] = true
	check(upstairs.size()==14 and basements.size()==4,"Stockwerke")
	check(_reachable(d,false).size()==d.t.map.rooms.size(),"zusammenhängende Stadt")
	d.advance(240,true)
	for id in d.t.map.edges:
		var edge := d.t.map.edges[id]
		for room: String in [edge.a,edge.b]:
			_at(d,room,id)
			var dest := d.t.map.other(room,edge)
			var label := room+" > "+id+" > "+dest
			if id in [Map.INNER,Map.BACK]:
				d.key = d.t.map.edges[Map.INNER].lock_group
			check(not d.blocked(edge),"Mittag gesperrt "+label)
			d.act("cross")
			check(d.t.room==dest and d.t.foot==d.t.map.points[dest][id],"Wechsel "+label)
			d.key = ""
	d.advance(570,true)
	check(not d.key and not d.copper and d.minute()==1290,"Nacht ohne Schlüssel und Geld")
	var safe := _reachable(d,true)
	for room in d.t.map.rooms:
		check(safe.has(room),"Kein Ausgang bei Nacht "+room)
	for id: String in ["road.east","road.west","19.front","21.front","22.front"]:
		var p := d.t.map.edges[id]
		_at(d,p.b,id)
		d.act("cross")
		check(d.t.room==p.a,"Heimweg "+id)
	_at(d,"22.eg.5","22.eg.5.door")
	d.trespass = true
	var copy := _restore(d)
	check(copy.t.room==d.t.room and copy.t.latched==d.t.latched and copy.trespass,"nächtliche Rückkehr im Spielstand")
	print("Stadt Häuser ",plan.houses.size()," Räume inkl. Straßen ",d.t.map.rooms.size(),
		" Übergänge ",d.t.map.edges.size()," OG ",upstairs.size()," UG ",basements.size())


func _daily_life() -> void:
	var d := Day.new()
	d.enable_city()
	_at(d,"06.eg.0","bread")
	d.act("buy")
	check(d.notice_failed and d.bread_stock==6,"Bäckerei ohne Geld")
	d.copper = 4
	d.act("buy")
	_at(d,Map.MARKET,"bread")
	d.act("buy")
	check(d.bread_stock==4 and d.loaves==2 and d.copper==0,"gemeinsamer Brotvorrat")
	_at(d,Map.SHOP,Map.DESK)
	d.act("hire")
	_at(d,"05.eg.flur","smith.hall")
	d.trespass = true
	d.act("cross")
	check(d.t.room==Map.WORK and not d.trespass,"Rückkehr zur Schicht")
	_at(d,Map.SHOP,Map.DESK)
	d.act("resign")
	_at(d,Plan.HALL,Plan.CITY_HALL)
	d.act("bolt")
	check(d.t.latched[Plan.CITY_HALL] and d.city.public_room(Plan.HALL,d.minute()),"Riegel beendet Besuchszeit nicht")
	d.advance(600,true)
	check("Besuchszeit vorbei" in d.notice and not d.trespass,"Besucher darf heim")
	d.act("bolt")
	d.act("cross")
	check(not d.legal(d.t.map.edges[Plan.CITY_HALL]) and not d.t.latched[Plan.CITY_HALL],"Riegel gibt kein Besuchsrecht")
	_at(d,"19.eg.0","19.front")
	check("bolt" not in d.options(),"Obdach bleibt offen")
	_at(d,"19.eg.1","19.bed")
	d.iron = Day.Iron.OWN
	check("stash" not in d.options(),"kein Zugriff auf das Stroh am Markt")
	d.act("sleep")
	check(d.minute()==480 and d.number()==2 and d.bread_stock==6,"Ruhe und Tageswechsel")
	d.act("rest")
	check(d.city.staff[0].t.npc_room==Plan.GUARD and d.city.staff[1].t.npc_room==Plan.HALL,"Dienst nach Zeitsprung")
	var copy := _restore(d)
	check(copy.t.room=="19.eg.1" and copy.now==d.now,"Laden im Obdach")
	var damaged := _capture(d)
	damaged.city.staff[0].route = [[9999,9999]]
	check(not State.new().restore(damaged,Game.Look.OPTIONS,Game.Look.SETS[1]),"ungültige Patrouille")
	d.advance(900,true)
	check(d.minute()==0 and _reachable(d,true).size()==d.t.map.rooms.size(),"alle Rückwege um Mitternacht")


func _run() -> void:
	_hall()
	_daily_life()
	var d := Day.new()
	d.enable_city()
	var failures := Validator.check(d.city.plan.site)
	check(failures.is_empty(),str(failures))
	_city(d)
	print("P04 Fehler ",errors," / ",count)
	quit(1 if errors else 0)
