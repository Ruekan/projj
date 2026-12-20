extends "res://scenes/tour_activity.gd"
## Die Kulisse liefert nur Ton und Rauch. Rollen hängen ausschließlich an dauerhaft lebenden IDs.
const Life := preload("res://game/city_life.gd")
const Footwork := preload("res://game/city_footwork.gd")
const Wardrobe := preload("res://scenes/life_wardrobe.gd")
const VISIBLE := 79
const NEAR := 64
var life: Life
var tracked := Life.LENZ
var on_stage: Dictionary[String,Actor] = {}
var local_count := 0
var overflow := 0
var places: Dictionary[String,Vector2] = {}
var near: Array[String] = []
var motion := Footwork.new()
var wardrobe := Wardrobe.new()


func _extras() -> int:
	return 0


func prepare(sim: Life) -> void:
	motion.market.layout = layout
	wardrobe.prepare(self,sim)


func _room(r: Life.Resident) -> String:
	match Life.Routes.house(r.at):
		"B-001": return "b001.boden" if r.action()=="Schlaf" else "b001.stube"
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
		return w.book.bounds[w.room].get_center()
	if w.room:
		return Vector2.INF
	var p := r.position(w.map,now)
	if p.distance_squared_to(w.pos)>58*58:
		return Vector2.INF
	return p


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
	var x := motion.local[r.id]
	var heading := x.face
	var step := Vector2.ZERO
	if not actor:
		if pool.is_empty():
			actor = Actor.new()
			add_child(actor)
		else:
			actor = pool.pop_back()
		wardrobe.fit(actor,r.id)
		actor.resting = 0.0
		actor.reset_motion(heading,r.loaded)
		actor.visible = true
		on_stage[r.id] = actor
	else:
		step = here-Vector2(actor.position.x,actor.position.z)
		if x.fresh or step.length_squared()>4.0:
			actor.reset_motion(heading,r.loaded)
			step = Vector2.ZERO
	actor.position = Vector3(here.x,_level(here,w),here.y)
	if full or r.trail or not step.is_zero_approx():
		actor.advance(dt,step,heading,false,false,r.loaded,r.action()=="Schlaf")
		if x.still>0.45 and x.spot and not r.loaded and r.action()!="Schlaf":
			_idle(actor,x)


func _idle(actor: Actor,x: Footwork.Pedestrian) -> void:
	var clock := actor.clock
	var phase := clock*(0.62+0.031*(x.number%11))
	var attention := smoothstep(0.45,0.98,sin(phase))
	var turn := sin(clock*1.27)*0.34*attention
	actor.head.rotation.y += turn
	actor.chest.rotation.y += 0.1*turn
	actor.head.rotation.x += 0.18*attention if x.spot.counter else 0.08*attention*sin(clock*4.2)
	# Beim Umschauen oder Feilschen den Unterarm gelegentlich anheben.
	var side := x.number%2
	var gesture := smoothstep(0.55,0.94,sin(phase*1.19))
	if x.partner:
		var phrase := sin(life.now()*1.14)*(1.0 if x.id<x.partner else -1.0)
		gesture = smoothstep(0.15,0.9,phrase)
		actor.head.rotation.x += 0.1*maxf(0,-phrase)*sin(clock*5.2)
	elif not x.spot.counter:
		gesture *= 0.25
	actor.forearms[side].rotation.x -= gesture*0.81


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
	life.sync()
	places.clear()
	near.clear()
	var now := life.now()
	for r in life.residents.values():
		var p := _place(r,w,now)
		if p==Vector2.INF:
			continue
		places[r.id] = p
		near.append(r.id)
	motion.advance(life,near,places,dt)
	for x in motion.actors:
		places[x.id] = x.pos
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
