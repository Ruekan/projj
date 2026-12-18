extends RefCounted
## Pixel coordinates denote feet. With a world loaded all districts share the exterior.
const Land := preload("res://game/overland.gd")
var land: Land
var surroundings: Array[Prop] = []
var spatial: Dictionary[Vector2i,Array] = {}
const Site := preload("res://rules/site.gd")
const SITE: Site = preload("res://rules/sites/smithy.tres")
const MARKET := "05.market"
const LANE := "05.lane"
const SHOP := "05.eg.shop"
const WORK := "05.eg.work"
const YARD := "05.eg.hof"
const STORE := "05.eg.lager"
const FRONT := "05.front"
const GATE := "05.gate"
const BACK := "05.hof_lager"
const INNER := "05.work_lager"
const IRON := "05.lager.eisen"
const ANVIL := "05.amboss"
const DESK := "05.tresen"
const START := Vector2(234, 352)
const STREET := Vector2(480, 448)
const NAMES := {
	MARKET:"Marktplatz", LANE:"Liefergasse", SHOP:"Verkauf", WORK:"Werkstatt",
	YARD:"Lieferhof", STORE:"Eisenlager", IRON:"Eisenfach", ANVIL:"Amboss",
	DESK:"Tresen", "well":"Brunnen", "jobs":"Tagelohn", "bread":"Brotstand",
	"bed":"Strohlager", "box":"Rückgabe"
}

class Prop:
	var art: String
	var foot: Vector2
	var base: Rect2
	var high: bool

var rooms: Dictionary[String, Site.Room] = {}
var edges: Dictionary[String, Site.Passage] = {}
var props: Dictionary[String, Array] = {}
var points: Dictionary[String, Dictionary] = {}
var titles := NAMES.duplicate()
var building_titles: Dictionary[String,String] = {}
var fronts: Dictionary[String,String] = {}
var backs: Dictionary[String,String] = {}
var room_art: Dictionary[String,String] = {}
var street_signs: Dictionary[String,String] = {}


func title(id: String) -> String:
	return titles.get(id,"")


func floorboards(id: String) -> bool:
	return id in [SHOP,STORE] or (id in room_art and not outside(id) and not yard(id)
		and ".ug." not in id and room_art[id] not in ["hall","jail","church","vault"])


func yard(id: String) -> bool:
	return id==YARD or room_art.get(id,"") in ["yard","garden","wash"]


func old_street(id: String) -> bool:
	return id in [MARKET,LANE]


func _init() -> void:
	for r in SITE.rooms:
		rooms[r.id] = r
		points[r.id] = {}
		props[r.id] = []
	for p in SITE.passages:
		edges[p.id] = p
		points[p.a][p.id] = anchor(p.a, p)
		points[p.b][p.id] = anchor(p.b, p)
	_outside()
	_inside()
	for s in SITE.stations:
		assert(points[s.room].has(s.id))


func outside(id: String) -> bool:
	return rooms[id].zone == "street"


func layer(id: String) -> String:
	return MARKET if old_street(id) or (land and outside(id)) else id


func size(id: String) -> Vector2:
	if land and outside(id):
		return Land.EXTENT.size*16
	return STREET if old_street(id) else Vector2(rooms[id].size) * 16


func bounds(id: String) -> Rect2:
	if land and outside(id):
		return Rect2(Land.EXTENT.position*16,Land.EXTENT.size*16)
	if old_street(id):
		return Rect2(24, 44, STREET.x - 48, STREET.y - 72)
	return Rect2(Vector2(10, 19), size(id) - Vector2(20, 27))


func anchor(room: String, p: Site.Passage) -> Vector2:
	if land and outside(room):
		return points[room][p.id]
	var origin := Vector2.ZERO
	if p.id.begins_with("road."):
		return Vector2(p.anchor_a if room == p.a else p.anchor_b) * 16 + Vector2(8, 8)
	if room == MARKET:
		origin = Vector2(136, 256)
	elif room == LANE:
		origin = Vector2(136, 48)
	return origin + Vector2(p.anchor_a if room == p.a else p.anchor_b) * 16 + Vector2(8, 8)


func other(room: String, p: Site.Passage) -> String:
	return p.b if room == p.a else p.a


func _prop(room: String, art: String, x: int, y: int, width: int = 0, depth: int = 0,
		high: bool = false, action: String = "") -> void:
	var item := Prop.new()
	item.art = art
	item.foot = Vector2(x, y)
	item.high = high
	item.base = Rect2(x - width * 0.5, y - depth, width, depth)
	props[layer(room)].append(item)
	if action:
		points[room][action] = item.foot + Vector2(0, 7)


func _outside() -> void:
	_prop(MARKET, "buildings_05", 248, 265, 142, 145, true)
	_prop(MARKET, "street_01", 210, 348, 36, 16, true, "well")
	_prop(MARKET, "street_05", 292, 342, 30, 8, true, "jobs")
	_prop(MARKET, "town_03", 120, 346, 74, 26, true, "bread")
	_prop(MARKET, "furniture_01", 374, 342, 36, 17, false, "bed")
	_prop(MARKET, "storage_01", 287, 274, 24, 8, false, "box")
	for x: int in [166, 331]:
		_prop(MARKET, "street_04", x, 276, 10, 7)
		_prop(LANE, "street_04", x, 119, 10, 7)
	for x: int in [36, 98, 165, 232, 300, 372, 438]:
		_prop(MARKET, "wood_01" if x % 3 else "wood_02", x, 39)
		_prop(MARKET, "wood_05", x, 438)
	_prop(LANE, "street_06", 113, 114, 38, 21, true)
	_prop(LANE, "wood_08", 293, 120, 38, 14)
	_prop(MARKET, "street_03", 272, 409, 38, 10)
	_prop(MARKET, "street_09", 65, 352, 19, 10)
	_prop(MARKET, "street_09", 161, 350, 16, 8)
	_prop(MARKET, "street_07", 411, 348, 18, 12)
	_prop(MARKET, "wood_04", 340, 403, 25, 12)
	_prop(MARKET, "wood_04", 188, 399, 28, 12)
	_prop(MARKET, "street_04", 312, 395, 10, 7)
	_prop(MARKET, "street_04", 174, 388, 10, 7)
	_prop(MARKET, "street_07", 192, 272, 19, 12)
	_prop(MARKET, "street_08", 396, 272, 22, 16)
	_prop(MARKET, "street_14", 98, 203, 12, 8)
	_prop(MARKET, "wood_08", 388, 318, 39, 12)
	for x: int in [36, 444]:
		for y: int in [148, 260, 393]:
			_prop(MARKET, "wood_01", x, y, 22, 12, true)
			_prop(MARKET, "wood_04", x - 5, y + 9, 28, 12)


func _inside() -> void:
	_prop(SHOP, "furniture_08", 42, 42, 39, 12, true)
	_prop(SHOP, "furniture_07", 155, 44, 37, 13, true)
	_prop(SHOP, "street_12", 102, 79, 41, 15, false, DESK)
	_prop(SHOP, "decor_02", 87, 67)
	_prop(SHOP, "raw_09", 111, 65)
	_prop(SHOP, "furniture_03", 151, 136, 36, 15)
	_prop(SHOP, "decor_11", 147, 127)
	_prop(SHOP, "storage_01", 45, 154, 23, 12)
	_prop(YARD, "street_06", 48, 62, 42, 26, true)
	_prop(YARD, "street_08", 142, 48, 24, 14)
	_prop(YARD, "wood_08", 44, 151, 42, 15)
	_prop(YARD, "street_02", 150, 152, 40, 18)
	_prop(WORK, "forge_01", 194, 58, 38, 26, true)
	_prop(WORK, "forge_02", 200, 104, 31, 14, false, ANVIL)
	_prop(WORK, "forge_03", 150, 59, 40, 18)
	_prop(WORK, "forge_04", 245, 60, 33, 18)
	_prop(WORK, "forge_05", 43, 54, 35, 18, true)
	_prop(WORK, "forge_06", 144, 156, 31, 15)
	_prop(WORK, "forge_07", 328, 157, 36, 20)
	_prop(WORK, "forge_08", 46, 148, 33, 18)
	_prop(WORK, "furniture_10", 338, 48, 37, 16)
	_prop(WORK, "furniture_08", 264, 133, 41, 12, true)
	_prop(STORE, "furniture_08", 98, 104, 42, 13, true)
	_prop(STORE, "furniture_07", 43, 46, 38, 13, true)
	_prop(STORE, "storage_01", 143, 57, 24, 12, false, IRON)
	_prop(STORE, "street_08", 43, 160, 25, 16)
	_prop(STORE, "forge_06", 152, 152, 32, 15)


func _block(pos: Vector2) -> Vector2i:
	return Vector2i((pos/96).floor())


func _index() -> void:
	for item: Prop in props[MARKET]+surroundings:
		if not item.base.has_area():
			continue
		var lo := _block(item.base.position-Vector2(26,26))
		var hi := _block(item.base.end+Vector2(26,26))
		for y in range(lo.y,hi.y+1):
			for x in range(lo.x,hi.x+1):
				var tile := Vector2i(x,y)
				if not spatial.has(tile):
					spatial[tile] = []
				spatial[tile].append(item)


func clear(room: String, at: Vector2) -> bool:
	if land and outside(room) and not Land.ground(at/16):
		return false
	return clear_props(room,at)


func clear_props(room: String, at: Vector2) -> bool:
	var feet := Rect2(at - Vector2(5, 3), Vector2(10, 6))
	if not bounds(room).encloses(feet):
		return false
	var nearby: Array = spatial.get(_block(at),[]) if land and outside(room) else props[layer(room)]
	for item: Prop in nearby:
		if item.base.has_area() and item.base.intersects(feet):
			return false
	return true


func visible(room: String, start: Vector2, end: Vector2) -> bool:
	var nearby: Array = props[layer(room)]
	if land and outside(room):
		nearby = spatial.get(_block(start),[]) if start.distance_to(end)<=25 else nearby+surroundings
	for item: Prop in nearby:
		if not item.high:
			continue
		var box := AABB(Vector3(item.base.position.x, item.base.position.y, 0),
			Vector3(item.base.size.x, item.base.size.y, 1))
		if box.intersects_segment(Vector3(start.x, start.y, 0.5), Vector3(end.x, end.y, 0.5)) != null:
			return false
	return true


func nearest(room: String, at: Vector2) -> String:
	var best := ""
	var radius := 25.0
	for key: String in points[room]:
		var point: Vector2 = points[room][key]
		if at.distance_to(point) <= radius and visible(room, at, point):
			best = key
			radius = at.distance_to(point)
	return best
