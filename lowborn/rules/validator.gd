extends RefCounted
## Pure checks on static definitions. No player state, scene tree or file access.

const Site := preload("res://rules/site.gd")
const Room := preload("res://rules/room.gd")
const Passage := preload("res://rules/passage.gd")
const Station := preload("res://rules/station.gd")
const Grant := preload("res://rules/grant.gd")
const ZONES := {
	"visitor": ["public"],
	"supplier": ["public", "work"],
	"worker": ["public", "work", "secure"],
	"resident": ["public", "private"],
	"custodian": ["public", "work", "private", "secure"],
}

var _errors := PackedStringArray()
var _rooms: Dictionary[String, Room] = {}
var _passages: Dictionary[String, Passage] = {}
var _stations: Dictionary[String, Station] = {}
var _entry: Dictionary[String, bool] = {}


static func _valid_id(id: String) -> bool:
	if id.is_empty() or id.begins_with(".") or id.ends_with(".") or ".." in id:
		return false
	for i: int in id.length():
		if not id[i] in "abcdefghijklmnopqrstuvwxyz0123456789_.":
			return false
	return true


static func _register(id: String, seen: Dictionary[String, bool], errors: PackedStringArray) -> void:
	if not _valid_id(id):
		errors.append("INVALID_ID " + id)
		return
	if seen.has(id):
		errors.append("DUPLICATE_ID " + id)
	seen[id] = true


static func check_ids(sites: Array[Site]) -> PackedStringArray:
	var seen: Dictionary[String, bool] = {}
	var errors := PackedStringArray()
	for site: Site in sites:
		if site == null:
			errors.append("NULL_SITE")
			continue
		_register(site.id, seen, errors)
		for room: Room in site.rooms:
			if room != null:
				_register(room.id, seen, errors)
			else:
				errors.append("NULL_ROOM " + site.id)
		for passage: Passage in site.passages:
			if passage != null:
				_register(passage.id, seen, errors)
			else:
				errors.append("NULL_PASSAGE " + site.id)
		for station: Station in site.stations:
			if station != null:
				_register(station.id, seen, errors)
			else:
				errors.append("NULL_STATION " + site.id)
	return errors


static func check(site: Site) -> PackedStringArray:
	var errors := check_ids([site])
	if not errors.is_empty():
		return errors
	var validator := new()
	return validator._validate(site)


func _validate(site: Site) -> PackedStringArray:
	var owners: Dictionary[String, bool] = {}
	for owner: String in site.owners:
		_register(owner, owners, _errors)
	if site.rooms.is_empty():
		_errors.append("NO_ROOMS " + site.id)
	for room: Room in site.rooms:
		_rooms[room.id] = room
		if room.zone not in ["street", "public", "work", "secure", "private"]:
			_errors.append("BAD_ZONE " + room.id)
		if room.size.x < 1 or room.size.y < 1:
			_errors.append("BAD_SIZE " + room.id)
		if not owners.has(room.owner) and not (room.zone == "street" and room.owner.is_empty()):
			_errors.append("BAD_OWNER " + room.id)
	for station: Station in site.stations:
		_stations[station.id] = station
		if not _rooms.has(station.room):
			_errors.append("MISSING_ROOM " + station.id + " " + station.room)
		if not owners.has(station.owner):
			_errors.append("BAD_OWNER " + station.id)
		if station.kind not in ["storage", "workbench", "counter"]:
			_errors.append("BAD_STATION " + station.id)
	for passage: Passage in site.passages:
		_passages[passage.id] = passage
		_check_passage(passage)
	for room: Room in site.rooms:
		for id: String in room.passages:
			if not _passages.has(id):
				_errors.append("MISSING_PASSAGE " + room.id + " " + id)
			elif room.id not in [_passages[id].a, _passages[id].b]:
				_errors.append("UNPAIRED " + id + " " + room.id)
	_check_grants(site)
	_check_returns()
	return _errors


func _check_passage(p: Passage) -> void:
	if p.a == p.b:
		_errors.append("SELF_LINK " + p.id)
	if p.kind not in ["door", "stairs", "open"]:
		_errors.append("BAD_PASSAGE " + p.id)
	if p.lock_level < 0 or p.lock_level > 3 \
			or (p.lock_level == 0 and not p.lock_group.is_empty()) \
			or (p.lock_level > 0 and (p.kind != "door" or not _valid_id(p.lock_group))):
		_errors.append("BAD_LOCK " + p.id)
	for side: String in [p.a, p.b]:
		if not _rooms.has(side):
			_errors.append("MISSING_ROOM " + p.id + " " + side)
			continue
		var room := _rooms[side]
		if room.passages.count(p.id) != 1:
			_errors.append("UNPAIRED " + p.id + " " + side)
		var anchor := p.anchor_a if side == p.a else p.anchor_b
		if not Rect2i(Vector2i.ZERO, room.size).has_point(anchor):
			_errors.append("BAD_ANCHOR " + p.id + " " + side)


func _check_grants(site: Site) -> void:
	var seen: Dictionary[String, bool] = {}
	var dependent: Array[Grant] = []
	for grant: Grant in site.grants:
		if grant == null:
			_errors.append("NULL_GRANT " + site.id)
			continue
		var key := "%s %s %s" % [grant.role, grant.action, grant.target]
		if seen.has(key):
			_errors.append("DUPLICATE_GRANT " + key)
		seen[key] = true
		if not (_rooms.has(grant.target) or _stations.has(grant.target) or _passages.has(grant.target)):
			_errors.append("MISSING_TARGET " + key)
		elif not _allowed(grant):
			_errors.append("BAD_GRANT " + key)
		elif grant.action == "enter":
			_entry[grant.role + " " + grant.target] = true
		else:
			dependent.append(grant)
	# Entry grants may appear after the actions that depend on them.
	for grant: Grant in dependent:
		var prefix := grant.role + " "
		if grant.action == "unlock":
			var p := _passages[grant.target]
			for side: String in [p.a, p.b]:
				if _rooms.has(side) and _rooms[side].zone != "street" and not _entry.has(prefix + side):
					_errors.append("NO_ACCESS " + prefix + side)
		else:
			var room := _stations[grant.target].room
			if not _entry.has(prefix + room):
				_errors.append("NO_ACCESS " + prefix + room)


func _allowed(g: Grant) -> bool:
	if not ZONES.has(g.role):
		return false
	match g.action:
		"enter":
			return _rooms.has(g.target) and _rooms[g.target].zone in ZONES[g.role]
		"unlock":
			return g.role != "visitor" and _passages.has(g.target) and _passages[g.target].lock_level > 0
		"use":
			return _stations.has(g.target) and (g.role != "visitor" or _stations[g.target].kind == "counter")
		"carry":
			return g.role in ["worker", "supplier", "custodian"] and _stations.has(g.target) \
					and _stations[g.target].kind == "storage"
		"take":
			return g.role == "custodian" and _stations.has(g.target) and _stations[g.target].kind == "storage"
	return false


func _check_returns() -> void:
	# Traverse guaranteed exits backwards. A cycle with no street cannot seed itself.
	var reachable: Dictionary[String, bool] = {}
	var pending: Array[String] = []
	for room: Room in _rooms.values():
		if room.zone == "street":
			reachable[room.id] = true
			pending.append(room.id)
	while not pending.is_empty():
		var current: String = pending.pop_back()
		for id: String in _rooms[current].passages:
			if not _passages.has(id) or current not in [_passages[id].a, _passages[id].b]:
				continue
			var p := _passages[id]
			var other := p.b if current == p.a else p.a
			var can_return := p.free_from_b if current == p.a else p.free_from_a
			if can_return and _rooms.has(other) and not reachable.has(other):
				reachable[other] = true
				pending.append(other)
	for id: String in _rooms:
		if not reachable.has(id):
			_errors.append("NO_RETURN " + id)
