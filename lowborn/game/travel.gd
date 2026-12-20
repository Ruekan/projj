extends RefCounted

const SimClock := preload("res://game/sim_clock.gd")
const Map := preload("res://game/smithy_map.gd")
const Site := Map.Site
var map: Map
var room := Map.MARKET
var foot := Map.START
var face := 0
var moving := false
var elevated := false
var latched: Dictionary[String, bool] = {Map.FRONT:false, Map.GATE:false, Map.INNER:true, Map.BACK:true}
var npc_room := Map.STORE
var npc := Vector2(49, 74)
var npc_face := Vector2.RIGHT


func _init(layout: Map = null) -> void:
	map = layout if layout else Map.new()


func near() -> String:
	return "" if elevated else map.nearest(room, foot)


func walk(direction: Vector2, seconds: float, loaded: bool, sneak: bool, run: bool, tired: bool) -> float:
	var speed := SimClock.pace(sneak,run)
	var offset := direction.normalized() * seconds * speed
	if loaded:
		offset *= SimClock.LOAD_FACTOR
	if tired:
		offset *= 0.6
	if direction.x != 0:
		face = 1 if direction.x > 0 else 3
	elif direction.y != 0:
		face = 0 if direction.y > 0 else 2
	var start := foot
	var steps := maxi(1, ceili(offset.length() / 3.0))
	for i in range(steps):
		for axis in range(2):
			var next := foot
			next[axis] += offset[axis] / steps
			if map.land and map.outside(room):
				var a := foot/16
				var b := next/16
				if Map.Land.step(a,b,elevated) and map.clear_props(room,next):
					elevated = Map.Land.ring(b) and (elevated or Map.Land.ramp(a)>0.95)
					foot = next
			elif map.clear(room, next):
				foot = next
	if map.land and map.outside(room):
		room = map.land.district(foot)
	elif map.old_street(room):
		room = Map.LANE if foot.y < 190 else Map.MARKET
	yield_space()
	moving = foot != start
	return start.distance_to(foot)


func yield_space() -> void:
	# Dynamic bodies never own a doorway. Try the sides before letting people pass.
	if npc_room != room or foot.distance_to(npc) >= 13:
		return
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var place := npc + side * 15
		if map.clear(room, place) and place.distance_to(foot) >= 13 and map.visible(room, npc, place):
			npc = place
			return


func free_exit(p: Site.Passage) -> bool:
	return (room == p.a and p.free_from_a) or (room == p.b and p.free_from_b)


func bolt(id: String) -> bool:
	if not latched.has(id) or near() != id or not free_exit(map.edges[id]):
		return false
	latched[id] = not latched[id]
	return true


func cross(id: String, key: String = "") -> bool:
	if not map.edges.has(id) or near() != id:
		return false
	var p := map.edges[id]
	if latched.get(id, false) and not free_exit(p) and (key.is_empty() or key != p.lock_group):
		return false
	var target := map.other(room, p)
	var dest := map.anchor(target, p)
	if not map.clear(target, dest):
		return false
	if latched.get(id, false) and free_exit(p) and id.begins_with("05."):
		latched[id] = false
	room = target
	foot = dest
	face = 0 if dest.y < map.size(room).y * 0.5 else 2
	if dest.x < 32 or dest.x > map.size(room).x - 32:
		face = 1 if dest.x < 32 else 3
	if map.old_street(room):
		face = 0 if room == Map.MARKET else 2
	yield_space()
	moving = false
	return true


func camera_center() -> Vector2:
	# Keep room walls in view, allowing a small dark surround in narrow rooms.
	var margin := Vector2(124, 68) if map.outside(room) else Vector2(112, 35)
	var extent := map.size(room)
	margin = margin.min(extent * 0.5)
	return (foot - Vector2(0, 9)).clamp(margin, extent - margin).round()
