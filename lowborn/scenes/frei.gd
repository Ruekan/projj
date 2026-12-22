extends "res://scenes/stadtleben.gd"
## Freies Spiel. Die Sprung- und Prüftasten der Arbeitsproben sind hier nicht belegt.
const Game := preload("res://game/freies_leben.gd")
const Save := preload("res://game/frei_save.gd")
const FreeHud := preload("res://scenes/frei_hud.gd")
const Crowd := preload("res://scenes/stadtvolk.gd")
const StreetView := preload("res://scenes/viertelbild.gd")
const Furniture := preload("res://scenes/hausrat.gd")
const Streets := preload("res://scenes/stadttag.gd")
var town := Streets.new()
const Dress := preload("res://scenes/ausstaffierung.gd")
var outfit := Dress.new()
const Book := preload("res://scenes/abendbuch.gd")
var book := Book.new()
var release_game := false
var auto_day := -1
var game: Game
var board: FreeHud
var stamp := 0.0
var waiting := 0
var assignment := ""
var decision_opened := 0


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
	(street as StreetView).restore_static(plan,shapes)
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
	book.game = game
	auto_day = game.w.minute/1440
	game.animated = true
	game.area.layout = street.layout
	game.city.arrange()
	game.area.lamps = street.lamps
	(cast as Crowd).area = game.area
	(storage as Save).active = game
	_bind(game.life,Life.LENZ)
	if not town.get_parent():
		add_child(town)
	town.bind(game.city)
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
	add_child(outfit)
	_prepare_outside()
	var initial := Game.new(life)
	initial.start()
	_attach(initial)
	get_window().title = "LOWBORN   ·   Aschenfurt   /   Freies Leben"
	game.message = ""
	board.get_parent().add_child(book)
	book.dispatch.connect(_book_action)
	release_game = name=="AschenfurtRPG"
	if release_game:
		book.read_profile()
		board.quick = true
		board.shortcuts = book.bindings
		activity.enabled = book.ambience
		board.visible = false
		book.menu(true)
	_notice("Du bist 18 und hast kein Kupfer.   ·   H   Erste Schritte   ·   M   Orte und Ziele")


func _prepare_outside() -> void:
	# Dasselbe Straßenmaterial schon beim Laden im ersten Bild unter dem
	# Stubenboden rendern. Die erste Haustür bleibt dadurch reaktionsfähig.
	var shape := Streets.Batch.new()
	shape.box(Vector3(walker.local.x,walker.level()-0.12,walker.local.y),0.14,0.14,0.05,Streets.OAK)
	var sample := MeshInstance3D.new()
	sample.mesh = shape.mesh()
	sample.material_override = exterior
	sample.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(sample)
	RenderingServer.frame_post_draw.connect(sample.queue_free,CONNECT_ONE_SHOT)


func _refresh_party() -> void:
	hero.reset_motion(walker.facing,game.day._carried(Game.Alltag.IRON) or game.day._carried(Game.Alltag.CARGO))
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
	if game and outfit.is_inside_tree():
		outfit.refresh(game,hero,material,exterior)
		town.show_day(activity.enabled)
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
		"B-054.front":
			return hint+"    ·    Leertaste    Gästebett für 2 K" if game.day.data.guest<=walker.minute else hint+"    ·    Bett in der Gästestube"
		"B-078.front":
			return hint+"    ·    Leertaste    Bei Hanno nach Arbeit und Werkzeug sehen"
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


func _guidance(c: Dictionary) -> void:
	var d := game.day.data
	board.guidance = ""
	board.blocked = false
	board.need = ""
	if game.day.exhausted() and not d.jail:
		if int(d.thirst)>=85:
			board.need = "Durst · Wasser am Brunnen oder in B-001"
		elif int(d.hunger)>=85:
			board.need = "Hunger · Brot essen oder Suppe in B-002 / B-003"
		else:
			board.need = "Müde · Schlafboden B-001 oder Obdach B-003"
	if board.urgent:
		board.guidance = "Leertaste   Verfahren und Versorgung" if d.jail else "Leertaste   Dich stellen    ·    Oder entferne dich von der Wache"
		return
	if board.pending:
		board.guidance = "Versuch läuft weiter · Bleib in Reichweite oder brich mit Esc ab."
		if d.job.type=="sale":
			board.guidance = "Angebot offen · Leertaste für die Übergabe oder Esc zum Ablehnen"
		return
	if c.target:
		var reason := game.day.pocket_reason(c,c.target)
		# Aufrunden, damit außerhalb der Reichweite nie 1,65 m angezeigt wird.
		var gap := ("%.2f"%(ceilf(float(c.distance)*100.0-0.00001)/100.0)).replace(".",",")
		var title: String = life.residents[c.target].person.title
		board.blocked = not reason.is_empty()
		var prompt := "Leertaste   Reden oder Griff · Beute wählen" if not reason else "Taschendiebstahl · "+reason
		board.guidance = title+"    /    "+gap+" m    ·    "+prompt
		return
	var city_note := game.city.hint(c)
	if city_note and not board.need:
		board.guidance = city_note
		return
	if c.room=="b001.stube" and not c.door:
		board.guidance = "Geh zur grünen Tür und drücke E    ·    Leertaste   Wasser trinken    ·    H   Erste Schritte"
	elif c.well:
		board.guidance = "Leertaste    Kostenlos trinken"
	elif c.desk:
		board.guidance = "Leertaste    Handlungen am Möbel anzeigen"
	elif c.door:
		board.guidance = "Leertaste    Angebote und Zugang prüfen    ·    H   Hilfe zum Ort"
	elif board.pin and not walker.room:
		board.guidance = "Der Pfeil zeigt zum Eingang. Auf der Karte mit M kannst du das Ziel wechseln."
	elif not c.inside:
		board.guidance = "M   Ort suchen    ·    Leertaste   Handeln    ·    H   Spielhilfe"


func _decision() -> void:
	var j: Dictionary = game.day.data.job
	board.decision = ""
	board.detail = ""
	board.shortcut = ""
	if board.menu!="Handeln" or j.is_empty() or game.day.data.jail:
		return
	var piece := "%d Kupfer"%game.day.data.purses.get(j.get("target",""),0)
	if j.item and j.item!="cash":
		piece = game.day.data.items[j.item].name
	match j.type:
		"pocket":
			board.decision = "Taschendiebstahl    /    2 von 2"
			var name_tag: String = life.residents[j.target].person.title
			board.detail = "%s   ·   %s   ·   Unruhe %d/100"%[name_tag,piece,game.day.data.alert.get(j.target,0)]
			board.shortcut = "F   Beute einstecken"
		"search":
			board.decision = "Fach durchsuchen    /    2 von 2"
			board.detail = piece+"    ·    "+board.context_name
			board.shortcut = "F   Beute einstecken"
		"sale":
			board.decision = "Verkauf    /    2 von 2"
			board.detail = "%s bietet %d Kupfer für %s"%[Game.Alltag.BUYERS[j.trader][0],j.price,piece]
			board.shortcut = "F   Verkauf abschließen"
		"probe":
			board.decision = "Schloss    /    %d von 3"%(int(j.stage)+1)
			board.detail = "Werkzeug angesetzt   ·   %d Versuche übrig   ·   Schloss öffnen ist hörbar"%game.day.data.uses
	if board.decision:
		# Auch bei einem weiteren Eintrag (z. B. Aushang) bleibt Abbrechen die sichere Vorgabe.
		for i in range(board.options.size()):
			if board.options[i].id=="a.cancel":
				board.cursor = i
				break


func _topic() -> int:
	if board.urgent:
		return 6
	if board.show_plan:
		return 0
	if board.menu=="Tasche und Chronik":
		return 7
	var c := game.context(false)
	var job: Dictionary = game.day.data.job
	if job:
		return 1 if job.type=="pocket" else (5 if job.type=="sale" else 2)
	if board.menu=="Handeln" and board.cursor<board.options.size():
		var id := str(board.options[board.cursor].id).get_slice("/",0)
		match id:
			"a.pocket","a.empty","guide.range": return 1
			"a.probe","a.key","a.search","a.latch","a.cross","a.inspect","a.close": return 2
			"a.work","a.keep","a.courier","a.report","a.unload","a.loan","a.deliver","a.forge","a.return": return 3
			"a.sleep","a.rest","a.bread","a.eat","a.drink","a.soup","a.inn": return 4
			"a.offer","a.tip","a.intro","a.intro_info","a.rent","a.claim","a.fetch","a.store": return 5
			"a.shoes","a.kit","a.wear","a.buy": return 7
			"watch.read": return 6
	if c.target:
		return 1
	if game.day.exhausted() or c.house in ["B-002","B-003","B-039","B-054"] or c.well or c.stall:
		return 4
	if c.house in ["B-005","B-064","B-078","B-184"] or assignment:
		return 3
	if c.house in ["B-017","B-019","B-071","B-074","B-109"]:
		return 5
	return 2 if not c.home and (c.door or c.desk) else 0


func _help_key(k: Key) -> void:
	if k in [KEY_H,KEY_ESCAPE]:
		board.help = false
	elif k in [KEY_UP,KEY_LEFT]:
		board.turn_page(-1)
	elif k in [KEY_DOWN,KEY_RIGHT]:
		board.turn_page(1)
	elif k>=KEY_1 and k<=KEY_9:
		board.topic = k-KEY_1
	board.queue_redraw()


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
	_guidance(c)
	board.subject = ""
	board.activity = town.heard if town.heard else "Auf der Straße   ·   nähere dich einer Person oder einer Tür"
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
		board.hint = game.city.hint(c)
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
	if not game or book.visible or board.show_plan or board.help or board.menu:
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
	if release_game and walker.minute/1440>auto_day and not board.urgent and not board.pending:
		auto_day = walker.minute/1440
		_save_slot(4)
	var old := walker.current()
	var room := walker.room
	var tick := life.tick
	game.step(_direction(),dt,Input.is_key_pressed(KEY_CTRL),Input.is_key_pressed(KEY_SHIFT))
	var area := game.area
	if room!=walker.room:
		hero.reset_motion(walker.facing,game.day._carried(Game.Alltag.IRON) or game.day._carried(Game.Alltag.CARGO))
		old = walker.current()
	hero.advance(dt,walker.current()-old,walker.facing,area.quiet,area.running,game.day._carried(Game.Alltag.IRON) or game.day._carried(Game.Alltag.CARGO),not game.rpg.state.sitting.is_empty())
	activity.advance(dt,walker,false)
	if old!=walker.current() or tick!=life.tick or room!=walker.room:
		refresh()
	stamp -= dt
	if stamp<=0 or tick!=life.tick or area.moving:
		stamp = 0.14
		_facts()
	_message()


func _open(action: bool) -> void:
	if not action:
		book.open(game,book.last_tab)
		return
	board.menu = "Handeln"
	board.cursor = 0
	var c := game.context()
	board.options = game.actions(c)
	if action and c.target and not board.pending and not board.urgent and c.distance>Game.Alltag.REACH:
		board.options.insert(board.options.size()-1,{"id":"guide.range","label":"Taschendiebstahl",
			"disabled":game.day.pocket_reason(c,c.target)})
	board.context_name = plan.houses[c.house].title if c.house and not c.inside else board.location
	_decision()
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
	var accepted := game.act(id)
	waiting = game.pending_minutes
	game.pending_minutes = 0
	_refresh_party()
	if waiting<=0:
		_message()
		# Nur nach einem begonnenen Schritt anhalten. Die Spielregel prüft beim
		# Bestätigen erneut Ziel, Ort und Besitz. Kein Weiterklicken über eine Warnung.
		if accepted and board.pending and not board.urgent and id.begins_with("a."):
			_open(true)
			decision_opened = Time.get_ticks_msec()


func _choose(i: int) -> void:
	if i<0 or i>=board.options.size():
		return
	var row: Dictionary = board.options[i]
	if row.get("disabled",""):
		board.cursor = i
		board.queue_redraw()
		return
	if row.get("confirm",false):
		book.prompt(row,board.context_name)
		return
	_perform(row.id)


func _scroll(amount: int) -> void:
	var choice := board.menu=="Handeln"
	var size := board.options.size() if choice else board.notes.size()
	board.cursor = clampi(board.cursor+amount*(1 if choice else FreeHud.LINES),0,maxi(0,size-1))
	board.queue_redraw()


func _key(k: Key) -> void:
	if book.visible:
		book.key(k)
		return
	if waiting>0:
		return
	if board.help:
		_help_key(k)
		return
	if k==KEY_H:
		board.visible = true
		board.topic = _topic()
		board.help = true
		board.queue_redraw()
		return
	if board.menu:
		if board.decision:
			if k==KEY_ESCAPE:
				_perform("a.cancel")
				return
			if k==KEY_F and board.shortcut:
				_perform("a.confirm")
				return
			if k>=KEY_1 and k<=KEY_8 and Time.get_ticks_msec()-decision_opened<320:
				return
		match k:
			KEY_TAB:
				if board.menu=="Handeln" and not board.pending and not board.urgent:
					game.cycle()
					_facts()
					_open(true)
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
	if board.show_plan:
		if k in [KEY_ESCAPE,KEY_M]:
			board.show_plan = false
			board.queue_redraw()
		else:
			board.map_key(k)
		return
	if k==KEY_F4:
		board.visible = not board.visible
		return
	board.visible = true
	match k:
		KEY_M: board.show_plan = true
		KEY_Q: yaw = posmod(yaw-1,8)
		KEY_R: yaw = posmod(yaw+1,8)
		KEY_Y: panorama = not panorama
		KEY_J:
			activity.enabled = not activity.enabled
			book.ambience = activity.enabled
			if release_game:
				book.apply_settings()
			_notice("Umgebung an" if activity.enabled else "Umgebung aus")
		KEY_T: walker.fast = not walker.fast
		KEY_TAB: _notice(game.cycle())
		KEY_I: _open(false)
		KEY_SPACE: _open(true)
		KEY_ESCAPE:
			if game.day.data.job:
				_perform("a.cancel")
			else:
				book.menu(false)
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
			else:
				_notice("Leertaste   Verfahren fortsetzen" if game.day.data.jail else "Erst den Versuch beenden · Esc bricht ab")
		KEY_P:
			if release_game:
				if board.urgent or board.pending:
					book.slots(true)
					return
				book.page("Schnellspeicherung","LOWBORN    /    SPEICHERN",[book.command("Jetzt speichern","write/3","Schreibt eine neue Generation. Die letzte gültige Fassung bleibt erhalten.",true,"Speichern"),book.command("Anderen Platz wählen","save","Drei eigene Plätze sind verfügbar.")])
				book.mode = "menu"
				return
			life.sync()
			_notice("Aschenfurt gespeichert." if storage.write(walker,yaw,zoom) else storage.problem.replace("Prüfstand","Spielstand"))
		KEY_O:
			if release_game:
				book.slots(false)
				return
			_resume()
		_: return
	refresh()
	_facts()


func _unhandled_input(event: InputEvent) -> void:
	if not game or waiting>0:
		return
	if book.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			if book.change>=0:
				book.remap(event.keycode)
			else:
				book.key(event.keycode,event.unicode)
		elif event is InputEventMouseButton and event.pressed:
			book.mouse(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_key(book.input_key(event.keycode) if release_game and not board.menu and not board.help else event.keycode)
	elif event is InputEventMouseMotion:
		board.over(event.position)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			_key(KEY_ESCAPE)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if board.help:
				board.guide_click(event.position)
			elif board.show_plan:
				board.over(event.position)
				if event.position.x<255 and event.position.y>=102 and event.position.y<131:
					board.map_key(KEY_RIGHT)
				else:
					board.pin = "" if board.pin==board.hovered else board.hovered
				board.queue_redraw()
			elif board.menu=="Handeln":
				if board.decision and (event.double_click or Time.get_ticks_msec()-decision_opened<320):
					return
				_choose(board.choice(event.position))
			else:
				var button := board.quick_key(event.position)
				if button!=KEY_NONE:
					_key(button)
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var diff := 1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			if board.help:
				board.turn_page(diff)
			elif board.menu:
				_scroll(diff)
			elif not board.show_plan and not board.help:
				zoom = clampf(zoom+2*diff,12,38)
				refresh()
				_facts()


func _direction() -> Vector2:
	if not release_game:
		return super._direction()
	var horizontal := int(book.mapped(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(book.mapped(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var vertical := int(book.mapped(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(book.mapped(KEY_W) or Input.is_key_pressed(KEY_UP))
	return Vector2(horizontal,vertical).rotated(-yaw*PI/4)


func _save_slot(index: int) -> bool:
	life.sync()
	var store := book.store_at(index)
	if not store.write(walker,yaw,zoom):
		book.notice = store.problem.replace("Prüfstand","Spielstand")
		book.waiting = false
		book.queue_redraw()
		_notice(book.notice)
		return false
	book.last_slot = index
	book.apply_settings()
	_notice("Gespeichert   ·   "+Book.NAMES[index])
	return true


func _load_slot(index: int) -> void:
	var store := book.store_at(index)
	var value := store.read(walker)
	if not value:
		book.notice = store.problem.replace("Prüfstand","Spielstand")
		book.waiting = false
		book.queue_redraw()
		return
	if index<5:
		book.last_slot = index
		book.apply_settings()
	walker = value.walker
	yaw = value.turn
	zoom = value.zoom
	_attach(store.candidates[value])
	book.visible = false
	book.boot = false
	board.visible = true
	_notice("Reserve geladen." if store.recovered else "Aschenfurt geladen.")


func _book_action(id: String,amount: int) -> void:
	if id=="cancel":
		book.visible = false
		return
	if id=="back":
		if book.mode!="menu":
			book.menu(book.boot)
		elif not book.boot:
			book.visible = false
		return
	if not id.begins_with("sys."):
		book.visible = false
		if book.focus_only:
			_perform(id)
			return
		var page := book.tab
		var old_cursor := book.cursor
		game.use_item(id,amount)
		waiting = game.pending_minutes
		game.pending_minutes = 0
		_refresh_party()
		if waiting==0 and not board.urgent and not board.pending:
			book.open(game,page)
			book.select(old_cursor)
			book.notice = game.message
		_message()
		return
	var option := id.trim_prefix("sys.").get_slice("/",0)
	var i := int(id.get_slice("/",1))
	match option:
		"quit":
			get_tree().quit()
		"new","close":
			book.visible = false
			book.boot = false
			board.visible = true
		"title":
			get_tree().reload_current_scene()
		"list":
			book.slots(false)
		"save":
			book.slots(true)
		"load":
			_load_slot(i)
		"write":
			if _save_slot(i):
				book.visible = false
		"settings":
			book.settings()
		"bind":
			book.change = i
			book.notice = "Freien Buchstaben drücken   ·   Esc behält die bisherige Taste"
		"reset","scale","screen","volume","sound":
			if option=="scale":
				book.size_index = (book.size_index+1)%3
			if option=="screen":
				get_window().mode = Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			if option=="sound":
				activity.enabled = not activity.enabled
				book.ambience = activity.enabled
			if option=="volume":
				book.sound = book.sound+10 if book.sound<90 else (100 if book.sound<100 else 0)
			if option=="reset":
				book.bindings.clear()
			book.apply_settings()
			book.settings(book.cursor)
