extends "res://scenes/stadtleben.gd"
## Freies Spiel. Die Sprung- und Prüftasten der Arbeitsproben sind hier nicht belegt.
const Game := preload("res://game/freies_leben.gd")
const Save := preload("res://game/frei_save.gd")
const FreeHud := preload("res://scenes/frei_hud.gd")
const Crowd := preload("res://scenes/stadtvolk.gd")
const StreetView := preload("res://scenes/viertelbild.gd")
const Furniture := preload("res://scenes/hausrat.gd")
var game: Game
var board: FreeHud
var stamp := 0.0
var waiting := 0
var assignment := ""


func _init() -> void:
	storage = Save.new()
	activity.free()
	cast = Crowd.new()
	activity = cast


func _scenery() -> Scenery:
	var layout := Layout.new(plan)
	walker = Walk.new(plan,Game.Area.Record.new(plan))
	walker.street_blocked = layout.blocked
	walker.minute = 420
	walker.entry = "B-001.front"
	walker.room = "b001.stube"
	walker.local = Vector2(4,4)
	street = StreetView.new(layout)
	exterior.shader = TourShader
	return street


func _interior() -> ArrayMesh:
	material.shader = preload("res://scenes/stubenlicht.gdshader")
	var r := walker.book.rooms[walker.room]
	material.set_shader_parameter("size_m",Vector2(r.size)/16.0)
	material.set_shader_parameter("table",walker.book.bounds[r.id].get_center())
	material.set_shader_parameter("floor_y",walker.level())
	material.set_shader_parameter("cellar",1.0 if r.level<0 else 0.0)
	return Interior.make(walker,Furniture.decorate)


func _overlay() -> TourHud:
	board = FreeHud.new()
	panel = board
	return panel


func _attach(value: Game) -> void:
	game = value
	game.animated = true
	game.area.layout = street.layout
	game.area.lamps = street.lamps
	(cast as Crowd).area = game.area
	(storage as Save).active = game
	_bind(game.life,Life.LENZ)
	board.walker = walker
	board.pin = ""
	assignment = ""
	cast.tracked = ""
	previous_light = Vector2(-500,-500)
	_refresh_party()


func _ready() -> void:
	super._ready()
	if not life or not walker.book.errors.is_empty():
		push_error("Raumbuch unvollständig")
		set_physics_process(false)
		return
	var initial := Game.new(life)
	initial.start()
	_attach(initial)
	get_window().title = "LOWBORN   ·   Aschenfurt   /   Freies Leben"
	_notice("Du bist 18. Annet, Luz und Tilo kennen dich.   ·   H   Hilfe")


func _refresh_party() -> void:
	hero.reset_motion(walker.facing,walker.loaded)
	shown = ""
	cast.advance(0.01,walker,false)
	refresh()
	_facts()


func _resume() -> void:
	var result := storage.read(walker)
	if not result:
		_notice(storage.problem.replace("Prüfstand","Spielstand"))
		return
	walker = result.walker
	yaw = result.turn
	zoom = result.zoom
	_attach((storage as Save).candidates[result])
	_notice("Reserve geladen." if storage.recovered else "Aschenfurt geladen.")


func refresh() -> void:
	super.refresh()
	if cast:
		# Innen- und Außensimulation bleiben unabhängig vom Bildausschnitt.
		# Vorlauf für die halbe Bilddiagonale, Höhenunterschiede und Ankunft.
		(cast as Crowd).distance = maxf(29.0,zoom*(1.46 if panorama else 1.16)+6)


func _door_hint(c: Dictionary,label: String,permit: String) -> String:
	var hint := "E    "+label+"    /    "+permit
	if c.blocked or not game.day.data.job.is_empty():
		return hint
	if c.room=="b003.stube" and c.to=="b003.werk":
		return "E    Zum Schlafsaal    ·    freie Schlafstelle"
	if c.room in ["b003.werk","b001.boden","b109.oben","b054.gast"]:
		for option: Dictionary in game.day.actions(c):
			if option.id=="a.sleep":
				return "Leertaste    Schlafen oder ausruhen     ·     E    "+label+" / "+permit
	if c.inside and c.door.begins_with("B-") and c.room!="b184.stube":
		return hint
	if not c.inside and c.door.ends_with(".front") and c.house in Game.Alltag.BAKERIES:
		for option: Dictionary in game.day.actions(c):
			if option.id=="a.bread":
				return hint+"    ·    Leertaste    "+str(option.get("disabled","Brot kaufen · 2 K"))
		if walker.minute%1440 not in range(480,1080):
			return hint+"    ·    Brotverkauf 8–18 Uhr"
	match c.door:
		"B-003.front":
			return "E    Obdach    ·    Durch die Wärmestube zum kostenlosen Schlafsaal"
		"B-005.front","B-064.front":
			var offers: PackedStringArray = []
			for row: Dictionary in game.day.actions(c):
				match row.id:
					"a.work": offers.append(row.get("disabled","Last übernehmen · 3 K"))
					"a.unload": offers.append("Last zurückgeben")
					"a.courier": offers.append(row.get("disabled","Hofbrief · 3 K"))
			if offers.is_empty():
				offers.append("Heute keine weitere Last")
			return "Leertaste    Lastenzettel    ·    "+"    /    ".join(offers)+"    ·    Tür "+permit.to_lower()
		"B-002.front":
			if game.day.data.items[Game.Alltag.CARGO].holder=="player":
				return "Leertaste    Last an der Annahme abgeben    ·    E    Suppenhaus"
			return "E    Suppenhaus    ·    Leertaste    Ausgabe und Wasser"
		"B-051.front":
			if game.area.away.has(Life.LENZ):
				return "Lenz ist unterwegs    ·    Laden vorübergehend geschlossen"
		"B-017.front":
			for option: Dictionary in game.day.actions(c):
				if option.id=="a.tip":
					return hint+"    ·    Leertaste    Nach dem Ankauf fragen"
			return hint+"    ·    Ankauf 16–21 Uhr · mittwochs frei"
		"B-019.front":
			if not game.day.data.introduced:
				return hint+"    ·    Fenna kann dich bei Mira vorstellen"
		"B-109.front":
			if game.day.data.rent<=walker.minute:
				return "Leertaste    Mietstube    ·    12 K für sieben Tage"
		"B-184.front":
			if c.inside and game.day.data.items["pass.court"].holder=="player":
				return "Leertaste    Lieferbrief abgeben    ·    E    Zurück ins Freie"
	return hint


func _facts() -> void:
	var c := game.context()
	var goal := game.day.delivery()
	if goal!=assignment:
		if not board.pin or board.pin==assignment:
			board.pin = goal
		assignment = goal
	board.wallet = game.day.summary(c)
	board.risk = game.watch.summary(c)
	board.urgent = not game.watch.data.warning.is_empty() or game.day.data.jail
	board.pending = not game.day.data.job.is_empty()
	board.subject = ""
	board.activity = "Auf der Straße   ·   nähere dich einer Person oder einer Tür"
	board.marker = Vector2.INF
	if c.target:
		var r := life.residents[c.target]
		var duty: Dictionary = game.area.posts.get(c.target,{})
		var activity_name: String = r.action() if duty.is_empty() else duty.get("duty","Botengang")
		board.subject = r.person.title+"   ·   "+r.person.role
		if activity_name and activity_name!=r.person.role:
			board.subject += "   ·   "+activity_name
		if cast.on_stage.has(c.target):
			board.marker = view.unproject_position(cast.on_stage[c.target].position+Vector3.UP*2.15)
	cast.tracked = c.target
	if walker.room:
		board.location = plan.houses[c.house].title+"    /    "+walker.book.rooms[walker.room].title
		board.activity = "Im Raum    ·    "+c.feature+"    /    "+c.house
	if c.door:
		var p := walker.threshold()
		var label := walker.target(p) if walker.room else plan.houses[c.house].title+"    ·    "+plan.doors[c.door].kind
		var permit := "Frei" if c.allowed else "Kein Zutrittsrecht"
		if c.blocked:
			permit = "Belegt"
		elif c.kind=="window" and c.dark:
			permit = "Im Dunkeln prüfen"
		elif c.latched:
			permit = "Verriegelt"
		elif c.locked:
			permit = "Verschlossen"
		board.hint = _door_hint(c,label,permit)
	elif c.desk:
		board.hint = "E    "+c.feature
	elif c.well:
		board.hint = "E    Am Brunnen"
	elif c.stall:
		board.hint = "E    Marktstand    /    "+("Brot · 2 K" if walker.minute%1440 in range(480,1080) else "Verkauf 8–18 Uhr")
	elif game.denied:
		board.hint = game.denied
	elif not walker.ramp_near():
		board.hint = ""
	if game.day.data.jail:
		board.hint = "Leertaste    ·    Verfahren und Haft"
	board.queue_redraw()


func _notice(line: String) -> void:
	board.message = line
	remaining = 4.0
	board.warning = false


func _message() -> void:
	if game.message:
		_notice(game.message)
		board.warning = game.error
		game.message = ""


func _physics_process(dt: float) -> void:
	if not game or board.show_plan or board.help or board.menu:
		return
	if remaining>0:
		remaining -= dt
		if remaining<=0:
			board.message = ""
	if waiting>0:
		var count := mini(6,waiting)
		var time := walker.minute
		var jail: bool = game.day.data.jail
		game.elapse(count)
		waiting -= count
		if time+count!=walker.minute or jail!=game.day.data.jail or game.watch.data.warning:
			waiting = 0
		if waiting<=0:
			board.message = ""
			board.warning = false
			remaining = 0.0
			_refresh_party()
			if game.message=="Du ruhst dich aus":
				game.message = "Du bist wieder wach."
			_message()
		else:
			board.message = "Die Zeit vergeht …"
			board.warning = false
			board.queue_redraw()
		return
	var old := walker.current()
	var room := walker.room
	var tick := life.tick
	game.step(_direction(),dt,Input.is_key_pressed(KEY_CTRL),Input.is_key_pressed(KEY_SHIFT))
	var area := game.area
	if room!=walker.room:
		hero.reset_motion(walker.facing,walker.loaded)
		old = walker.current()
	hero.advance(dt,walker.current()-old,walker.facing,area.quiet,area.running,walker.loaded)
	activity.advance(dt,walker,false)
	if old!=walker.current() or tick!=life.tick or room!=walker.room:
		refresh()
	stamp -= dt
	if stamp<=0 or tick!=life.tick or area.moving:
		stamp = 0.14
		_facts()
	_message()


func _open(action: bool) -> void:
	board.menu = "Handeln" if action else "Tasche und Chronik"
	board.cursor = 0
	var c := game.context()
	board.options = game.actions(c)
	board.context_name = plan.houses[c.house].title if c.house and not c.inside else board.location
	board.motif = null
	var art: Array = game.area.book.register.motifs.get(c.district,[])
	if not art.is_empty():
		board.motif = load(art[2 if c.desk else (1 if action else 0)]) as Texture2D
	board.notes = game.day.status(c)+game.watch.status(c)
	if c.house:
		var h := plan.houses[c.house]
		board.notes.append("%s   ·   %s   ·   %s" % [c.house,h.title,h.access])
		var owner: String = c.deposit.owner
		if game.day.data.notices.get(owner,{}).has("find."+c.house) and life.residents.has(owner):
			board.notes.append(life.residents[owner].person.title+" vermisst etwas. Im Haus wird nachgesehen.")
	if c.target:
		var p := life.residents[c.target].person
		board.notes.append(p.title+"   ·   "+p.role+"   ·   "+p.work)
		for tie: Array in game.area.book.register.ties[c.target]:
			if life.residents.has(tie[1]):
				board.notes.append(tie[0]+"   ·   "+life.residents[tie[1]].person.title)
	board.notes.append_array(game.logbook)
	board.queue_redraw()


func _perform(id: String) -> void:
	board.menu = ""
	board.message = ""
	game.act(id)
	waiting = game.pending_minutes
	game.pending_minutes = 0
	_refresh_party()
	if waiting<=0:
		_message()


func _choose(i: int) -> void:
	if i<0 or i>=board.options.size():
		return
	var row: Dictionary = board.options[i]
	if row.get("disabled",""):
		board.cursor = i
		board.queue_redraw()
		return
	_perform(row.id)


func _scroll(amount: int) -> void:
	var choice := board.menu=="Handeln"
	var size := board.options.size() if choice else board.notes.size()
	board.cursor = clampi(board.cursor+amount*(1 if choice else FreeHud.LINES),0,maxi(0,size-1))
	board.queue_redraw()


func _key(k: Key) -> void:
	if waiting>0:
		return
	if board.menu:
		match k:
			KEY_ESCAPE,KEY_SPACE,KEY_I:
				board.menu = ""
			KEY_UP: _scroll(-1)
			KEY_DOWN: _scroll(1)
			KEY_LEFT: _scroll(-FreeHud.PAGE if board.menu=="Handeln" else -1)
			KEY_RIGHT: _scroll(FreeHud.PAGE if board.menu=="Handeln" else 1)
			_:
				if board.menu=="Handeln":
					if k in [KEY_ENTER,KEY_KP_ENTER,KEY_E]:
						_choose(board.cursor)
					elif k>=KEY_1 and k<=KEY_8:
						_choose(board.cursor/FreeHud.PAGE*FreeHud.PAGE+k-KEY_1)
		board.queue_redraw()
		return
	if board.help or board.show_plan:
		if k in [KEY_H,KEY_ESCAPE,KEY_M]:
			board.help = false
			board.show_plan = false
			board.queue_redraw()
		return
	if k==KEY_F4:
		board.visible = not board.visible
		return
	board.visible = true
	match k:
		KEY_H: board.help = true
		KEY_M: board.show_plan = true
		KEY_Q: yaw = posmod(yaw-1,8)
		KEY_R: yaw = posmod(yaw+1,8)
		KEY_Y: panorama = not panorama
		KEY_J:
			activity.enabled = not activity.enabled
			_notice("Umgebung an" if activity.enabled else "Umgebung aus")
		KEY_T: walker.fast = not walker.fast
		KEY_TAB: _notice(game.cycle())
		KEY_I: _open(false)
		KEY_SPACE: _open(true)
		KEY_ESCAPE:
			if game.day.data.job:
				_perform("a.cancel")
			else:
				board.help = true
		KEY_E:
			if not game.day.data.jail and not game.day.data.job and walker.enter_ramp():
				refresh()
			elif walker.threshold() and game.actions(game.context()).any(func(row: Dictionary) -> bool: return row.id=="pass"):
				_perform("pass")
			else:
				_open(true)
		KEY_N:
			if not game.day.data.jail and not game.day.data.job:
				_perform("wait")
		KEY_P:
			life.sync()
			_notice("Aschenfurt gespeichert." if storage.write(walker,yaw,zoom) else storage.problem.replace("Prüfstand","Spielstand"))
		KEY_O: _resume()
		_: return
	refresh()
	_facts()


func _unhandled_input(event: InputEvent) -> void:
	if not game or waiting>0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_key(event.keycode)
	elif event is InputEventMouseMotion:
		board.over(event.position)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			_key(KEY_ESCAPE)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if board.show_plan:
				board.over(event.position)
				board.pin = "" if board.pin==board.hovered else board.hovered
				board.queue_redraw()
			elif board.menu=="Handeln":
				_choose(board.choice(event.position))
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var diff := 1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			if board.menu:
				_scroll(diff)
			elif not board.show_plan and not board.help:
				zoom = clampf(zoom+2*diff,12,38)
				refresh()
				_facts()
