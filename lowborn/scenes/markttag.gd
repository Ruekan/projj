extends "res://scenes/k02/showcase.gd"
## Persistence belongs to F5. The F6 studies and embedded previews do not write saves.
const Store := preload("res://game/save_store.gd")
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
	super._ready()
	_panel = hud as MarketHud
	if not storage and get_tree().current_scene == self:
		storage = Store.new(Look.OPTIONS,Look.SETS[1])
	_stamp = _changes()
	if storage:
		_inspect()
		if _panel.has_files:
			_open_book(true,false)
			refresh()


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
	return [day.t.map.layer(day.t.room),day.now/60,day.iron,day.stashed,day.copper,
		day.key,day.loaves,day.watch.witnessed_at,day.watch.witnessed,day.recoveries,hash(day.t.latched),
		hash(hero.appearance.parts)]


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
	super._physics_process(delta)
	_checkpoint()
