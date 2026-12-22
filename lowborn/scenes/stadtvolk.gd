extends "res://scenes/life_cast.gd"
## Der Wachdienst hat Vorrang vor dem normalen Marktstand derselben Person.
const Area := preload("res://game/umfeld.gd")
var area: Area
var distance := 32.0


class Detail extends Footwork:
	var duties: Dictionary = {}

	func _goal(x: Pedestrian,r: Life.Resident,anchor: Vector2,now: float) -> void:
		if not duties.has(r.id):
			super._goal(x,r,anchor,now)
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
	super.prepare(sim)
	# Die Gelenke der Nahgruppe vor dem ersten Sichtwechsel anlegen.
	for i in range(VISIBLE):
		var actor := Actor.new()
		actor.visible = false
		add_child(actor)
		wardrobe.fit(actor,Life.LENZ)
		pool.append(actor)


func _init() -> void:
	motion = Detail.new()


func _place(r: Life.Resident,w: Walk,now: float) -> Vector2:
	if not area or life!=area.life:
		return super._place(r,w,now)
	var at := area.place(r,now)
	return at if w.room or at.distance_squared_to(w.pos)<distance*distance else Vector2.INF


func advance(dt: float,w: Walk,paused: bool) -> void:
	var real := area and area.life==life
	(motion as Detail).duties = area.posts if real else {}
	super.advance(dt,w,paused)
	if real and not paused:
		area.last = life.tick
		area.current_room = w.room
		area.positions = places
