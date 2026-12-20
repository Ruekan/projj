extends "res://game/city_save.gd"
## P23 nutzt dieselbe atomare Ablage wie die Raumprobe, mit eigenem Umschlag und Budget.
const Life := preload("res://game/city_life.gd")
const VERSION := 1
const BUDGET := 8388608
const KIND := "aschenfurt.alltag"
const NUMBERS := ["tick","events","trips","missed","waits","detours","door_version","graph"]
var current: Life
var focus := Life.LENZ


func _init(path := "user://aschenfurt/stadtleben") -> void:
	super(path)


func path_at(index: int) -> String:
	return folder.path_join("woche-%d.sav" % index)


func _limit() -> int:
	return BUDGET


func _compatible(row: Dictionary,w: Walk) -> bool:
	return super._compatible(row,w) and row.get("kind")==KIND and row.get("version")==VERSION and row.get("week")==current.book.version


static func state(life: Life) -> Dictionary:
	var people: Array = []
	for r: Life.Resident in life.residents.values():
		var nodes := r.trail.nodes if r.trail else PackedStringArray()
		people.append([r.id,r.at,r.target,r.mode,r.day,r.slot,r.start,r.due,r.attempt,r.serial,
			r.waiting,r.misses,r.loaded,r.path_version,Array(nodes)])
	return {"people":people,"tick":life.tick,"events":life.events,"trips":life.trips,
		"missed":life.missed,"waits":life.waits,"detours":life.detours,
		"door_version":life.door_version,"graph":life.routes.version,
		"held":life.held.duplicate(),"locks":life.locks.keys(),"closed":life.routes.blocked.keys()}


func _state(w: Walk,turn: int,zoom: float) -> Dictionary:
	var data := super._state(w,turn,zoom)
	data.merge({"kind":KIND,"version":VERSION,"week":current.book.version,"fast":w.fast,
		"focus":focus,"life":state(current)})
	return data


static func _integer(x: Variant,min_value: int,max_value: int) -> bool:
	return Envelope.State._integer(x,min_value,max_value)


static func _resident(sim: Life,row: Array) -> bool:
	if row.size()!=15 or not row[0] is String or not sim.residents.has(row[0]):
		return false
	var r := sim.residents[row[0]]
	if r.serial!=0 or not row[12] is bool or not row[14] is Array:
		return false
	for i in [1,2]:
		if not row[i] is String or not sim.walker.map.points.has(row[i]) or not r.person.allowed(Life.Routes.house(row[i])):
			return false
	for i in [3,4,5,6,7,8,9,10,11,13]:
		if not _integer(row[i],-Life.DAY*2,MAX_SERIAL):
			return false
	r.at = row[1]
	r.target = row[2]
	r.mode = row[3]
	r.day = row[4]
	r.slot = row[5]
	r.start = row[6]
	r.due = row[7]
	r.attempt = row[8]
	r.serial = row[9]
	r.waiting = row[10]
	r.misses = row[11]
	r.loaded = row[12]
	r.path_version = row[13]
	if r.mode<0 or r.mode>=Life.ACTIVITIES.size() or r.slot<0 or r.slot>=r.person.block(r.day).size():
		return false
	if r.start>sim.tick or r.due<=sim.tick or r.due-r.start>Life.DAY or r.serial<1 or r.misses<0:
		return false
	if r.attempt not in [0,1] or r.path_version<0 or r.path_version>sim.routes.version:
		return false
	var entry := r.appointment()
	var due := r.day*Life.DAY+entry.end*Life.STEP
	if r.start<r.day*Life.DAY+entry.start*Life.STEP or r.start>due+Life.DAY:
		return false
	if r.mode==Life.Mode.STAY and (r.at!=entry.target or r.target!=r.at or r.due!=due or entry.action=="Weg"):
		return false
	if r.mode in [Life.Mode.ENTRY,Life.Mode.EXIT]:
		if not r.at.begins_with("B-") or r.waiting<r.due or r.waiting>sim.tick+Life.WAIT:
			return false
	elif r.waiting!=0:
		return false
	if r.mode in [Life.Mode.WALK,Life.Mode.RETURN]:
		var nodes: Array = row[14]
		if nodes.size()<2 or nodes[0]!=r.at or Life.Routes.house(str(nodes[-1]))!=r.target:
			return false
		for i in range(nodes.size()):
			if not nodes[i] is String or not sim.walker.map.points.has(nodes[i]):
				return false
			if i>0 and i+1<nodes.size() and nodes[i].begins_with("B-"):
				return false
		r.trail = sim.routes.trace(PackedStringArray(nodes),r.person.royal,true)
		if not r.trail or r.due-r.start<r.trail.time(r.loaded):
			return false
	elif not row[14].is_empty():
		return false
	if r.inside():
		var place := Life.Routes.house(r.at)
		sim._count(place,1)
		if sim.occupancy[place]>sim.book.capacity[place]:
			return false
	r.serial -= 1
	sim._queue(r,r.due)
	return true


func _decode(row: Dictionary,w: Walk) -> Result:
	var result := super._decode(row,w)
	if not result or not row.get("life") is Dictionary or not row.get("fast") is bool:
		return null
	var data: Dictionary = row.life
	if not row.get("focus") is String or not current.residents.has(row.focus):
		return null
	if not data.get("people") is Array or data.people.size()!=current.residents.size():
		return null
	for key: String in NUMBERS:
		if not _integer(data.get(key),0,MAX_SERIAL):
			return null
	var who := result.walker
	if who.seconds_per_minute!=Life.Clock.PACE or data.tick!=who.minute*Life.STEP+floori(who.fraction*Life.STEP+0.0000001):
		return null
	who.fast = row.fast
	var sim := Life.new(who,current.book,current.residents.size(),0,true)
	sim.tick = data.tick
	sim.events = data.events
	sim.waits = data.waits
	sim.detours = data.detours
	sim.trips = data.trips
	sim.missed = data.missed
	sim.door_version = data.door_version
	if not data.get("held") is Dictionary or not data.get("locks") is Array or not data.get("closed") is Array:
		return null
	for door: String in data.held:
		if not w.map.doors.has(door) or not _integer(data.held[door],sim.tick+1,sim.tick+Life.DAY):
			return null
		sim.held[door] = int(data.held[door])
	for id in data.locks:
		if not id is String or not w.map.doors.has(id) or sim.locks.has(id):
			return null
		sim.locks[id] = true
	for id in data.closed:
		if not id is String or not w.map.roads.has(id) or sim.routes.blocked.has(id):
			return null
		sim.routes.close(id,true)
		who.closed[id] = true
	if data.graph<sim.routes.version:
		return null
	sim.routes.version = data.graph
	for person in data.people:
		if not person is Array or not _resident(sim,person):
			return null
	if sim.failed or not _position(who):
		return null
	result.simulation = sim
	result.tracked = row.focus
	return result
