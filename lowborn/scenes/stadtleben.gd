extends "res://scenes/stadtspaziergang.gd"
## F6-Beobachtung. Die alten Einstiege bleiben getrennt.
const Life := preload("res://game/city_life.gd")
const Cast := preload("res://scenes/life_cast.gd")
const Board := preload("res://scenes/life_hud.gd")
var life: Life
var panel: Board
var cast: Cast
const Store := preload("res://game/life_save.gd")
var population := 420


func _init() -> void:
	storage = Store.new()
	activity.free()
	cast = Cast.new()
	activity = cast


func _overlay() -> TourHud:
	panel = Board.new()
	return panel


func _ready() -> void:
	super._ready()
	if not street:
		return
	var week := load(Life.Book.FILE) as Life.Book
	if not week.prepare(plan):
		push_error(week.problem)
		set_physics_process(false)
		return
	life = Life.new(walker,week,population,walker.minute)
	if life.failed:
		push_error(life.failed)
		set_physics_process(false)
		return
	cast.prepare(life)
	_bind(life,panel.tracked)
	get_window().title = "LOWBORN   ·   Stadtleben"
	refresh()


func _bind(sim: Life,who: String) -> void:
	life = sim
	panel.life = sim
	cast.life = sim
	panel.tracked = who
	cast.tracked = who
	var store := storage as Store
	store.current = sim
	store.focus = who


func _resume() -> void:
	var result := storage.read(walker)
	if not result:
		_notice(storage.problem)
		return
	walker = result.walker
	panel.walker = walker
	yaw = result.turn
	zoom = result.zoom
	_bind(result.simulation as Life,result.tracked)
	hero.reset_motion(walker.facing,walker.loaded)
	shown = ""
	_notice("Reserve geladen." if storage.recovered else "Stadtleben geladen.")


func _observe(who: String,minute: int) -> void:
	var r := life.residents[who]
	var target := (walker.minute/1440)*1440+minute
	if target<walker.minute:
		target += 1440
	while r.person.keys[posmod(target/1440,7)]=="frei":
		target += 1440
	walker.fast = false
	life.jump(target-walker.minute)
	panel.tracked = who
	cast.tracked = who
	_nearby()


func _nearby() -> void:
	var r := life.residents[panel.tracked]
	var p := r.position(plan,life.now())
	var normal := Vector2.DOWN
	if r.inside():
		normal = plan.doors[Life.Routes.door(r.at)].normal
	var found := false
	for i in range(24):
		var candidate := p+normal.rotated(0.35+0.79*i)*(4.5-1.5*(i/8))
		if walker.clear(candidate):
			walker.pos = candidate
			found = true
			break
	if not found:
		_notice("Kein freier Platz in der Nähe.")
		return
	walker.room = ""
	walker.local = Vector2.ZERO
	walker.layer = Atlas.GROUND
	walker.entry = ""
	walker.facing = walker.pos.direction_to(p)
	hero.reset_motion(walker.facing,walker.loaded)
	yaw = posmod(roundi(atan2(normal.x,normal.y)/(PI/4)),8)
	zoom = 20
	hud.message = ""
	refresh()


func refresh() -> void:
	super.refresh()
	if not life:
		return
	life.sync()
	var door := walker.threshold()
	if not walker.room and door and door.entrance=="B-051.front" and not life.shop_open():
		hud.hint = "Lenz’ Kramladen    ·    geschlossen"
	if life.held.get("B-051.front",0)>life.tick+1 and panel.tracked==Life.LENZ and not walker.room:
		hud.hint = "Ladentür belegt bis "+Life.Clock.display(ceili(life.held["B-051.front"]/4.0))


func _physics_process(dt: float) -> void:
	if not life:
		return
	life.sync()
	super._physics_process(dt)
	if hud.show_plan or hud.help:
		return
	life.sync()
	panel.marker = Vector2.INF
	if cast.on_stage.has(panel.tracked):
		panel.marker = view.unproject_position(cast.on_stage[panel.tracked].position+Vector3.UP*2.35)
	hud.queue_redraw()


func _action(code: Key) -> void:
	if code==KEY_P:
		life.sync()
		(storage as Store).focus = panel.tracked
	var pair := walker.threshold()
	if code==KEY_E and not walker.room and pair and pair.entrance=="B-051.front" and not life.shop_open() and not walker.inspection_key:
		_notice("Laden geschlossen. K wechselt den Prüfschlüssel.")
		return
	super._action(code)


func _unhandled_input(event: InputEvent) -> void:
	if not life:
		return
	if event is InputEventKey and event.pressed and not event.echo and not hud.help and not hud.show_plan:
		match event.keycode:
			KEY_B: _observe(Life.LENZ,1079)
			KEY_C: _observe(Life.RIKA,488)
			KEY_G: _observe(Life.VEIT,1046)
			KEY_F: _nearby()
			KEY_N: life.jump(30)
			KEY_X: life.jump(480)
			KEY_T: walker.fast = not walker.fast
			KEY_U:
				life.hold("B-051.front",20)
				_notice("Ladentür für 20 Minuten belegt.")
			_:
				super._unhandled_input(event)
				return
		refresh()
		return
	super._unhandled_input(event)
