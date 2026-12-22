extends "res://scenes/reisebuch.gd"
## Feste relative Ziele. Alte Partien werden nur gelesen, nie als RPG überschrieben.
const Save := preload("res://game/frei_save.gd")
const SLOTS_DIR := ["abend","kai","turm","reise","auto","alt"]
const NAMES := ["Abendrot","Am Kai","Turmlicht","Schnellspeicherung","Unterwegs","Frühere Partie"]
const KEYS := [KEY_I,KEY_SPACE,KEY_E,KEY_M,KEY_H,KEY_N,KEY_P,KEY_O,KEY_T,KEY_TAB,KEY_W,KEY_A,KEY_S,KEY_D]
const COMMANDS := ["Tasche","Handeln","Benutzen","Karte","Hilfe","Warten","Speichern","Laden","Zeitraffer","Person","Vor","Links","Zurück","Rechts"]
const CONFIG := "user://aschenfurt/profil.cfg"
var cfg := ConfigFile.new()
var root_path := "user://aschenfurt/reise"
var boot := false
var mode := ""
var bindings: Dictionary = {}
var change := -1
var sound := 45
var ambience := false
var last_slot := 3
var map_type := 0


func read_profile() -> void:
	if cfg.load(CONFIG)!=OK:
		return
	size_index = clampi(int(cfg.get_value("display","scale",0)),0,2)
	sound = clampi(int(cfg.get_value("display","volume",45)),0,100)
	last_slot = clampi(int(cfg.get_value("world","slot",3)),0,4)
	ambience = bool(cfg.get_value("display","ambience",false))
	if cfg.get_value("display","fullscreen",false):
		get_window().mode = Window.MODE_FULLSCREEN
	for i in KEYS.size():
		var code := int(cfg.get_value("keys",str(i),0))
		if code>0:
			bindings[KEYS[i]] = code
	apply_settings()


func apply_settings() -> void:
	for i in KEYS.size():
		cfg.set_value("keys",str(i),bindings.get(KEYS[i],0))
	cfg.set_value("display","scale",size_index)
	cfg.set_value("display","volume",sound)
	cfg.set_value("display","ambience",ambience)
	cfg.set_value("display","fullscreen",get_window().mode==Window.MODE_FULLSCREEN)
	cfg.set_value("world","slot",last_slot)
	DirAccess.make_dir_recursive_absolute("user://aschenfurt")
	if cfg.save(CONFIG)!=OK:
		notice = "Einstellungen konnten nicht gespeichert werden."
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.001,sound/100.0)))
	AudioServer.set_bus_mute(0,sound==0)


func input_key(k: Key) -> Key:
	for source: int in bindings:
		if int(bindings[source])==int(k):
			return source as Key
	if bindings.has(k):
		return KEY_NONE
	return k


func mapped(keycode: Key) -> bool:
	return Input.is_key_pressed(bindings.get(keycode,keycode))


func command(name_tag: String,id: String,info: String,guard := false,btn := "Auswählen",disabled := "") -> Dictionary:
	var opt := {"id":"sys."+id,"label":btn,"hint":info,"confirm":guard}
	if disabled:
		opt.disabled = disabled
	return {"title":name_tag,"subtitle":btn,"body":info,"options":[opt]}


func store_at(index: int) -> Save:
	var path := root_path.path_join(SLOTS_DIR[index])
	var store := Save.new("user://aschenfurt/frei" if index==5 else path)
	store.active = game
	store.current = game.life
	return store


func preview(index: int) -> String:
	var store := store_at(index)
	var best := -1
	var text := ""
	for slot in 2:
		var path := store.path_at(slot)
		if not FileAccess.file_exists(path):
			continue
		var file := FileAccess.open(path,FileAccess.READ)
		if not file or file.get_length()>store._limit():
			continue
		var parts := file.get_as_text().split("\n",true,2)
		if parts.size()!=3 or parts[1]!=parts[2].sha256_text():
			continue
		var json := JSON.new()
		if json.parse(parts[2])!=OK or not json.data is Dictionary:
			continue
		var value: Dictionary = json.data
		if int(value.get("serial",0))<=best:
			continue
		best = int(value.serial)
		var m := int(value.get("minute",0))
		var room: String = str(value.get("room",""))
		var where := "Aschenfurt"
		if game.w.book.houses.has(room):
			where = game.w.map.houses[game.w.book.houses[room]].title
		var edition := "RPG 2" if value.get("edition")==Save.EDITION else "Alt 1"
		text = "Tag %d   ·   %02d:%02d   ·   %s   ·   %s"%[1+m/1440,m/60%24,m%60,where,edition]
	return text


func menu(first: bool) -> void:
	boot = first
	mode = "menu"
	var list := []
	if boot:
		var pick := last_slot
		if not preview(pick):
			for i in SLOTS_DIR.size():
				if preview(i):
					pick = i
					break
		if preview(pick):
			list.append(command("Fortsetzen","load/"+str(pick),NAMES[pick]+"   ·   "+preview(pick),false,"Weiterspielen"))
		list.append(command("Neues Spiel","new","Mit 18 Jahren im Aschenwinkel. Kein Kupfer und keine Pflichtaufgabe. Mit H erhältst du Hilfe.",false,"In die Stadt"))
	else:
		list.append(command("Weiter","close","Zum aktuellen Moment zurückkehren.",false,"Zurück ins Spiel"))
		list.append(command("Speichern","save","Wähle einen von drei eigenen Plätzen. Jeder behält zwei Generationen."))
	list.append(command("Spiel laden","list","Eigene Plätze, Schnellspeicherung, letzte Nacht oder die bisherige Partie aufrufen."))
	list.append(command("Einstellungen","settings","Schrift, Ton, Anzeige und Tasten ändern."))
	if not boot:
		list.append(command("Zum Titel","title","Nicht gespeicherte Änderungen gehen verloren.",true,"Partie verlassen"))
	list.append(command("Beenden","quit","Das Spiel schließen." if boot else "Nicht gespeicherte Änderungen gehen verloren.",not boot,"Spiel schließen"))
	page("Aschenfurt" if boot else "Pause","L O W B O R N    /    STADT DER DIEBE",list)


func slots(write: bool) -> void:
	mode = "slots"
	var list := []
	for i in (3 if write else 6):
		var line := preview(i)
		var exists := line!=""
		var badge := "Speichern" if write else "Laden"
		if not line:
			line = "Frei" if write else "Leer oder beschädigt"
		if i==5:
			line += "   ·   Nur lesen. Speichere anschließend auf einem neuen Platz."
		var entry := command(NAMES[i],("write/" if write else "load/")+str(i),line+("   ·   Bestehenden Stand ersetzen?" if write and exists else "   ·   Ersetzt die laufende Partie." if not boot and not write else ""),
			(write and exists) or (not write and not boot),badge,"Kein gültiger Stand" if not write and not exists else "")
		entry.subtitle = line
		list.append(entry)
	page("Speichern" if write else "Spiel laden","LOWBORN    /    SPIELSTÄNDE",list)


func settings(index := 0) -> void:
	mode = "settings"
	var list := [
		command("Schrift   ·   "+["100 %","125 %","150 %"][size_index],"scale","Schrift im Reisebuch und in den Menüs vergrößern. Nach der größten Stufe folgt die kleinste.",false,"Größe wechseln"),
		command("Umgebung   ·   "+("an" if ambience else "aus"),"sound","Geräusche der Stadt. Deine eigenen Schritte bleiben stumm.",false,"Umschalten"),
		command("Lautstärke   ·   %d %%"%sound,"volume","Lautstärke im Spiel. Die Wahrnehmung der Wache bleibt gleich.",false,"Um 10 erhöhen · nach 100 stumm"),
		command("Bildschirm","screen","Zwischen Fenster und Vollbild wechseln.",false,"Umschalten")]
	for i in KEYS.size():
		list.append(command(COMMANDS[i]+"    "+OS.get_keycode_string(bindings.get(KEYS[i],KEYS[i])),"bind/"+str(i),"Lege danach eine freie Buchstabentaste fest. Esc behält die bisherige Belegung.",false,"Taste ändern"))
	list.append(command("Standardtasten","reset","Deine eigene Belegung wird zurückgesetzt.",true,"Zurücksetzen"))
	page("Einstellungen","LOWBORN    /    DEIN SPIEL",list)
	select(index)


func remap(k: Key) -> void:
	var index := change
	change = -1
	if k==KEY_ESCAPE:
		settings(index+4)
		return
	if k<KEY_A or k>KEY_Z or k in [KEY_Q,KEY_R,KEY_Y,KEY_J,KEY_F] or input_key(k) in KEYS:
		notice = "Wähle bitte einen freien Buchstaben."
		change = index
		queue_redraw()
		return
	bindings[KEYS[index]] = int(k)
	apply_settings()
	settings(index+4)
