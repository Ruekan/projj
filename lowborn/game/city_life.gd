extends RefCounted
## Eine Zeitleiste für alle Entfernungen. Ein ausstehendes Ereignis pro Person.
const Book := preload("res://rules/week_book.gd")
const Routes := preload("res://game/city_routes.gd")
const Walk := preload("res://game/city_walk.gd")
const Clock := Book.Clock
const STEP := Clock.STEP
const DAY := Clock.DAY*STEP
const WAIT := 5*STEP
const LENZ := "npc.grocer.lenz"
const RIKA := "npc.courier.rika"
const VEIT := "npc.guard.veit"
enum Mode { STAY, WALK, EXIT, ENTRY, RETURN, REST }
const ACTIVITIES := ["Anwesend","Unterwegs","Wartet drinnen","Wartet vor der Tür","Rückweg","Termin verpasst"]

class Resident:
	var person: Book.Person
	var id: String
	var at: String # Letzter erlaubter Ort, bei ENTRY der äußere Türanker.
	var target: String
	var mode: int = Mode.STAY
	var day: int
	var slot: int
	var start: int
	var due: int
	var trail: Routes.Trail
	var attempt := 0
	var loaded := false
	var serial := 0
	var waiting := 0
	var misses := 0
	var path_version := 0

	func appointment() -> Book.Slot:
		return person.block(day)[slot]

	func action() -> String:
		if mode==Mode.STAY:
			return appointment().action
		return ACTIVITIES[mode]

	func progress(tick: float) -> float:
		return clampf((tick-start)/maxi(1,due-start),0,1)

	func inside() -> bool:
		return not trail and mode!=Mode.ENTRY and at.begins_with("B-")

	func position(map: Book.Atlas,tick: float) -> Vector2:
		if trail:
			return trail.sample(progress(tick))
		if at.begins_with("B-"):
			return map.doors[Routes.door(at)].landing
		return map.points[at]

	func edge(tick: float) -> String:
		return trail.edges[trail.leg(progress(tick))] if trail else ""

var book: Book
var walker: Walk
var routes: Routes
var residents: Dictionary[String,Resident] = {}
var calendar: Dictionary[int,Array] = {}
var held: Dictionary[String,int] = {}
var locks: Dictionary[String,bool] = {}
var occupancy: Dictionary[String,int] = {}
var tick := -2*DAY
var events := 0
var waits := 0
var detours := 0
var missed := 0
var door_version := 0
var trips := 0
var failed := ""
var record := false
var logbook := PackedStringArray()


func _init(w: Walk,definitions: Book,count: int,start_minute := 0,restoring := false) -> void:
	walker = w
	book = definitions
	routes = Routes.new(w.map)
	for id in book.roster(count):
		var r := Resident.new()
		r.person = book.people[id]
		r.id = id
		r.at = r.person.home
		r.target = r.at
		r.day = -1
		r.start = tick
		r.slot = 0
		residents[id] = r
		if restoring:
			continue
		_count(r.at,1)
		_queue(r,-DAY+r.person.offset*STEP)
	if residents.size()!=count:
		failed = "Unvollständige Besetzung"
		return
	if not restoring:
		advance(start_minute*STEP)


func _count(node: String,amount: int) -> void:
	if node.begins_with("B-"):
		var house := Routes.house(node)
		occupancy[house] = occupancy.get(house,0)+amount


func _queue(r: Resident,when: int) -> void:
	if when<=tick:
		failed = "Rückwirkender Termin "+r.id
		return
	r.due = when
	r.serial += 1
	if not calendar.has(when):
		calendar[when] = []
	calendar[when].append(r.id)


func _phase(id: String) -> int:
	var mode := residents[id].mode
	if mode in [Mode.WALK,Mode.RETURN]:
		return 0
	return 1 if mode in [Mode.EXIT,Mode.ENTRY] else 2


func _before(a: String,b: String) -> bool:
	var x := _phase(a)
	var y := _phase(b)
	return a<b if x==y else x<y


func advance(until: int) -> void:
	# Viertelminuten sind nur die Entscheidungsgrenze. Positionen bleiben kontinuierlich.
	while tick<until and failed.is_empty():
		tick += 1
		if not held.is_empty():
			for door: String in held.keys():
				if held[door]<=tick:
					held.erase(door)
		if not calendar.has(tick):
			continue
		var ready := calendar[tick]
		calendar.erase(tick)
		ready.sort_custom(_before)
		for id: String in ready:
			var r := residents[id]
			events += 1
			match r.mode:
				Mode.WALK,Mode.RETURN: _arrive(r)
				Mode.EXIT: _leave(r)
				Mode.ENTRY: _enter(r)
				_: _decide(r)
			if record:
				logbook.append("%d %s %d %s %s %s" % [tick,id,r.serial,r.at,r.target,r.action()])


func now() -> float:
	return maxf(tick,(walker.minute+walker.fraction)*STEP)


func sync() -> void:
	advance(walker.minute*STEP+floori(walker.fraction*STEP+0.0000001))


func jump(minutes: int) -> void:
	if minutes<=0:
		return
	walker.minute += minutes
	sync()


func _select(r: Resident) -> void:
	var day := floori(float(tick-r.person.offset*STEP)/DAY)
	var clock := tick-day*DAY
	var items := r.person.block(day)
	var offset := r.slot if day==r.day else 0
	while offset+1<items.size() and clock>=items[offset].end*STEP:
		offset += 1
	r.slot = offset
	r.day = day


func _decide(r: Resident) -> void:
	_select(r)
	var slot := r.appointment()
	r.target = slot.target
	r.attempt = 0
	r.waiting = 0
	r.loaded = r.id=="npc.porter.annet" and r.target=="B-229" and Routes.house(r.at)!=r.target
	if Routes.house(r.at)==r.target:
		_stay(r)
	else:
		_leave(r)


func _stay(r: Resident) -> void:
	r.mode = Mode.STAY
	r.start = tick
	r.loaded = false
	r.trail = null
	r.at = Routes.house(r.at)
	_queue(r,r.day*DAY+r.appointment().end*STEP)


func hold(door: String,minutes: int) -> void:
	if minutes>0 and walker.map.doors.has(door):
		held[door] = maxi(held.get(door,0),tick+minutes*STEP)
		door_version += 1


func lock(door: String,blocked: bool) -> void:
	if walker.map.doors.has(door) and locks.has(door)!=blocked:
		if blocked:
			locks[door] = true
		else:
			locks.erase(door)
		door_version += 1


func _blocked(door: String,entering: bool) -> bool:
	if held.has(door) or locks.has(door):
		return true
	var pair: Walk.Interiors.Passage = walker.book.entries.get(door)
	if entering and pair and walker.latched.get(pair.id,false):
		return true
	return false


func _wait(r: Resident,mode: int) -> bool:
	if not r.waiting:
		r.waiting = tick+WAIT
		waits += 1
	if tick>=r.waiting:
		r.waiting = 0
		return false
	r.mode = mode
	r.start = tick
	_queue(r,tick+1)
	return true


func _other(r: Resident,node: String) -> String:
	var house := Routes.house(node)
	if r.attempt>0 or not r.person.allowed(house):
		return ""
	var alt := house+".back"
	if not walker.map.points.has(alt) or not walker.map.doors.has(alt):
		return ""
	if walker.map.doors[alt].kind!="Hoftür":
		return ""
	return alt


func _leave(r: Resident) -> void:
	var start := r.at
	if not r.person.allowed(r.target):
		_cancel(r,false)
		return
	if start.begins_with("B-"):
		if _blocked(Routes.door(start),false):
			if _wait(r,Mode.EXIT):
				return
			var other := _other(r,start)
			if other.is_empty() or _blocked(other,false):
				_cancel(r,false)
				return
			start = other
			r.attempt += 1
			detours += 1
	var slot := r.appointment()
	var path: Routes.Trail
	if slot.nodes.size() and slot.nodes[0]==start:
		path = routes.trace(slot.nodes,r.person.royal)
	if not path:
		path = routes.find(start,r.target,r.person.royal)
		if path:
			detours += 1
	if not path:
		_cancel(r,false)
		return
	if start.begins_with("B-"):
		held[Routes.door(start)] = tick+1
	_count(start,-1)
	r.at = start
	var nominal := (slot.end-slot.start)*STEP if slot.action=="Weg" else 0
	_begin(r,path,nominal,Mode.WALK)


func _begin(r: Resident,path: Routes.Trail,minimum: int,mode: int) -> void:
	r.trail = path
	r.start = tick
	r.waiting = 0
	r.mode = mode
	r.path_version = routes.version
	trips += 1
	_queue(r,tick+maxi(minimum,path.time(r.loaded)))


func _arrive(r: Resident) -> void:
	r.at = r.trail.nodes[-1]
	r.trail = null
	if r.mode==Mode.RETURN:
		_rest(r)
	elif r.at.begins_with("B-"):
		_enter(r)
	else:
		_decide(r)


func _enter(r: Resident) -> void:
	var door := Routes.door(r.at)
	var house := Routes.house(r.at)
	if _blocked(door,true) or occupancy.get(house,0)>=book.capacity[house]:
		if _wait(r,Mode.ENTRY):
			return
		var other := _other(r,r.at)
		if not other.is_empty() and not _blocked(other,true):
			var path := routes.find(r.at,other,r.person.royal)
			if path:
				detours += 1
				r.attempt += 1
				_begin(r,path,0,Mode.WALK)
				return
		_cancel(r,true)
		return
	held[door] = tick+1
	_count(house,1)
	r.at = house
	_decide(r)


func _cancel(r: Resident,outside: bool) -> void:
	r.misses += 1
	missed += 1
	r.waiting = 0
	if outside:
		var path := routes.find(r.at,r.person.wait_at,r.person.royal)
		if path:
			r.target = r.person.wait_at
			_begin(r,path,0,Mode.RETURN)
			return
	_rest(r)


func _rest(r: Resident) -> void:
	r.start = tick
	r.mode = Mode.REST
	r.trail = null
	r.loaded = false
	_select(r)
	var slot := r.appointment()
	var end := r.day*DAY+slot.end*STEP
	if slot.action=="Weg":
		var items := r.person.block(r.day)
		if r.slot+1<items.size():
			end = r.day*DAY+items[r.slot+1].end*STEP
	_queue(r,end)


func shop_open() -> bool:
	var r := residents[LENZ]
	var t := posmod(tick,DAY)
	return r.mode==Mode.STAY and r.at=="B-051" and t>=480*STEP and t<1080*STEP and r.person.keys[posmod(r.day,7)]!="frei"
