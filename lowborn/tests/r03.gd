extends SceneTree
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


func _threshold(p: Interiors.Passage,side: String) -> void:
	_place(p,side)
	var tag := p.id+" über "+side
	check(w.threshold()==p,tag+" Nähe")
	var start := w.current()
	var source := w.room
	var dest := book.other(p,source)
	var arrival := book.point(p,dest)
	w.inspection_key = true
	check(w.cross() and w.room==dest and w.current()==arrival and w.threshold()==p,tag+" Ziel")
	check(w.cross() and w.room==source and w.current()==start,tag+" Rückweg")
	w.inspection_key = false
	if p.kind=="door":
		w.latched[p.id] = true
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
	check(book.sites.size()==3,"Musterhäuser")
	for id in book.rooms:
		if book.rooms[id].zone!="street":
			_paths(id)
	for p: Interiors.Passage in book.passages.values():
		_threshold(p,p.a)
		_threshold(p,p.b)
	samples()
	print("R03 Häuser ",book.sites.size()," Innenräume ",book.rooms.size()-book.sites.size(),
		" Zugänge ",book.entries.size()," Seiten ",sides)
	print("R03 Fehler ",errors," / ",count)
	quit(1 if errors else 0)
