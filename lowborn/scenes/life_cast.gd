extends "res://scenes/tour_activity.gd"
## Die Kulisse liefert nur Ton und Rauch. Rollen hängen ausschließlich an dauerhaft lebenden IDs.
const Life := preload("res://game/city_life.gd")
const VISIBLE := 79
const NEAR := 64
var life: Life
var tracked := Life.LENZ
var on_stage: Dictionary[String,Actor] = {}
var local_count := 0
var overflow := 0
var places: Dictionary[String,Vector2] = {}
var near: Array[String] = []


func _extras() -> int:
	return 0


func _variant(r: Life.Resident) -> int:
	if r.id in Life.Book.FIRST:
		return Life.Book.FIRST.find(r.id)
	if r.id.begins_with("npc.wache.") or r.id.begins_with("npc.guard."):
		return 10+int(r.id.hash()%3)
	return 13+int(r.id.hash()%16)


var models: Dictionary[int,Actor] = {}


func prepare(sim: Life) -> void:
	for r: Life.Resident in sim.residents.values():
		var key := _variant(r)
		if models.has(key):
			continue
		var model := Actor.new()
		model.visible = false
		add_child(model)
		model.dress(_costume(r))
		models[key] = model


func _fit(actor: Actor,model: Actor) -> void:
	# Geometrie und Material teilen, Gelenke und Gang bleiben pro Figur getrennt.
	if actor.rig and actor.appearance.parts==model.appearance.parts:
		return
	if actor.rig:
		actor.rig.free()
	actor.appearance.parts.assign(model.appearance.parts)
	actor.rig = model.rig.duplicate(0) as Node3D
	actor.add_child(actor.rig)
	actor.chest = actor.rig.get_child(model.chest.get_index()) as Node3D
	actor.head = actor.chest.get_child(model.head.get_index()) as Node3D
	actor.cargo = actor.chest.get_child(model.cargo.get_index()) as MeshInstance3D
	actor.thighs.clear()
	actor.shins.clear()
	actor.feet.clear()
	actor.arms.clear()
	actor.forearms.clear()
	# Beide Knochen der Zweigelenklösung liegen im selben Koordinatensystem.
	for i in range(model.thighs.size()):
		actor.thighs.append(actor.rig.get_child(model.thighs[i].get_index()) as Node3D)
		actor.shins.append(actor.rig.get_child(model.shins[i].get_index()) as Node3D)
		actor.feet.append(actor.rig.get_child(model.feet[i].get_index()) as Node3D)
		actor.arms.append(actor.chest.get_child(model.arms[i].get_index()) as Node3D)
		actor.forearms.append(actor.chest.get_child(model.forearms[i].get_index()) as Node3D)


func _costume(r: Life.Resident) -> Actor.Look:
	var k := r.id.hash()
	var costume := Actor.Look.new(0)
	costume.parts.assign([k%3,(k/5)%3,(k/17)%4,(k/41)%4,(k/11)%4,(k/13)%3,(k/31)%3,(k/37)%3,(k/47)%4,(k/59)%3])
	if r.id.begins_with("npc.guard.") or r.id.begins_with("npc.wache."):
		costume = Actor.Look.new(4)
		costume.parts[1] = (k/3)%3
		costume.parts[3] = k%4
	match r.id:
		Life.LENZ: costume.parts.assign([2,0,1,3,2,1,0,1,2,1])
		Life.RIKA: costume.parts.assign([0,1,2,0,1,2,1,0,2,2])
		"npc.smith.hanno": costume = Actor.Look.new(3)
	return costume


func _room(r: Life.Resident) -> String:
	match Life.Routes.house(r.at):
		"B-051":
			if r.action()=="Schlaf":
				return "b051.dach"
			return "b051.wohnung" if r.action() in ["Brot","Frühstück","Abendbrot"] else "b051.laden"
		"B-052": return "b052.kontor"
		"B-054":
			if r.action()=="Schlaf":
				return "b054.gast"
			return "b054.saal"
		"B-078": return "b078.oben" if r.action()=="Schlaf" else "b078.werk"
		"B-108": return "b108."+("kammer" if r.action()=="Schlaf" else "stube")
		"B-138": return "b138.kammer" if r.action()=="Schlaf" else "b138.halle"
		"B-158": return "b158.halle"
	return ""


func _place(r: Life.Resident,w: Walk,now: float) -> Vector2:
	if r.inside():
		if w.room.is_empty() or _room(r)!=w.room:
			return Vector2.INF
		var desk := w.book.bounds[w.room]
		var seat := desk.get_center()+Vector2(1.38,0)
		if r.id==Life.RIKA:
			seat = desk.get_center()+Vector2(0,1.32)
		elif r.id=="npc.tap.tilo":
			seat = Vector2(6.75,2.1)
		elif r.id!=Life.LENZ:
			var size := Vector2(w.book.rooms[w.room].size)/16.0
			seat = Vector2(size.x-1.09-(r.id.hash()%3)*0.78,size.y-1.26)
		return seat
	if w.room:
		return Vector2.INF
	var p := r.position(w.map,now)
	if p.distance_squared_to(w.pos)>58*58:
		return Vector2.INF
	if r.trail or r.mode==Life.Mode.ENTRY:
		return p
	# Anker auf dem Platz freihalten. Der Versatz ist für dieselbe ID immer gleich.
	var seed_id := r.id.hash()
	var shift := Vector2.RIGHT.rotated(seed_id%197)*minf(4.5,0.94+(seed_id%17)*0.21)
	return p+shift if w.clear(p+shift) else p


func _rank(a: String,b: String) -> bool:
	if a==tracked or b==tracked:
		return a==tracked and b!=tracked
	var da := places[a].distance_squared_to(life.walker.current())
	var db := places[b].distance_squared_to(life.walker.current())
	return a<b if da==db else da<db


func _level(p: Vector2,w: Walk) -> float:
	if w.room:
		return w.level()+0.16
	for bridge in w.map.bridges:
		if Atlas.nearest(p,bridge.line[0],bridge.line[-1]).distance_squared_to(p)<6.5:
			return w.map.height(p)+0.29
	return w.map.height(p)+0.115


func _actor(r: Life.Resident,here: Vector2,w: Walk,dt: float,full: bool) -> void:
	var actor: Actor = on_stage.get(r.id)
	var heading := Vector2.DOWN.rotated((r.id.hash()%16)*PI/8)
	if r.trail:
		var t := r.progress(life.now())
		heading = r.trail.sample(t-0.002).direction_to(r.trail.sample(t+0.002))
	elif w.room:
		heading = here.direction_to(w.book.bounds[w.room].get_center())
	var step := Vector2.ZERO
	if not actor:
		if pool.is_empty():
			actor = Actor.new()
			add_child(actor)
		else:
			actor = pool.pop_back()
		_fit(actor,models[_variant(r)])
		actor.resting = 0.0
		actor.reset_motion(heading,r.loaded)
		actor.visible = true
		on_stage[r.id] = actor
	else:
		step = here-Vector2(actor.position.x,actor.position.z)
		if step.length_squared()>4.0:
			actor.reset_motion(heading,r.loaded)
			step = Vector2.ZERO
	actor.position = Vector3(here.x,_level(here,w),here.y)
	if full or r.trail:
		actor.advance(dt,step,heading,false,false,r.loaded,r.action()=="Schlaf")


func advance(dt: float,w: Walk,paused: bool) -> void:
	if not life:
		return
	var dark := w.minute%1440>=1120 or w.minute%1440<410
	_mix(dt,w,dark)
	if paused:
		return
	_chimneys(w.pos)
	for plume in smoke:
		if w.room:
			plume.visible = false
	if w.room:
		focus = Vector2(-100,-100)
	places.clear()
	near.clear()
	var now := life.now()
	for r in life.residents.values():
		var p := _place(r,w,now)
		if p==Vector2.INF:
			continue
		places[r.id] = p
		near.append(r.id)
	near.sort_custom(_rank)
	overflow = maxi(0,near.size()-VISIBLE)
	local_count = mini(NEAR,near.size())
	if overflow:
		near.resize(VISIBLE)
	for id: String in on_stage.keys():
		if id not in near:
			var actor := on_stage[id]
			actor.visible = false
			pool.append(actor)
			on_stage.erase(id)
	for i in range(near.size()):
		var id := near[i]
		_actor(life.residents[id],places[id],w,dt,i<local_count)
