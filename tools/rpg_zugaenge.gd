extends "res://tests/frei.gd"
## Von der äußeren Schwelle an. Jede Innenbewegung läuft durch Spiel und Kollision.
const Day := Game.Alltag
const CASES := [
	["B-052","back","b052.pack",Day.RING,Day.PACK],
	["B-078","back","b078.lager",Day.IRON,""],
	["B-054","side","b054.fass","spoon.01","key.cellar"],
	["B-158","side","b158.archiv","seal.01",""],
	["B-138","side","b138.siegel",Day.SEAL,""],
	["B-173","side","b173.werk","goblet.01",""]]
const CELL := 0.18
var logbook: Array[String] = []
var metres := 0.0


func _to(p: Vector2) -> bool:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO,Vector2i((Vector2(rooms.rooms[w.room].size)/16/CELL).ceil()))
	grid.cell_size = Vector2.ONE*CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in grid.region.end.y:
		for x in grid.region.end.x:
			var id := Vector2i(x,y)
			if not rooms.clear(w.room,Vector2(id)*CELL):
				grid.set_point_solid(id)
	var path := grid.get_point_path(Vector2i((w.local/CELL).round()),Vector2i((p/CELL).round()))
	if path.is_empty():
		return false
	for next in path:
		for tries in range(10):
			var old := w.local
			var diff := next-old
			if diff.length()<0.05:
				break
			g.step(diff.normalized(),minf(0.04,diff.length()/2.0),true,false)
			metres += old.distance_to(w.local)
			if old==w.local:
				return false
	g.step(Vector2.ZERO,1.0/60,true,false)
	return w.local.distance_to(p)<0.12


func _route(from: String,target: String,seen: Array) -> Array:
	if from==target:
		return ["end"]
	seen.append(from)
	for k in rooms.rooms[from].passages:
		var pair := rooms.passages[k]
		var dest := rooms.other(pair,from)
		if not dest or dest in seen:
			continue
		var via := _route(dest,target,seen)
		if via:
			via.push_front(k)
			return via
	return []


func _try(id: String) -> bool:
	logbook.append(id)
	return id in ids() and g.act(id)


func _cross(key: String) -> bool:
	var c := g.context()
	if "pass" in ids():
		return _try("pass")
	if c.locked and "a.cross" not in ids():
		if key and ("a.key/"+key) in ids() and g.day._item(key).group==g.day._group(c):
			if not _try("a.key/"+key):
				return false
		elif not _try("a.probe") or not _try("a.rush"):
			return false
	return _try("a.cross")


func _walk(row: Array,side: bool,loan := false) -> bool:
	var door: String = row[0]+"."+(row[1] if side else "front")
	var key: String = row[4] if side else ""
	var goal: String = "b078.werk" if loan else row[2]
	start(420,535)
	logbook.clear()
	metres = 0.0
	if not side and row[0]=="B-173":
		at("B-064.front")
		if not _try("a.courier"):
			return false
	if key:
		g.day._move(key,"player")
	var kit: bool = (side and row[0] in ["B-158","B-078"]) or (not side and row[0] in ["B-052","B-078","B-138"] and not loan)
	if kit:
		g.day._charge("caravan",-8,"Vorbereitung Werkzeug")
		at("B-078.front")
		if not _try("a.kit"):
			return false
	if side:
		g.elapse(1010-w.minute)
	g.rpg.sync()
	at(door)
	if loan and not _try("a.loan"):
		return false
	if not _cross(key) or not w.room:
		return false
	var track := _route(w.room,goal,[])
	if not track:
		return false
	track.pop_back()
	for k in track:
		if not _to(rooms.point(rooms.passages[k],w.room)) or not _cross(key):
			return false
	if w.room!=goal:
		return false
	var reached := false
	for v: Vector2 in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
		var desk := rooms.bounds[w.room].get_center()+1.35*v
		if rooms.clear(w.room,desk) and _to(desk) and g.context(false).desk:
			reached = true
			break
	if not reached:
		return false
	var id: String = row[3]
	if loan:
		check("a.forge" in ids() and "a.keep" in ids(),"Arbeit und Unterschlagung am Amboss")
	else:
		var owner: String = g.day._item(id).holder
		if not _try("a.search/"+id) or not _try("a.cancel"):
			return false
		check(g.day._item(id).holder==owner and g.day.data.job.is_empty(),"Abbruch "+id)
	track.reverse()
	for k in track:
		if not _to(rooms.point(rooms.passages[k],w.room)) or not _cross(key):
			return false
	if not _to(rooms.point(rooms.entries[door],w.room)) or not _cross(key):
		return false
	if loan and (not _try("a.return") or g.day._item(id).holder!="B-078"):
		return false
	return w.room.is_empty() and w.pos.distance_to(atlas.doors[door].landing)<0.1 and w.clear(w.pos) and not g.day.data.jail


func _initialize() -> void:
	atlas = load(Atlas.FILE)
	week = load(Life.Book.FILE)
	if not atlas.prepare() or not week.prepare(atlas):
		quit(1)
		return
	rooms = Interior.new(atlas)
	layout = Game.Area.Layout.new(atlas)
	for row: Array in CASES:
		for side in [false,true]:
			var ok := _walk(row,side)
			var c := g.context()
			print(row[0]," ",side," ",ok," ",snappedf(metres,0.1)," m ",logbook)
			if not ok:
				print("Ort ",w.room," ",w.local," ",c.door," ",c.locked," ",c.latched," ",ids()," ",g.message)
			check(ok,"Hinweg und Rückweg "+str(row[0]))
	check(_walk(CASES[1],false,true),"Werkstatt ohne Werkzeug · Leihe und Rückgabe")
	print("Amboss ",logbook," ",w.room," ",ids()," ",g.message)
	print("P46 Wege · Fehler ",failures," / ",count)
	quit(1 if failures else 0)
