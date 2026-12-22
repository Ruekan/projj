extends "res://scenes/k02/showcase.gd"
## Persistence belongs to F5. The F6 studies and embedded previews do not write saves.
const Store := preload("res://game/save_store.gd")
const CitySetting := preload("res://scenes/city_setting.gd")
const Landscape := preload("res://scenes/landscape.gd")
var landscape: Landscape
var patrol: Array[Actor] = []
var patrol_shadows: Array[MeshInstance3D] = []
var actor_layer := ""
const State := Store.State
const BOOK := "Spielstände"
const START := "Fortsetzen"
const CONFIRM := "Bestätigen"
var storage: Store
var _panel: MarketHud
var _return_to := ""
var _request := ""
var _stamp: Array = []


func _ready() -> void:
	day.enable_world()
	super._ready()
	for i in range(3):
		var officer := Actor.new()
		var outfit := Look.new(4 if i<2 else 1)
		if i==2:
			outfit.parts[4] = 2
			outfit.parts[8] = 2
		elif i==1:
			outfit.parts[8] = 3
		officer.dress(outfit)
		actors.add_child(officer)
		patrol.append(officer)
		patrol_shadows.append(place.contact(Vector3.ZERO,0.94,0.61,actors))
	_actor()
	_panel = hud as MarketHud
	if not storage and get_tree().current_scene == self:
		storage = Store.new(Look.OPTIONS,Look.SETS[1])
	_stamp = _changes()
	if storage:
		_inspect()
		if _panel.has_files:
			_open_book(true,false)
			refresh()


func _make_setting(layer: String, scene: Node3D) -> Setting:
	var local := CitySetting.new(day.t.map, layer, style, scene)
	if layer==Map.MARKET and day.t.map.land:
		var region := Node3D.new()
		scene.add_child(region)
		landscape = Landscape.new(day.t.map,layer,style,region)
		local.neighbours.merge(landscape.neighbours)
		local.foundations.merge(landscape.foundations)
		local.bolts.merge(landscape.bolts)
		local.obstructions.append_array(landscape.obstructions)
		local.trees.merge(landscape.trees)
		local.lanterns.append_array(landscape.lanterns)
		local.hour_hand = landscape.hour_hand
		local.minute_hand = landscape.minute_hand
	return local


func _rebuild() -> void:
	# Bound the cache even when a player visits the entire town.
	var next := day.t.map.layer(day.t.room)
	if not cache.has(next) and cache.size()>=9:
		for key: String in cache.keys():
			if cache[key]!=place and key!=Map.MARKET:
				cache[key].body.queue_free()
				cache.erase(key)
				break
	super._rebuild()
	if day.t.map.outside(next):
		extra_turn = posmod(extra_turn,8)


func _aim() -> void:
	super._aim()
	if place is CitySetting:
		var city_place := place as CitySetting
		city_place.set_time(day.minute())
		if landscape and place.room==Map.MARKET:
			landscape.focus(day.t.foot/16)
		for house in city_place.foundations:
			city_place.foundations[house].visible = not house.visible


func _actor() -> void:
	super._actor()
	for i in range(patrol.size()):
		var actor := patrol[i]
		actor.visible = day.city!=null and day.city.staff[i].t.npc_room==day.t.room
		patrol_shadows[i].visible = actor.visible
		if actor.visible:
			var observer := day.city.staff[i].t
			var pt := Setting.at(observer.npc,0.034)
			if actor_layer!=day.t.room or actor.position.distance_to(pt)>0.21:
				actor.reset_motion(observer.npc_face)
			actor.position = pt
			patrol_shadows[i].position = pt+Vector3.UP*0.018
	actor_layer = day.t.room


func _inspect() -> void:
	var manual := storage.read_slot(Store.MANUAL)
	_panel.manual = manual.summary() if manual else storage.problem
	_panel.manual_alert = storage.recovered or storage.protected_version
	_panel.manual_ok = manual != null
	_panel.write_ok = not storage.protected_version
	_panel.manual_present = storage.present
	var auto := storage.read_slot(Store.AUTO)
	_panel.automatic = auto.summary() if auto else storage.problem
	_panel.auto_alert = storage.recovered or storage.protected_version
	_panel.auto_ok = auto != null
	_panel.has_files = _panel.manual_present or storage.present
	_panel.latest_auto = auto!=null and (not manual or auto.serial>manual.serial)
	_panel.queue_redraw()


func _open_book(starting: bool = false, inspect: bool = true) -> void:
	if inspect:
		_inspect()
	var items := {}
	if not starting:
		items.save = "Speichern"
	items.manual = "Manuell"
	items.auto = "Automatisch"
	items.back = "Neues Spiel" if starting else "Zurück"
	_show(START if starting else BOOK,items)
	if starting:
		selection = 1 if _panel.latest_auto else 0
		if not _panel.manual_ok and not _panel.auto_ok:
			selection = 2
	_panel.message = ""


func _snapshot() -> Dictionary:
	return State.capture(day,hero.appearance.parts,zoom,extra_turn,hero.heading)


func _changes() -> Array:
	return [day.t.map.layer(day.t.room),day.t.elevated,day.now/60,day.iron,day.stashed,day.copper,
		day.key,day.loaves,day.watch.witnessed_at,day.watch.witnessed,day.recoveries,hash(day.t.latched),
		hash(hero.appearance.parts),day.city.seen_at if day.city else -1]


func _checkpoint() -> void:
	if not storage or menu or dressing.visible:
		return
	var current := _changes()
	if current == _stamp:
		return
	_stamp = current
	if not storage.write_slot(Store.AUTO,_snapshot()):
		_panel.saved_at = -10.0
		day.reject("Autosave fehlgeschlagen. " + storage.problem,0)
	else:
		_panel.saved_at = world.anim
	refresh()


func _save() -> void:
	if not storage.write_slot(Store.MANUAL,_snapshot()):
		_panel.message = storage.problem
		_panel.queue_redraw()
		return
	_show()
	preview = false
	_panel.saved_at = -10.0
	day.tell("Spielstand gespeichert.",0)


func _load_slot(slot: String) -> void:
	# Read again after confirmation so a changed or damaged file cannot replace live state.
	var loaded := storage.read_slot(slot)
	if not loaded:
		var error := storage.problem
		_open_book(_return_to==START)
		_panel.message = error
		return
	day = loaded.day
	day.enable_world()
	hud.state = day
	world.travel = day.t
	pending = ""
	_request = ""
	_show()
	preview = false
	for player in channels:
		player.stop()
	var look := Look.new()
	look.parts.assign(loaded.outfit)
	hero.dress(look)
	zoom = loaded.zoom
	last_layer = ""
	last_smith = ""
	actor_layer = ""
	aimed_at = Vector2.INF
	lit_darkness = -1.0
	# Rebuild resets interior yaw on a normal door traversal, not on restore.
	if place.room != day.t.map.layer(day.t.room):
		_rebuild()
	extra_turn = loaded.turn
	_actor()
	hero.reset_motion(Vector2(sin(loaded.heading),cos(loaded.heading)),day.loaded())
	smith.resting = float(day.watch.asleep)
	smith.reset_motion(day.t.npc_face)
	_stamp = _changes()
	_panel.saved_at = -10.0
	var label := "Automatischer Spielstand" if slot==Store.AUTO else "Spielstand"
	if storage.recovered:
		day.tell("Sicherung geladen. " + storage.problem,0)
	else:
		day.tell(label+(" übernommen." if loaded.migrated else " geladen."),0)
	refresh()


func _question(action: String, prompt: String) -> void:
	_return_to = menu
	_request = action
	_panel.message = prompt
	_show(CONFIRM,{"cancel":"Abbrechen","accept":"Bestätigen"})


func _choose(index: int) -> void:
	if menu not in [BOOK,START,CONFIRM]:
		super._choose(index)
		return
	if index<0 or index>=choices.size():
		return
	var action: String = choices.keys()[index]
	match action:
		"cancel":
			_open_book(_return_to==START)
		"accept":
			match _request:
				"save":
					_open_book()
					_save()
				"new":
					_show()
					day.tell("Neuer Tag am Brunnen. P öffnet die Spielstände.",0)
				_:
					_load_slot(_request)
		"back":
			if menu==START:
				_question("new","Neu beginnen? Der nächste Autosave ersetzt den bisherigen.")
			else:
				_show()
		"save":
			if not _panel.write_ok:
				_panel.message = "Neuere Spielversion erforderlich."
			elif _panel.manual_ok:
				_question("save","Spielstand ersetzen? Der bisherige bleibt als Sicherung.")
			elif _panel.manual_present:
				_question("save","Die Dateien sind unlesbar. Wirklich ersetzen?")
			else:
				_save()
		Store.AUTO,Store.MANUAL:
			var auto := action==Store.AUTO
			if not (_panel.auto_ok if auto else _panel.manual_ok):
				_panel.message = _panel.automatic if auto else _panel.manual
			elif menu==START:
				_return_to = START
				_load_slot(action)
			else:
				_question(action,"Spielstand laden? Ungespeicherter Fortschritt geht verloren.")
	_panel.queue_redraw()


func _key(k: Key) -> void:
	if not storage or dressing.visible:
		super._key(k)
		return
	if k in [KEY_ESCAPE,KEY_H,KEY_I,KEY_TAB,KEY_P] and menu in [BOOK,START,CONFIRM]:
		if menu==CONFIRM:
			_open_book(_return_to==START)
		elif menu==BOOK:
			_show()
		return
	if k==KEY_P and menu in ["","Pause"]:
		_open_book()
		return
	super._key(k)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F2:
		if get_tree().current_scene==self and menu in ["Pause",START] and not dressing.visible:
			get_viewport().set_input_as_handled()
			get_tree().change_scene_to_file("res://scenes/frei.tscn")
			return
	if storage and not dressing.visible and event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT and menu in [BOOK,START,CONFIRM]:
			_key(KEY_ESCAPE)
			refresh()
			return
		if event.button_index==MOUSE_BUTTON_LEFT and menu=="Pause" and MarketHud.BOOK_BUTTON.has_point(event.position):
			_open_book()
			refresh()
			return
	super._input(event)
	if event is InputEventKey or event is InputEventMouseButton:
		_checkpoint()


func _physics_process(delta: float) -> void:
	var before: Array[Vector3] = []
	if day.city and not menu and not dressing.visible:
		for actor in patrol:
			before.append(actor.position)
	super._physics_process(delta)
	for i in range(before.size()):
		var actor := patrol[i]
		if actor.visible:
			var travel := actor.position-before[i]
			var step := Vector2(travel.x,travel.z) if travel.length()<0.3 else Vector2.ZERO
			actor.advance(delta,step,day.city.staff[i].t.npc_face,false,false,false)
	_checkpoint()
