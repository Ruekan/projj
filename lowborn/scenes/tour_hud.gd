extends "res://scenes/city_hud.gd"


var destinations := PackedVector2Array()
var names := PackedStringArray()


func _places(used: Array[Vector2]) -> void:
	var plan := walker.map
	_label("1–8    Direkt hinreisen",36,470,MINT,16)
	_label("A–H    Begehbare Häuser",36,430,GOLD,16)
	for i in range(destinations.size()):
		_marker(destinations[i]+Vector2(277,90),str(i+1),used,MINT)
		_label("%d   %s" % [i+1,names[i]],36,490+i*16,MINT,13)
	for i in range(Walk.Interiors.SAMPLES.size()):
		var h := plan.houses[Walk.Interiors.SAMPLES[i]]
		var code := String.chr(65+i)
		_marker(h.centre+Vector2(277,90),code,used,GOLD)
		_label(code+"   "+h.title,296 if i%2==0 else 637,568+floori(i/2.0)*25,GOLD,14)


func _draw() -> void:
	if show_plan or walker.room and not help:
		super._draw()
		return
	if help:
		_panel(Rect2(169,70,654,532))
		_label("Aschenfurt   /   Stadtspaziergang",197,112,GOLD,23)
		var rows := ["1   Aschenwinkel            2   Kornmarkt","3   Brückenhandel          4   Schmiedegasse",
			"5   Lindenhof                   6   Sonnenhang","7   Ratsberg                     8   Kronfeste",
			"WASD   Gehen         Umschalt   Laufen         Strg   Schleichen",
			"Q / R   Drehen         Mausrad   Zoom                Y   Blickhöhe",
			"M   Stadtplan           N   Licht wechseln             F4   Ohne Anzeige",
			"E   Übergang            V   Riegel                              K   Prüfschlüssel",
			"P   Speichern           O   Laden                              L   Prüflast",
			"T   Zeitmaß              J   Umgebungston            H / Esc   Zurück"]
		for i in range(rows.size()):
			_label(rows[i],198,163+i*39,MINT if i<4 else IVORY,16)
		return
	var t := walker.minute%1440
	_panel(Rect2(19,17,313,58))
	_label("ASCHENFURT    /    %02d:%02d    ·    %s" % [t/60,t%60,COMPASS[bearing]],34,39,GOLD,13)
	_label(location,34,62,IVORY,17)
	_panel(Rect2(672,17,300,36))
	_label("1–8   Orte     N   Licht     M   Plan     H   Hilfe",686,41,IVORY,14)
	if not message.is_empty() or not hint.is_empty():
		var line := message if message else hint
		var width := ThemeDB.fallback_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+38
		_panel(Rect2(496-width*0.5,606,width,39))
		_label(line,515-width*0.5,632,GOLD,16)
