extends RefCounted
## Unabhängig von Kamera und Sichtweite. Weltposition in Metern, Fußpunkt in Spieleinheiten.
const SimClock := preload("res://game/sim_clock.gd")
const Atlas := preload("res://rules/city_atlas.gd")
const Interiors := preload("res://rules/city_interiors.gd")
const RADIUS := 0.30
var street_blocked: Callable
var map: Atlas
var book: Interiors
var latched: Dictionary[String,bool] = {}
var inspection_key := false
var room := ""
var local := Vector2.ZERO
var entry := ""
var pos: Vector2
var layer := Atlas.GROUND
var closed: Dictionary[String,bool] = {}
var loaded := false
var minute := 480
var fraction := 0.0
var seconds_per_minute := SimClock.PACE
var fast := false
var facing := Vector2.DOWN
var foot: Vector2:
	get: return current()*Atlas.METRE


func _init(plan: Atlas,registry: Interiors = null) -> void:
	map = plan
	book = registry if registry else Interiors.new(map)
	latched = book.initial.duplicate()
	pos = plan.doors["B-001.front"].landing


func threshold() -> Interiors.Passage:
	if room:
		return book.near(room,local)
	if layer!=Atlas.GROUND:
		return null
	var door := door_near(pos)
	return book.entries.get(door.id) if door else null


func target(p: Interiors.Passage) -> String:
	var id := book.other(p,room)
	if not id:
		return "Draußen · "+map.doors[p.entrance].kind
	return book.rooms[id].title


func allowed(p: Interiors.Passage) -> bool:
	if not p or (room and p.id not in book.rooms[room].passages):
		return false
	if not room and (p.entrance.is_empty() or layer!=Atlas.GROUND):
		return false
	if not room and loaded and map.doors[p.entrance].kind=="Balkon":
		return false
	return not latched.get(p.id,false) or inspection_key or (p.free_from_b if room==p.b else p.free_from_a)


func toggle() -> bool:
	var p := threshold()
	if not p or not latched.has(p.id) or room!=p.b:
		return false
	latched[p.id] = not latched[p.id]
	return true


func cross() -> bool:
	var p := threshold()
	if not allowed(p):
		return false
	var dest := book.other(p,room)
	var at := book.point(p,dest)
	if dest:
		if not book.clear(dest,at):
			return false
		if room.is_empty():
			entry = p.entrance
			pos = map.doors[entry].landing
		local = at
		facing = at.direction_to(Vector2(book.rooms[dest].size)/32)
	else:
		if not clear(at):
			return false
		pos = at
		entry = ""
		local = Vector2.ZERO
		facing = map.doors[p.entrance].normal
	room = dest
	return true


func _inside(step: Vector2) -> void:
	if book.clear(room,local+step):
		local += step
	else:
		for slide: Vector2 in [Vector2(step.x,0),Vector2(0,step.y)]:
			if book.clear(room,local+slide):
				local += slide


func current() -> Vector2:
	return local if room else pos


func ramp_height(p: Vector2,g: Atlas.Gate) -> float:
	var t := g.base.distance_to(p)/g.base.distance_to(g.top)
	return lerpf(map.height(g.base)+0.1,map.height(g.top)+Atlas.DECK,t)


func level() -> float:
	if room:
		return book.rooms[room].level*Interiors.HEIGHT
	if layer==Atlas.WALL:
		return map.height(pos)+Atlas.DECK
	if layer in map.gates:
		return ramp_height(pos,map.gates[layer])
	for r in map.bridges:
		if Atlas.nearest(pos,r.line[0],r.line[-1]).distance_to(pos)<2.6:
			return map.height(pos)+0.18
	return map.height(pos)


func ramp_near() -> String:
	if room:
		return ""
	for id: String in Atlas.GATES:
		var g := map.gates[id]
		if layer==Atlas.GROUND and pos.distance_to(g.base)<2.2:
			return id
		if layer==Atlas.WALL and pos.distance_to(g.top)<2.0:
			return id
	return ""


func enter_ramp() -> bool:
	var id := ramp_near()
	if id.is_empty():
		return false
	var g := map.gates[id]
	pos = g.base if layer==Atlas.GROUND else g.top
	layer = id
	return true


func on_wall(p: Vector2) -> bool:
	for seg in map.tile(Atlas.cell(p)).barriers:
		if not seg.court and Atlas.nearest(p,seg.a,seg.b).distance_squared_to(p)<=0.93*0.93:
			return true
	return false


func _stride(step: Vector2) -> void:
	if layer in map.gates:
		var g := map.gates[layer]
		var along := g.base.direction_to(g.top)
		var d := step.dot(along)
		if absf(d)<step.length()*0.10:
			return
		var progress := (pos-g.base).dot(along)+d
		if progress>=g.top.distance_to(g.base):
			pos = g.top
			layer = Atlas.WALL
		elif progress<=0.0:
			pos = g.base
			layer = Atlas.GROUND
		else:
			pos = g.base+along*progress
		return
	if layer==Atlas.WALL:
		if on_wall(pos+step):
			pos += step
			return
		var best := Vector2.ZERO
		for seg in map.tile(Atlas.cell(pos)).barriers:
			if seg.court or Atlas.nearest(pos,seg.a,seg.b).distance_to(pos)>1.1:
				continue
			var slide := step.project(seg.b-seg.a)
			if slide.length_squared()>best.length_squared() and on_wall(pos+slide):
				best = slide
		pos += best
		return
	if clear(pos+step):
		pos += step
	else:
		for slide: Vector2 in [Vector2(step.x,0),Vector2(0,step.y)]:
			if not slide.is_zero_approx() and clear(pos+slide):
				pos += slide


func advance(dt: float) -> void:
	fraction += SimClock.minutes(dt,seconds_per_minute,fast)
	var delta := floori(fraction)
	minute += delta
	fraction -= delta


func door_near(p: Vector2) -> Atlas.Door:
	var result: Atlas.Door
	var best := 2.15
	for door in map.tile(Atlas.cell(p)).doors:
		var gap := door.at.distance_to(p)
		if gap<best and door.normal.dot(p-door.at)>0.1:
			best = gap
			result = door
	return result


func _water(p: Vector2) -> bool:
	if absf(p.y-map.river_z(p.x))>7.5:
		return false
	for r in map.bridges:
		if not closed.has(r.id) and Atlas.nearest(p,r.line[0],r.line[-1]).distance_to(p)<2.35:
			return false
	return true


func _gate(p: Vector2, royal: bool) -> bool:
	for g in map.gates.values():
		var gate: Atlas.Gate = g
		if royal==gate.edge.is_empty() or closed.has(gate.edge):
			continue
		var d := p-gate.at
		if absf(d.dot(gate.along))<2.6 and absf(d.dot(gate.inside))<3:
			return true
	return false


func clear(p: Vector2) -> bool:
	if street_blocked.is_valid() and street_blocked.call(p):
		return false
	if not Atlas.LIMIT.has_point(p) or _water(p):
		return false
	for id in map.wells:
		if p.distance_squared_to(map.wells[id])<1.96:
			return false
	for id: String in Atlas.GATES:
		var g := map.gates[id]
		# Aufgang und massive Turmsockel sind keine Abkürzungen unter der Mauer.
		if Atlas.nearest(p,g.base.lerp(g.top,0.12),g.top).distance_to(p)<1.02:
			return false
		for side: int in [-1,1]:
			if p.distance_to(g.at+g.along*side*4.2-g.inside*2.65)<1.72:
				return false
	var tile := map.tile(Atlas.cell(p))
	for seg in tile.barriers:
		if Atlas.nearest(p,seg.a,seg.b).distance_squared_to(p)<2.25 and not _gate(p,seg.court):
			return false
	for h in tile.houses:
		if p.distance_squared_to(h.centre)>1600:
			continue
		if Geometry2D.is_point_in_polygon(p,h.shape):
			return false
		for i in range(4):
			if Atlas.nearest(p,h.shape[i-1],h.shape[i]).distance_squared_to(p)<RADIUS*RADIUS:
				return false
	return true


func walk(direction: Vector2, dt: float, sneak := false, sprint := false) -> float:
	if direction.is_zero_approx():
		return 0
	facing = direction.normalized()
	var speed := SimClock.pace(sneak,sprint)
	var offset := facing*dt*speed*(SimClock.LOAD_FACTOR if loaded else 1.0)/Atlas.METRE
	var start := current()
	var count := maxi(1,ceili(offset.length()/0.16))
	var step := offset/count
	for i in range(count):
		if room:
			_inside(step)
		else:
			_stride(step)
	return current().distance_to(start)


func route(start: String, end: String, court := false) -> PackedStringArray:
	# Positive Längen, reproduzierbare Gleichstände durch die sortierte Knotenfolge.
	var cost := {start:0.0}
	var prev := {}
	var open: Array[String] = [start]
	while not open.is_empty():
		var here := open[0]
		for k in open:
			if cost[k]<cost[here] or (cost[k]==cost[here] and k<here):
				here = k
		open.erase(here)
		if here==end:
			var path := PackedStringArray([here])
			while here!=start:
				here = prev[here]
				path.insert(0,here)
			return path
		for id: String in map.links[here]:
			var r := map.roads[id]
			if closed.has(id) or (r.court and not court):
				continue
			var other := r.b if r.a==here else r.a
			var distance := float(cost[here])+r.length
			if distance<cost.get(other,INF):
				cost[other] = distance
				prev[other] = here
				if other not in open:
					open.append(other)
	return PackedStringArray()
