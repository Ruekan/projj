extends RefCounted
## Lokale Anbauten im Spaziergang. Die Planachsen, Straßen, Rampen und Türseiten bleiben frei.
const Atlas := preload("res://rules/city_atlas.gd")

class Piece:
	var kind: String
	var tag: int
	var center: Vector2
	var out: Vector2
	var side: Vector2
	var half: Vector2
	var bounds: Rect2

	func local(p: Vector2) -> Vector2:
		var offset := p-center
		return Vector2(offset.dot(side),offset.dot(out))

	func covers(p: Vector2,pad: float) -> bool:
		var d := local(p).abs()-half
		return d.x<pad and d.y<pad

	func crosses(a: Vector2,b: Vector2,pad: float) -> bool:
		var u := local(a)
		var v := local(b)
		var mid := (u+v)*0.5
		var span := (v-u)*0.5
		var limit := half+Vector2.ONE*pad
		if absf(mid.x)>limit.x+absf(span.x) or absf(mid.y)>limit.y+absf(span.y):
			return false
		return absf(mid.cross(span))<=limit.dot(span.orthogonal().abs())

var plan: Atlas
var pieces: Array[Piece] = []
var buckets: Dictionary[Vector2i,Array] = {}
var counts: Dictionary[String,int] = {}


func _free(item: Piece) -> bool:
	var p := item.center
	var cell := Atlas.cell(p)
	var tile := plan.tile(cell)
	for house in tile.houses:
		if Geometry2D.is_point_in_polygon(p,house.shape):
			return false
		for i in range(4):
			if item.crosses(house.shape[i-1],house.shape[i],0.035):
				return false
	for d in tile.doors:
		if item.covers(d.landing,1.05) or item.covers(d.at,1.0):
			return false
	for road in tile.ways:
		var space := 2.92 if road.kind=="Achse" else (1.80 if road.kind=="Gasse" else 1.02)
		for j in range(1,road.line.size()):
			if item.crosses(road.line[j-1],road.line[j],space):
				return false
	for seg in tile.barriers:
		if item.crosses(seg.a,seg.b,1.9):
			return false
	for key in plan.gates:
		var g := plan.gates[key]
		if g.at.distance_to(p)<11 or item.crosses(g.base,g.top,3.8):
			return false
	for key in plan.wells:
		if item.covers(plan.wells[key],2.65):
			return false
	if absf(p.y-plan.river_z(p.x))<9.0+item.half.length():
		return false
	for other: Piece in buckets.get(cell,[]):
		if other.bounds.intersects(item.bounds):
			return false
	return true


func _place(kind: String,tag: int,center: Vector2,out: Vector2,w: float,d: float) -> bool:
	var item := Piece.new()
	item.kind = kind
	item.tag = tag
	item.center = center
	item.out = out
	item.side = out.orthogonal()
	item.half = Vector2(w,d)*0.5
	var extent := item.side.abs()*w*0.5+out.abs()*d*0.5
	item.bounds = Rect2(center-extent,extent*2).grow(0.13)
	if not _free(item):
		return false
	for cell in Atlas.cells([item.bounds.position,item.bounds.end],6.0):
		if not buckets.has(cell):
			buckets[cell] = []
		buckets[cell].append(item)
	pieces.append(item)
	counts[kind] = counts.get(kind,0)+1
	return true


func blocked(p: Vector2) -> bool:
	var k := Atlas.cell(p)
	if buckets.has(k):
		for item: Piece in buckets[k]:
			if item.covers(p,0.27):
				return true
	return false


func _front(h: Atlas.Building) -> void:
	var num := h.id.right(3).to_int()
	var door := h.doors[0]
	var out := door.normal
	var axis := out.orthogonal()
	var width := 0.0
	for i in range(4):
		var a := h.shape[i-1]
		var b := h.shape[i]
		if Atlas.nearest(door.at,a,b).distance_to(door.at)<0.04:
			width = a.distance_to(b)
	var w := clampf(width*0.5-1.55,1.2,5.25)
	for side: int in [-1,1]:
		var tag := 7*num+side
		var base := door.at+axis*side*(1.34+w*0.5)
		var kind := "laden"
		match h.district:
			"arm": kind = "anbau" if side<0 or num%3==0 else "schauer"
			"markt": kind = "laden" if side>0 else "schauer"
			"handel": kind = "stapel" if side<0 else "schauer"
			"handwerk":
				kind = "schauer"
				if side>0:
					match h.title:
						"Hannos Schmiede","Hufschmiede","Kupferhof": kind = "esse"
						"Wagnerei": kind = "wagen"
						"Holzhof","Drechslerei","Schreinerei": kind = "holz"
						"Schneiderei","Töpferei","Riemerei","Sattlerei": kind = "laden"
						_: kind = "stapel"
			"burger":
				kind = "baum" if side<0 else "garten"
				if side>0 and h.title in ["Webstube","Kerzenküche","Leinenstube","Schankgarten"]:
					kind = "laden"
			"reich": kind = "baum" if side<0 else "garten"
			"amt","burg": kind = "banner" if side>0 else "stapel"
		if num in [21,110,158,173,174]:
			continue
		if kind=="baum":
			_place(kind,tag,base+out*3.48,out,0.78,0.78)
		elif kind=="wagen":
			_place(kind,tag,base+out*1.72,out,3.0,1.65)
		elif kind=="holz":
			_place(kind,tag,base+out*0.88,out,2.1,1.32)
		elif kind=="garten":
			_place(kind,tag,base+out*1.1,out,2.64,1.45)
		elif kind=="banner":
			_place(kind,tag,base+out*1.65,out,0.66,0.66)
		else:
			var size := w if kind!="stapel" else minf(w,2.7)
			var depth := 2.25
			if kind=="anbau":
				depth = 5.3
			elif kind in ["esse","schauer"]:
				depth = 3.75
			for i in range(5):
				if _place(kind,tag,base+out*(0.14+depth*0.5),out,size,depth):
					break
				depth -= 0.86
				if depth<1.10:
					break
	# Waren, Brennholz oder Gärten vor den rückwärtigen Mauern.
	for j in range(4):
		var a := h.shape[j-1]
		var b := h.shape[j]
		var dir := a.direction_to(b).orthogonal()
		if dir.dot(a-h.centre)<0:
			dir *= -1
		if dir.dot(out)>0.92:
			continue
		var tag := num*11+j
		var at := a.lerp(b,0.23 if tag%2 else 0.77)
		var kind := "holz" if tag%2 else "stapel"
		if h.district in ["burger","reich"] or tag%6==1:
			kind = "garten"
		_place(kind,tag,at+dir*0.86,dir,2.35,1.32)


func _square(k: String) -> void:
	var origin := plan.points[k]
	var size := 3 if k=="33" else 2
	for x: int in [-1,1]:
		for z: int in [-1,1]:
			for i in range(size):
				var tag := int(k)+x*9+z+i
				var p := origin+Vector2(x*(5.3+i*4.4),z*(5.2+posmod(tag,4)*0.54))
				var dir := Vector2(0,-z).rotated(sin(tag*5.0)*0.15)
				if k in ["33","34"]:
					_place("stand",tag,p,dir,3.7,2.3)
				elif k=="54":
					_place("stapel",tag,p,dir,2.4,1.4)
				elif i==0:
					_place("baum" if k!="81" else "banner",tag,p,dir,0.82,0.82)


func _ways() -> void:
	for r: Atlas.Road in plan.roads.values():
		if r.kind not in ["Achse","Gasse"]:
			continue
		var a := r.line[0]
		var b := r.line[-1]
		var axis := a.direction_to(b)
		for j in range(1,6):
			var tag := int(r.a)*31+int(r.b)*17+j
			var dir := axis.orthogonal()*(1.0 if tag%2 else -1.0)
			var lane := 3.85 if r.kind=="Achse" else 2.72
			var p := a.lerp(b,j/6.0)
			if j==2 or j==5:
				_place("licht",tag,p+dir*lane,-dir,0.42,0.42)
			var d := (tag*7)%11
			if d<4:
				_place("baum",tag,p+dir*(lane+1.6),-dir,0.8,0.8)
			elif d==5:
				_place("wagen",tag,p+dir*(lane+1.1),-dir,3.0,1.65)
			elif d>7:
				_place("stapel",tag,p+dir*(lane+0.58),-dir,1.95,1.15)


func _init(atlas: Atlas) -> void:
	plan = atlas
	for key: String in ["33","34","54","16","12","47","81"]:
		_square(key)
	for house: Atlas.Building in plan.houses.values():
		_front(house)
	_ways()
