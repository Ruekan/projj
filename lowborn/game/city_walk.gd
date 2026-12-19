extends RefCounted
## Unabhängig von Kamera und Sichtweite. Weltposition in Metern, Fußpunkt in Spieleinheiten.
const Atlas := preload("res://rules/city_atlas.gd")
const RADIUS := 0.30
var map: Atlas
var pos: Vector2
var layer := Atlas.GROUND
var closed: Dictionary[String,bool] = {}
var loaded := false
var minute := 480
var fraction := 0.0
var seconds_per_minute := 4
var facing := Vector2.DOWN
var foot: Vector2:
	get: return pos*Atlas.METRE


func _init(plan: Atlas) -> void:
	map = plan
	pos = plan.doors["B-001.front"].landing


func level() -> float:
	return map.height(pos)


func advance(dt: float) -> void:
	fraction += dt/seconds_per_minute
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
	if not Atlas.LIMIT.has_point(p) or _water(p):
		return false
	for id in map.wells:
		if p.distance_squared_to(map.wells[id])<1.96:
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
	var speed := 34.0 if sneak else (102.0 if sprint else 66.0)
	var offset := facing*dt*speed*(0.68 if loaded else 1.0)/Atlas.METRE
	var start := pos
	var count := maxi(1,ceili(offset.length()/0.16))
	var step := offset/count
	for i in range(count):
		if clear(pos+step):
			pos += step
		else:
			for slide: Vector2 in [Vector2(step.x,0),Vector2(0,step.y)]:
				if not slide.is_zero_approx() and clear(pos+slide):
					pos += slide
	return pos.distance_to(start)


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
