extends RefCounted
## Each observer owns a separate search and memory, sharing only the static map and door states.
const Travel := preload("res://game/travel.gd")
const Watch := preload("res://game/watch.gd")
const Plan := preload("res://game/city_plan.gd")
const ROOMS := [Plan.HALL,Plan.GUARD,Plan.DUTY,Plan.CLERK,Plan.MAIL]
const ROUTE := ["01.wache",Plan.CHECKPOINT,"01.postgang"]
const NAMES := ["Stadtwache","Torwache","Schreiber"]
var t: Travel
var sense: Watch
var index: int
var destination := ""
var route := PackedVector2Array()
var gate := ""
var goal := Vector2.ZERO


func _init(player: Travel, role: int) -> void:
	index = role
	t = Travel.new(player.map)
	t.latched = player.latched
	t.npc_room = [Plan.GUARD,Plan.HALL,Plan.CLERK][index]
	t.npc = [Vector2(80,100),Vector2(249,80),Vector2(136,88)][index]
	t.npc_face = Vector2.LEFT
	sense = Watch.new(t)
	sense.patrolling = true
	sync(player)


func sync(player: Travel) -> void:
	t.room = player.room
	t.foot = player.foot


func post(minute: int) -> String:
	if index==2:
		return Plan.MAIL if minute%120<30 else Plan.CLERK
	if minute<480 or minute>=1080:
		return [Plan.GUARD,Plan.DUTY][index] if minute%120<60 else [Plan.DUTY,Plan.GUARD][index]
	if minute<720:
		return [Plan.GUARD,Plan.HALL][index]
	if minute<750:
		return [Plan.DUTY,Plan.GUARD][index]
	return [Plan.HALL,Plan.GUARD][index]


func _plan(target: String) -> void:
	destination = target
	gate = ""
	var room := t.npc_room
	if target!=room:
		if room==Plan.HALL or (room==Plan.GUARD and target==Plan.HALL):
			gate = ROUTE[0]
		elif room in [Plan.MAIL,Plan.CLERK]:
			gate = ROUTE[2]
		else:
			gate = ROUTE[1]
	if gate:
		goal = t.map.points[room][gate]
	else:
		match room:
			Plan.HALL: goal = Vector2(248,80)
			Plan.GUARD: goal = Vector2(80,104)
			Plan.DUTY: goal = Vector2(136,144)
			Plan.MAIL: goal = Vector2(100,88)
			Plan.CLERK: goal = Vector2(136,88)
	route = sense.grid.get_point_path(sense._cell(t.npc),sense._cell(goal),true)


func _walk(seconds: float, minute: int) -> void:
	var target := post(minute)
	if target!=destination:
		_plan(target)
	var budget := seconds*31.0
	while budget>0 and not route.is_empty():
		var before := t.npc
		var point := route[0]
		var step := before.move_toward(point,budget)
		if not t.map.clear(t.npc_room,step):
			route.clear()
			destination = ""
			return
		var distance := before.distance_to(step)
		if distance>0.0001:
			t.npc_face = before.direction_to(step)
		t.npc = step
		budget -= distance
		if point!=step:
			break
		route.remove_at(0)
	if not route.is_empty():
		return
	if gate:
		var p := t.map.edges[gate]
		if t.npc.distance_to(goal)>15:
			_plan(target)
			return
		if t.latched.get(gate,false) and (index==2 or gate!=Plan.CHECKPOINT):
			return
		# Only the two guards carry the duty key. Relock immediately behind them.
		var next := t.map.other(t.npc_room,p)
		t.npc_room = next
		t.npc = t.map.points[next][gate]
		sense.leave()
		# Search paths use the grid of the room in which the sound was heard.
		sense.path.clear()
		sense._grid()
		_plan(target)
		return
	var angle := sin((minute+index*9)*0.46)*0.93
	var forward := Vector2.UP if t.npc_room==Plan.DUTY else Vector2.LEFT
	t.npc_face = forward.rotated(angle)


func hear(player: Travel, radius: float) -> bool:
	sync(player)
	if not sense.sound(radius):
		return false
	destination = ""
	route.clear()
	gate = ""
	return true


func tick(seconds: float, now: int, darkness: float, intruding: bool, player: Travel) -> bool:
	sync(player)
	if sense.search<=0:
		_walk(seconds,now%1440)
		t.yield_space()
	sense.tick(seconds,now,darkness)
	if intruding and sense.recognized and sense.witnessed_room!=t.room:
		sense.incident("Zutritt",now)
		return true
	return false
