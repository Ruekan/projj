extends RefCounted
## Pure, versioned data. Never load resources, script paths or object instances from disk.
const Day := preload("res://game/day.gd")
const Map := Day.Map
const VERSION := 4
const IRON := ["stock", "own", "loan", "stolen", "delivered"]
const INCIDENTS := ["", "Zutritt", "Riegel geöffnet", "Diebstahl"]
const CLOCK := ["now","fraction","copper","loaves","bread_stock","stashed","key","shift_end",
	"hired_today","jobs","food","water","energy","health","pace","sneak","running","fast",
	"trespass","last_incident","recoveries","relief_day"]
const TRAVEL := ["room","foot","face","moving","npc_room","npc","npc_face"]
const WATCH := ["asleep","search","heard","last_seen","last_room","exposure","in_sight",
	"recognized","event","event_left","witnessed","witnessed_at","witnessed_room","noise","turn"]
const LIMIT := 2147483647
const OFFICER := ["npc_room","npc","npc_face"]
const DUTY := ["destination","gate","goal"]
const CITY := ["incident","seen_at"]
var day: Day
var outfit: Array[int] = []
var zoom := 1.0
var turn := 0
var heading := 0.0
var serial := 0
var problem := ""
var migrated := false


static func _fields(source: RefCounted, names: Array) -> Dictionary:
	var data := {}
	for name: String in names:
		var v: Variant = source.get(name)
		if v is Vector2:
			data[name] = [v.x,v.y]
		elif v is float:
			# Fractional ticks must survive an exact threshold, even after many saves.
			var bytes := PackedByteArray()
			bytes.resize(8)
			bytes.encode_double(0,v)
			data[name] = bytes.hex_encode()
		else:
			data[name] = v
	return data


static func capture(d: Day, parts: Array[int], scale: float, angle: int, facing: float) -> Dictionary:
	var path := []
	for point in d.watch.path:
		path.append([point.x,point.y])
	# The first outdoor frame may still have the indoor camera's -1 turn.
	if d.t.map.outside(d.t.room):
		angle = posmod(angle,8)
	var version := VERSION if d.t.map.land else (3 if d.city else 2)
	var snapshot := {"version":version, "serial":0, "day":_fields(d,CLOCK), "iron":IRON[d.iron],
		"travel":_fields(d.t,TRAVEL), "doors":d.t.latched.duplicate(),
		"watch":_fields(d.watch,WATCH), "path":path,
		"view":{"outfit":parts.duplicate(),"zoom":scale,"turn":angle,"heading":facing}}
	if d.city:
		snapshot.city = _city_data(d.city)
	if d.t.map.land:
		snapshot.elevated = d.t.elevated
	return snapshot


static func _number(x: Variant, lo: float, hi: float) -> bool:
	return (x is int or x is float) and is_finite(x) and x >= lo and x <= hi


static func _integer(x: Variant, lo: int, hi: int) -> bool:
	return _number(x,lo,hi) and int(x)==x


static func _point(v: Variant) -> bool:
	return v is Array and v.size()==2 and _number(v[0],-4096,4096) and _number(v[1],-4096,4096)


static func _apply(target: RefCounted, data: Variant, names: Array) -> bool:
	if not data is Dictionary or data.size()!=names.size():
		return false
	for name: String in names:
		var value: Variant = data.get(name)
		match typeof(target.get(name)):
			TYPE_INT:
				if not _integer(value,-1,LIMIT):
					return false
				value = int(value)
			TYPE_FLOAT:
				if not value is String or value.length()!=16 or value[0] in ["+","-"] or not value.is_valid_hex_number(false):
					return false
				var bytes: PackedByteArray = value.hex_decode()
				if bytes.size()!=8:
					return false
				value = bytes.decode_double(0)
				if not _number(value,0,LIMIT):
					return false
			TYPE_STRING:
				if not value is String or value.length()>80:
					return false
			TYPE_BOOL:
				if not value is bool:
					return false
			TYPE_VECTOR2:
				if not _point(value):
					return false
				value = Vector2(value[0],value[1])
			_:
				return false
		target.set(name,value)
	return true


func _valid_day(d: Day) -> bool:
	if d.now<Day.OPEN or d.fraction>=1 or d.pace>=16 or d.copper<0 or d.loaves<0:
		return false
	if d.jobs<0 or d.jobs>2 or d.bread_stock<0 or d.bread_stock>6:
		return false
	if d.relief_day<0 or d.relief_day>d.number() or d.recoveries<0:
		return false
	if d.food>100 or d.water>100 or d.energy>100 or d.health>100 or d.health<=0:
		return false
	if d.stashed and d.iron not in [Day.Iron.OWN,Day.Iron.STOLEN]:
		return false
	if d.key.is_empty():
		return d.shift_end == -1 and d.iron != Day.Iron.LOAN
	if d.key != d.t.map.edges[Map.INNER].lock_group or d.shift_end<Day.CLOSE:
		return false
	if d.shift() and d.minute()<Day.OPEN:
		return false
	if d.shift_end%Day.DAY!=Day.CLOSE or d.shift_end>d.now-d.minute()+Day.CLOSE:
		return false
	return d.hired_today == (d.shift_end/Day.DAY==d.now/Day.DAY)


func _valid_travel(d: Day, doors: Variant) -> bool:
	var t := d.t
	if not t.map.rooms.has(t.room) or t.face<0 or t.face>3:
		return false
	if t.elevated:
		if not t.map.land or not t.map.outside(t.room) or not Map.Land.ring(t.foot/16) or not t.map.clear_props(t.room,t.foot):
			return false
	elif not t.map.clear(t.room,t.foot):
		return false
	if t.map.land and t.map.outside(t.room):
		if t.room!=t.map.land.district(t.foot):
			return false
	elif t.map.old_street(t.room) and (t.room==Map.LANE)!=(t.foot.y<190):
		return false
	var workshop := d.minute()>=720 and d.minute()<840
	if t.npc_room!=(Map.WORK if workshop else Map.STORE) or not t.map.clear(t.npc_room,t.npc):
		return false
	if not is_equal_approx(t.npc_face.length(),1.0):
		return false
	if not doors is Dictionary or doors.size()!=t.latched.size():
		return false
	for id in t.latched:
		if not doors.get(id) is bool:
			return false
		t.latched[id] = doors[id]
	return true


func _valid_watch(d: Day, path: Variant, w: Day.Watch, rooms: Array) -> bool:
	var t := w.t
	if w.event not in INCIDENTS or w.witnessed not in INCIDENTS or d.last_incident not in INCIDENTS:
		return false
	if w.witnessed=="":
		if w.witnessed_room!="" or w.witnessed_at!=-1:
			return false
	elif w.witnessed_room not in rooms or w.witnessed_at<0 or w.witnessed_at>d.now:
		return false
	if (w.last_room!="" and w.last_room not in rooms) or w.search>4.5 or w.event_left>1.15 or w.noise>190:
		return false
	if w.in_sight and (t.room!=t.npc_room or w.asleep):
		return false
	if not w.in_sight and (w.exposure>0 or w.recognized or w.event_left>0):
		return false
	if w.recognized != (w.exposure>=w.recognition_time(d.darkness())):
		return false
	if w.event_left>0 and w.event=="":
		return false
	if not path is Array or path.size()>1152:
		return false
	# Rebuild the static navigation grid without rescheduling the observer.
	w._grid()
	return _restore_path(t,path,w.path)


func _restore_path(t: Day.Travel, path: Variant, points: PackedVector2Array) -> bool:
	if not path is Array or path.size()>1152:
		return false
	points.clear()
	for pair: Variant in path:
		if not _point(pair):
			return false
		var point := Vector2(pair[0],pair[1])
		if not t.map.clear(t.npc_room,point) or point.snapped(Vector2(8,8))!=point:
			return false
		points.append(point)
	return true


static func _city_data(city: Day.City) -> Dictionary:
	var staff := []
	for person in city.staff:
		var data := {"body":_fields(person.t,OFFICER),"duty":_fields(person,DUTY),
			"watch":_fields(person.sense,WATCH),"route":[],"path":[]}
		for p in person.route:
			data.route.append([p.x,p.y])
		for p in person.sense.path:
			data.path.append([p.x,p.y])
		staff.append(data)
	return {"event":_fields(city,CITY),"staff":staff}


func _restore_city(d: Day, data: Variant) -> bool:
	if not data is Dictionary or not data.get("staff") is Array or data.staff.size()!=d.city.staff.size():
		return false
	if not _apply(d.city,data.get("event"),CITY) or d.city.seen_at>d.now:
		return false
	if d.city.incident!="" and d.city.incident not in Day.City.Officer.NAMES:
		return false
	for i in range(d.city.staff.size()):
		var person := d.city.staff[i]
		var row: Variant = data.staff[i]
		if not row is Dictionary or not _apply(person.t,row.get("body"),OFFICER) or not _apply(person,row.get("duty"),DUTY):
			return false
		person.sync(d.t)
		var t := person.t
		var rooms := [Day.City.Plan.MAIL,Day.City.Plan.CLERK] if i==2 else [Day.City.Plan.HALL,Day.City.Plan.GUARD,Day.City.Plan.DUTY]
		if t.npc_room not in rooms or not t.map.clear(t.npc_room,t.npc) or not is_equal_approx(t.npc_face.length(),1.0):
			return false
		if person.gate and (person.gate not in Day.City.Officer.ROUTE or person.gate not in t.map.rooms[t.npc_room].passages):
			return false
		if person.destination and person.destination not in rooms:
			return false
		if not _apply(person.sense,row.get("watch"),WATCH) or not _valid_watch(d,row.get("path"),person.sense,rooms):
			return false
		if not _restore_path(t,row.get("route"),person.route):
			return false
	return true


func _view(data: Variant, options: Array, outside: bool) -> bool:
	if not data is Dictionary or not data.get("outfit") is Array or data.outfit.size()!=options.size():
		return false
	if not _number(data.get("zoom"),0.31,1.48) or not _number(data.get("heading"),-TAU,TAU):
		return false
	if not _integer(data.get("turn"),0 if outside else -1,7 if outside else 1):
		return false
	for i in range(options.size()):
		if not _integer(data.outfit[i],0,options[i].size()-1):
			return false
		outfit.append(int(data.outfit[i]))
	zoom = data.zoom
	turn = int(data.turn)
	heading = data.heading
	return true


func restore(data: Dictionary, options: Array, defaults: Array) -> bool:
	day = null
	outfit.clear()
	problem = "Unbekanntes Speicherformat."
	if _number(data.get("version"),VERSION+1,LIMIT):
		problem = "Neuere Spielversion erforderlich."
		return false
	if not _integer(data.get("version"),1,VERSION):
		return false
	migrated = int(data.version)==1
	if migrated:
		# Version 1 stores only the simulation. The view was added in version 2.
		data = data.duplicate()
		data.view = {"outfit":defaults,"zoom":1.0,"turn":0,"heading":0.0}
	problem = "Ungültige Spielzeit oder Bestände."
	if not _integer(data.get("serial"),1,LIMIT) or not data.get("iron") is String or not data.iron in IRON:
		return false
	var candidate := Day.new()
	candidate.iron = IRON.find(data.iron)
	if not _apply(candidate,data.get("day"),CLOCK) or not _valid_day(candidate):
		return false
	problem = "Ungültiger Ort oder Türzustand."
	if data.version==VERSION:
		if not data.get("elevated") is bool:
			return false
		candidate.enable_world()
		candidate.t.elevated = data.elevated
	elif data.version==3:
		candidate.enable_city()
	if not _apply(candidate.t,data.get("travel"),TRAVEL) or not _valid_travel(candidate,data.get("doors")):
		return false
	if candidate.city:
		problem = "Ungültige Rathauswache."
		if not _restore_city(candidate,data.get("city")):
			return false
	problem = "Ungültige Beobachtung oder Route."
	if not _apply(candidate.watch,data.get("watch"),WATCH) or not _valid_watch(candidate,data.get("path"),candidate.watch,[Map.STORE,Map.WORK]):
		return false
	problem = "Ungültige Kamera oder Kleidung."
	if not _view(data.get("view"),options,candidate.t.map.outside(candidate.t.room)):
		return false
	serial = int(data.serial)
	day = candidate
	problem = ""
	return true


func summary() -> String:
	return "Tag %d   ·   %02d:%02d   ·   %s   ·   %d Kupfer" % [
		day.number(),day.minute()/60,day.minute()%60,day.t.map.title(day.t.room),day.copper]
