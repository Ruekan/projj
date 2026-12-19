extends "res://tests/p03.gd"
## P20 prüft nur künstliche Spielstände. Die bisherigen Tests laufen weiterhin getrennt.
const Plan := Day.City.Plan
const Land := Map.Land
var src: String
var checked_paths := 0
var state_max := 0
var captures := 0


func _encoded(data: Variant) -> String:
	return JSON.stringify(data,"",true,true)


func _decode(data: Dictionary, label: String) -> Day:
	var state := State.new()
	var copy := data.duplicate()
	copy.serial = 9
	var envelope := Store.envelope(copy)
	state_max = maxi(state_max,envelope.to_utf8_buffer().size())
	captures += 1
	var disk: Dictionary = JSON.parse_string(envelope.split("\n",true,2)[2])
	var ok := state.restore(disk,Look.OPTIONS,Look.SETS[1])
	check(ok,label+" "+state.problem)
	return state.day if ok else Day.new()


func _distinct(room: String, edge: String, d: Day) -> void:
	_place(d,room,edge)
	d.watch.leave()
	d.city.leave()


func _continue(a: Day, b: Day, steps: int, label: String) -> void:
	check(_same(a,b),label+" Startzustand")
	for i in range(steps):
		a.tick(1.0/60,Vector2.ZERO,true,false)
		b.tick(1.0/60,Vector2.ZERO,true,false)
		if i in [0,18,26,59,steps-1]:
			check(_same(a,b),label+" Schritt "+str(i+1))


func _legacy() -> void:
	var history: Array = JSON.parse_string(FileAccess.get_file_as_string(src.path_join("history.json")))
	check(history.size()==4,"Vier Altstände")
	for fixture: Dictionary in history:
		var version := int(fixture.version)
		folder = folder.get_base_dir().path_join("p20-v"+str(version))
		var dir := folder.path_join("ui")
		check(DirAccess.make_dir_recursive_absolute(dir)==OK,"Testordner")
		var slot := dir.path_join("manual-0.sav")
		_put(slot,fixture.envelope)
		_open()
		check(game.menu==Game.START and game.selection==0,"Startauswahl v%d" % version)
		_key(KEY_E)
		var d := game.day
		check(game.menu=="" and d.t.map.land!=null and game.hud.state==d and game.world.travel==d.t,
			"F5 Fortsetzen v%d" % version)
		check(FileAccess.get_file_as_string(slot)==fixture.envelope,"kein Überschreiben des Altstands")
		check(d.t.map.clear(d.t.room,d.t.foot) or d.t.elevated,"gültige Position")
		check(d.t.latched.size()==_door_count() and State.VERSION==4,"volle Türmenge")
		if version==1:
			check(d.iron==Iron.OWN and d.stashed and not d.loaded() and d.copper==0 and d.t.near()=="bed",
				"v1 Besitz im Stroh")
			check(game.hero.appearance.parts==Look.SETS[1] and game.zoom==1 and game.extra_turn==0,"v1 Standardansicht")
		else:
			check(game.hero.appearance.parts==Look.SETS[0] and is_equal_approx(game.zoom,0.78) and game.extra_turn==1,
				"v%d Darstellung" % version)
		match version:
			2:
				check(d.iron==Iron.STOLEN and d.watch.path.size()>1 and d.watch.event_left>0 and
					d.watch.in_sight and not d.watch.recognized,"v2 Suche laufend")
			3:
				check(d.now==719 and d.t.room==Plan.TRADE and d.t.near()=="03.back" and
					d.t.foot==Vector2(52.5,3.5)*16,"v3 Packhof statt lokaler Position")
			4:
				check(d.now==1170 and d.t.room==Plan.WALL and d.t.elevated and
					d.t.foot==Vector2(-47,23.5)*16,"v4 Wehrgang")
		var snapshot := game._snapshot()
		check(snapshot.version==4 and game.storage.write_slot(Store.AUTO,snapshot),"neuer Slot v%d" % version)
		var reread := game.storage.read_slot(Store.AUTO)
		if reread:
			_continue(d,reread.day,90,"Wiederanlauf v%d" % version)
			if version==2:
				check(d.watch.witnessed=="Diebstahl","v2 Beobachtung wird fortgesetzt")
			if version==3:
				check(d.now==720 and d.t.npc_room==Map.WORK,"v3 Schichtgrenze")
		else:
			check(false,"Wiederanlauf v%d" % version)
		check(FileAccess.get_file_as_string(slot)==fixture.envelope,"alt weiter verfügbar")
		for player in game.channels:
			player.stop()
		game.free()


func _door_count() -> int:
	var d := Day.new()
	d.enable_world()
	return d.t.latched.size()


func _gates() -> void:
	store = Store.new(Look.OPTIONS,Look.SETS[1],folder.path_join("gates"))
	for x: int in [Land.WEST,Land.EAST]:
		for deck: bool in [false,true]:
			for at: int in [480,1170]:
				var d := Day.new()
				d.enable_world()
				d.advance(at-d.now,true)
				d.t.foot = Vector2(x,Land.GATE)*16
				d.t.room = d.t.map.land.district(d.t.foot)
				d.t.elevated = deck
				var data := _capture(d)
				data.view.turn = 7
				var label := "Tor %d oben %s Minute %d" % [x,deck,at]
				check(store.write_slot(Store.MANUAL,data),label+" schreiben")
				var slot := store.read_slot(Store.MANUAL)
				if not slot:
					check(false,label+" lesen")
					continue
				var t := slot.day.t
				check(_same(d,slot.day) and slot.turn==7 and t.room==Plan.WALL and t.elevated==deck,label)
				check(Land.height(t.foot,t.elevated)==(Land.DECK if deck else 0.0),label+" Höhe")
				var v := Vector2.DOWN if deck else Vector2.RIGHT
				t.walk(v,1.0,false,false,false,false)
				check(t.elevated==deck and t.foot.distance_to(d.t.foot+v*66)<0.1,label+" Weiterweg")
				t.walk(-v,1.0,false,false,false,false)
				check(t.elevated==deck and t.foot.distance_to(d.t.foot)<0.1,label+" Rückkehr")
				data.erase("elevated")
				data.serial = 1
				check(not State.new().restore(data,Look.OPTIONS,Look.SETS[1]),label+" keine erfundene Ebene")


func _thresholds() -> void:
	var base := Day.new()
	base.enable_world()
	_place(base,Map.SHOP,Map.DESK)
	base.act("hire")
	base.advance(240,true)
	check(base.shift() and base.t.map.edges.size()==129,"Mittagsstand")
	var start := _capture(base)
	for id in base.t.map.edges:
		var edge := base.t.map.edges[id]
		for room: String in [edge.a,edge.b]:
			var label := room+"/"+id
			var d := _decode(start,label)
			_distinct(room,id,d)
			var before := _decode(_capture(d),label+" davor")
			check(_same(d,before) and before.t.near()==id,label+" Eingang")
			var dest := base.t.map.other(room,edge)
			d.act("cross")
			before.act("cross")
			check(d.t.room==dest and d.t.foot==base.t.map.points[dest][id] and _same(d,before),label+" Übergang")
			var after := _decode(_capture(d),label+" dahinter")
			_continue(d,after,3,label)
			checked_paths += 1
	check(checked_paths==258,"alle Seiten")


func _old_streets() -> void:
	var old := Day.new()
	old.enable_city()
	var n := 0
	var roads := 0
	var rooms := 0
	for room: String in old.t.map.rooms:
		if not old.t.map.outside(room):
			rooms += 1
			var edge: String = old.t.map.rooms[room].passages[0]
			_distinct(room,edge,old)
			var indoor := _decode(_capture(old),"Innenraum "+room)
			indoor.enable_world()
			check(indoor.t.room==room and indoor.t.foot==old.t.foot and indoor.t.near()==edge,room+" bleibt innen")
			continue
		for id: String in old.t.map.points[room]:
			_distinct(room,id,old)
			var d := _decode(_capture(old),"Straße "+room+" "+id)
			d.enable_world()
			var t := d.t
			check(t.map.outside(t.room) and not t.elevated and t.map.clear(t.room,t.foot),room+" freier Außenpunkt "+id)
			if id.begins_with("road."):
				roads += 1
				check(not t.map.edges.has(id),"alte Wegkante entfällt "+id)
			else:
				n += 1
				check(t.near()==id and t.room==room,"alte Interaktion "+room+" "+id+" → "+t.room+" "+t.near())
			check(_same(d,_decode(_capture(d),room+" v4")),"v3→4 stabil "+id)
	check(n==50 and roads==32 and rooms==107,"alte Adressen %d %d %d" % [n,roads,rooms])
	print("P20 v3 außen ",n," alte Wegenden ",roads," innen ",rooms)


func _iron_matrix() -> void:
	var total := 0
	for version in range(1,5):
		for index in range(State.IRON.size()):
			for hidden: bool in [false,true]:
				if hidden and index not in [Iron.OWN,Iron.STOLEN]:
					continue
				var d := Day.new()
				if version==3:
					d.enable_city()
				if version==4:
					d.enable_world()
				if index in [Iron.OWN,Iron.LOAN,Iron.DELIVERED]:
					_place(d,Map.SHOP,Map.DESK)
					if index==Iron.OWN:
						d.copper = 8
						d.act("sale")
					else:
						d.act("hire")
						_place(d,Map.STORE,Map.IRON)
						d.act("loan")
						if index==Iron.DELIVERED:
							_place(d,Map.WORK,Map.ANVIL)
							d.act("deliver")
				elif index==Iron.STOLEN:
					_place(d,Map.STORE,Map.IRON)
					d.act("steal")
				if hidden:
					_place(d,Map.MARKET,"bed")
					d.watch.leave()
					d.act("stash")
				var snapshot := _capture(d)
				if version==1:
					snapshot.version = 1
					snapshot.erase("view")
				var label := "v%d %s Stroh %s" % [version,State.IRON[index],hidden]
				check(snapshot.version==version and d.iron==index and d.stashed==hidden,label+" Vorbereitung")
				var restored := _decode(snapshot,label)
				restored.enable_world()
				d.enable_world()
				_continue(d,restored,5,label)
				check(restored.loaded()==(not hidden and index in [Iron.OWN,Iron.STOLEN,Iron.LOAN]),label+" Last")
				if index==Iron.DELIVERED:
					restored.act("deliver")
					check(restored.copper==4 and restored.iron==Iron.DELIVERED,label+" Lohn nur einmal")
				if index==Iron.LOAN:
					restored.advance(Day.CLOSE-restored.minute(),true)
					_place(restored,Map.MARKET,"box")
					restored.act("return")
					check(restored.copper==0 and restored.iron==Iron.STOCK and not restored.loaded(),label+" späte Rückgabe")
				total += 1
	check(total==28,"Barrenfälle")
	print("P20 Eisen ",total)


func _padded(data: Dictionary, size: int) -> String:
	var body := _encoded(data)
	var extra := size-Store.envelope(data).to_utf8_buffer().size()
	body += " ".repeat(extra)
	var text := Store.MAGIC+"\n"+body.sha256_text()+"\n"+body
	check(text.to_utf8_buffer().size()==size,"Randlänge")
	return text


func _limits() -> void:
	var d := Day.new()
	d.enable_world()
	for key: String in Store.SLOTS:
		var s := Store.new(Look.OPTIONS,Look.SETS[1],folder.path_join("limit-"+key))
		check(s.write_slot(key,_capture(d)),"Sicherungsdatei anlegen")
		var one := s._file(key,0)
		var two := s._file(key,1)
		var data := _capture(d)
		data.serial = 9
		data.day.copper = 11
		for delta in [-1,0,1]:
			_put(two,_padded(data,Store.MAX_BYTES+delta))
			var result := s.read_slot(key)
			check(result!=null and result.day.copper==(0 if delta>0 else 11) and s.recovered==(delta>0),
				"%s Größenrand %d" % [key,delta])
		var good := FileAccess.get_file_as_bytes(one)
		var bad := _capture(d)
		bad.padding = " ".repeat(Store.MAX_BYTES)
		check(not s.write_slot(key,bad) and FileAccess.get_file_as_bytes(one)==good and
			not FileAccess.file_exists(two+".tmp"),"zu große Ausgabe verworfen")
		var text := Store.envelope(data)
		_put(two,text.left(text.length()-1))
		check(s.read_slot(key)!=null and s.recovered and FileAccess.get_file_as_bytes(one)==good,"Abbruch mit gültiger Reserve")
		data.version = 5
		var newer := Store.envelope(data)
		_put(two,newer)
		check(s.read_slot(key)!=null and s.protected_version and not s.write_slot(key,_capture(d)) and
			FileAccess.get_file_as_string(two)==newer and FileAccess.get_file_as_bytes(one)==good,"v5 vor v4-Schreibzugriff geschützt")
		_put(one,"")
		check(s.read_slot(key)==null and s.protected_version and not s.write_slot(key,_capture(d)),"nur neue Version")
		_put(two,"truncated")
		check(s.read_slot(key)==null and s.present and not s.problem.is_empty(),"keine gültige Generation")


func _inventory() -> Dictionary:
	var d := Day.new()
	d.enable_city()
	var m := d.t.map
	var result := {"rooms":{},"edges":{},"retired":{},"points":{},"houses":{}}
	for key in m.edges:
		if key.begins_with("road."):
			var road := m.edges[key]
			result.retired[key] = [road.a,road.b]
	d.enable_world()
	for id in m.rooms:
		var r := m.rooms[id]
		result.rooms[id] = [r.zone,r.owner,r.size.x,r.size.y]
		for point: String in m.points[id]:
			var pos: Vector2 = m.points[id][point]
			result.points[id+"/"+point] = [pos.x,pos.y]
	for id in m.edges:
		var p := m.edges[id]
		result.edges[id] = [p.a,p.b,p.kind,p.lock_level,p.lock_group,p.free_from_a,p.free_from_b,
			d.city.plan.locks.get(id,0)]
	for key in m.building_titles:
		result.houses[key] = m.building_titles[key]
	return result


func _contract() -> void:
	var frozen: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src.path_join("legacy.json")))
	# JSON liefert auch ganzzahlige Koordinaten als float. Beide Seiten gleich dekodieren.
	var live: Dictionary = JSON.parse_string(_encoded(_inventory()))
	for key: String in live:
		check(live[key]==frozen.get(key),"ID-Vertrag "+key)
	var registry: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src.path_join("contract.json")))
	check(registry.save_version==State.VERSION and registry.max_bytes==Store.MAX_BYTES,"Format und Bytegrenze")
	check(registry.iron_states==State.IRON and registry.roles==Day.City.Officer.NAMES,"Eisen und Personal")
	check(registry.height_m.deck==Land.DECK and registry.height_m.ground==0,"Höhen")
	check(registry.gate_layers.west.xz_m==[float(Land.WEST),Land.GATE],"Westtor")
	check(registry.gate_layers.east.xz_m==[float(Land.EAST),Land.GATE],"Osttor")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or args[1].get_file()!="p20-test":
		quit(2)
		return
	src = args[0]
	folder = args[1]
	if src=="inventory":
		var file := FileAccess.open(folder,FileAccess.WRITE)
		file.store_string(_encoded(_inventory()))
		file.close()
		print("P20 Inventar")
		quit()
		return
	_contract()
	_legacy()
	folder = args[1]
	_gates()
	_limits()
	_iron_matrix()
	_old_streets()
	_thresholds()
	await process_frame
	OS.delay_msec(300)
	await process_frame
	print("P20 Türseiten ",checked_paths," Wiederherstellungen ",captures," größte Stichprobe ",state_max," Bytes")
	print("P20 Fehler ",errors," / ",count)
	quit(1 if errors else 0)
