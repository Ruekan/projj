extends "res://scenes/life_hud.gd"
## Die Leiste trennt Absicht (Auswahl) und Wirkung (Bestätigung).
const RED := Color("ff947d")
const PAGE := 8
const LINES := 15
const SITES := ["B-001","B-002","B-003","B-005","B-017","B-019","B-039","B-051","B-054","B-064","B-078","B-109","B-138","B-158","B-161","B-173","B-184"]
var menu := ""
var context_name := ""
var options: Array = []
var notes: Array = []
var cursor := 0
var hovered := ""
var pin := ""
var subject := ""
var activity := ""
var warning := false
var motif: Texture2D
var wallet := ""
var risk := ""
var urgent := false
var pending := false


func _line(value: String,x: int,y: int,width: int,color := IVORY,size := 15) -> void:
	var font := ThemeDB.fallback_font
	while size>12 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		size -= 1
	var text := value
	if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		while text and font.get_string_size(text+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
			text = text.left(-1)
		text += "…"
	_label(text,x,y,color,size)


func over(point: Vector2) -> void:
	if show_plan:
		hovered = ""
		for h in walker.map.houses.values():
			if Geometry2D.is_point_in_polygon(point-Vector2(277,90),h.shape):
				hovered = h.id
				break
		if point.x<252 and point.y>=130 and point.y<130+23*SITES.size():
			hovered = SITES[int((point.y-130)/23)]
		queue_redraw()
	elif menu=="Handeln":
		var i := choice(point)
		if i>=0:
			cursor = i
			queue_redraw()


func choice(point: Vector2) -> int:
	if not Rect2(149,151,694,PAGE*47).has_point(point):
		return -1
	var i := cursor/PAGE*PAGE+floori((point.y-151)/47.0)
	return i if i<options.size() else -1


func _places(_used: Array[Vector2]) -> void:
	draw_rect(Rect2(24,104,235,505),Color("171c2a"))
	_label("WEGWEISER",37,125,MINT,14)
	for i in range(SITES.size()):
		var h := walker.map.houses[SITES[i]]
		_line(h.id+"   "+h.title,37,148+23*i,211,GOLD if h.id in [hovered,pin] else IVORY,14)
		draw_circle(h.centre+Vector2(277,90),3,GOLD)
	if pin:
		var goal := walker.map.doors[pin+".front"].landing+Vector2(277,90)
		draw_line(walker.pos+Vector2(277,90),goal,Color("d9b46983"),1.5,true)
		draw_arc(goal,12,0,TAU,32,MINT,2.4,true)
		_line("Ziel    "+walker.map.houses[pin].title,38,558,212,MINT)
	_label("Klick    Ziel setzen / lösen",38,588,GOLD,14)
	var key := hovered if hovered else pin
	if key:
		var h := walker.map.houses[key]
		draw_arc(h.centre+Vector2(277,90),16,0,TAU,32,GOLD,2,true)
		_line(key+"   "+h.title+"   ·   "+h.access,288,624,660,GOLD,18)
	else:
		_label("Zeige auf ein Haus, um Name und Zugang zu sehen.",288,624,IVORY,16)


func _help() -> void:
	_panel(Rect2(124,48,744,576))
	_label("Aschenfurt    /    Freies Leben",163,100,GOLD,24)
	var rows := [
		["WASD  /  Pfeile","Gehen     ·     Strg   Schleichen     ·     Umschalt   Laufen"],
		["Q  /  R   ·   Mausrad","Drehen und zoomen     ·     Y   Blickhöhe"],
		["E","Durchgehen     ·     Leertaste für Angebote an der Tür"],
		["Leertaste","Handeln am Ort     ·     auch an Möbeln und Türen"],
		["Tab","Person in der Nähe auswählen"],
		["↑  ↓   ·   Eingabe","Wählen und bestätigen     ·     Klick oder Ziffer geht auch"],
		["Esc","Zurück oder laufenden Versuch abbrechen"],
		["I   ·   M","Tasche und Kontakte     ·     Karte mit Zielrichtung"],
		["T   ·   N","Zeitraffer an / aus     ·     30 Minuten warten"],
		["P   ·   O","Speichern     ·     letzten Spielstand laden"],
		["J   ·   F4","Umgebungsgeräusche     ·     Anzeigen aus / ein"],
		["H","Hilfe schließen     ·     Menüs halten die Zeit an"]]
	for i in range(rows.size()):
		_label(rows[i][0],163,150+34*i,MINT,16)
		_label(rows[i][1],346,150+34*i,IVORY,16)
	_label("Ein Schlüssel öffnet ein Schloss. Ein Zutrittsrecht gibt er dir nicht.",163,585,GOLD,16)


func _sheet() -> void:
	draw_rect(Rect2(0,0,992,672),Color("110f1b85"))
	_panel(Rect2(131,53,730,555))
	if motif:
		draw_texture_rect(motif,Rect2(151,70,42,42),false)
	_label(menu,207 if motif else 162,100,GOLD,24)
	var count := options.size() if menu=="Handeln" else notes.size()
	var per := PAGE if menu=="Handeln" else LINES
	var first := cursor/per*per
	_label("%d / %d" % [1+first/per,maxi(1,ceili(float(count)/per))],758,100,MINT,16)
	_line(context_name+("   /   "+subject if subject else ""),162,132,664,MINT,16)
	for i in range(first,mini(first+per,count)):
		if menu=="Handeln":
			var row: Dictionary = options[i]
			var y := 152+47*(i-first)
			if cursor==i:
				draw_rect(Rect2(149,y,694,46),Color("473b37"))
				draw_rect(Rect2(149,y,3,46),GOLD)
			_label(str(i-first+1),164,y+29,GOLD)
			_line(row.label,197,y+19,626,IVORY,16)
			_line(row.get("disabled",row.get("hint","")),197,y+38,626,RED if row.has("disabled") else MINT,13)
		else:
			_line(str(notes[i]),163,167+25*(i-first),664,IVORY,15)
	var line := "↑ ↓    Wählen      Eingabe    Bestätigen      ← →    Blättern      Esc    Zurück"
	if menu!="Handeln":
		line = "← →    Blättern      ·      Mausrad      ·      Esc    Zurück"
	_line(line,163,572,662,GOLD,15)


func _draw() -> void:
	if not life:
		return
	if help:
		_help()
		return
	if show_plan:
		_map()
		return
	var used: Array[Rect2] = []
	for at in labels:
		var text := labels[at]
		var width := ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+18
		var rect := Rect2(clampf(at.x-width/2,16,976-width),clampf(at.y-45,112,516),width,24)
		for obstacle in used:
			if rect.intersects(obstacle):
				rect.position.y = obstacle.end.y+2
		used.append(rect)
		draw_rect(rect,INK)
		_label(text,rect.position.x+9,rect.position.y+17,MINT if not text.begins_with("×") else GOLD,14)
	_panel(Rect2(18,16,355,72))
	_label("TAG %d   /   %s   ·   %s   ·   %s" % [1+walker.minute/1440,Life.Clock.display(walker.minute),
		"12×" if walker.fast else "1×",COMPASS[bearing]],34,42,GOLD,14)
	_line(location,34,70,322,IVORY,19)
	_panel(Rect2(519,16,455,72))
	_line(wallet,536,42,420,IVORY,15)
	_line(risk,536,68,424,RED if urgent else MINT,15)
	if marker.is_finite() and marker.y>115 and marker.y<552:
		draw_colored_polygon([marker+Vector2(-6,-9),marker+Vector2(6,-9),marker],GOLD)
	if pin and not walker.room:
		var gap := walker.map.doors[pin+".front"].landing-walker.pos
		var dir := gap.rotated(bearing*PI/4).normalized()
		var mid := Vector2(497,343)+dir*112.0
		draw_colored_polygon([mid+dir*11,mid+dir.orthogonal()*6,mid-dir.orthogonal()*6],MINT)
		_panel(Rect2(18,95,355,33))
		_line("%s    ·    %.0f m" % [walker.map.houses[pin].title,gap.length()],34,117,322,MINT)
	if message:
		_panel(Rect2(105,501,782,39))
		_line(message,123,527,744,RED if warning else GOLD,16)
	_panel(Rect2(18,554,956,100))
	_line(hint if hint else ("In der Nähe    "+subject if subject else activity),35,581,914,MINT,17)
	_line("Leertaste   Handeln        Tab   Person        I   Tasche        M   Stadtplan        H   Hilfe",35,611,914,IVORY,16)
	_line("Esc   Versuch abbrechen     ·     Leertaste   Fortsetzen" if pending else
		"WASD   Gehen      Strg   Schleichen      Q / R   Drehen      T   Tempo      P / O   Speichern / Laden",35,636,914,GOLD,14)
	if menu:
		_sheet()
