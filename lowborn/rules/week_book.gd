extends Resource
## Unveränderliche Definitionen der Woche. Diensttage beziehen sich auf den Schichtbeginn.
const Atlas := preload("res://rules/city_atlas.gd")
const Clock := preload("res://game/sim_clock.gd")
const FILE := "res://rules/wochenplan.tres"
const FIRST := ["npc.guard.mara","npc.guard.jost","npc.clerk.elin","npc.smith.hanno",
	"npc.grocer.lenz","npc.host.grete","npc.tap.tilo","npc.courier.rika","npc.fence.fenna","npc.guard.veit"]
@export var source: Array
@export var capacity: Dictionary
@export var version: int

class Slot:
	var start: int
	var end: int
	var target: String
	var action: String
	var nodes := PackedStringArray()

class Person:
	var id: String
	var title: String
	var role: String
	var bed: String
	var home: String
	var work: String
	var rest: int
	var wait_at: String
	var fallback: String
	var royal: bool
	var grants: PackedStringArray
	var days: Array[Array] = []
	var keys: PackedStringArray
	var offset: int

	func allowed(place: String) -> bool:
		return not place.begins_with("B-") or place==home or place==work or place in grants

	func block(day: int) -> Array:
		return days[posmod(day,7)]

var people: Dictionary[String,Person] = {}
var problem := ""


func _slots(p: Person,rows: Array,atlas: Atlas,key: String) -> Array[Slot]:
	var list: Array[Slot] = []
	var at := p.home
	var end := p.offset
	for row: Array in rows:
		var s := Slot.new()
		s.start = row[0]
		s.end = row[1]
		s.target = row[2]
		s.action = row[3]
		problem = "%s/%s/%d → %s" % [p.id,key,s.start,s.target]
		if s.start!=end or s.end<=end or not atlas.points.has(s.target) or not p.allowed(s.target):
			return []
		if s.action=="Weg":
			if row.size()!=5:
				return []
			s.nodes = PackedStringArray(row[4])
			if s.nodes.size()<2 or s.nodes[0]!=at or s.nodes[-1]!=s.target:
				return []
			for j in range(1,s.nodes.size()):
				var a := s.nodes[j-1]
				var b := s.nodes[j]
				var r: Atlas.Road = atlas.roads.get(a+"."+b,atlas.roads.get(b+"."+a))
				if not r or (r.court and not p.royal):
					return []
			at = s.target
		elif at!=s.target:
			return []
		list.append(s)
		end = s.end
	if end!=p.offset+Clock.DAY or at!=p.home:
		return []
	problem = ""
	return list


func prepare(atlas: Atlas) -> bool:
	people.clear()
	problem = "Wochenplan / Stadt"
	if version!=1 or source.size()!=420 or capacity.size()!=atlas.houses.size():
		return false
	var beds := {}
	for row: Dictionary in source:
		var p := Person.new()
		p.id = row.id
		p.title = row.name
		p.role = row.role
		p.home = row.home
		p.work = row.work
		p.bed = row.bed
		p.wait_at = row.wait_at
		p.fallback = row.fallback
		p.rest = row.rest
		p.grants = PackedStringArray(row.grants)
		p.keys = PackedStringArray(row.days)
		p.royal = row.royal
		problem = "Wochenplan / "+p.id
		if beds.has(p.bed) or people.has(p.id) or p.keys.size()!=7 or not atlas.points.has(p.wait_at):
			return false
		for place in [p.home,p.work,p.fallback]:
			if not atlas.houses.has(place) or not capacity.has(place):
				return false
		beds[p.bed] = true
		p.offset = row.plans.frei[0][0]
		var cache := {}
		for key in p.keys:
			if not cache.has(key):
				if not row.plans.has(key):
					return false
				cache[key] = _slots(p,row.plans[key],atlas,key)
				if cache[key].is_empty():
					return false
			p.days.append(cache[key])
		people[p.id] = p
	for id: String in FIRST:
		if not people.has(id):
			problem = "K03 / "+id
			return false
	problem = ""
	return true


func roster(count: int) -> PackedStringArray:
	if count not in [10,40,420]:
		return PackedStringArray()
	var ids := PackedStringArray(FIRST)
	var keys := people.keys()
	keys.sort()
	for key in keys:
		if ids.size()>=count:
			break
		if not key in ids:
			ids.append(key)
	ids.sort()
	return ids
