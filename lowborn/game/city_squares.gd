extends RefCounted
## Lokale Standplätze und Blickziele. Für den Kalender bleibt der Ortsanker gültig.
const Life := preload("res://game/city_life.gd")
const Walk := Life.Walk
const Layout := preload("res://rules/tour_frontages.gd")
const Atlas := Life.Book.Atlas
const ANGLE := 2.39996323

class Spot:
	var pos: Vector2
	var face: Vector2
	var counter := false

class Square:
	var center: Vector2
	var sites: Array[Spot] = []
	var counters := 0
	var tried := 0
	var lanes: Array[Vector2] = []
	var room := ""

var squares: Dictionary[String,Square] = {}
var taken: Dictionary[Spot,bool] = {}
var layout: Layout


func _offer(s: Square,w: Walk,p: Vector2,look: Vector2,gap: float,trade := false) -> bool:
	for site in s.sites:
		if p.distance_squared_to(site.pos)<gap*gap:
			return false
	if s.room:
		if not w.book.clear(s.room,p) or w.book.near(s.room,p):
			return false
	else:
		if not w.clear(p) or w.door_near(p):
			return false
		# Der Weg zum Treffpunkt muss vom Straßenknoten aus begehbar sein.
		for prop: Layout.Piece in layout.buckets.get(Atlas.cell(s.center),[]):
			if prop.crosses(s.center,p,0.31):
				return false
		for well in w.map.wells.values():
			if Atlas.nearest(well,p,s.center).distance_squared_to(well)<2.13:
				return false
		var steps := ceili(s.center.distance_to(p)/1.15)
		for j in range(1,steps):
			if not w.clear(s.center.lerp(p,float(j)/steps)):
				return false
	var stop := Spot.new()
	stop.pos = p
	stop.face = p.direction_to(look)
	stop.counter = trade
	if trade:
		s.counters += 1
	s.sites.append(stop)
	return true


func _square(w: Walk,key: String) -> Square:
	var s := Square.new()
	if w.room:
		s.room = w.room
		s.center = w.book.bounds[w.room].get_center()
		for offset: Vector2 in [Vector2(1.38,0),Vector2(0,1.32),Vector2(-1.43,0),Vector2(0,-1.34)]:
			_offer(s,w,s.center+offset,s.center,1.04)
		return s
	s.center = w.map.points[key]
	for road: String in w.map.links[key]:
		var edge := w.map.roads[road]
		if edge.kind in ["Achse","Gasse"]:
			s.lanes.append(edge.line[1] if edge.a==key else edge.line[-2])
	for item in layout.pieces:
		if item.center.distance_squared_to(s.center)>15*15 or item.kind not in ["stand","laden","wagen","stapel"]:
			continue
		var front := item.center+item.out*(item.half.y+0.9)
		for side: float in [-0.86,0.86]:
			var p := front+item.side*side
			_offer(s,w,p,item.center,1.6,true)
	if w.map.wells.has(key):
		var mid := w.map.wells[key]
		for angle: float in [0.52,2.1,3.54,5.25]:
			_offer(s,w,mid+Vector2.RIGHT.rotated(angle)*1.98,mid,1.72)
	return s


func _expand(s: Square,w: Walk,minimum: int) -> void:
	while s.sites.size()<minimum and s.tried<640:
		var j := s.tried
		s.tried += 1
		if s.room:
			var size := Vector2(w.book.rooms[s.room].size)/16.0
			var uv := Vector2(fposmod(0.39+j*0.75488,1.0),fposmod(0.16+j*0.56984,1.0))
			var indoor := Vector2(0.6,0.6)+uv*(size-Vector2(1.2,1.2))
			_offer(s,w,indoor,s.center,1.22 if j<130 else 0.9)
			continue
		var axis := Vector2.RIGHT.rotated(j*ANGLE+s.center.x*0.31)
		var dist := 3.25+fmod(j*2.813,6.6 if j<54 else (10.4 if j<210 else 13.3))
		var p := s.center+axis*dist
		var road := false
		for aim in s.lanes:
			if p.distance_squared_to(Atlas.nearest(p,s.center,aim))<3.61:
				road = true
				break
		if road and j<320:
			continue
		var pair := j%3!=1
		var tangent := axis.orthogonal().rotated(sin(j*2.03)*0.63)
		var second := p+tangent*1.93
		if _offer(s,w,p,second if pair else s.center,2.35 if j<70 else 1.65):
			if pair:
				if not _offer(s,w,second,p,1.77):
					s.sites[-1].face = -axis


func claim(w: Walk,r: Life.Resident,seed_id: int,now: float) -> Spot:
	var key := w.room if w.room else r.at
	if not squares.has(key):
		squares[key] = _square(w,key)
	var s := squares[key]
	if s.tried==0:
		_expand(s,w,8 if w.room else 25)
	if s.sites.is_empty():
		return null
	var buying := r.action() in ["Einkauf","Markt","Stoffe prüfen","Wasser und Gespräch"]
	var work := r.action().begins_with("Dienst")
	var rounds := 0
	if not w.room and not work:
		# Stöbern, kurze Wege und längere Gespräche in individuellen Abständen.
		rounds = floori((now-r.start+seed_id%17)/(19+seed_id%23))
	var n := mini(s.sites.size(),8 if w.room else 24)
	var base := (seed_id+rounds*7)%n
	if buying and s.counters and (seed_id+rounds)%3!=0:
		base = (seed_id+rounds*3)%s.counters
	if w.room:
		if r.id==Life.LENZ:
			base = 0
		elif r.id==Life.RIKA:
			base = 1
		else:
			base = 2+seed_id%maxi(1,n-2)
	for i in range(s.sites.size()):
		# Die ersten beiden Tischplätze im Roten Tau gehören Lenz und Rika.
		var index := (base+i)%n if i<n else i
		if w.room=="b054.saal" and index<2 and r.id not in [Life.LENZ,Life.RIKA]:
			continue
		var stop := s.sites[index]
		if not taken.has(stop):
			taken[stop] = true
			return stop
	var previous := s.sites.size()
	_expand(s,w,previous+7)
	if s.sites.size()>previous:
		taken[s.sites[previous]] = true
		return s.sites[previous]
	return null
