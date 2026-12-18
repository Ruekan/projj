extends SceneTree

const Site := preload("res://rules/site.gd")
const Validator := preload("res://rules/validator.gd")
const BASE := "res://rules/sites/"
var failures := 0
var checks := 0
var smithy: Site
var fixture: Site


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("P00 Fehler ", message)


func _case(label: String, edit: Callable, expected: String) -> void:
	var site := fixture.duplicate_deep() as Site
	edit.call(site)
	var errors := Validator.check(site)
	var found := errors.is_empty() if expected.is_empty() else " ".join(errors).contains(expected)
	_check(found, "%s erwartet [%s], erhalten [%s]" % [label, expected, ", ".join(errors)])


func _run() -> void:
	var sites: Array[Site] = []
	_check(DirAccess.get_directories_at(BASE).is_empty(), "Gebäude direkt unter " + BASE + " ablegen")
	var files := DirAccess.get_files_at(BASE)
	files.sort()
	for file: String in files:
		if not file.ends_with(".tres"):
			continue
		var site := load(BASE + file) as Site
		_check(site != null, "Ressource " + file)
		if site == null:
			continue
		sites.append(site)
		if file == "smithy.tres":
			smithy = site
		var errors := Validator.check(site)
		_check(errors.is_empty(), file + " " + ", ".join(errors))
		print("P00 ", site.id, " Räume ", site.rooms.size(), " Übergänge ", site.passages.size())
	_check(smithy != null, "Schmiede fehlt")
	var id_errors := Validator.check_ids(sites)
	_check(id_errors.is_empty(), "Gebäudebestand " + ", ".join(id_errors))
	if failures == 0:
		_controls(sites)
	print("P00 Prüfungen ", checks)
	print("P00 Fehler ", failures)
	quit(0 if failures == 0 else 1)


func _controls(sites: Array[Site]) -> void:
	_check(smithy.id == "buildings_05", "Gebäude-ID der Schmiede")
	sites.append(smithy)
	_check(" ".join(Validator.check_ids(sites)).contains("DUPLICATE_ID buildings_05"), "Haus doppelt")
	sites.pop_back()
	fixture = _example()
	_check(Validator.check(fixture).is_empty(), "Isoliertes Beispiel")
	if failures > 0:
		return
	_case("Raum doppelt", func(s: Site) -> void: s.rooms[1].id = s.rooms[0].id, "DUPLICATE_ID")
	_case("Tür doppelt", func(s: Site) -> void: s.passages.append(s.passages[0]), "DUPLICATE_ID")
	_case("Fach wie Raum", func(s: Site) -> void: s.stations[0].id = s.rooms[1].id, "DUPLICATE_ID")
	_case("Kennung leer", func(s: Site) -> void: s.rooms[0].id = "", "INVALID_ID")
	_case("Verweis fehlt", func(s: Site) -> void: s.stations.append(null), "NULL_STATION")
	_case("Ungültige Kennung", func(s: Site) -> void: s.rooms[2].id = "05..shop", "INVALID_ID")
	_case("Fehlender Raum", func(s: Site) -> void: s.passages[0].a = "missing", "MISSING_ROOM")
	_case("Fehlende Tür", func(s: Site) -> void: s.rooms[0].passages = ["lost"], "MISSING_PASSAGE")
	_case("Einseitig", func(s: Site) -> void: s.rooms[0].passages = [], "UNPAIRED 05.front")
	_case("Dritter Anschluss", func(s: Site) -> void: s.rooms[1].passages = ["05.gate", "05.front"], "UNPAIRED")
	_case("Doppelte Seite", func(s: Site) -> void: s.rooms[0].passages = ["05.front", "05.front"], "UNPAIRED")
	_case("Selbstschleife", func(s: Site) -> void: s.passages[0].b = "05.market", "SELF_LINK")
	_case("Anker außen", func(s: Site) -> void: s.passages[0].anchor_b.x = 12, "BAD_ANCHOR")
	_case("Anker fehlt", func(s: Site) -> void: s.passages[0].anchor_a.y = -1, "BAD_ANCHOR")
	_case("Leerer Raum", func(s: Site) -> void: s.rooms[2].size = Vector2i.ZERO, "BAD_SIZE")
	_case("Schlossgruppe fehlt", func(s: Site) -> void: s.passages[0].lock_group = "", "BAD_LOCK")
	_case("Unmögliche Stufe", func(s: Site) -> void: s.passages[0].lock_level = 4, "BAD_LOCK")
	_case("Treppe mit Riegel", func(s: Site) -> void: s.passages[0].kind = "stairs", "BAD_LOCK")
	_case("Freie Treppe", func(s: Site) -> void: s.passages[2].kind = "stairs", "")
	_case("Unbekannte Zone", func(s: Site) -> void: s.rooms[2].zone = "hidden", "BAD_ZONE")
	_case("Falscher Besitzer", func(s: Site) -> void: s.stations[0].owner = "unknown", "BAD_OWNER")
	_case("Fach ohne Raum", func(s: Site) -> void: s.stations[0].room = "unknown", "MISSING_ROOM")
	_case("Recht ohne Ziel", func(s: Site) -> void: s.grants[0].target = "unknown", "MISSING_TARGET")
	_case("Falscher Typ", func(s: Site) -> void: s.grants[0].target = "05.front", "BAD_GRANT")
	_case("Kunde im Lager", func(s: Site) -> void: s.grants[0].target = "05.eg.lager", "BAD_GRANT")
	_case("Mitnehmen statt Tragen", func(s: Site) -> void: s.grants[-1].action = "take", "BAD_GRANT")
	_case("Nicht abschließbar", func(s: Site) -> void: s.grants[-2].target = "05.shop_work", "BAD_GRANT")
	_case("Falsche Rolle", func(s: Site) -> void: s.grants[0].role = "stranger", "BAD_GRANT")
	_case("Fremde Handlung", func(s: Site) -> void: s.grants[0].action = "all", "BAD_GRANT")
	_case("Doppeltes Recht", func(s: Site) -> void: s.grants.append(s.grants[0]), "DUPLICATE_GRANT")
	_case("Keine Berechtigung für Raum", func(s: Site) -> void: s.grants.remove_at(2), "NO_ACCESS")
	_case("Nur ein Ausgang", func(s: Site) -> void: s.passages[4].free_from_b = false, "")
	_case("Eisenlager eingeschlossen", func(s: Site) -> void:
		s.passages[4].free_from_b = false
		s.passages[5].free_from_b = false
	, "NO_RETURN 05.eg.lager")
	_case("Zyklus ohne Straße", func(s: Site) -> void:
		s.passages[0].free_from_b = false
		s.passages[1].free_from_b = false
	, "NO_RETURN 05.eg.work")
	_case("Zweiter Ausgang über Hof", func(s: Site) -> void: s.passages[0].free_from_b = false, "")
	_case("Kein Straßenanker", func(s: Site) -> void:
		for room: Site.Room in s.rooms:
			if room.zone == "street":
				room.zone = "public"
				room.owner = "betrieb.05"
	, "NO_RETURN 05.eg.shop")
	_case("Reihenfolge egal", func(s: Site) -> void:
		s.rooms.reverse()
		s.passages.reverse()
		s.grants.reverse()
	, "")
	_check(Validator.check(fixture).is_empty(), "Original nach Negativkontrollen")


func _example() -> Site:
	# Keep mutations independent of edits to the real building, including array order.
	var site := Site.new()
	site.id = "probe"
	site.owners = ["betrieb.05"]
	for pair: Array in [["market", "street"], ["lane", "street"], ["eg.shop", "public"],
			["eg.work", "work"], ["eg.hof", "work"], ["eg.lager", "secure"]]:
		var room := Site.Room.new()
		room.id = "05." + str(pair[0])
		room.zone = pair[1]
		room.size = Vector2i(12, 12)
		room.owner = "betrieb.05"
		site.rooms.append(room)
	_connect_rooms(site, "front", 0, 2)
	_connect_rooms(site, "gate", 1, 4)
	_connect_rooms(site, "shop_work", 2, 3, true)
	_connect_rooms(site, "hof_work", 4, 3, true)
	_connect_rooms(site, "hof_lager", 4, 5)
	_connect_rooms(site, "work_lager", 3, 5)
	var shelf := Site.Station.new()
	shelf.id = "05.shelf"
	shelf.room = "05.eg.lager"
	shelf.owner = "betrieb.05"
	shelf.kind = "storage"
	site.stations.append(shelf)
	for spec: Array in [["visitor", "enter", "05.eg.shop"], ["worker", "enter", "05.eg.work"],
			["worker", "enter", "05.eg.lager"], ["worker", "unlock", "05.work_lager"],
			["worker", "carry", "05.shelf"]]:
		var grant := Site.Grant.new()
		grant.role = spec[0]
		grant.action = spec[1]
		grant.target = spec[2]
		site.grants.append(grant)
	return site


func _connect_rooms(site: Site, id: String, a: int, b: int, open: bool = false) -> void:
	var passage := Site.Passage.new()
	passage.id = "05." + id
	passage.kind = "open" if open else "door"
	passage.a = site.rooms[a].id
	passage.b = site.rooms[b].id
	passage.anchor_a = Vector2i.ONE
	passage.anchor_b = Vector2i.ONE
	passage.free_from_a = open
	passage.free_from_b = true
	if not open:
		passage.lock_group = "probe.key"
		passage.lock_level = 1
	site.rooms[a].passages.append(passage.id)
	site.rooms[b].passages.append(passage.id)
	site.passages.append(passage)
