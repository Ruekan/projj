extends RefCounted
## Eigene Speicherfamilie nur für die Raumprobe. P04-Plätze werden nie als Pfad benutzt.
const Walk := preload("res://game/city_walk.gd")
const Atlas := Walk.Atlas
const Envelope := preload("res://game/save_store.gd")
const FORMAT := 1
const FOLDER := "user://aschenfurt/raumprobe"
const MAX_SERIAL := 2147483647
var folder: String
var problem := ""
var recovered := false
var protected_version := false
var newest := -1
var present := false
var sequence := 0

class Result:
	var walker: Walk
	var turn: int
	var zoom: float
	var serial: int
	var simulation: RefCounted
	var tracked := ""


func _init(path := FOLDER) -> void:
	folder = path


func path_at(index: int) -> String:
	return folder.path_join("raum-%d.sav" % index)


# JSON kann selbst bei voller Dezimalstellenzahl beim Einlesen um ein Bit abweichen.
# Der Rest der laufenden Minute muss nach wiederholtem Laden identisch sein.
static func _clock(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0,value)
	return bytes.hex_encode()


static func snapshot(w: Walk,turn: int,zoom: float) -> Dictionary:
	return {"world_id":w.map.source.city.id,"catalog":w.map.source.catalog,"format":FORMAT,
		"serial":0,"minute":w.minute,"fraction":_clock(w.fraction),"pace":w.seconds_per_minute,
		"pos":[w.pos.x,w.pos.y],"layer":w.layer,"room":w.room,"entry":w.entry,
		"local":[w.local.x,w.local.y],"height":w.level(),"loaded":w.loaded,"key":w.inspection_key,
		"latched":w.latched.duplicate(),"turn":turn,"zoom":zoom,"facing":[w.facing.x,w.facing.y]}


static func _vector(x: Variant) -> bool:
	return x is Array and x.size()==2 and Envelope.State._number(x[0],-650,650) and Envelope.State._number(x[1],-650,650)


static func _position(w: Walk) -> bool:
	if not Atlas.LIMIT.has_point(w.pos):
		return false
	if w.room:
		if w.layer!=Atlas.GROUND or not w.book.rooms.has(w.room) or not w.book.entries.has(w.entry):
			return false
		var d := w.map.doors[w.entry]
		return w.book.rooms[w.room].zone!="street" and w.book.houses[w.room]==d.house and \
			w.pos==d.landing and w.clear(w.pos) and w.book.clear(w.room,w.local)
	if w.entry or w.local!=Vector2.ZERO:
		return false
	if w.layer==Atlas.GROUND:
		return w.clear(w.pos)
	if w.layer==Atlas.WALL:
		return w.on_wall(w.pos)
	if w.layer in Atlas.GATES:
		var g := w.map.gates[w.layer]
		return Atlas.nearest(w.pos,g.top,g.base).distance_to(w.pos)<0.002
	return false


static func restore(data: Dictionary,source: Walk) -> Result:
	if data.get("world_id")!=source.map.source.city.id or data.get("catalog")!=source.map.source.catalog or data.get("format")!=FORMAT:
		return null
	if not Envelope.State._integer(data.get("serial"),1,MAX_SERIAL) or not Envelope.State._integer(data.get("minute"),0,MAX_SERIAL):
		return null
	if not data.get("fraction") is String or not Envelope.State._integer(data.get("pace"),3,4):
		return null
	var clock: String = data.fraction
	if clock.length()!=16 or not clock.is_valid_hex_number(false) or clock[0] in ["+","-"]:
		return null
	var fraction := clock.hex_decode().decode_double(0)
	if not is_finite(fraction) or fraction<0 or fraction>=1:
		return null
	if not Envelope.State._integer(data.get("turn"),0,7) or not Envelope.State._number(data.get("zoom"),12,38):
		return null
	for key: String in ["room","entry","layer"]:
		if not data.get(key) is String:
			return null
	if not data.get("key") is bool or not data.get("loaded") is bool or not data.get("latched") is Dictionary:
		return null
	if not _vector(data.get("pos")) or not _vector(data.get("local")) or not _vector(data.get("facing")):
		return null
	var w := Walk.new(source.map,source.book)
	w.street_blocked = source.street_blocked
	w.facing = Atlas.vec(data.facing)
	if not w.facing.is_normalized() or data.latched.size()!=w.latched.size():
		return null
	for id in w.latched:
		if not data.latched.get(id) is bool:
			return null
		w.latched[id] = data.latched[id]
	w.minute = int(data.minute)
	w.fraction = fraction
	w.seconds_per_minute = int(data.pace)
	w.room = data.room
	w.entry = data.entry
	w.layer = data.layer
	w.pos = Atlas.vec(data.pos)
	w.local = Atlas.vec(data.local)
	w.inspection_key = data.key
	w.loaded = data.loaded
	if not _position(w) or not Envelope.State._number(data.get("height"),-4,50) or absf(w.level()-data.height)>0.0001:
		return null
	var result := Result.new()
	result.walker = w
	result.turn = int(data.turn)
	result.zoom = data.zoom
	result.serial = int(data.serial)
	return result


func _limit() -> int:
	return Envelope.MAX_BYTES


func _compatible(row: Dictionary,w: Walk) -> bool:
	return row.get("format")==FORMAT and row.get("catalog")==w.map.source.catalog and row.get("world_id")==w.map.source.city.id


func _state(w: Walk,turn: int,zoom: float) -> Dictionary:
	return snapshot(w,turn,zoom)


func _decode(row: Dictionary,w: Walk) -> Result:
	return restore(row,w)


func _read(path: String,w: Walk) -> Result:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file:
		return null
	if file.get_length()>_limit():
		protected_version = true
		return null
	var raw := file.get_buffer(file.get_length())
	file.close()
	var parts := raw.get_string_from_utf8().split("\n",true,2)
	if parts.size()!=3 or parts[0]!=Envelope.MAGIC or parts[1]!=parts[2].sha256_text():
		return null
	var parser := JSON.new()
	if parser.parse(parts[2])!=OK or not parser.data is Dictionary:
		return null
	var data: Dictionary = parser.data
	if not _compatible(data,w):
		protected_version = true
		return null
	return _decode(data,w)


func read(w: Walk) -> Result:
	problem = ""
	present = false
	protected_version = false
	recovered = false
	newest = -1
	sequence = 0
	var best: Result
	for i in range(2):
		var path := path_at(i)
		if not FileAccess.file_exists(path):
			recovered = true
			continue
		present = true
		var current := _read(path,w)
		if not current:
			recovered = true
		elif current.serial>sequence:
			newest = i
			sequence = current.serial
			best = current
	if not best:
		problem = "Kein gültiger Prüfstand." if present else "Noch kein Prüfstand vorhanden."
	if protected_version:
		problem = "Unbekannter Prüfstand. Schreiben gesperrt."
	return best


func write(w: Walk,turn: int,zoom: float) -> bool:
	var previous := read(w)
	if protected_version or (not previous and present):
		return false
	problem = "Prüfstand konnte nicht geschrieben werden."
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		return false
	var row := _state(w,turn,zoom)
	row.serial = sequence+1
	var text := Envelope.envelope(row)
	if text.to_utf8_buffer().size()>_limit():
		return false
	for i in range(2):
		if i==newest:
			continue
		var dest := path_at(i)
		var tmp := dest+".tmp"
		var file := FileAccess.open(tmp,FileAccess.WRITE)
		if not file:
			return false
		file.store_string(text)
		file.flush()
		var status := file.get_error()
		file.close()
		var candidate := _read(tmp,w)
		if status!=OK or not candidate or candidate.serial!=row.serial or DirAccess.rename_absolute(tmp,dest)!=OK:
			if FileAccess.file_exists(tmp):
				DirAccess.remove_absolute(tmp)
			return false
	problem = ""
	return true
