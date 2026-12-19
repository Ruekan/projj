extends Resource
## Statischer K04-Meterplan. XZ wird in Metern gerechnet, 16 Spieleinheiten je Meter.
const FILE := "res://rules/aschenfurt.tres"
const METRE := 16.0
const SECTOR := 64
const GROUND := "street"
const WALL := "wall"
const DECK := 4.8
const GATES := {"west":"03","east":"93","south":"48"}
const POSTERNS := {"61":"71","72":"71"}
const LIMIT := Rect2(-10,-20,608,508)

@export var source: Dictionary

class Door:
	var id: String
	var kind: String
	var at: Vector2
	var normal: Vector2
	var landing: Vector2
	var house: String

class Building:
	var id: String
	var title: String
	var district: String
	var block: String
	var access: String
	var floors: int
	var cellar: bool
	var shape: PackedVector2Array
	var lot: PackedVector2Array
	var centre: Vector2
	var doors: Array[Door] = []

class Road:
	var id: String
	var a: String
	var b: String
	var kind: String
	var court: bool
	var line: PackedVector2Array
	var length: float

class Barrier:
	var a: Vector2
	var b: Vector2
	var court: bool

class Gate:
	var at: Vector2
	var along: Vector2
	var inside: Vector2
	var id: String
	var edge: String
	var base: Vector2
	var top: Vector2

class Sector:
	var houses: Array[Building] = []
	var ways: Array[Road] = []
	var barriers: Array[Barrier] = []
	var doors: Array[Door] = []

var houses: Dictionary[String,Building] = {}
var doors: Dictionary[String,Door] = {}
var roads: Dictionary[String,Road] = {}
var points: Dictionary[String,Vector2] = {}
var names: Dictionary[String,String] = {}
var colours: Dictionary[String,Color] = {}
var tiles: Dictionary[Vector2i,Sector] = {}
var gates: Dictionary[String,Gate] = {}
var barriers: Array[Barrier] = []
var bridges: Array[Road] = []
var river: PackedVector2Array
var wall: PackedVector2Array
var court: PackedVector2Array
var levels: Dictionary[Vector2,float] = {}
var grid: Dictionary[Vector2i,float] = {}
var links: Dictionary = {}
var wells: Dictionary[String,Vector2] = {}
var problem := ""


static func cell(p: Vector2) -> Vector2i:
	return Vector2i((p/SECTOR).floor())


static func vec(pair: Array) -> Vector2:
	return Vector2(pair[0],pair[1])


static func polygon(rows: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for row: Array in rows:
		result.append(vec(row))
	return result


static func nearest(p: Vector2, a: Vector2, b: Vector2) -> Vector2:
	return Geometry2D.get_closest_point_to_segment(p,a,b)


static func cells(shape: PackedVector2Array, margin: float) -> Array[Vector2i]:
	var box := Rect2(shape[0],Vector2.ZERO)
	for p in shape:
		box = box.expand(p)
	var start := cell(box.position-Vector2.ONE*margin)
	var end := cell(box.end+Vector2.ONE*margin)
	var result: Array[Vector2i] = []
	for x in range(start.x,end.x+1):
		for z in range(start.y,end.y+1):
			result.append(Vector2i(x,z))
	return result


func tile(id: Vector2i) -> Sector:
	if not tiles.has(id):
		tiles[id] = Sector.new()
	return tiles[id]


func _building(row: Dictionary) -> void:
	var h := Building.new()
	h.id = row.id
	h.district = row.district
	h.title = row.use
	h.block = row.block
	h.access = row.access
	h.floors = row.floors
	h.cellar = row.cellar
	h.shape = polygon(row.footprint)
	h.lot = polygon(row.parcel)
	for v in h.shape:
		h.centre += v*0.25
	houses[h.id] = h
	for key in cells(h.shape,3):
		tile(key).houses.append(h)
	for entry: Dictionary in row.entrances:
		var door := Door.new()
		door.id = entry.id
		door.at = vec(entry.at)
		door.kind = entry.kind
		door.house = h.id
		var distance := INF
		for i in range(4):
			var a := h.shape[i]
			var b := h.shape[(i+1)%4]
			var gap := nearest(door.at,a,b).distance_to(door.at)
			if gap<distance:
				distance = gap
				door.normal = (b-a).orthogonal().normalized()
				if door.normal.dot(door.at-h.centre)<0:
					door.normal *= -1
		door.landing = door.at+door.normal*0.92
		h.doors.append(door)
		doors[door.id] = door
		for key in cells([door.at],4):
			tile(key).doors.append(door)


func _road(row: Dictionary) -> bool:
	var r := Road.new()
	r.id = row.id
	r.a = row.a
	r.b = row.b
	r.kind = row.kind
	r.court = row.right=="Hof"
	r.length = row.m
	if not points.has(r.a) or not points.has(r.b) or roads.has(r.id):
		problem = "edges/"+r.id
		return false
	r.line = polygon(row.via)
	r.line.insert(0,points[r.a])
	r.line.append(points[r.b])
	roads[r.id] = r
	links[r.a].append(r.id)
	links[r.b].append(r.id)
	if r.kind=="Brücke":
		bridges.append(r)
	for key in cells(r.line,5):
		tile(key).ways.append(r)
	return true


func _barrier(a: Vector2,b: Vector2,royal: bool) -> void:
	var seg := Barrier.new()
	seg.a = a
	seg.b = b
	seg.court = royal
	barriers.append(seg)
	for key in cells([a,b],5):
		tile(key).barriers.append(seg)


func _walls() -> void:
	for i in range(wall.size()):
		_barrier(wall[i],wall[(i+1)%wall.size()],false)
	for key: String in GATES:
		var gate := Gate.new()
		gate.id = key
		var p := points[GATES[key]]
		var dist := INF
		for seg in barriers:
			var at := seg.a
			if at.distance_to(p)<dist:
				dist = at.distance_to(p)
				gate.at = at
				gate.along = seg.a.direction_to(seg.b)
				gate.inside = -gate.along.orthogonal()
		gate.top = gate.at+gate.along*7
		gate.base = gate.at+gate.along*20+gate.inside*5.7
		gates[key] = gate
	# Der Westrand und der Südrand der Burg liegen auf öffentlichen Straßen.
	# Die Sperre steht hinter dem Straßenrand. Norden und Osten nutzen den Außenring.
	var boundary := PackedVector2Array([points["60"]+Vector2(4,-10),points["61"]+Vector2(4,0),
		points["62"]+Vector2(4,-4),points["72"]+Vector2(0,-4),points["82"]+Vector2(0,-4),
		points["92"]+Vector2(13,-4)])
	for i in range(boundary.size()-1):
		_barrier(boundary[i],boundary[i+1],true)
	for key: String in POSTERNS:
		var gate := Gate.new()
		gate.at = boundary[1 if key=="61" else 3]
		gate.inside = Vector2.RIGHT if key=="61" else Vector2.UP
		gate.along = gate.inside.orthogonal()
		gate.id = key
		gate.edge = "61.71" if key=="61" else "71.72"
		gates[key] = gate


func prepare() -> bool:
	if not points.is_empty():
		return problem.is_empty()
	if source.get("catalog")!=1 or source.get("schema")!=2 or source.city.id!="stadt.ashenfurt":
		problem = "catalog"
		return false
	for key: String in source.nodes:
		points[key] = vec(source.nodes[key])
		links[key] = PackedStringArray()
	for row: Dictionary in source.districts:
		names[row.id] = row.name
		colours[row.id] = Color(row.color)
	for key: String in source.heights:
		levels[points[key]] = source.heights[key]
	river = polygon(source.river)
	wall = polygon(source.wall)
	court = polygon(source.castle)
	for row: Dictionary in source.buildings:
		_building(row)
	for row: Dictionary in source.edges:
		if not _road(row):
			return false
	_walls()
	for key: String in ["33","16","47","12","81"]:
		wells[key] = points[key]+Vector2(2.7,2.7)
	return true


func river_z(x: float) -> float:
	for i in range(1,river.size()):
		var end := river[i]
		var start := river[i-1]
		if x<end.x:
			return lerpf(start.y,end.y,clampf((x-start.x)/(end.x-start.x),0.0,1.0))
	return river[-1].y


func _sample(c: Vector2i) -> float:
	if grid.has(c):
		return grid[c]
	var p := Vector2(c)*4
	var total := 0.0
	var weight := 0.0
	for anchor in levels:
		var w := 1.0/maxf(0.001,p.distance_squared_to(anchor))
		total += levels[anchor]*w*w
		weight += w*w
	var bank := smoothstep(5.5,17.0,absf(p.y-river_z(p.x)))
	grid[c] = lerpf(1.7,total/weight,bank)
	return grid[c]


func height(p: Vector2) -> float:
	var c := Vector2i((p/4).floor())
	var t := p/4-Vector2(c)
	return lerpf(lerpf(_sample(c),_sample(c+Vector2i.RIGHT),t.x),
		lerpf(_sample(c+Vector2i.DOWN),_sample(c+Vector2i.ONE),t.x),t.y)


func district(p: Vector2) -> String:
	for id in gates:
		var gate := gates[id]
		if gate.at.distance_to(p)<9.0:
			return {"west":"Westtor","east":"Osttor","south":"Südtor","72":"Kronfeste · Stalltor","61":"Kronfeste · Lieferpforte"}[id]
	var closest := INF
	var id := ""
	for h in tile(cell(p)).houses:
		var d := p.distance_squared_to(h.centre)
		if d<closest:
			closest = d
			id = h.district
	return names.get(id,"Vorland")
