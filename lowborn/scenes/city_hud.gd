extends Control
const Atlas := preload("res://rules/city_atlas.gd")
const Walk := preload("res://game/city_walk.gd")
const INK := Color("181929ef")
const IVORY := Color("ffefd4")
const GOLD := Color("f0bc65")
const MINT := Color("96d7cc")
const COMPASS := ["N","NW","W","SW","S","SO","O","NO"]
var walker: Walk
var bearing := 0
var show_plan := false
var help := false
var labels: Dictionary[Vector2,String] = {}
var hint := ""
var message := ""
var location := ""


func _label(text: String,x: float,y: float,colour := IVORY,size := 16) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,colour)


func _panel(rect: Rect2) -> void:
	draw_rect(rect,INK)
	draw_rect(rect,GOLD.darkened(0.35),false,1)
	draw_rect(Rect2(rect.position,Vector2(3,rect.size.y)),GOLD)


func _marker(at: Vector2,caption: String,used: Array[Vector2],colour: Color) -> void:
	var point := at
	for shift: Vector2 in [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN,
			Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
		point = at+shift*23
		var clear := true
		for obstacle in used:
			if point.distance_to(obstacle)<21:
				clear = false
				break
		if clear:
			break
	if point!=at:
		draw_line(at,point,colour,1.5)
		draw_circle(at,2,colour)
	used.append(point)
	draw_circle(point,10,INK)
	var single := caption.length()==1
	_label(caption,point.x-(4 if single else 7),point.y+(5 if single else 4),colour,14 if single else 12)


func _map() -> void:
	draw_rect(Rect2(0,0,992,672),Color("0f1524f9"))
	_label("ASCHENFURT",32,50,GOLD,24)
	_label("Stadtplan    /    Norden oben",34,76)
	var plan := walker.map
	for i in range(1,plan.river.size()):
		draw_line(plan.river[i-1]+Vector2(277,90),plan.river[i]+Vector2(277,90),Color("417695"),15)
	for r: Atlas.Road in plan.roads.values():
		if r.a.length()==2:
			draw_line(r.line[0]+Vector2(277,90),r.line[-1]+Vector2(277,90),IVORY,3 if r.kind=="Brücke" else 1)
	for h: Atlas.Building in plan.houses.values():
		var p := h.shape.duplicate()
		for i in range(4):
			p[i] += Vector2(277,90)
		draw_colored_polygon(p,plan.colours[h.district])
	for s in plan.barriers:
		draw_line(s.a+Vector2(277,90),s.b+Vector2(277,90),Color("b1a597"),3)
	var i := 0
	for key in plan.names:
		draw_rect(Rect2(36,123+i*34,14,14),plan.colours[key])
		_label(plan.names[key],66,136+i*34)
		i += 1
	var player := walker.pos+Vector2(277,90)
	var used: Array[Vector2] = [player]
	draw_circle(Vector2(43,392),6,Color.WHITE)
	_label("Dein Standort",66,398)
	_places(used)
	draw_circle(player,9,INK)
	draw_circle(player,6,Color.WHITE)
	_label("M    Plan schließen",35,630,MINT)


func _places(used: Array[Vector2]) -> void:
	var plan := walker.map
	for key: String in ["33","72","03","93","48"]:
		var at := plan.points[key]+Vector2(277,90)
		_marker(at,key,used,GOLD)
	_label("33    Kornmarkt",36,445,GOLD)
	_label("72    Burgtor",36,474,GOLD)
	_label("03    Westtor",36,503)
	_label("93    Osttor",36,532)
	_label("48    Südtor",36,561)
	for j in range(Walk.Interiors.SAMPLES.size()):
		var key: String = Walk.Interiors.SAMPLES[j]
		var h := plan.houses[key]
		var at := h.centre+Vector2(277,90)
		_marker(at,str(j+1),used,MINT)
		_label("%d   %s" % [j+1,h.title],635 if j%2==1 else 313,573+floori(j/2.0)*22,MINT,14)


func _draw() -> void:
	if not walker:
		return
	if show_plan:
		_map()
		return
	if not help:
		for at in labels:
			var text := labels[at]
			var width := ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+18
			var x := clampf(at.x-width/2,16,976-width)
			var y := clampf(at.y-45,100,516)
			draw_rect(Rect2(x,y,width,24),INK)
			_label(text,x+9,y+17,MINT if not text.begins_with("×") else GOLD,14)
	if walker.room:
		var id := walker.book.houses[walker.room]
		_label(id+"    "+walker.map.houses[id].title,32,93,GOLD,15)
	var t := walker.minute%1440
	_panel(Rect2(18,16,335,53))
	_label("ASCHENFURT    /    %02d:%02d   ·   %ds%s" % [t/60,t%60,walker.seconds_per_minute,"   Last" if walker.loaded else ""],34,36,GOLD,13)
	_label(location,34,58,IVORY,17)
	_panel(Rect2(785,16,188,39))
	_label("Blick  "+COMPASS[bearing]+"    ·    M  Plan",799,41,MINT,15)
	_panel(Rect2(18,610,955,44))
	_label("WASD   Gehen     E   Benutzen     Q / R   Drehen     P   Speichern     O   Laden     H   Hilfe",35,638,IVORY,15)
	if not message.is_empty() or not hint.is_empty():
		var line := message if not message.is_empty() else hint
		var width := ThemeDB.fallback_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+38
		_panel(Rect2(496-width*0.5,554,width,39))
		_label(line,515-width*0.5,580,GOLD,17)
	if help:
		_panel(Rect2(212,134,568,398))
		_label("Aschenfurt   /   Stadtprobe",244,181,GOLD,23)
		var rows := ["WASD oder Pfeile     Gehen relativ zur Kamera",
			"Umschalt     Laufen       Strg     Schleichen",
			"Q und R     Kamera drehen       Mausrad     Zoom",
			"M     Stadtplan mit Standort       N     Tag / Nacht",
			"E     Durchgang / Rampe       L     Prüflast",
			"V     Riegel innen       K     Prüfschlüssel",
			"P     Prüfstand speichern       O     Prüfstand laden",
			"T     Spielminute in drei oder vier Sekunden",
			"H oder Esc     Weitergehen"]
		for i in range(rows.size()):
			_label(rows[i],244,225+i*31,IVORY,16)
