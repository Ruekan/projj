extends RefCounted
const Plan := preload("res://game/city_plan.gd")
const Officer := preload("res://game/civic_watch.gd")
const Travel := Officer.Travel
const Site := Plan.Site
var t: Travel
var plan: Plan
var staff: Array[Officer] = []
var incident := ""
var seen_at := -1


func _init(travel: Travel, now: int) -> void:
	t = travel
	plan = Plan.new(t.map)
	for i in range(3):
		staff.append(Officer.new(t,i))
	schedule(now%1440,true)
	for person in staff:
		for i in range(4):
			person._walk(12,now%1440)


# A bolt can change the physical state, never the visitor's permission.
const HOURS := {
	1: Vector2i(480,1080), 2: Vector2i(360,960), 3: Vector2i(720,750),
	4: Vector2i(420,1260), 5: Vector2i(360,1320), 6: Vector2i(0,1440)
}


func schedule(minute: int, force: bool = false) -> void:
	for id in plan.locks:
		var period: Vector2i = HOURS[plan.locks[id]]
		if force or minute==period.x or minute==period.y:
			t.latched[id] = minute<period.x or minute>=period.y


func public_room(room: String, minute: int) -> bool:
	if t.map.outside(room):
		return true
	if room==Plan.MAIL:
		return minute>=360 and minute<960
	if t.map.rooms[room].zone!="public":
		return false
	var door := room.left(2)+".front"
	if door in plan.locks:
		var period: Vector2i = HOURS[plan.locks[door]]
		return minute>=period.x and minute<period.y
	return true


func legal(p: Site.Passage, minute: int) -> bool:
	return t.free_exit(p) or public_room(t.map.other(t.room,p),minute)


func sign(p: Site.Passage) -> String:
	var name: String = plan.signs.get(t.room+p.id,t.map.title(t.map.other(t.room,p)))
	if p.kind=="stairs":
		var other := t.map.other(t.room,p)
		var upper := ".og." in other or ".ug." in t.room
		return ("↑  " if upper else "↓  ")+name
	return name


func leave() -> void:
	for person in staff:
		person.sync(t)
		person.sense.leave()


func sound(radius: float) -> String:
	var heard := ""
	for person in staff:
		if person.hear(t,radius) and not heard:
			heard = Officer.NAMES[person.index]
	return heard


func tick(seconds: float, now: int, darkness: float, intruding: bool) -> String:
	var response := ""
	for person in staff:
		if person.tick(seconds,now,darkness,intruding,t):
			incident = Officer.NAMES[person.index]
			seen_at = now
			response = incident+" hat dich im Sperrbereich erkannt!"
	return response


func visible_observer() -> Officer:
	var best: Officer
	var score := 0
	for person in staff:
		if person.t.npc_room!=t.room:
			continue
		var w := person.sense
		var rank := 4 if w.recognized else (3 if w.in_sight else (2 if w.search>0 else 1))
		if rank>score:
			score = rank
			best = person
	return best
