extends RefCounted
## Two independently verifiable generations per slot. Never replace the newest good file.
const State := preload("res://game/save_state.gd")
const MANUAL := "manual"
const AUTO := "auto"
const SLOTS := [MANUAL,AUTO]
const MAX_BYTES := 131072
const MAGIC := "LOWBORN"
var folder: String
var options: Array
var defaults: Array
var problem := ""
var recovered := false
var present := false
var protected_version := false
var _newest := -1
var _serial := 0


func _init(choices: Array, preset: Array, directory: String = "user://saves") -> void:
	folder = directory
	options = choices
	defaults = preset


func _file(slot: String, index: int) -> String:
	return folder.path_join("%s-%d.sav" % [slot,index])


static func envelope(data: Dictionary) -> String:
	var body := JSON.stringify(data,"",true,true)
	return MAGIC+"\n"+body.sha256_text()+"\n"+body


func _read(path: String) -> State:
	var stream := FileAccess.open(path,FileAccess.READ)
	if not stream:
		problem = "Datei nicht lesbar."
		return null
	var size := stream.get_length()
	if size<=0 or size>MAX_BYTES:
		problem = "Ungültige Dateigröße."
		return null
	var raw := stream.get_buffer(size)
	stream.close()
	problem = "Prüfsumme stimmt nicht."
	var header := (MAGIC+"\n").to_ascii_buffer()
	var end := header.size()+64
	if raw.size()!=size or size<end+3 or raw.slice(0,header.size())!=header or raw[end]!=10:
		return null
	var payload := raw.slice(end+1)
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(payload)
	if digest.finish().hex_encode().to_ascii_buffer()!=raw.slice(header.size(),end):
		return null
	var body := payload.get_string_from_utf8()
	var parser := JSON.new()
	if parser.parse(body)!=OK or not parser.data is Dictionary:
		problem = "Ungültige Spieldaten."
		return null
	var data: Dictionary = parser.data
	if State._number(data.get("version"),State.VERSION+1,State.LIMIT):
		protected_version = true
	var result := State.new()
	if not result.restore(data,options,defaults):
		problem = result.problem
		return null
	problem = ""
	return result


func read_slot(slot: String) -> State:
	problem = ""
	present = false
	recovered = false
	protected_version = false
	_newest = -1
	var best: State
	var damage := ""
	var files := 0
	if slot not in SLOTS:
		problem = "Unbekannter Speicherplatz."
		return null
	for i in range(2):
		var path := _file(slot,i)
		if not FileAccess.file_exists(path):
			continue
		present = true
		files += 1
		var candidate := _read(path)
		if not candidate:
			damage = problem
		elif not best or candidate.serial>best.serial:
			best = candidate
			_newest = i
	if best:
		_serial = maxi(_serial,best.serial)
		if files<2:
			damage = "Eine Speicherdatei fehlt."
		recovered = not damage.is_empty()
		problem = damage
	else:
		problem = damage if damage else "Noch kein Spielstand."
	return best


func write_slot(slot: String, snapshot: Dictionary) -> bool:
	if slot not in SLOTS:
		problem = "Unbekannter Speicherplatz."
		return false
	if not DirAccess.dir_exists_absolute(folder) and (FileAccess.file_exists(folder) or
			DirAccess.make_dir_recursive_absolute(folder)!=OK or not DirAccess.dir_exists_absolute(folder)):
		problem = "Speicherordner nicht verfügbar."
		return false
	if _serial==0:
		read_slot(AUTO if slot==MANUAL else MANUAL)
	var previous := read_slot(slot)
	if protected_version:
		problem = "Neuere Spielversion erforderlich."
		return false
	var target := _file(slot,1 if _newest==0 else 0)
	var temp := target+".tmp"
	var data := snapshot.duplicate()
	data.serial = _serial+1
	var content := envelope(data)
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if not file:
		problem = "Speicherdatei lässt sich nicht anlegen."
		return false
	file.store_string(content)
	file.flush()
	var error := file.get_error()
	file.close()
	if error!=OK or not _read(temp):
		if error!=OK:
			problem = "Schreiben fehlgeschlagen."
		DirAccess.remove_absolute(temp)
		return false
	if DirAccess.rename_absolute(temp,target)!=OK:
		problem = "Speicherdatei lässt sich nicht ersetzen."
		DirAccess.remove_absolute(temp)
		return false
	_serial += 1
	# On the first save also keep an independent copy. Later writes rotate the two files.
	if not previous:
		var backup := _file(slot,1)
		if DirAccess.copy_absolute(target,backup+".tmp")!=OK or not _read(backup+".tmp") or \
				DirAccess.rename_absolute(backup+".tmp",backup)!=OK:
			problem = "Gespeichert, aber die Sicherung fehlt."
			return false
	problem = ""
	recovered = false
	return true
