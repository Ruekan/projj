extends SceneTree
const Cast := preload("res://scenes/life_cast.gd")
const Life := Cast.Life
const Atlas := Cast.Atlas
const Walk := Cast.Walk
const Layout := Cast.Layout
const Store := preload("res://game/life_save.gd")
var atlas: Atlas
var book: Life.Book
var cast := Cast.new()
var layout: Layout
var bad := 0
var people := {}
var regions := {}
var centers := {}
var samples := 0
var worst := 99.0
var player_gap := 99.0
var blocked := 0
var contacts := 0
var jumped := 0
var drift := 0.0
var closest := ""
var districts := {}
const STOPS := ["26","43","65","12","56","63","32","71","33","35","16","46"]


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool,msg: String) -> void:
	if not ok:
		bad += 1
		if bad<10:
			printerr("Fehler in der Straße ",msg)


func _sim(start: int) -> Life:
	var w := Walk.new(atlas)
	w.street_blocked = layout.blocked
	w.minute = start
	return Life.new(w,book,420,start)


func _measure(sim: Life,groups: Array[String],where: Dictionary[String,Vector2],dt: float,region: String) -> void:
	var flow := cast.motion
	var w := sim.walker
	flow.advance(sim,groups,where,dt)
	var pts := PackedVector2Array()
	for x in flow.actors:
		var r := sim.residents[x.id]
		var point := x.pos
		people[x.id] = true
		if x.spot and not w.room:
			centers[r.at] = true
		samples += 1
		if not flow._clear(point):
			blocked += 1
			if blocked<=3:
				print("Blockade ",region," ",x.id," ",r.at," ",point," ",x.aim)
		var d := point.distance_to(w.current())
		player_gap = minf(player_gap,d)
		if d<0.72:
			contacts += 1
		for i in range(pts.size()):
			var gap := point.distance_squared_to(pts[i])
			if gap<worst*worst:
				worst = sqrt(gap)
				closest = "%s %d %s %s %s" % [region,sim.tick,groups[i],x.id,point]
			if gap<0.72*0.72:
				contacts += 1
		pts.append(point)
		if not x.fresh and x.step.length()>6.2*dt+0.001:
			jumped += 1
		if x.travelling:
			var offset := point.distance_to(where[x.id])
			if offset>drift+0.001 and offset>4 and floori(offset)>floori(drift):
				print("Rückstand ",region," ",sim.now()," ",x.id," ",point," → ",where[x.id]," von ",r.at," nach ",r.target," Beginn ",r.start)
			drift = maxf(drift,offset)


func _coverage() -> void:
	var sim := _sim(15)
	var w := sim.walker
	var slots := 0
	for day in range(7):
		for h in range(48):
			var ids: Array[String] = []
			var where: Dictionary[String,Vector2] = {}
			for r: Life.Resident in sim.residents.values():
				if r.inside():
					continue
				var p := r.position(atlas,sim.now())
				ids.append(r.id)
				where[r.id] = p
				regions[atlas.district(p)] = true
			_measure(sim,ids,where,1.0/60,"Woche")
			slots += 1
			sim.jump(30)
	check(sim.missed==0 and sim.failed.is_empty(),"Fälligkeiten")
	check(people.size()==420 and centers.size()==31,"Unvollständige Woche")
	print("Lagen ",slots," Regionen ",regions.keys()," Orte ",centers.size()," Personen ",people.size())
	_report("Woche")


func _report(label: String) -> void:
	print(label," Punkte ",samples," Mindestabstand ",snappedf(worst,0.001)," Spieler ",snappedf(player_gap,0.001),
		" Kollisionen ",contacts," gesperrt ",blocked," Sprünge ",jumped," Wegabweichung ",snappedf(drift,0.01)," ",closest)
	check(contacts==0 and blocked==0 and jumped==0 and worst>=0.85 and player_gap>=0.85 and drift<=4.0,label)
	worst = 99
	player_gap = 99
	drift = 0
	jumped = 0
	contacts = 0
	samples = 0
	blocked = 0


func _walk(sim: Life,key: String,frames: int,fast: bool) -> void:
	var w := sim.walker
	var name := atlas.district(atlas.points[key])
	districts[name] = true
	print(key," ",name)
	w.pos = atlas.points[key]+Vector2(0,3.8)
	w.fast = fast
	var mirror := _sim(w.minute)
	mirror.walker.fast = fast
	var dt := 1.0/30
	var crossings := 0
	var pairs := 0
	for i in range(frames):
		var ids: Array[String] = []
		var where: Dictionary[String,Vector2] = {}
		if i>10 and i<96:
			w.walk(Vector2.UP,dt,false,i>52)
		elif i>=96 and i<184:
			w.walk(Vector2.DOWN,dt)
		w.advance(dt)
		sim.sync()
		mirror.walker.advance(dt)
		mirror.sync()
		for r: Life.Resident in sim.residents.values():
			var p := cast._place(r,w,sim.now())
			if p.is_finite() and p.distance_squared_to(w.pos)<26*26:
				ids.append(r.id)
				where[r.id] = p
		_measure(sim,ids,where,dt*(12 if fast else 1),key)
		for x in cast.motion.actors:
			crossings += int(not x.travelling and x.step.length()>0.01)
			if x.partner and cast.motion.local[x.partner].partner==x.id:
				pairs += 1
				check(x.face.dot(x.pos.direction_to(cast.motion.local[x.partner].pos))>0.95,"Blickkontakt")
	check(Store.state(sim)==Store.state(mirror),"Einfluss der Kamera "+key)
	if key=="43":
		check(pairs>0 and crossings>0,"Gespräch und Bewegung")
	print("Schritte ",crossings," Zuwendungen ",pairs)
	_report(key)


func _opposite() -> void:
	# Zwei tatsächliche Wege in Gegenrichtung, auch in einer schmalen Gasse.
	var scenarios := 0
	for kind: String in ["Gasse","Achse"]:
		for edge in atlas.roads.values():
			if edge.kind!=kind or edge.length<28 or edge.court or edge.line.size()!=2:
				continue
			var sim := _sim(0)
			var ids: Array[String] = [Life.LENZ,Life.RIKA]
			var route := sim.routes.find(edge.a,edge.b,false)
			if not route or route.nodes.size()!=2:
				continue
			var duration := ceili(route.metres/3.5)
			for id in ids:
				var r := sim.residents[id]
				r.trail = route if id==Life.LENZ else sim.routes.find(edge.b,edge.a,false)
				r.mode = Life.Mode.WALK
				r.start = 0
				r.due = duration
			var w := sim.walker
			var dt := 1.0/30
			var first := route.sample(0.0)
			var last := route.sample(1.0)
			var axis := first.direction_to(last)
			w.pos = (first+last)*0.5
			for i in range(1,30*duration):
				w.advance(dt)
				var where: Dictionary[String,Vector2] = {}
				for id in ids:
					where[id] = sim.residents[id].position(atlas,sim.now())
				_measure(sim,ids,where,dt,kind)
			var a := cast.motion.local[Life.LENZ]
			var b := cast.motion.local[Life.RIKA]
			check((a.pos-b.pos).dot(axis)>route.metres-4.0,kind+" Gegenverkehr")
			print(kind," ",edge.id)
			_report("Gegenverkehr")
			scenarios += 1
			break
	check(scenarios==2,"Fehlende Engstelle")


func _indoors() -> void:
	var sim := _sim(0)
	var w := sim.walker
	var seen := {}
	for i in range(48):
		var by_room := {}
		for r: Life.Resident in sim.residents.values():
			if not r.inside():
				continue
			var room := cast._room(r)
			if room.is_empty():
				continue
			if not by_room.has(room):
				by_room[room] = []
			by_room[room].append(r.id)
		for room: String in by_room:
			w.room = room
			w.local = Vector2(w.book.rooms[room].size)/32
			var ids: Array[String] = []
			ids.assign(by_room[room])
			var where: Dictionary[String,Vector2] = {}
			for id in ids:
				where[id] = cast._place(sim.residents[id],w,sim.now())
			_measure(sim,ids,where,1.0/60,room)
			seen[room] = true
		sim.jump(30)
	print("Belegte Räume ",seen.size())
	check(seen.has("b054.saal") and seen.has("b051.laden"),"Schänke und Kramladen")
	_report("Innen")


func _pressure() -> void:
	var w := Walk.new(atlas)
	w.street_blocked = layout.blocked
	w.pos = atlas.points["33"]
	var stage := Life.new(w,book,420,0,true)
	var ids: Array[String] = []
	var where: Dictionary[String,Vector2] = {}
	for id in stage.residents:
		var r := stage.residents[id]
		r.at = "33"
		r.target = "33"
		ids.append(id)
		where[id] = w.pos
		if ids.size() in [20,40,80,100]:
			for i in range(5):
				_measure(stage,ids,where,1.0/60,"Marktdruck")
		if ids.size()==100:
			break
	check(cast.motion.actors.size()==100,"Andrang")
	_report("Marktdruck")


func run() -> void:
	atlas = load(Atlas.FILE)
	book = load(Life.Book.FILE)
	if not atlas.prepare() or not book.prepare(atlas):
		quit(1)
		return
	layout = Layout.new(atlas)
	cast.motion.market.layout = layout
	_coverage()
	_indoors()
	_opposite()
	_pressure()
	for key: String in STOPS:
		_walk(_sim(3*1440+1054),key,360,false)
	check(districts.size()==8,"Viertel "+str(districts.keys()))
	_walk(_sim(3*1440+1054),"43",960,true)
	_walk(_sim(3*1440+1054),"33",720,true)
	cast.free()
	print("Fußwege Fehler ",bad)
	quit(1 if bad else 0)
