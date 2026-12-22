extends RefCounted
## Lokale Bewegung um den Fahrplan herum. Kein zweiter Termin und kein zweiter Besitzer.
const Life := preload("res://game/city_life.gd")
const Walk := Life.Walk
const Squares := preload("res://game/city_squares.gd")
const GAP := 1.03
const HERO := 1.16
const REACH := 3.25

class Pedestrian:
	var id: String
	var number: int
	var pos: Vector2
	var aim: Vector2
	var course: Vector2
	var face := Vector2.DOWN
	var step := Vector2.ZERO
	var move := Vector2.ZERO
	var spot: Squares.Spot
	var pivot := Vector2.INF
	var travelling := false
	var speed := 0.0
	var fresh := true
	var still := 0.0
	var before: Vector2
	var partner := ""
	var chat := false
	var side := 1.0
	var yield_time := 0.0

var market := Squares.new()
var local: Dictionary[String,Pedestrian] = {}
var actors: Array[Pedestrian] = []
var bins: Dictionary[Vector2i,Array] = {}
var neighbours: Dictionary[Pedestrian,Array] = {}
var last_clock := -1000.0
var last_room := "-"
var last_walker: Walk
var last_hero := Vector2.INF
var hero := Vector2.INF
var drift := Vector2.ZERO
var through := false
var walk: Walk
var until_chat := 0.0


func _clear(p: Vector2) -> bool:
	return walk.book.clear(walk.room,p) if walk.room else walk.clear(p)


func _line(a: Vector2,b: Vector2,step := 0.28) -> bool:
	var n := maxi(1,ceili(a.distance_to(b)/step))
	for i in range(1,n+1):
		if not _clear(a.lerp(b,float(i)/n)):
			return false
	return true


func _goal(x: Pedestrian,r: Life.Resident,anchor: Vector2,now: float) -> void:
	x.chat = false
	x.travelling = r.trail!=null
	x.aim = anchor
	x.speed = 1.12+float(x.number%83)/100
	if r.trail:
		x.spot = null
		x.pivot = Vector2.INF
		var t := r.progress(now)
		var d := r.trail.sample(t-0.002).direction_to(r.trail.sample(t+0.002))
		var verge := clampf(minf(t,1.0-t)*r.trail.metres/2.5,0,1)
		var lane := anchor-d.orthogonal()*verge*(0.43+(x.number%7)*0.092)
		# Am Brunnen früh vor dem gemauerten Rand zur freien Seite einfädeln.
		for well: Vector2 in walk.map.wells.values():
			var off := lane-well
			if off.length_squared()<2.3*2.3:
				var guide := (anchor-well).slide(d).normalized()
				lane += guide*maxf(0,2.3-off.dot(guide))
		if _clear(lane):
			x.aim = lane
		x.face = d
		x.speed = clampf(r.trail.metres/maxi(1,r.due-r.start)+1.4,2.1,5.75)
	elif r.mode==Life.Mode.ENTRY:
		x.spot = null
		x.pivot = Vector2.INF
		x.face = -walk.map.doors[Life.Routes.door(r.at)].normal
	else:
		var s := market.claim(walk,r,x.number,now)
		if s:
			x.face = s.face
			x.aim = s.pos
			if not walk.room:
				var left := maxf(0,r.due-now)
				var offset := s.pos-anchor
				var distance := offset.length()
				if r.due>now and left*x.speed<distance+0.65:
					x.aim = anchor+offset.limit_length(maxf(0.0,left*x.speed-0.65))
					x.face = -offset.normalized()
			if x.spot!=s:
				x.pivot = Vector2.INF
				if not x.fresh and not walk.room and not _line(x.pos,x.aim,0.55):
					x.pivot = anchor
			x.spot = s
		x.chat = s and not s.counter and r.mode==Life.Mode.STAY and r.action() in ["Markt","Einkauf","Freizeit","Besuch","Wasser und Gespräch","Essen und Würfel","Abendessen"]
	if x.pivot!=Vector2.INF:
		if x.pos.distance_squared_to(x.pivot)<0.5 or _line(x.pos,x.aim,0.65):
			x.pivot = Vector2.INF
	x.course = x.aim if x.pivot==Vector2.INF else x.pivot


func _free(p: Vector2) -> bool:
	if p.distance_squared_to(hero)<HERO*HERO:
		return false
	for other in local.values():
		if p.distance_squared_to(other.pos)<GAP*GAP:
			return false
	return _clear(p)


func _spawn(x: Pedestrian) -> void:
	x.pos = x.aim
	if _free(x.pos):
		return
	# Beim Betreten eines Sektors auch Spieler und gerade eintreffende Personen beachten.
	for i in range(128):
		var radius := 0.96+0.50*sqrt(float(i))
		var p := x.aim+Vector2.RIGHT.rotated(i*Squares.ANGLE+x.number%43)*radius
		if _free(p) and (_line(x.aim,p,0.42) or not _clear(x.aim)):
			x.pos = p
			return


func _bin(at: Vector2) -> Vector2i:
	return Vector2i((at/REACH).floor())


func _approach(x: Pedestrian,other: Vector2,velocity: Vector2,player: bool) -> Vector2:
	var from := x.pos-other
	var v := x.move-velocity
	var t := clampf(-from.dot(v)/maxf(0.001,v.length_squared()),0,0.55)
	var offset := from+v*t
	var distance := offset.length()
	var radius := 1.46 if player else 1.23
	if distance>=radius:
		return Vector2.ZERO
	var away := offset.normalized()
	if offset.length_squared()<0.075:
		away = -v.normalized().orthogonal() if v.length_squared()>0.02 else from.normalized()
	var pressure := (1.0-distance/radius)*(1.0-t*0.9)
	return away*pressure*(5.2 if player else 3.85)


func _propose(x: Pedestrian,dt: float) -> void:
	var push := Vector2.ZERO
	if x.pos.distance_squared_to(hero)<14.0:
		push = _approach(x,hero,drift,true)
	if not x.move.is_zero_approx() or (through and not x.travelling):
		for y: Pedestrian in neighbours[x]:
			if y!=x and x.pos.distance_squared_to(y.pos)<REACH*REACH:
				if not x.travelling and y.travelling:
					var part := _approach(x,y.pos,y.move,false)
					if not part.is_zero_approx():
						x.yield_time = 0.55
						push += part*1.6
				elif not x.move.is_zero_approx():
					push += _approach(x,y.pos,y.move,false)*(0.35 if x.travelling and not y.travelling else 1.0)
	var wish := x.move if x.yield_time<=0.0 or x.travelling else Vector2.ZERO
	x.step = (wish+push).limit_length(maxf(2.4,x.speed))*dt
	x.yield_time = maxf(0,x.yield_time-dt)


func _keep_clear(x: Pedestrian,other: Vector2,minimum: float,share: float) -> Vector2:
	var d := x.pos+x.step-other
	var n := d.length_squared()
	if n>=minimum*minimum:
		return Vector2.ZERO
	var axis := d.normalized() if n>0.00001 else Vector2.RIGHT.rotated(x.number%13)
	return axis*((minimum-sqrt(n))*share)


func _separate() -> void:
	for x in actors:
		if x.pos.distance_squared_to(hero)<9:
			x.step += _keep_clear(x,hero,HERO,1.0)
		if x.step.is_zero_approx():
			continue
		for y: Pedestrian in neighbours[x]:
			if y==x or x.pos.distance_squared_to(y.pos)>9:
				continue
			var share := 0.5 if not y.step.is_zero_approx() else 1.0
			if x.travelling!=y.travelling:
				share = 0.18 if x.travelling else 0.82
			var shift := _keep_clear(x,y.pos+y.step,GAP,1.0)
			x.step += shift*share
			y.step -= shift*(1.0-share)


func _fits(x: Pedestrian,step: Vector2) -> bool:
	var p := x.pos+step
	for y: Pedestrian in neighbours[x]:
		if y!=x and p.distance_squared_to(y.pos)<0.92*0.92:
			return false
	if p.distance_squared_to(hero)<0.98*0.98 and p.distance_squared_to(hero)<x.pos.distance_squared_to(hero):
		return false
	return _line(x.pos,p)


func _apply(x: Pedestrian,dt: float) -> void:
	if x.step.length_squared()<0.000001:
		x.step = Vector2.ZERO
		x.still += dt
		return
	# Schmale Gassen und Türstöcke nur mit tatsächlich freien Zwischenschritten passieren.
	var step := x.step.limit_length(maxf(x.speed,5.8)*dt)
	if not _fits(x,step):
		var slide := Vector2.ZERO
		for angle: float in [0.55,-0.55,1.15,-1.15,1.60,-1.60,1.97,-1.97]:
			var test := step.rotated(angle*x.side)
			if _fits(x,test):
				x.side *= signf(angle)
				slide = test
				break
		step = slide
	x.pos += step
	x.step = step
	if step.length_squared()>0.000006:
		x.face = step.normalized()
		x.still = 0
	else:
		x.still += dt


func _social() -> void:
	# Freie Gesprächspaare bilden, nur mit Sichtkontakt und nie über Tische oder Wände.
	for x in actors:
		x.partner = ""
	for x in actors:
		if not x.chat or x.partner or x.still<0.6:
			continue
		var candidate: Pedestrian
		var best := 2.75*2.75
		for other in actors:
			if other==x or not other.chat or other.partner or other.still<0.6:
				continue
			var d := x.pos.distance_squared_to(other.pos)
			if d<best and d>1.3 and _line(x.pos,other.pos,0.46):
				if x.face.dot(x.pos.direction_to(other.pos))>=-0.1:
					candidate = other
					best = d
		if candidate:
			x.partner = candidate.id
			candidate.partner = x.id


func advance(life: Life,ids: Array[String],origins: Dictionary[String,Vector2],dt: float) -> void:
	walk = life.walker
	var now := life.now()
	var elapsed := now-last_clock
	var reset := walk!=last_walker or walk.room!=last_room or elapsed<0 or elapsed>0.85
	hero = walk.current() if walk.room or walk.layer==Life.Book.Atlas.GROUND else Vector2.INF
	var delta := dt if reset or elapsed<=0.0 else elapsed
	var steps := maxi(1,ceili(delta/0.055))
	drift = Vector2.ZERO
	if not reset and hero.is_finite() and last_hero.is_finite() and hero.distance_squared_to(last_hero)<0.8:
		drift = (hero-last_hero)/maxf(delta,0.001)
	last_clock = now
	last_walker = walk
	last_room = walk.room
	last_hero = hero
	if reset:
		local.clear()
		until_chat = 0
	through = false
	market.taken.clear()
	actors.clear()
	for id: String in local.keys():
		if not origins.has(id):
			local.erase(id)
	# Die Auswahl folgt der Sichtpriorität, die Platzvergabe der stabilen ID.
	for id in ids:
		var x: Pedestrian = local.get(id)
		if not x:
			x = Pedestrian.new()
			x.id = id
			x.number = (id+"~Schritt").hash()
		else:
			x.fresh = false
		_goal(x,life.residents[id],origins[id],now)
		through = through or x.travelling
		if x.fresh:
			_spawn(x)
			local[id] = x
		x.before = x.pos
		actors.append(x)
	# Die Uhr läuft im Zeitraffer zwölfmal schneller. Auch dann kleine, begrenzte Schritte.
	for i in range(steps):
		if last_hero.is_finite():
			hero = last_hero-drift*(delta*float(steps-i-1)/steps)
		_step(delta/steps)
	until_chat -= delta
	if until_chat<=0.0:
		_social()
		until_chat = 0.67
	for x in actors:
		x.step = x.pos-x.before
		if x.partner:
			var partner: Pedestrian = local.get(x.partner)
			if not partner or not x.chat or not partner.chat or x.still<0.5 or partner.still<0.5:
				x.partner = ""
			else:
				x.face = x.pos.direction_to(partner.pos)


func _step(delta: float) -> void:
	bins.clear()
	for x in actors:
		var key := _bin(x.pos)
		if not bins.has(key):
			bins[key] = []
		bins[key].append(x)
	for x in actors:
		x.move = ((x.course-x.pos)/delta).limit_length(x.speed)
		if x.move.length_squared()<0.0004:
			x.move = Vector2.ZERO
	# Innerhalb desselben Schritts dieselben Nachbarn in derselben Reihenfolge
	# verwenden, auch beim zweiten Trennen und allen Versuchen auszuweichen.
	neighbours.clear()
	for x in actors:
		var close: Array[Pedestrian] = []
		var at := _bin(x.pos)
		for a in range(-1,2):
			for b in range(-1,2):
				var cell := at+Vector2i(a,b)
				if bins.has(cell):
					for y: Pedestrian in bins[cell]:
						if x!=y and x.pos.distance_squared_to(y.pos)<=REACH*REACH:
							close.append(y)
		neighbours[x] = close
	for x in actors:
		_propose(x,delta)
	_separate()
	_separate()
	for x in actors:
		_apply(x,delta)
