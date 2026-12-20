extends "res://scenes/tour_hud.gd"
const Life := preload("res://game/city_life.gd")
var life: Life
var tracked := Life.LENZ
var marker := Vector2.INF


func _places(used: Array[Vector2]) -> void:
	super._places(used)
	var r := life.residents[tracked]
	var p := r.position(walker.map,life.now())+Vector2(277,90)
	draw_arc(p,14,0,TAU,32,Color("f7ad69"),3,true)
	_label("◯   "+r.person.title,35,102,Color("f7ad69"),15)


func _help() -> void:
	_panel(Rect2(119,54,754,565))
	_label("Aschenfurt   /   Stadtleben",150,98,GOLD,24)
	_label("Zu einer Beobachtung springen",150,139,MINT,17)
	var hints := [
		["B   Lenz vor Ladenschluss","17:59   Kramladen"],
		["C   Rika auf dem Weg zum Markt","08:08   Packhof"],
		["G   Veit zur Nachtschicht","17:26   Aufbruch am Brückenhandel"],
		["F   Zur gewählten Person","U   Ladentür 20 Minuten belegen"],
		["T   1× oder 12×","N   30 Minuten      X   8 Stunden warten"],
		["WASD   Gehen","Umschalt   Laufen      Strg   Schleichen"],
		["Q / R   Drehen    Y   Blickhöhe","Mausrad   Zoom      F4   Freie Sicht"],
		["E   Übergang     V   Riegel","K   Prüfschlüssel      L   Last"],
		["1–8   Viertel      M   Stadtplan","J   Umgebungston      H / Esc   Zurück"],
		["P   Speichern     O   Laden","Eigener Spielstand für das Stadtleben"]]
	for i in range(hints.size()):
		_label(hints[i][0],150,177+i*39,IVORY,16)
		_label(hints[i][1],486,177+i*39,GOLD if i<3 else IVORY,16)
	_label("Die Uhr läuft bei Ortswechseln weiter. Beobachtungen wählen den nächsten Diensttag.",150,590,MINT,14)


func _draw() -> void:
	if not life:
		return
	if help:
		_help()
		return
	if show_plan:
		_map()
		return
	var r := life.residents[tracked]
	if walker.room:
		super._draw()
	else:
		_panel(Rect2(18,16,303,64))
		var day := Life.Clock.weekday(walker.minute)
		_label("TAG %d    /    %s    ·    %s    ·    %s" % [day,Life.Clock.display(walker.minute),
			"12×" if walker.fast else "1×",COMPASS[bearing]],34,40,GOLD,14)
		_label(location,34,65,IVORY,18)
		_panel(Rect2(413,16,561,42))
		_label("B   Lenz      C   Rika      G   Veit      T   Tempo      M   Plan      H   Hilfe",431,43,IVORY,15)
		if message or hint:
			var line := message if message else hint
			var width := minf(952,ThemeDB.fallback_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+38)
			_panel(Rect2(496-width*0.5,554,width,38))
			_label(line,515-width*0.5,579,GOLD,16)
		_panel(Rect2(18,605,956,49))
		var place := r.target if r.trail else Life.Routes.house(r.at)
		var where := walker.map.houses[place].title if walker.map.houses.has(place) else walker.map.district(walker.map.points[place])
		var status := r.action()
		if r.trail:
			status += "   →   "+where
		else:
			status += "   ·   "+where
		_label(r.person.title,36,635,MINT,17)
		_label(status,202,635,IVORY,15)
		_label("F   Hinreisen      N   +30 min      X   +8 h",672,635,GOLD,14)
	if marker!=Vector2.INF and Rect2(66,116,860,428).has_point(marker):
		var who := r.person.title.get_slice(" ",0)
		var pos := marker.round()
		draw_rect(Rect2(pos-Vector2(40,25),Vector2(80,24)),INK)
		_label(who,pos.x-19,pos.y-7,MINT,14)
		draw_colored_polygon(PackedVector2Array([pos+Vector2(-5,0),pos+Vector2(5,0),pos+Vector2(0,5)]),MINT)
