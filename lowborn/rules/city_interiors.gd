extends RefCounted
## Lokale Raumkoordinaten in 16 Zellen je Meter. Externe IDs bleiben am Türpaar erhalten.
const Atlas := preload("res://rules/city_atlas.gd")
const Validator := preload("res://rules/validator.gd")
const Site := Validator.Site
const Passage := Site.Passage
const Room := Site.Room
const OUTSIDE := ""
const HEIGHT := 3.0
const SAMPLES := ["B-001","B-051","B-078"]
var sites: Array[Site] = []
var rooms: Dictionary[String,Room] = {}
var entries: Dictionary[String,Passage] = {}
var passages: Dictionary[String,Passage] = {}
var bounds: Dictionary[String,Rect2] = {}
var furnishing: Dictionary[String,String] = {}
var houses: Dictionary[String,String] = {}
var initial: Dictionary[String,bool] = {}
var plan: Atlas
var site: Site
var house: String
var prefix: String
var errors := PackedStringArray()


func _init(atlas: Atlas) -> void:
	plan = atlas
	_home()
	_shop()
	_smithy()
	validate()


func _begin(id: String) -> void:
	house = id
	prefix = "b"+id.right(3)+"."
	site = Site.new()
	site.id = prefix+"site"
	site.owners = PackedStringArray([prefix+"owner"])
	sites.append(site)
	_room("street","Straße",0,610,510,"street","")


func _room(key: String,title: String,floor_id: int,width: int,depth: int,zone: String,item: String) -> void:
	var room := Room.new()
	room.id = prefix+key
	room.title = title
	room.level = floor_id
	room.zone = zone
	room.size = Vector2i(width*16,depth*16)
	if zone!="street":
		room.owner = site.owners[0]
		furnishing[room.id] = item
		var place := Vector2(width*0.30,depth*0.34)
		bounds[room.id] = Rect2(place-Vector2(0.66,0.42),Vector2(1.32,0.84))
	rooms[room.id] = room
	houses[room.id] = house
	site.rooms.append(room)


static func _anchor(room: Room,side: String) -> Vector2i:
	var size := room.size
	var delta := 0.5
	if side.length()==2:
		delta = 0.27 if side[1]=="1" else 0.73
	match side[0]:
		"n": return Vector2i(roundi(size.x*delta),12)
		"s": return Vector2i(roundi(size.x*delta),size.y-12)
		"w": return Vector2i(12,roundi(size.y*delta))
	return Vector2i(size.x-12,roundi(size.y*delta))


func _pair(key: String,a: String,b: String,kind: String,first: Vector2i,second: Vector2i,lock: String) -> Passage:
	var p := Passage.new()
	p.id = prefix+key
	p.a = prefix+a
	p.b = prefix+b
	p.kind = kind
	p.anchor_a = first
	p.anchor_b = second
	p.free_from_b = true
	p.free_from_a = kind!="door"
	if kind=="door":
		p.lock_level = 1 if lock.is_empty() else 2
		p.lock_group = prefix+(key if lock.is_empty() else lock)+".key"
		initial[p.id] = not lock.is_empty()
	rooms[p.a].passages.append(p.id)
	rooms[p.b].passages.append(p.id)
	site.passages.append(p)
	passages[p.id] = p
	return p


func _entrance(key: String,to: String,side: String) -> void:
	var id := house+"."+key
	var point := plan.doors[id]
	var second := _anchor(rooms[prefix+to],side)
	var p := _pair(key,"street",to,"door",Vector2i((point.landing*16).round()),second,"")
	p.entrance = id
	entries[id] = p


func _link(a: String,side_a: String,b: String,side_b: String,kind := "door",lock := "") -> void:
	_pair(a+"."+b,a,b,kind,_anchor(rooms[prefix+a],side_a),_anchor(rooms[prefix+b],side_b),lock)


func _home() -> void:
	_begin("B-001")
	_room("stube","Stube mit Wasserkrug",0,8,7,"private","Krug")
	_room("fach","Unter der Treppe",0,5,5,"private","Fach")
	_room("boden","Schlafboden",1,7,6,"private","Strohsack")
	_entrance("front","stube","s")
	_entrance("back","stube","n")
	_link("stube","e","fach","w","open")
	_link("stube","w","boden","s","stairs")


func _shop() -> void:
	_begin("B-051")
	_room("laden","Kundenraum",0,8,7,"public","Auslage")
	_room("theke","Hinter der Theke",0,6,6,"work","Zählbrett")
	_room("kammer","Kammer am Seitenfenster",0,5,5,"private","Truhe")
	_room("wohnung","Wohnstube",1,8,6,"private","Tisch")
	_room("dach","Lenz’ Schlafkammer",2,6,6,"private","Bett")
	_entrance("front","laden","s")
	_entrance("back","theke","n")
	_link("laden","n","theke","s","open")
	_link("theke","e","kammer","w")
	_link("theke","w","wohnung","s","stairs")
	_link("wohnung","n","dach","s","stairs")


func _smithy() -> void:
	_begin("B-078")
	_room("laden","Verkauf",0,6,5,"public","Tresen")
	_room("werk","Werkstatt",0,6,6,"work","Amboss")
	_room("lager","Eisenlager",0,5,5,"secure","Eisen")
	_room("hof","Anlieferung",0,6,5,"work","Karren")
	_room("oben","Getrennte Wohnung",1,7,6,"private","Bett")
	_room("keller","Kohlenkeller",-1,6,6,"work","Kohle")
	_entrance("front","laden","s")
	_entrance("back","hof","n")
	_link("laden","n","werk","s","open")
	_link("laden","e","oben","s","stairs")
	_link("werk","n","hof","s","open")
	_link("werk","e","lager","w","door","eisen")
	_link("hof","e","lager","n","door","eisen")
	_link("hof","w","keller","s","stairs")


func validate() -> void:
	errors = Validator.check_ids(sites)
	for s in sites:
		errors.append_array(Validator.check(s))
	for id in rooms:
		var r := rooms[id]
		var h := plan.houses[houses[id]]
		if r.level>=h.floors or r.level<(-1 if h.cellar else 0):
			errors.append("Geschoss "+id)
		var anchors := PackedVector2Array()
		for key in r.passages:
			var p := passages[key]
			var from := point(p,id)
			for other in anchors:
				if from.distance_to(other)<2.1:
					errors.append("Doppelanker "+id+" "+key)
			anchors.append(from)
			if r.zone!="street" and not clear(id,from):
				errors.append("Hindernis "+id+" "+key)
			if p.entrance.is_empty():
				var dz := absi(rooms[p.a].level-rooms[p.b].level)
				if dz!=(1 if p.kind=="stairs" else 0):
					errors.append("Treppenhöhe "+key)
	for id: String in SAMPLES:
		var h := plan.houses[id]
		for door in h.doors:
			if door.kind!="Fenster" and not entries.has(door.id):
				errors.append("Außentür "+door.id)


func point(p: Passage,room: String) -> Vector2:
	if room==OUTSIDE or room==p.a:
		if p.entrance:
			return plan.doors[p.entrance].landing
		return Vector2(p.anchor_a)/16
	return Vector2(p.anchor_b)/16


func other(p: Passage,room: String) -> String:
	if room==OUTSIDE or room==p.a:
		return p.b
	return OUTSIDE if p.entrance else p.a


func clear(room: String,local: Vector2) -> bool:
	var size := Vector2(rooms[room].size)/16
	return Rect2(Vector2.ZERO,size).grow(-0.3).has_point(local) and not bounds[room].grow(0.26).has_point(local)


func near(room: String,local: Vector2) -> Passage:
	var result: Passage
	var distance := 1.15
	for id in rooms[room].passages:
		var p := passages[id]
		var d := point(p,room).distance_to(local)
		if d<distance:
			distance = d
			result = p
	return result
