extends RefCounted
## Pure presentation data. Presets and parts never grant items, rights or money.
enum Slot { BUILD, SKIN, HAIR, COLOR, TUNIC, LEGS, SHOES, CLOAK, SCARF, GEAR }
const FIELDS := ["Statur", "Hautton", "Frisur", "Haarfarbe", "Gewand", "Hose", "Stiefel", "Mantel", "Halstuch", "Ausrüstung"]
const OPTIONS := [
	["Schmal", "Mittel", "Kräftig"],
	["Hell", "Sonnenbraun", "Dunkel"],
	["Strähnen", "Kurz", "Zopf", "Kahl"],
	["Kastanie", "Schwarz", "Weizen", "Silbergrau"],
	["Leinen", "Blaue Tunika", "Waldgrün", "Lederwams", "Kettenhemd"],
	["Anthrazit", "Braun", "Indigo"],
	["Leder", "Dunkel", "Gamaschen"],
	["Ohne", "Schultercape", "Waldkapuze", "Nachtkapuze"],
	["Ohne", "Zinnober", "Ocker", "Petrol"],
	["Ohne", "Gürteltasche", "Ranzen", "Schmiedeschürze"]
]
const STYLES := ["Tagelöhner", "Wanderer", "Waldläufer", "Schmied", "Stadtwache"]
const SETS := [
	[0,1,1,0,0,1,0,0,0,0],
	[1,0,0,0,1,0,0,0,1,1],
	[1,0,0,0,2,0,0,2,1,1],
	[2,1,1,3,0,1,1,0,0,3],
	[2,2,2,1,4,2,2,1,2,0]
]
const SCALE := [Vector3(0.86,1.025,0.92), Vector3.ONE, Vector3(1.17,0.98,1.12)]
var parts: Array[int] = []


func _init(index: int = 1) -> void:
	parts.assign(SETS[index])


func step(slot: int, amount: int) -> void:
	parts[slot] = posmod(parts[slot]+amount, OPTIONS[slot].size())


func label(slot: int) -> String:
	return OPTIONS[slot][parts[slot]]


func preset() -> String:
	var index := SETS.find(parts)
	return STYLES[index] if index >= 0 else "Eigene Auswahl"


func hooded() -> bool:
	return parts[Slot.CLOAK] >= 2


func build_scale() -> Vector3:
	return SCALE[parts[Slot.BUILD]]
