extends SceneTree
const Store := preload("res://game/life_save.gd")
const Life := preload("res://game/city_life.gd")
const Atlas := Life.Book.Atlas
const STEP := Life.STEP
var atlas: Atlas
var book: Life.Book
var bad := 0
var count := 0


func check(ok: bool,reason: String) -> void:
	count += 1
	if not ok:
		bad += 1
		if bad<14:
			printerr("P23b ",reason)


func _initialize() -> void:
	run.call_deferred()


func _roster(life: Life,n: int) -> void:
	var seen := {}
	var places := {}
	for due in life.calendar:
		for id: String in life.calendar[due]:
			check(not seen.has(id) and life.residents[id].due==due and due>life.tick,"Termin "+id)
			seen[id] = true
	for r: Life.Resident in life.residents.values():
		if r.inside():
			places[r.at] = places.get(r.at,0)+1
		var point := r.position(atlas,life.tick)
		check(point.is_finite() and atlas.LIMIT.has_point(point),"Ort "+r.id)
	for house in life.occupancy:
		check(places.get(house,0)==life.occupancy[house] and life.occupancy[house]<=book.capacity[house],"Belegung "+house)
	check(life.failed.is_empty() and life.residents.size()==n and seen.size()==n,"Roster "+life.failed)


func _week(n: int) -> void:
	var w := Life.Walk.new(atlas)
	w.minute = 0
	var start := Time.get_ticks_msec()
	var life := Life.new(w,book,n)
	_roster(life,n)
	var first := life.missed
	var arrivals := life.trips
	for i in range(7):
		life.jump(1440)
		_roster(life,n)
	print("Woche ",n," / ms ",Time.get_ticks_msec()-start," Ereignisse ",life.events," Wege ",life.trips-arrivals," Warteschlangen ",life.waits," Ausfälle ",life.missed-first)
	var missed := []
	for r: Life.Resident in life.residents.values():
		if r.misses>0:
			missed.append([r.id,r.misses])
	print("Abweichungen ",missed.slice(0,8))
	check(first==0 and life.missed==0,"Verpasste Termine")
	check(life.trips-arrivals==(9530 if n==420 else 940),"Wochenwege")


func fresh(start: int) -> Life:
	var w := Life.Walk.new(atlas)
	w.minute = start
	return Life.new(w,book,420,start)


func _roundtrip(life: Life,path: String) -> Life:
	var store := Store.new(path)
	store.current = life
	store.focus = Life.VEIT
	var t := Time.get_ticks_usec()
	var ok := store.write(life.walker,3,22)
	var written := Time.get_ticks_usec()-t
	check(ok,"Schreiben "+store.problem)
	if not ok:
		return life
	t = Time.get_ticks_usec()
	var copy := store.read(life.walker)
	var loaded := Time.get_ticks_usec()-t
	var bytes := 0
	for i in range(2):
		bytes = maxi(bytes,FileAccess.get_file_as_bytes(store.path_at(i)).size())
	print("P23 Tag ",life.tick/Life.DAY," Bytes ",bytes," Schreiben µs ",written," Lesen µs ",loaded)
	check(written<1000000 and loaded<3000000 and bytes<=Store.BUDGET,"Speichergrenzen")
	if not copy:
		check(false,store.problem)
		return life
	var sim := copy.simulation as Life
	check(copy.turn==3 and copy.zoom==22 and copy.tracked==Life.VEIT and sim.walker.fast==life.walker.fast,"Kamera und Zeitmaß")
	check(Store.state(sim)==Store.state(life),"Rücklesen")
	check(sim.walker.layer==life.walker.layer and sim.walker.pos==life.walker.pos and sim.walker.latched==life.walker.latched,"Ebene / Riegel")
	return sim


func _raw(path: String,bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _damage(path: String) -> void:
	var sim := fresh(1093)
	var store := Store.new(path)
	store.current = sim
	check(store.write(sim.walker,2,20),"Erste Generation")
	sim.jump(1)
	check(store.write(sim.walker,2,20),"Zweite Generation")
	var older := FileAccess.get_file_as_bytes(store.path_at(1))
	var good := FileAccess.get_file_as_bytes(store.path_at(0))
	var row: Dictionary = JSON.parse_string(older.get_string_from_utf8().split("\n",true,2)[2])
	var duplicate := row.duplicate(true)
	duplicate.life.people[1][0] = duplicate.life.people[0][0]
	var edge := row.duplicate(true)
	for data: Array in edge.life.people:
		if data[0]==Life.LENZ:
			data[14] = ["B-051","99","B-054"]
	var late := row.duplicate(true)
	late.life.people[0][7] = late.life.tick
	for invalid: Dictionary in [duplicate,edge,late]:
		_raw(store.path_at(1),Store.Envelope.envelope(invalid).to_utf8_buffer())
		var back := store.read(sim.walker)
		check(back!=null and back.serial==1 and store.recovered,"Fehlerhafte Nutzdaten abgewiesen")
	_raw(store.path_at(1),older.slice(0,320))
	check(store.read(sim.walker).serial==1 and store.recovered,"Abbruch")
	row.version = 2
	var newer := Store.Envelope.envelope(row).to_utf8_buffer()
	var huge := PackedByteArray()
	huge.resize(Store.BUDGET+1)
	for blob: PackedByteArray in [newer,huge]:
		_raw(store.path_at(1),blob)
		check(not store.write(sim.walker,0,20) and store.protected_version,"Schreibschutz")
		check(FileAccess.get_file_as_bytes(store.path_at(1))==blob and FileAccess.get_file_as_bytes(store.path_at(0))==good,"Stand unberührt")
	_raw(store.path_at(1),older)
	check(store.read(sim.walker).serial==2,"Reparierte Kopie")


func _time(scale: int) -> Life:
	var sim := fresh(1046)
	sim.hold("B-051.front",50)
	sim.walker.fast = scale==12
	if scale==0:
		sim.jump(600)
	else:
		for i in range(600*240/scale):
			sim.walker.advance(1.0/60)
			sim.sync()
	check(sim.tick==1646*STEP,"600 Minuten bei "+str(scale))
	return sim


func _long(path: String) -> void:
	var sim := fresh(0)
	var last := 0
	var trips := sim.trips
	for day: int in [7,30,100]:
		var start := Time.get_ticks_usec()
		sim.jump((day-last)*1440)
		print("Langlauf ",day," Tage, Abschnitt µs ",Time.get_ticks_usec()-start," Wege ",sim.trips-trips," Ausfälle ",sim.missed)
		check(not sim.missed and sim.tick==day*Life.DAY,"Langlauf")
		_roster(sim,420)
		sim = _roundtrip(sim,path)
		last = day


func _overtake(path: String) -> void:
	var sim := fresh(1048)
	var guard := sim.residents[Life.VEIT]
	var w := sim.walker
	for i in range(26*60*4):
		var here := guard.position(atlas,sim.now())
		var ahead := guard.position(atlas,sim.now()+1)
		if guard.trail and Atlas.cell(here)!=Atlas.cell(ahead):
			var dir := here.direction_to(ahead)
			var behind := here-dir*1.1+dir.orthogonal()*0.72
			if w.clear(behind) and w.clear(behind+dir*9.6) and Atlas.cell(behind)==Atlas.cell(here):
				w.pos = behind
				for frame in range(90):
					w.walk(dir,1.0/60,false,true)
					w.advance(1.0/60)
					sim.sync()
				var new_pos := guard.position(atlas,sim.now())
				print("Wachprobe ",i," ",behind," → ",w.pos," Wache ",here," → ",new_pos," Abstand ",(w.pos-new_pos).dot(dir)," Zellen ",Atlas.cell(behind)," ",Atlas.cell(w.pos))
				check((w.pos-new_pos).dot(dir)>0 and Atlas.cell(w.pos)!=Atlas.cell(behind) and Atlas.cell(w.pos)==Atlas.cell(new_pos),"Wache überholt")
				var next := _roundtrip(sim,path)
				var other := next.residents[Life.VEIT]
				check(other.position(atlas,next.now()).is_equal_approx(new_pos),"Gleicher Wachweg nach Laden")
				for frame in range(105):
					next.walker.walk(-dir,1.0/60,false,true)
					next.walker.advance(1.0/60)
					w.advance(1.0/60)
					next.sync()
					sim.sync()
				check(Atlas.cell(next.walker.pos)==Atlas.cell(behind) and next.walker.facing.dot(dir)<-0.99,"Über Grenze zurück")
				check(Store.state(next)==Store.state(sim),"Spielerumkehr ohne Änderung der Wache")
				_roster(next,420)
				return
		w.advance(1.0/60)
		sim.sync()
	check(false,"Keine begehbare Wachgrenze")


func _travel(path: String) -> void:
	var sim := fresh(1048)
	var w := sim.walker
	w.fast = true
	sim.hold("B-051.front",57)
	sim.lock("B-052.back",true)
	sim.routes.close("71.72",true)
	w.closed["71.72"] = true
	w.latched["b051.back"] = true
	var gate := atlas.gates["south"]
	var guard := sim.residents[Life.VEIT]
	check(guard.trail!=null and guard.person.id==Life.VEIT,"Veit auf dem Weg")
	var seen := {}
	var crossings := 0
	for j in range(26):
		var cell := Atlas.cell(guard.position(atlas,sim.tick))
		if not seen.has(cell):
			seen[cell] = true
			w.pos = gate.at
			w.layer = Atlas.WALL if crossings%2 else Atlas.GROUND
			crossings += 1
			var loaded := _roundtrip(sim,path)
			check(loaded.residents[Life.VEIT].position(atlas,loaded.tick).is_equal_approx(guard.position(atlas,sim.tick)),"Sektorübergabe")
			loaded.jump(13)
			var original := Store.state(sim)
			var after := fresh(w.minute)
			var file := Store.new(path)
			file.current = after
			var saved := file.read(after.walker)
			if saved:
				after = saved.simulation as Life
				check(Store.state(after)==original,"Anderer Weltzustand vor Laden")
				after.jump(13)
				check(Store.state(after)==Store.state(loaded),"Fortsetzung")
		sim.jump(1)
	check(crossings>=4,"Wachweg")
	sim.jump(18)
	var copy := _roundtrip(sim,path)
	check(copy.residents[Life.LENZ].mode==Life.Mode.EXIT,"Warten gespeichert")
	copy.jump(90)
	sim.jump(90)
	check(Store.state(sim)==Store.state(copy),"Wartefrist über Laden")


func _interruptions() -> void:
	var freight := fresh(416)
	var porter := freight.residents["npc.porter.annet"]
	freight.jump(1)
	check(porter.trail!=null and porter.loaded and porter.target=="B-229","Trägerin um 06:57")
	freight.jump(38)
	check(porter.inside() and porter.at=="B-229" and not porter.loaded,"Ankunft um 07:35")
	var sim := fresh(1078)
	sim.lock("B-054.front",true)
	sim.lock("B-054.back",true)
	sim.jump(46)
	var r := sim.residents[Life.LENZ]
	check(r.misses==1 and r.mode==Life.Mode.REST and r.at==r.person.wait_at,"Ersatzort")
	sim.lock("B-054.front",false)
	sim.jump(192)
	check(r.at==r.person.home and r.inside(),"Erholung")
	var shift := fresh(0)
	check(shift.residents["npc.wache.135"].action()=="Ruhetag","Ruhetag vor Mitternacht")
	shift.jump(1410)
	check(shift.residents["npc.wache.135"].trail!=null,"Aufbruch am Vorabend")
	shift.jump(30)
	check(shift.residents["npc.wache.135"].at=="03","Nachttermin")
	shift.jump(1440)
	check(shift.residents["npc.steward.uta"].person.keys[2]=="Tafelvertretung","Ausnahme")


func run() -> void:
	atlas = load(Atlas.FILE)
	book = load(Life.Book.FILE)
	if not atlas.prepare() or not book.prepare(atlas):
		printerr("P23b Import ",atlas.problem,book.problem)
		quit(1)
		return
	_week(40)
	_week(420)
	var folder := OS.get_cmdline_user_args()[0]
	_interruptions()
	var pace := Store.state(_time(1))
	check(pace==Store.state(_time(12)) and pace==Store.state(_time(0)),"Zeitraffer und Sprung")
	_overtake(folder.path_join("Überholen"))
	_travel(folder.path_join("Wache"))
	_damage(folder.path_join("Schutz"))
	_long(folder.path_join("Lang"))
	print("P23b Fehler ",bad," / ",count)
	quit(1 if bad else 0)
