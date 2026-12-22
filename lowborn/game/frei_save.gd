extends "res://game/life_save.gd"
## Erst eine vollständig geprüfte Generation übernimmt die laufende Partie.
const Game := preload("res://game/freies_leben.gd")
const LEGACY := "aschenfurt.frei.1"
const EDITION := "aschenfurt.frei.2"
var active: Game
var candidates: Dictionary = {}
var validated: Dictionary[String,int] = {}
var writing := false


func _init(path := "user://aschenfurt/frei") -> void:
	super(path)


func _state(w: Walk,turn: int,zoom: float) -> Dictionary:
	var row := super._state(w,turn,zoom)
	row.edition = EDITION
	row.play = active.save()
	return row


func _compatible(row: Dictionary,w: Walk) -> bool:
	return super._compatible(row,w) and row.get("edition") in [EDITION,LEGACY]


func read(w: Walk) -> Result:
	candidates.clear()
	return super.read(w)


func write(w: Walk,turn: int,zoom: float) -> bool:
	writing = true
	var ok := super.write(w,turn,zoom)
	writing = false
	return ok


func _read(path: String,w: Walk) -> Result:
	# Beim Schreiben reicht für eine byteidentische, schon vollständig geprüfte
	# Generation die Laufnummer. Echtes Laden prüft immer die gesamte Generation.
	var digest := ""
	var file := FileAccess.open(path,FileAccess.READ)
	if file:
		var length := file.get_length()
		file.close()
		if length<=_limit():
			digest = FileAccess.get_sha256(path)
	if writing and digest and validated.has(digest):
		var known := Result.new()
		known.serial = validated[digest]
		return known
	var row := super._read(path,w)
	if row and digest:
		if validated.size()>=4:
			validated.clear()
		validated[digest] = row.serial
	return row


func _decode(row: Dictionary,w: Walk) -> Result:
	var result := super._decode(row,w)
	if not result or not row.get("play") is Dictionary:
		return null
	if row.edition==EDITION and (not row.play.get("daily") is Dictionary or not row.play.daily.has("rpg")):
		return null
	var game := Game.new(result.simulation as Life)
	if not game.restore(row.play):
		return null
	candidates[result] = game
	return result
