extends RefCounted
## One observer. Noise only gives a place, never an identity.
const Travel := preload("res://game/travel.gd")
const Map := Travel.Map
var t: Travel
var asleep := false
var search := 0.0
var heard := Vector2.ZERO
var last_seen := Vector2.ZERO
var last_room := ""
var exposure := 0.0
var in_sight := false
var recognized := false
var event := ""
var event_left := 0.0
var witnessed := ""
var witnessed_at := -1
var witnessed_room := ""
var noise := 0.0
var path := PackedVector2Array()
var grid := AStarGrid2D.new()
var turn := 0.0
var patrolling := false


func _init(travel: Travel) -> void:
	t = travel
	_grid()


func _grid() -> void:
	# Two rooms may have the same size but completely different furniture.
	grid.clear()
	grid.region = Rect2i(Vector2i.ZERO, Vector2i(t.map.size(t.npc_room) / 8))
	grid.cell_size = Vector2(8, 8)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for x in range(grid.region.end.x):
		for y in range(grid.region.end.y):
			if not t.map.clear(t.npc_room, Vector2(x, y) * 8):
				grid.set_point_solid(Vector2i(x, y))


func schedule(minute: int) -> void:
	search = 0
	path.clear()
	asleep = minute >= 1080 or minute < 360
	t.npc_room = Map.WORK if minute >= 720 and minute < 840 else Map.STORE
	t.npc = Vector2(224, 85) if t.npc_room == Map.WORK else Vector2(48, 72)
	t.npc_face = Vector2.RIGHT
	_grid()
	t.yield_space()
	leave()


func leave() -> void:
	exposure = 0
	in_sight = false
	recognized = false
	event_left = 0
	noise = 0


func _cell(at: Vector2) -> Vector2i:
	var cell := Vector2i((at / 8).round())
	for off: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
		if grid.region.has_point(cell + off) and not grid.is_point_solid(cell + off):
			return cell + off
	return cell


func sound(radius: float) -> bool:
	noise = radius
	var origin := t.foot
	if t.room != t.npc_room:
		var connected := false
		for id in t.map.rooms[t.npc_room].passages:
			var edge := t.map.edges[id]
			if t.room not in [edge.a, edge.b] or t.map.other(t.room, edge) != t.npc_room:
				continue
			radius -= t.foot.distance_to(t.map.anchor(t.room, edge))
			radius -= 48.0 if edge.kind == "door" else 12.0
			if patrolling and t.latched.get(edge.id,false):
				radius -= 32.0
			origin = t.map.anchor(t.npc_room, edge)
			connected = true
			break
		if not connected:
			return false
	if t.npc.distance_to(origin) > radius - (45.0 if asleep else 0.0):
		return false
	asleep = false
	heard = origin
	search = 4.5
	path = grid.get_point_path(_cell(t.npc), _cell(heard), true)
	return true


func incident(what: String, now: int) -> void:
	# Later investigation cannot turn a hidden, completed act into eyewitness evidence.
	if not in_sight:
		return
	event = what
	event_left = 1.15
	_record(now)


func _record(now: int) -> void:
	if recognized and in_sight and event_left > 0:
		witnessed = event
		witnessed_at = now
		witnessed_room = t.room
		event_left = 0


func recognition_time(darkness: float) -> float:
	return 0.18 if t.npc.distance_to(t.foot) < 35 else 0.58 + darkness * 0.9


func tick(seconds: float, now: int, darkness: float) -> void:
	noise = maxf(0, noise - seconds * 110)
	event_left = maxf(0, event_left - seconds)
	if search > 0:
		search = maxf(0, search - seconds)
		if not path.is_empty():
			var next := t.npc.move_toward(path[0], seconds * 30)
			if t.map.clear(t.npc_room, next):
				t.npc = next
			else:
				path.clear()
			if not path.is_empty() and t.npc == path[0]:
				path.remove_at(0)
		t.yield_space()
		if t.npc.distance_to(heard) > 1:
			t.npc_face = t.npc.direction_to(heard)
	elif not patrolling:
		turn += seconds
		if turn >= 4:
			turn -= 4
			t.npc_face = t.npc_face.orthogonal()
	var distance := t.npc.distance_to(t.foot)
	in_sight = not asleep and t.room == t.npc_room and distance < 145 \
		and (distance < 19 or t.npc_face.dot(t.npc.direction_to(t.foot)) > 0.52) \
		and t.map.visible(t.room, t.npc, t.foot)
	if in_sight:
		last_seen = t.foot
		last_room = t.room
		exposure += seconds
	else:
		exposure = 0
		event_left = 0
	recognized = exposure >= recognition_time(darkness)
	_record(now)
