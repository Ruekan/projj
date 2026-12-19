extends SceneTree
const CitySave := preload("res://game/city_save.gd")
var restores := 0
var largest := 0
const Walk := preload("res://game/city_walk.gd")
const Atlas := Walk.Atlas
const Interiors := Walk.Interiors
var errors := 0
var count := 0
var sides := 0
var w: Walk
var book: Interiors


func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		errors += 1
		if errors<=24:
			printerr("R03 ",label)


func _initialize() -> void:
	run.call_deferred()


func _place(p: Interiors.Passage,side: String) -> void:
	if book.rooms[side].zone=="street":
		w.pos = book.point(p,side)
		w.entry = ""
		w.room = ""
		w.local = Vector2.ZERO
	else:
		var house := book.houses[side]
		w.entry = house+".front"
		w.pos = w.map.doors[w.entry].landing
		w.room = side
		w.local = book.point(p,side)
	w.layer = Atlas.GROUND


func _paths(id: String) -> void:
	var r := book.rooms[id]
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO,r.size/4+Vector2i.ONE)
	grid.cell_size = Vector2(0.25,0.25)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for y in range(grid.region.end.y):
		for x in range(grid.region.end.x):
			var cell := Vector2i(x,y)
			grid.set_point_solid(cell,not book.clear(id,Vector2(cell)*0.25))
	var p := book.passages[r.passages[0]]
	for key in r.passages:
		_place(p,id)
		w.loaded = true
		var goal := book.point(book.passages[key],id)
		var path := grid.get_point_path(Vector2i((w.local*4).round()),Vector2i((goal*4).round()))
		check(not path.is_empty(),id+" Weg "+key)
		for point in path:
			var diff := point-w.local
			w.walk(diff,diff.length()*16.0/(66.0*0.68))
		check(w.threshold()==book.passages[key] and w.local.distance_to(goal)<0.02,id+" Last "+key)
		w.loaded = false
	check(not book.clear(id,book.bounds[id].get_center()),id+" Mobiliar")


func _restore(tag: String) -> void:
	var data := CitySave.snapshot(w,5,21)
	data.serial = 9
	var encoded := CitySave.Envelope.envelope(data)
	largest = maxi(largest,encoded.to_utf8_buffer().size())
	var disk: Dictionary = JSON.parse_string(encoded.split("\n",true,2)[2])
	var result := CitySave.restore(disk,w)
	check(result!=null,tag+" lesbar")
	if result:
		check(w.fraction==result.walker.fraction,tag+" Zeitanteil")
		var old := CitySave.snapshot(w,5,21)
		var fresh := CitySave.snapshot(result.walker,result.turn,result.zoom)
		check(JSON.stringify(old,"",true,true)==JSON.stringify(fresh,"",true,true),tag+" identisch")
		w = result.walker
		restores += 1


func _store_tests() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[-1].get_file()!="stadt-test":
		check(false,"isoliertes Dateiziel fehlt")
		return
	var store := CitySave.new(args[-1])
	w = Walk.new(w.map,book)
	for id: String in Atlas.GATES:
		var g := w.map.gates[id]
		for level: String in [Atlas.GROUND,Atlas.WALL,id]:
			w.pos = g.at if level!=id else g.base.lerp(g.top,0.4)
			w.layer = level
			w.advance(0.27)
			check(store.write(w,7,30),id+" schreiben "+level)
			var result := store.read(w)
			check(result!=null and result.walker.layer==level and result.walker.pos==w.pos and
				result.walker.level()==w.level() and result.turn==7 and result.zoom==30,id+" lesen "+level)
			_restore("Tore "+level)
	for id: String in book.entries:
		var p := book.entries[id]
		_place(p,p.a)
		w.inspection_key = true
		check(w.cross() and store.write(w,0,17),id+" schreiben")
		var result := store.read(w)
		check(result!=null and result.walker.entry==id and result.walker.room==p.b,id+" Eingang lesen")
		if result:
			check(result.walker.cross() and result.walker.pos==w.pos,id+" Außenanker")
	_place(book.passages["b138.balkon.galerie"],"b138.galerie")
	w.loaded = true
	w.seconds_per_minute = 3
	var state := CitySave.snapshot(w,2,23)
	state.serial = 47
	for mutation: Array in [["world_id","lowborn.p04.3"],["room","b138.fehlt"],
			["layer","wall"],["height",0],["entry","B-001.front"],["pos",[9,14]],["turn",8],
			["latched",{}],["loaded",1],["pace",2],["fraction",1],["fraction","xyz"],
			["fraction",CitySave._clock(1.0)],["fraction",CitySave._clock(NAN)],
			["fraction",CitySave._clock(-0.1)],["local",[-1,0]],
			["room","b138.street"],["format",2],["catalog",2],["facing",[0,0]]]:
		var data := state.duplicate(true)
		data[mutation[0]] = mutation[1]
		check(CitySave.restore(data,w)==null,"abweisen "+str(mutation))
	check(store.write(w,2,23),"Rückfall vorbereiten")
	var last := store.read(w)
	check(last!=null and last.walker.room==w.room and last.walker.loaded,"Galerie mit Last")
	var file := store.path_at(store.newest)
	var safe := store.path_at(1-store.newest)
	var good := FileAccess.get_file_as_bytes(safe)
	_write(file,"LOWBORN\nabgebrochen")
	check(store.read(w)!=null and store.recovered and FileAccess.get_file_as_bytes(safe)==good,"Reserve")
	state.format = 2
	var future := CitySave.Envelope.envelope(state)
	_write(file,future)
	check(store.read(w)!=null and store.protected_version and not store.write(w,1,18) and
		FileAccess.get_file_as_string(file)==future and FileAccess.get_file_as_bytes(safe)==good,"Zukunftsschutz")
	_write(file,"defekt")
	_write(safe,"defekt")
	check(store.read(w)==null and not store.write(w,1,18) and w.room=="b138.galerie","kein Überschreiben")


func _write(path: String,value: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(value)
	file.close()


func _threshold(p: Interiors.Passage,side: String) -> void:
	_place(p,side)
	var tag := p.id+" über "+side
	check(w.threshold()==p,tag+" Nähe")
	_restore(tag+" davor")
	var start := w.current()
	var source := w.room
	var dest := book.other(p,source)
	var arrival := book.point(p,dest)
	w.inspection_key = true
	check(w.cross() and w.room==dest and w.current()==arrival and w.threshold()==p,tag+" Ziel")
	_restore(tag+" dahinter")
	check(w.cross() and w.room==source and w.current()==start,tag+" Rückweg")
	w.inspection_key = false
	if p.kind=="door":
		w.latched[p.id] = true
		_restore(tag+" Riegel")
		if p.b==side:
			check(w.cross(),tag+" freier Ausgang")
			check(not w.cross(),tag+" von außen zu")
		else:
			check(not w.cross() and w.current()==start and w.room==source,tag+" kein Durchgriff")
		_place(p,p.b)
		check(w.toggle() and w.cross() and w.cross(),tag+" Paar entriegelt")
		w.latched[p.id] = book.initial[p.id]
	sides += 1


func _walkthrough(house: String,sequence: String,expected: String,load_test := false) -> void:
	w.latched = book.initial.duplicate()
	w.loaded = load_test
	w.inspection_key = false
	var steps := sequence.split(" ")
	var prefix := "b"+house.right(3)+"."
	var first := book.passages[prefix+steps[0]]
	_place(first,first.a)
	for key in steps:
		var p := book.passages[prefix+key]
		if w.room:
			check(p.id in book.rooms[w.room].passages,house+" Anschluss "+key)
			w.local = book.point(p,w.room)
		check(w.threshold()==p and w.cross(),house+" Folge "+key)
	check(not w.room and w.pos==w.map.doors[house+"."+expected].landing,house+" draußen")
	w.loaded = false


func samples() -> void:
	_walkthrough("B-001","front stube.boden stube.boden stube.fach stube.fach back","back")
	_walkthrough("B-051","back theke.kammer theke.kammer laden.theke front","front")
	_walkthrough("B-078","front laden.werk werk.hof hof.keller hof.keller back","back",true)
	_walkthrough("B-078","back werk.hof laden.werk front","front",true)
	var p := book.passages["b078.werk.lager"]
	_place(p,p.a)
	w.latched[p.id] = true
	check(not w.cross(),"kein freier Lagereintritt")
	w.inspection_key = true
	check(w.cross() and w.room==p.b,"Lagerprobe")
	w.inspection_key = false
	w.local = book.point(book.passages["b078.hof.lager"],w.room)
	check(w.cross() and w.room=="b078.hof","Lager durch Hofaustritt verlassen")
	_walkthrough("B-052","back pforte.boden pforte.boden kontor.pforte front","front")
	_walkthrough("B-054","front saal.gang gang.herd herd.fass side","side")
	_walkthrough("B-054","side herd.fass gang.herd back","back",true)
	_walkthrough("B-108","front stube.flur flur.kammer flur.kammer back","back")
	_walkthrough("B-138","front halle.empfang empfang.siegel siegel.flur flur.galerie balkon.galerie side","side")
	_walkthrough("B-138","back dienst.galerie balkon.galerie side","side")
	_walkthrough("B-158","front halle.rat akten.rat post.akten back","back")
	_walkthrough("B-158","side wache.keller halle.wache front","front")
	var side := book.entries["B-138.side"]
	_place(side,side.a)
	w.loaded = true
	check(not w.cross(),"kein Lasteneinstieg am Balkon")
	w.loaded = false
	check(w.cross(),"Balkon erreichbar")
	var broken := Interiors.new(w.map)
	var wrong := broken.passages["b001.stube.boden"]
	wrong.kind = "open"
	broken.validate()
	check(("Treppenhöhe "+wrong.id) in broken.errors,"Fehlgeschoss entdeckt")


func run() -> void:
	var map := load(Atlas.FILE) as Atlas
	check(map.prepare(),"Import")
	w = Walk.new(map)
	book = w.book
	check(book.errors.is_empty(),str(book.errors))
	check(book.sites.size()==8,"Musterhäuser")
	for id in book.rooms:
		if book.rooms[id].zone!="street":
			_paths(id)
	for p: Interiors.Passage in book.passages.values():
		_threshold(p,p.a)
		_threshold(p,p.b)
	samples()
	_store_tests()
	print("R03 Wiederanläufe ",restores," max. Bytes ",largest)
	print("R03 Häuser ",book.sites.size()," Innenräume ",book.rooms.size()-book.sites.size(),
		" Zugänge ",book.entries.size()," Seiten ",sides)
	print("R03 Fehler ",errors," / ",count)
	quit(1 if errors else 0)
