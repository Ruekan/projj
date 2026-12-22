extends RefCounted
## Lokale, kameraneutrale Fakten. Ansichten dürfen einen Dienstposten nicht zusätzlich
## am alten Wochenziel zeichnen. Bei einem Zeitsprung gelten die neuen Termine sofort.
const Life := preload("res://game/city_life.gd")
const Atlas := Life.Book.Atlas
const Record := preload("res://rules/viertel.gd")
const Layout := preload("res://rules/tour_frontages.gd")
const KIND := {"Fenster":"window","Balkon":"balcony","Keller":"cellar"}
var life: Life
var w: Life.Walk
var book: Record
var layout: Layout
var lamps := PackedVector3Array()
var posts := {}
var absent := {}
var away := {}
var watch_state := {}
var faces: Dictionary[String,Vector2] = {}
var yard_delay := 0
var target := ""
var quiet := false
var running := false
var moving := false
var positions: Dictionary[String,Vector2] = {}
var current_room := "-"
var last := -1


func _init(sim: Life) -> void:
	life = sim
	w = life.walker
	book = w.book as Record


func room_of(r: Life.Resident) -> String:
	if not r.inside() or posts.has(r.id) or absent.has(r.id):
		return ""
	var house := Life.Routes.house(r.at)
	var action := r.action()
	if action=="Schlaf" and house==r.person.home:
		return book.places[r.id]
	if r.id==Life.LENZ:
		if w.minute%1440 in range(760,766):
			return "b051.kammer"
		if house=="B-052" and w.minute<yard_delay:
			return ""
		if house=="B-052" and w.minute%1440 in range(1210,1245):
			return "b052.pforte" if w.minute%1440<1217 else "b052.pack"
	match house:
		"B-001": return "b001.stube"
		"B-051":
			if action in ["Brot","Frühstück","Abendbrot"]:
				return "b051.wohnung"
			return "b051.theke" if r.id==Life.LENZ and action.contains("Kontroll") else "b051.laden"
		"B-052": return "b052.pforte" if r.loaded or action.contains("Kontroll") else "b052.kontor"
		"B-054": return "b054.herd" if action.contains("Küche") else "b054.saal"
		"B-078": return "b078.werk" if r.person.work==house else "b078.laden"
		"B-108": return "b108.kammer" if action=="Schlaf" else "b108.stube"
		"B-138": return "b138.dienst" if r.person.work==house else "b138.empfang"
		"B-158": return "b158.post" if r.person.work==house else "b158.halle"
	var prefix := "b"+house.right(3)+"."
	if r.person.work==house and house not in ["B-002","B-003","B-017","B-019","B-074","B-184"]:
		if r.loaded or r.person.royal or action.contains("Arbeit") or action.contains("Dienst"):
			return prefix+"werk"
	return prefix+"stube"


func asleep(id: String) -> bool:
	var r := life.residents.get(id) as Life.Resident
	if not r or away.has(id) or not r.inside() or r.action()!="Schlaf" or room_of(r)!=w.room:
		return false
	return int(watch_state.get("eyes",{}).get(id,{}).get("wake",-1))<=life.tick


func place(r: Life.Resident,now: float) -> Vector2:
	if absent.has(r.id):
		return Vector2.INF
	if posts.has(r.id):
		return Vector2.INF if w.room else posts[r.id].pos
	if r.inside():
		if r.id==Life.LENZ and yard_delay>w.minute and Life.Routes.house(r.at)=="B-052":
			return Vector2.INF if w.room else w.map.doors["B-052.back"].landing
		if not w.room or room_of(r)!=w.room:
			return Vector2.INF
		if book.mats.has(w.room) and book.mats[w.room].has(r.id) and asleep(r.id):
			return book.mats[w.room][r.id]
		return book.bounds[w.room].get_center()+Vector2.DOWN*1.12
	if w.room:
		return Vector2.INF
	return r.position(w.map,now)


func _near(ctx: Dictionary) -> void:
	var fresh := current_room==w.room and absi(last-life.tick)<=1
	# Bei einer einminütigen Handlung gilt für dieselbe ruhende Person noch
	# ihr sichtbarer Platz. Der gemeinsame Raumanker ist kein Körperstandort.
	var recent := current_room==w.room and last>=0 and life.tick>=last and life.tick-last<=Life.STEP
	var now := life.now()
	var point := w.current()
	var closest := 3.8
	for r in life.residents.values():
		if w.room and r.inside() and Life.Routes.house(r.at)==ctx.house:
			ctx.rooms[r.id] = room_of(r)
		var at := place(r,now)
		if not at.is_finite():
			continue
		# Beim Ausweichen kann der Wochenplan der Figur weit voraus sein.
		# Solange sie im selben Bild steht, gilt ihr tatsächlicher Standort.
		var stayed: bool = recent and r.mode==Life.Mode.STAY and r.start<=last and not posts.has(r.id)
		if (fresh or stayed) and positions.has(r.id) and (last==life.tick or at.distance_squared_to(positions[r.id])<144.0):
			at = positions[r.id]
			if faces.has(r.id):
				ctx.faces[r.id] = faces[r.id]
		if at.distance_squared_to(point)>625.0:
			continue
		var distance := point.distance_to(at)
		ctx.coords[r.id] = at
		ctx.people[r.id] = distance
		if distance<closest and w.layer==Atlas.GROUND:
			closest = distance
			ctx.near = r.id
	if w.layer!=Atlas.GROUND:
		target = ""
		return
	if target and float(ctx.people.get(target,INF))>3.8:
		target = ""
	ctx.target = target if target else ctx.near
	ctx.distance = ctx.people.get(ctx.target,INF)


func _street(ctx: Dictionary) -> void:
	var point := w.pos
	for key: String in Atlas.POSTERNS:
		if w.map.gates[key].at.distance_squared_to(point)<49:
			ctx.gate = key
	var closest := INF
	for h in w.map.tile(Atlas.cell(point)).houses:
		var dist := point.distance_squared_to(h.centre)
		if dist<closest:
			closest = dist
			ctx.district = h.district
	for well in w.map.wells.values():
		if point.distance_squared_to(well)<9.0:
			ctx.well = true
	if layout:
		for item: Layout.Piece in layout.buckets.get(Atlas.cell(point),[]):
			if item.covers(point,1.18):
				ctx.stall = item.kind=="stand" and item.local(point).y>=0
				ctx.shelter = item
				ctx.cover = "high" if item.kind in ["wagen","stapel","baum","stand"] else "low"
				break
	for lamp in lamps:
		if point.distance_squared_to(Vector2(lamp.x,lamp.z))<13:
			ctx.lit = true
			break


func context(daily: Dictionary,watch: Dictionary,people := true) -> Dictionary:
	var time := w.minute%1440
	var ctx := {"life":life,"time":w.minute,"tick":life.tick,"pos":w.current(),"room":w.room,
		"house":"","inside":not w.room.is_empty(),"to":"","door":"","kind":"","zone":"street","home":false,
		"near":"","target":"","distance":INF,"people":{},"coords":{},"rooms":{},"faces":{},"away":away,
		"height":0,"well":false,"stall":false,"feature":"","desk":false,"cover":"","district":"","gate":"",
		"locked":false,"latched":false,"allowed":false,"shut":false,"dark":time<390 or time>=1130,
		"lit":false,"quiet":quiet,"running":running,"moving":moving,"blocked":false,
		"shelter":null,"daily":daily,"watch":watch,"disruption":true,"trapped":false}
	if w.room:
		ctx.house = book.houses[w.room]
		ctx.zone = book.rooms[w.room].zone
		ctx.feature = book.furnishing[w.room]
		ctx.height = book.rooms[w.room].level
		ctx.dark = ctx.dark or ctx.height<0
		ctx.desk = book.bounds[w.room].get_center().distance_to(w.local)<1.95
		if ctx.desk and ctx.height>=0 and ctx.feature in ["Herd","Krug","Ausschank"]:
			ctx.lit = true
	else:
		_street(ctx)
		if w.layer!=Atlas.GROUND:
			ctx.height = 2
			ctx.well = false
			ctx.stall = false
			ctx.shelter = null
			ctx.cover = ""
	var p := w.threshold()
	if p:
		ctx.to = book.other(p,w.room)
		ctx.door = p.entrance if p.entrance else p.id
		ctx.kind = KIND.get(w.map.doors[p.entrance].kind,"door") if p.entrance else p.kind
		ctx.house = book.houses[p.b]
		ctx.locked = book.initial.get(p.id,false)
		if p.entrance:
			var access := w.map.houses[ctx.house].access
			var closed := access=="privat" or access=="Hofdienst" or (
				access.begins_with("Kunden") and (time<480 or time>=1080))
			if ctx.house=="B-051":
				closed = not life.shop_open()
			if ctx.house=="B-108":
				closed = time<480 or time>=1080
			ctx.locked = (closed or not p.entrance.ends_with(".front")) and ctx.house!="B-001"
			ctx.blocked = life.held.get(p.entrance,0)>life.tick
			ctx.lit = ctx.lit or time>=390 and time<1130 and ctx.height>=0
			ctx.shut = ctx.locked
		ctx.trapped = not w.room.is_empty() and book.rooms[w.room].passages.size()==1
	if ctx.house:
		ctx.deposit = book.deposit[ctx.house]
		ctx.home = ctx.house=="B-001"
		ctx.district = w.map.houses[ctx.house].district
	if people:
		_near(ctx)
	return ctx
