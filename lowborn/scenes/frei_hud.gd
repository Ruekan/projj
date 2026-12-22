extends "res://scenes/life_hud.gd"
## Die Leiste trennt Absicht (Auswahl) und Wirkung (Bestätigung).
const RED := Color("ff947d")
const PAGE := 8
const LINES := 15
const SITES := ["B-001","B-002","B-003","B-005","B-006","B-017","B-019","B-039","B-051","B-054","B-064","B-078","B-109","B-138","B-158","B-161","B-173","B-184"]
const FILTER := ["Alle","Versorgung","Arbeit","Kontakte","Hof und Rat"]
const GROUP := [SITES,["B-001","B-002","B-003","B-039","B-054","B-109"],["B-005","B-006","B-039","B-051","B-064","B-078"],["B-017","B-019","B-051","B-054","B-138"],["B-158","B-161","B-173","B-184"]]
var category := 0
const QUICK_KEYS := [KEY_SPACE,KEY_TAB,KEY_I,KEY_M,KEY_H,KEY_P,KEY_O,KEY_ESCAPE]
const QUICK_LABELS := ["Handeln","Ziel","Tasche","Karte","Hilfe","Sichern","Laden","Pause"]
var shortcuts: Dictionary = {}
var quick := false


func quick_key(at: Vector2) -> Key:
	if not quick or menu or show_plan or help or not visible:
		return KEY_NONE
	for i in QUICK_KEYS.size():
		if Rect2(31+i*116,615,114,34).has_point(at):
			return QUICK_KEYS[i]
	return KEY_NONE


func _quick() -> void:
	for i in QUICK_KEYS.size():
		var key: int = shortcuts.get(QUICK_KEYS[i],QUICK_KEYS[i])
		var letter: String = {KEY_ESCAPE:"Esc",KEY_TAB:"Tab"}.get(key,OS.get_keycode_string(key))
		if key==KEY_SPACE:
			letter = "Leert."
		var x := 31+i*116
		draw_rect(Rect2(x,618,112,29),Color("332e33"))
		_line(letter+"  "+("Abbruch" if i==7 and pending else QUICK_LABELS[i]),x+6,638,101,GOLD,14)

var map_cursor := -1


func map_key(k: Key) -> void:
	if k in [KEY_LEFT,KEY_RIGHT,KEY_TAB] or (k>=KEY_1 and k<=KEY_5):
		category = k-KEY_1 if k>=KEY_1 and k<=KEY_5 else posmod(category+(1 if k!=KEY_LEFT else -1),GROUP.size())
		map_cursor = -1
		hovered = ""
	elif k in [KEY_UP,KEY_DOWN]:
		map_cursor = posmod(map_cursor+(1 if k==KEY_DOWN else -1),GROUP[category].size())
		hovered = GROUP[category][map_cursor]
	elif k==KEY_ENTER and hovered:
		pin = "" if pin==hovered else hovered
	queue_redraw()


const SERVICES := {
	"B-001":"Zu Hause   ·   Kostenlos trinken, auf dem Schlafboden schlafen und Sachen verstecken",
	"B-002":"Kostenlose Suppe und Wasser   ·   Last am Eingang vor 18 Uhr abgeben",
	"B-003":"Kostenlose Suppe und Wasser   ·   Durch die Wärmestube zum Schlafsaal",
	"B-005":"Arbeit   ·   6–16 Uhr draußen am Zettel die Leertaste drücken   ·   3 K für die Lieferung",
	"B-006":"Weiche Sohlen   ·   6 K   ·   Nach dem Kauf über die Leertaste anlegen",
	"B-017":"Fenna kauft Beute   ·   16–21 Uhr außer mittwochs   ·   Ware am Eingang anbieten",
	"B-019":"Mira kauft nach einer Vorstellung durch Fenna in B-017",
	"B-039":"Brot   ·   2 K   ·   Nach dem Kauf über die Leertaste essen",
	"B-054":"Gästebett   ·   2 K für zwölf Stunden   ·   Im Gästezimmer schlafen",
	"B-064":"Arbeit   ·   Lastenzettel 6–16 Uhr   ·   Lieferbrief zur Hofküche 7.30–10.30 Uhr",
	"B-078":"Hanno   ·   Barren zum Amboss tragen oder Werkzeug für 8 K kaufen",
	"B-109":"Mietstube   ·   12 K für sieben Tage   ·   Schlafplatz und eigenes Fach",
	"B-184":"Hofküche   ·   Lieferbrief vom Landesteg vor 12 Uhr abgeben"
}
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


# Jede Seite enthält drei kurze Antworten. Tasten und Mausklick nutzen dieselbe Reihenfolge.
const GUIDE := [
	["Erste Schritte",
		["Zu Hause beginnen","Du bist 18 und hast kein Geld. Geh mit WASD zu einer grünen Tür.","E führt hinaus. Am Wasserkrug kannst du kostenlos trinken."],
		["Die Stadt erkunden","M öffnet die Karte. Klicke links auf einen Ort oder auf ein Haus.","Der Pfeil zeigt zum Eingang. Den Weg über Brücken wählst du."],
		["Wovon willst du leben?","Am Lastenhof B-005 gibt es Arbeit. B-002 gibt Suppe aus.","Oder beobachte die Leute. Unter 2 findest du den Taschendiebstahl."]],
	["Taschendiebstahl",
		["Vorbereitung   ·   Person wählen","Geh auf weniger als 3,8 m heran. Tab wechselt das gelbe Ziel.","Schleiche mit Strg bis auf höchstens 1,65 m heran.","Warte, bis die Person stillsteht. Du brauchst freie Hände."],
		["1   Beute wählen","Drücke die Leertaste. Wähle Kupfer oder ein einzelnes Stück.","Schon der Griff dauert 1 Minute und kann bemerkt werden."],
		["2   Einstecken oder abbrechen","F steckt die Beute ein. Esc bricht ab. Die Unruhe bleibt.","Bei 100 endet der Versuch. Warte, bis die Person ruhiger ist."]],
	["Türen und Fächer",
		["Durchgang prüfen","E nutzt einen freien Durchgang. Die Leertaste zeigt Alternativen.","Ein offenes Schloss gibt dir noch kein Recht, hineinzugehen."],
		["Schloss und Riegel","Nutze den passenden Schlüssel oder Werkzeug aus B-078.","Langsam halten oder laut für zwei Versuche öffnen.","Ein Innenriegel bleibt. Prüfe dunkle Fenster vor dem Klettern."],
		["Fach durchsuchen","Tritt ans Möbel und drücke die Leertaste. Wähle ein Stück.","F nimmt es, Esc lässt es liegen. Auch die Suche ist hörbar."]],
	["Arbeit und Lohn",
		["Lastenhof B-005 oder Landesteg B-064","6–16 Uhr draußen am Zettel die Leertaste drücken. Vor 18 Uhr","am Eingang von B-002 abgeben. Lohn 3 K. Rückgabe ohne Lohn."],
		["Lieferbrief am Landesteg","B-064 bietet von 7.30 bis 10.30 Uhr einen Hofbrief an.","Der Brief gilt am Hoftor. Vor 12 Uhr in B-184 abgeben, Lohn 3 K."],
		["Hannos Schmiede B-078","Nimm den Auftrag bei Hanno an. Geh mit dem geliehenen Barren","in die Werkstatt. Am Amboss mit Leertaste ablegen. Lohn 4 K."]],
	["Essen und Schlaf",
		["Hunger, Durst und Müdigkeit","Je höher der Wert, desto dringender. Ab 85 fallen Sprint und","neue schwere Arbeit aus. Mit I siehst du deine Vorräte."],
		["Auch ohne Kupfer","B-002 und B-003 bieten Wasser und alle acht Stunden Suppe.","Brot kostet 2 K. Danach Leertaste drücken und Brot essen."],
		["Ein Bett finden","Zu Hause auf den Schlafboden oder in B-003 durch die Wärmestube.","Im Schlafraum die Leertaste drücken. Wähle 2 oder 8 Stunden.","Das Gastbett in B-054 kostet 2 K für zwölf Stunden."]],
	["Handel und Beute",
		["Anbieten und verkaufen","Am Haupteingang oder direkt beim Käufer die Leertaste drücken.","Prüfe das Angebot. F übergibt die Ware, Esc behält sie."],
		["Fenna und Mira","Fenna kauft in B-017 von 16 bis 21 Uhr, mittwochs hat sie frei.","Bitte nach zwei Verkäufen um eine Vorstellung bei Mira in B-019.","Gesuchte Ware kann schon beim Anbieten auffallen."],
		["Lagern und mieten","Verstecke Stücke am Fach oder auf dem Schlafboden in B-001.","In B-109 kosten sieben Tage 12 K. Hole Sachen nach Mietende ab."]],
	["Blick und Wache",
		["Wer schaut hin?","Blick zeigt die momentane Aufmerksamkeit. 0 % ist keine Garantie.","Auch andere können den Griff sehen oder ein Geräusch hören."],
		["Schritte und Deckung","„Schritt“ zeigt die geschätzte Hörweite deiner Schritte.","Strg macht dich leiser. Last und Rennen machen dich lauter.","Gebäude versperren die Sicht. Die Kamera ändert daran nichts."],
		["Wenn dich die Wache anhält","Über die Leertaste kannst du dich stellen. Du kannst auch fliehen.","Bei einem Urteil stehen Zahlung oder Haft im Menü. I zeigt Belege."]],
	["Tasche und Übung",
		["Was trägst du?","I öffnet das Buch. Q und R blättern. Eingabe wählt.","9 Last, mit Ranzen 13. Ein Barren braucht beide Hände."],
		["Schuhe und Werkzeug","Weiche Sohlen gibt es für 6 K in B-006 oder B-080.","Bei Hanno in B-078 kosten zwölf Werkzeugversuche 8 K."],
		["Übung sammeln","Drei verschiedene Ziele machen dich geübter. I zeigt den Stand.","Beim Taschendiebstahl erzeugt der erste Griff dann weniger Unruhe."]],
	["Steuerung",
		["Unterwegs","WASD oder Pfeile gehen. Strg schleicht. Umschalt rennt.","Q und R drehen, Y ändert die Blickhöhe. Das Mausrad zoomt.","E nutzt freie Türen. Leertaste öffnet Handlungen. Tab wechselt Ziele."],
		["Zeit und Anzeigen","T wechselt das Tempo. N wartet 30 Minuten. Menüs pausieren.","M zeigt die Karte, I die Tasche. J schaltet die Umgebungstöne um.","F4 blendet Anzeigen aus. H öffnet die Hilfe zur aktuellen Situation."],
		["Speichern und laden","P öffnet die Plätze. O lädt eine frühere Partie.","Im Hauptmenü kannst du die letzte Partie fortsetzen."]]
]
var topic := 0
var guidance := ""
var blocked := false
var decision := ""
var detail := ""
var shortcut := ""
var need := ""


func over(point: Vector2) -> void:
	if help:
		return
	if show_plan:
		hovered = ""
		for h in walker.map.houses.values():
			if Geometry2D.is_point_in_polygon(point-Vector2(277,90),h.shape):
				hovered = h.id
				break
		if point.x<252 and point.y>=130 and point.y<130+23*GROUP[category].size():
			hovered = GROUP[category][int((point.y-130)/23)]
		queue_redraw()
	elif menu=="Handeln":
		var i := choice(point)
		if i>=0:
			cursor = i
			queue_redraw()


func choice(point: Vector2) -> int:
	var top := row_top()
	if not Rect2(149,top,694,PAGE*47).has_point(point):
		return -1
	var i := cursor/PAGE*PAGE+floori((point.y-top)/47.0)
	return i if i<options.size() else -1


func _places(_used: Array[Vector2]) -> void:
	draw_rect(Rect2(24,104,235,505),Color("171c2a"))
	_line("‹   "+FILTER[category]+"   ›     1–5",37,125,208,MINT,14)
	for i in range(GROUP[category].size()):
		var h := walker.map.houses[GROUP[category][i]]
		_line(h.id+"   "+h.title,37,148+23*i,211,GOLD if h.id in [hovered,pin] else IVORY,14)
		draw_circle(h.centre+Vector2(277,90),3,GOLD)
	if pin:
		var goal := walker.map.doors[pin+".front"].landing+Vector2(277,90)
		draw_line(walker.pos+Vector2(277,90),goal,Color("d9b46983"),1.5,true)
		draw_arc(goal,12,0,TAU,32,MINT,2.4,true)
		_line("Ziel    "+walker.map.houses[pin].title,38,558,212,MINT)
	_label("Klick / Eingabe    Ziel",38,588,GOLD,14)
	var key := hovered if hovered else pin
	if key:
		var h := walker.map.houses[key]
		draw_arc(h.centre+Vector2(277,90),16,0,TAU,32,GOLD,2,true)
		_line(key+"   "+h.title+"   ·   "+h.access,288,624,660,GOLD,18)
		if SERVICES.has(key):
			_line(SERVICES[key],288,650,660,MINT,15)
	else:
		_label("Zeige auf ein Haus, um Name und Zugang zu sehen.",288,624,IVORY,16)


func guide_click(point: Vector2) -> void:
	if Rect2(61,131,244,GUIDE.size()*45).has_point(point):
		topic = floori((point.y-131)/45.0)
		queue_redraw()
	elif Rect2(820,65,112,48).has_point(point):
		help = false
		queue_redraw()


func turn_page(delta: int) -> void:
	topic = posmod(topic+delta,GUIDE.size())
	queue_redraw()


func _help() -> void:
	draw_rect(Rect2(0,0,992,672),Color("0c10229c"))
	_panel(Rect2(40,47,912,578))
	_label("Aschenfurt",65,98,GOLD,26)
	_label("Spielhilfe    /    Zeit angehalten",321,97,MINT,17)
	_label("Esc   Zurück",827,97,GOLD,16)
	draw_line(Vector2(62,115),Vector2(927,115),Color("9d8353"),1)
	for i in range(GUIDE.size()):
		var y := 131+i*45
		if i==topic:
			draw_rect(Rect2(61,y,244,43),Color("493b32"))
			draw_rect(Rect2(61,y,3,43),GOLD)
		_label(str(i+1),77,y+28,GOLD,16)
		_line(GUIDE[i][0],104,y+28,193,IVORY,17)
	var page: Array = GUIDE[topic]
	_label(page[0],331,162,GOLD,24)
	for j in range(3):
		var block: Array = page[j+1]
		var y := 211+j*117
		_line(block[0],331,y,590,MINT,18)
		for index in range(1,block.size()):
			_line(block[index],331,y+24*index,590,IVORY,16)
	draw_line(Vector2(62,552),Vector2(927,552),Color("9d8353"),1)
	_label("1–9   Thema wählen       ↑ ↓   Blättern       Klick oder Mausrad       H / Esc   Zurück",73,594,GOLD,16)


func row_top() -> int:
	# Die zweite Wahl steht unter der Spielfigur, damit das Ziel sichtbar bleibt.
	return 434-maxi(0,options.size()-2)*47 if decision else 152


func _advice(id: String) -> String:
	match id:
		"a.pocket": return "Schon der Griff kann auffallen. Danach steckst du mit F ein oder brichst mit Esc ab."
		"a.search": return "Suchen ist hörbar. Danach kannst du mit F zugreifen oder mit Esc abbrechen."
		"a.offer": return "Prüfe zuerst den Preis. Erst F übergibt die Ware, Esc lehnt ab."
		"a.probe": return "Nach dem Abtasten wählst du erst das Halten, dann die Kerbe."
		"a.work","a.courier": return "Mit M kannst du das Ziel auf der Karte markieren. I zeigt den Auftrag."
		"a.drink": return "Wasser senkt den Durst. Für Hunger gibt es Suppe in B-002 und B-003."
		"a.soup": return "Du isst sofort. Nach acht Stunden kannst du erneut Suppe holen."
		"a.sleep","a.rest": return "Während du schläfst, vergeht Zeit. Denk an Hunger, Durst und Abgabefristen."
		"a.bread": return "Das Brot landet in deiner Tasche. Wähle danach mit der Leertaste „Brot essen“."
		"a.shoes": return "Öffne nach dem Kauf die Handlungen erneut, um die Sohlen anzulegen."
		"wait": return "Die Stadt läuft 30 Minuten weiter. Außerhalb des Menüs geht das auch mit N."
		"pass": return "Außerhalb des Menüs kommst du mit E direkt hindurch."
	return ""


func _sheet() -> void:
	var choosing := menu=="Handeln"
	var compact := choosing and not decision.is_empty()
	var top := row_top() if choosing else 152
	var start := top-99
	draw_rect(Rect2(0,0,992,672),Color("110f1b3d" if compact else "110f1b96"))
	_panel(Rect2(131,start,730,620-start))
	if motif:
		draw_texture_rect(motif,Rect2(151,start+17,42,42),false)
	_line(decision if compact else menu,207 if motif else 162,start+46,530,GOLD,23)
	var count := options.size() if choosing else notes.size()
	var per := PAGE if choosing else LINES
	var first := cursor/per*per
	var page := "%d / %d" % [1+first/per,maxi(1,ceili(float(count)/per))]
	_label("Pause" if compact else page,758,start+46,MINT,16)
	var title := context_name+("   /   "+subject if subject else "")
	_line(detail if compact else title,162,start+79,668,MINT,16)
	for i in range(first,mini(first+per,count)):
		if choosing:
			var row: Dictionary = options[i]
			var y := top+47*(i-first)
			if cursor==i:
				draw_rect(Rect2(149,y,694,46),Color("473b37"))
				draw_rect(Rect2(149,y,3,46),GOLD)
			_label(str(i-first+1),164,y+29,GOLD)
			_line(row.label,197,y+19,626,IVORY,16)
			_line(row.get("disabled",row.get("hint","")),197,y+38,626,RED if row.has("disabled") else MINT,13)
		else:
			_line(str(notes[i]),163,167+25*(i-first),664,IVORY,15)
	var line := "↑ ↓   Wählen     Eingabe   Ausführen     1–8   Direktwahl     H   Hilfe     Esc   Zurück"
	var advice := ""
	var color := MINT
	if compact:
		line = "↑ ↓   Wählen    Eingabe   Ausführen    H   Hilfe    Leertaste   Zurück ins Spiel"
		advice = (shortcut+"     ·     " if shortcut else "Wähle den nächsten Schritt     ·     ")+"Esc   Abbrechen"
		color = GOLD
	elif not choosing:
		advice = "Leertaste im Spiel   Essen, Schuhe wechseln oder am Fach lagern"
		color = MINT
		line = "← →   Blättern      ·      Mausrad      ·      H   Hilfe      ·      Esc   Zurück"
	elif count>0:
		var action: Dictionary = options[cursor]
		if subject and not urgent and not pending:
			line = "↑ ↓   Wählen    Eingabe   Ausführen    1–8   Direktwahl    Tab   Ziel    H   Hilfe    Esc   Zurück"
		if action.id=="guide.range":
			advice = "Schließe das Menü mit Esc. Geh näher heran und drücke die Leertaste."
		elif action.has("disabled"):
			advice = "Diese Wahl ist gesperrt. Der Grund steht in Rot. H erklärt die Handlung."
		else:
			advice = _advice(str(action.id).get_slice("/",0))
	if not advice:
		advice = "K = Kupfer     ·     Rot zeigt, was noch fehlt. Im Menü steht die Zeit still."
	_line(advice,163,554,664,color,15)
	_line(line,163,594,664,GOLD if not compact else IVORY,15)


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
	# Bei einer Meldung die Türbeschriftung oberhalb des Textfelds halten.
	var bottom := 470 if message and not menu else 516
	for at in labels:
		var text := labels[at]
		var width := ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+18
		var rect := Rect2(clampf(at.x-width/2,16,976-width),clampf(at.y-45,112,bottom),width,24)
		for obstacle in used:
			if rect.intersects(obstacle):
				rect.position.y = obstacle.end.y+2 if obstacle.end.y+2<=bottom else obstacle.position.y-26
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
	if need and not menu:
		_panel(Rect2(519,95,455,33))
		_line(need,535,117,423,RED,15)
	if marker.is_finite() and marker.y>115 and marker.y<552:
		draw_colored_polygon([marker+Vector2(-6,-9),marker+Vector2(6,-9),marker],GOLD)
	if pin and not walker.room:
		var gap := walker.map.doors[pin+".front"].landing-walker.pos
		var dir := gap.rotated(bearing*PI/4).normalized()
		var mid := Vector2(497,343)+dir*112.0
		draw_colored_polygon([mid+dir*11,mid+dir.orthogonal()*6,mid-dir.orthogonal()*6],MINT)
		_panel(Rect2(18,95,355,33))
		_line("%s    ·    %.0f m" % [walker.map.houses[pin].title,gap.length()],34,117,322,MINT)
	if message and not menu:
		_panel(Rect2(105,501,782,39))
		_line(message,123,527,744,RED if warning else GOLD,16)
	if not menu:
		_panel(Rect2(18,554,956,100))
		_line(hint if hint else (subject if subject else activity),35,581,914,MINT,17)
		_line(guidance if guidance else "Leertaste   Handeln        Tab   Person        I   Tasche        M   Stadtplan        H   Hilfe",
			35,609,914,RED if blocked else IVORY,16)
		if quick:
			_quick()
		else:
			_line("Leertaste   Entscheidung öffnen     ·     Esc   Versuch abbrechen     ·     H   Hilfe" if pending else
			"WASD   Gehen     Strg   Schleichen     Tab   Ziel     I   Tasche     M   Karte     H   Hilfe     P / O   Speichern / Laden",35,636,914,GOLD,14)
	if menu:
		_sheet()
