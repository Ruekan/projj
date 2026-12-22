extends "res://scenes/life_cast.gd"
## Der Wachdienst hat Vorrang vor dem normalen Marktstand derselben Person.
const Area := preload("res://game/umfeld.gd")
var area: Area
var distance := 32.0


class Detail extends Footwork:
	const Senses := preload("res://game/wache/sinne.gd")
	var duties: Dictionary = {}
	var sounds: Dictionary = {}
	var sleeping := {}

	func _apply(x: Pedestrian,dt: float) -> void:
		if sleeping.has(x.id):
			x.pos = x.aim
			x.step = Vector2.ZERO
			return
		super._apply(x,dt)

	func _goal(x: Pedestrian,r: Life.Resident,anchor: Vector2,now: float) -> void:
		if sleeping.has(r.id):
			x.chat = false
			x.spot = null
			x.travelling = false
			x.aim = anchor
			x.course = anchor
			x.face = Vector2.RIGHT if anchor.x<3.0 else Vector2.LEFT
			return
		if not duties.has(r.id):
			super._goal(x,r,anchor,now)
			if not r.trail and sounds.has(r.id) and r.action()!="Schlaf":
				var face := Senses.listen(sounds[r.id],walk.room,anchor if x.fresh else x.pos,now)
				if not face.is_zero_approx():
					x.face = face
					x.chat = false
			return
		var point: Dictionary = duties[r.id]
		x.chat = false
		x.spot = null
		x.travelling = true
		x.face = point.face
		x.pivot = Vector2.INF
		x.speed = 3.3
		x.aim = anchor
		if not _clear(x.aim):
			for i in range(24):
				var side := Vector2.UP.rotated(i*PI/4)
				var at := anchor+side*(1.1+1.1*(i/8))
				if _clear(at):
					x.aim = at
					break
		x.course = x.aim


func prepare(sim: Life) -> void:
	# Die persönlichen Schnitte stehen sofort fest. Sichtbare Personen haben
	# immer Vorrang vor den Figuren der anderen sieben Viertel.
	wardrobe.spread_work = true
	super.prepare(sim)
	for i in range(8):
		_reserve()
	set_process(true)


func _reserve() -> void:
	var actor := Actor.new()
	actor.visible = false
	add_child(actor)
	wardrobe.fit(actor,Life.LENZ)
	pool.append(actor)


func _process(_delta: float) -> void:
	var until := Time.get_ticks_usec()+1900
	while Time.get_ticks_usec()<until:
		if pool.size()+on_stage.size()<VISIBLE:
			_reserve()
		elif not wardrobe.waiting.is_empty():
			var next: Wardrobe.Outfit = wardrobe.waiting.pop_back()
			if not next.head:
				wardrobe._sew(next)
		else:
			set_process(false)
			break


func _init() -> void:
	motion = Detail.new()


func _place(r: Life.Resident,w: Walk,now: float) -> Vector2:
	if not area or life!=area.life:
		return super._place(r,w,now)
	var at := area.place(r,now)
	if w.room and at.is_finite() and area.book.mats.get(w.room,{}).has(r.id) and area.asleep(r.id):
		(motion as Detail).sleeping[r.id] = true
	return at if w.room or at.distance_squared_to(w.pos)<distance*distance else Vector2.INF


func _actor(r: Life.Resident,here: Vector2,w: Walk,dt: float,full: bool) -> void:
	super._actor(r,here,w,dt,full)
	var body := on_stage[r.id]
	if (motion as Detail).sleeping.has(r.id):
		# Nur das Skelett hinlegen. Der Mittelpunkt bleibt für Schall und Nähe erhalten.
		body.heading = PI/2 if here.x<3.0 else -PI/2
		body.rotation.y = body.heading
		body.rig.rotation.x = -PI/2
		body.rig.position = Vector3(0,0.40,body.rig.scale.y*1.01)
		body.chest.rotation.x = 0.045+0.009*sin(body.clock*2.85)
		body.head.rotation = Vector3(0.10,0.32*sin(float(r.id.hash()%13)),0)
		body.cargo.visible = false
	elif not body.rig.position.is_zero_approx():
		body.rig.rotation = Vector3.ZERO
		body.rig.position = Vector3.ZERO
		body.set_load(r.loaded)


func advance(dt: float,w: Walk,paused: bool) -> void:
	var real := area and area.life==life
	(motion as Detail).duties = area.posts if real else {}
	(motion as Detail).sleeping.clear()
	(motion as Detail).sounds = area.watch_state.get("sounds",{}) if real else {}
	super.advance(dt,w,paused)
	if real and not paused:
		area.last = life.tick
		area.current_room = w.room
		area.positions = places
		# Ein sich drehender Körper ist noch nicht am Zielwinkel angekommen.
		area.faces.clear()
		for x in motion.actors:
			var body: Actor = on_stage.get(x.id)
			if body:
				var forward := body.transform.basis.z
				area.faces[x.id] = Vector2(forward.x,forward.z).normalized()
			else:
				area.faces[x.id] = x.face
