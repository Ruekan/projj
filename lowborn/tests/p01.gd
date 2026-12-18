extends SceneTree

const Travel := preload("res://game/travel.gd")
const Map := Travel.Map
var errors := 0
var checks := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("P01 ", what)


func flood(t: Travel, start: Vector2, room: String) -> void:
	# Four-pixel stride is smaller than the narrowest collision footprint.
	var queue: Array[Vector2] = [start]
	var seen := {start:true}
	var cursor := 0
	while cursor < queue.size():
		var at := queue[cursor]
		cursor += 1
		for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var next := at + dir * 4
			if not seen.has(next) and t.map.clear(room, next):
				seen[next] = true
				queue.append(next)
	for r in t.map.rooms:
		if t.map.layer(r) != room:
			continue
		for id: String in t.map.points[r]:
			var reachable := false
			var goal: Vector2 = t.map.points[r][id]
			for point: Vector2 in seen:
				if point.distance_to(goal) <= 10 and t.map.nearest(r, point) == id:
					reachable = true
					break
			check(reachable, r + " -> " + id)


func _initialize() -> void:
	var t := Travel.new()
	flood(t, t.foot, Map.MARKET)
	for r in [Map.SHOP, Map.WORK, Map.YARD, Map.STORE]:
		flood(t, Vector2(104, 120), r)
	for p in Map.SITE.passages:
		for id: String in [p.a, p.b]:
			t.room = id
			t.foot = t.map.anchor(id, p)
			var start := t.foot
			check(t.near() == p.id and t.map.clear(id, start), p.id + " Anker")
			var screen := start - t.camera_center() + Vector2(124, 84)
			check(Rect2(10, 40, 228, 101).has_point(screen), id + " Kamera")
			t.npc_room = t.map.other(id, p)
			t.npc = t.map.anchor(t.npc_room, p)
			if p.kind == "door":
				t.latched[p.id] = true
				if not t.free_exit(p):
					check(not t.bolt(p.id) and not t.cross(p.id, "wrong"), "Riegel außen")
				else:
					check(t.bolt(p.id) and t.bolt(p.id), "Riegel innen")
			check(t.cross(p.id, "" if t.free_exit(p) else p.lock_group), id + " Wechsel")
			check(t.npc.distance_to(t.foot) >= 13, "Gegenverkehr " + p.id)
			check(t.cross(p.id, p.lock_group) and t.foot == start and t.room == id, p.id + " zurück")
	t = Travel.new()
	check(is_equal_approx(t.walk(Vector2(1, 1), 0.2, false, false, false, false), 13.2), "Diagonal")
	t.foot = Map.START
	check(t.walk(Vector2.UP, 0.2, true, false, false, false) < 10, "Last")
	t.walk(Vector2.UP, 2.0, true, false, true, false)
	check(t.foot.y >= 268 and t.near() == Map.FRONT, "Fassade")
	check(not t.map.visible(Map.STORE, Vector2(104, 80), Vector2(104, 120)), "Regal")
	check(t.map.visible(Map.SHOP, Vector2(150, 100), Vector2(150, 155)), "Tisch")
	print("P01 Prüfungen ", checks)
	print("P01 Fehler ", errors)
	quit(1 if errors else 0)
