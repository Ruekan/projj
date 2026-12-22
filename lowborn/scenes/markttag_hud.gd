extends "res://scenes/day_hud.gd"
## Main view uses the full 992 × 672 canvas. Menu hit boxes share draw coordinates.
const INK := Color("171625ed")
const RIM := Color("ad865b")
const SOFT := Color("c9c4c0")
const TINT := [GOLD, ICE, Color("b6d681"), Color("ef8174")]
const MID := 496
const BOOK_BUTTON := Rect2(536,116,249,42)
var manual := ""
var automatic := ""
var manual_ok := false
var manual_present := false
var auto_ok := false
var manual_alert := false
var auto_alert := false
var latest_auto := false
var write_ok := true
var has_files := false
var message := ""
var saved_at := -10.0
var font := ThemeDB.fallback_font
var previous: Array = []


func update_display() -> void:
	# Redraw labels only when something visible changes, including transient perception.
	var w := state.watch
	var observer := state.city.visible_observer() if state.city else null
	if observer:
		w = observer.sense
	var current := [state.now,state.copper,state.t.room,state.t.elevated,state.t.near(),state.food,state.water,
		state.energy,state.health,state.loaves,state.key,state.shift(),state.iron,state.stashed,
		state.fast,state.sneak,state.running,state.trespass,state.notice,state.notice_failed,state.timeout>0,
		w.in_sight,w.exposure,w.noise,w.recognized,w.asleep,w.search>0,w.witnessed,
		state.t.npc_room,observer,menu,choices,selection,state.t.latched.duplicate(),world.anim-saved_at<1.6]
	if current != previous:
		previous = current
		queue_redraw()


func _line(x: int, y: int, value: String, color: Color = LIGHT, size: int = 16) -> void:
	draw_string(font, Vector2(x,y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _width(value: String, size: int) -> int:
	return ceili(font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)


func _panel(x: int, y: int, w: int, h: int, edge: Color = RIM) -> void:
	var r := Rect2(x,y,w,h)
	draw_rect(Rect2(x+2,y+3,w,h),Color("0c0b1944"))
	draw_rect(r,INK)
	draw_rect(r.grow(-1),edge,false,1)
	for end: int in [x, x+w]:
		draw_colored_polygon(PackedVector2Array([Vector2(end-3,y+h/2),Vector2(end,y+h/2-4),
			Vector2(end+3,y+h/2),Vector2(end,y+h/2+4)]),edge)


func _symbol(id: int, x: int, y: int) -> void:
	draw_texture_rect(world.tex("status_%02d" % id),Rect2(x,y,28,28),false)


func _meter(x: int, y: int, value: float, color: Color) -> void:
	draw_rect(Rect2(x,y,50,6),Color("51404b"))
	draw_rect(Rect2(x,y,ceilf(50*clampf(value,0,1)),6),color)


func _header() -> void:
	var title := "Wehrgang" if state.t.elevated else state.t.map.title(state.t.room)
	var clock := "Tag %d   ·   %02d:%02d" % [state.number(),state.minute()/60,state.minute()%60]
	var cash := "%d Kupfer" % state.copper
	var split := 44+_width(title,18)
	var money := split+28+_width(clock,15)
	_panel(18,16,money+_width(cash,15),42)
	_line(33,44,title,LIGHT,18)
	draw_rect(Rect2(split,27,1,20),RIM)
	_line(split+13,43,clock,GOLD,15)
	_line(money,43,cash,ICE,15)
	_panel(604,16,370,42)
	var values := [state.food,state.water,state.energy,state.health]
	for i in range(4):
		var x := 613+i*90
		_symbol(i+1,x,23)
		_meter(x+28,34,values[i]/100.0,RED if values[i]<25 else TINT[i])


func _awareness() -> void:
	var w := state.watch
	var observer := state.city.visible_observer() if state.city else null
	if observer:
		w = observer.sense
	var zone := ""
	if state.trespass:
		zone = "Unerlaubter Zutritt"
	elif state.shift():
		zone = "Aushilfe bis 18 Uhr"
	elif state.key:
		zone = "Leihschlüssel"
	if state.loaded():
		zone += ("   ·   " if zone else "") + "Eisen   " + _iron()
	if zone:
		var color := RED if state.trespass or state.iron == Day.Iron.STOLEN else GOLD
		_panel(18,67,_width(zone,15)+30,34,color)
		_line(33,89,zone,color,15)
	var y := 67
	if w.in_sight or w.noise > 0:
		_panel(784,y,190,38)
		if w.in_sight:
			_symbol(16,792,y+4)
			var limit := w.recognition_time(state.darkness())
			_meter(822,y+16,w.exposure/limit,RED if w.recognized else GOLD)
		if w.noise > 0:
			_symbol(17,882,y+4)
			_meter(912,y+16,w.noise/158.0,GOLD)
		y += 45
	var message := ""
	if w.recognized:
		message = "Erkannt"
	elif w.in_sight:
		message = "Im Blickfeld"
	elif state.t.room == state.t.npc_room:
		if w.search > 0:
			message = "Schmied sucht"
		elif w.asleep:
			message = "Schmied schläft"
	if observer:
		var who: String = Day.City.Officer.NAMES[observer.index]
		if w.in_sight:
			message = who+(" · erkannt" if w.recognized else " · im Blick")
		elif w.search>0:
			message = who+" sucht die Quelle"
	if message:
		var width := _width(message,15)+30
		_panel(974-width,y,width,32)
		_line(989-width,y+21,message,RED if w.recognized else LIGHT,15)


func _footer() -> void:
	var target := state.t.near()
	var mode := "Zeit ×12" if state.fast else ("Schleichen" if state.sneak else ("Sprint" if state.running else ""))
	var bread := "B   Brot  %d" % state.loaves
	if mode:
		bread += "    ·    " + mode
	_panel(18,614,_width(bread,15)+30,40)
	_line(33,640,bread,ICE if mode else LIGHT,15)
	_panel(724,614,250,40)
	_line(737,640,"K  Anprobe    P  Spielstände    H  Hilfe",LIGHT,13)
	if world.anim-saved_at<1.6:
		_panel(785,566,189,34)
		_line(798,588,"✓   Automatisch gesichert",ICE,13)
	if target:
		var action := state.label(target)
		var width := _width(action,18)+64
		var left := MID-width/2
		_panel(left,609,width,48,GOLD)
		draw_rect(Rect2(left+12,620,26,26),GOLD)
		_line(left+20,639,"E",INK,16)
		_line(left+48,640,action,LIGHT,18)
	if state.timeout > 0 and state.notice != state.t.map.title(state.t.room):
		var failed := state.notice_failed
		var width := _width(state.notice,16)+36+(24 if failed else 0)
		var left := MID-width/2
		_panel(left,562,width,36,RED if failed else RIM)
		if failed:
			draw_circle(Vector2(left+23,580),9,RED)
			_line(left+20,585,"!",INK,15)
		_line(left+(42 if failed else 18),586,state.notice,RED if failed else ICE)


func _slot(i: int) -> Rect2:
	if menu in ["Spielstände","Fortsetzen"]:
		var start := menu=="Fortsetzen"
		var offset := i if start else i-1
		if offset<0:
			return Rect2(196,206,600,56)
		if offset<2:
			return Rect2(196,278+offset*93,600,82)
		return Rect2(196,470,600,52)
	return Rect2(256,322-choices.size()*22+i*44,480,41)


func row(point: Vector2) -> int:
	for i in range(choices.size()):
		if _slot(i).has_point(point):
			return i
	return -1


func _help() -> void:
	_panel(173,104,646,464)
	_line(205,147,"Markttag",GOLD,25)
	_line(365,145,"PAUSE",SOFT,15)
	draw_rect(BOOK_BUTTON,Color("344458"))
	draw_rect(BOOK_BUTTON,RIM,false,1)
	_line(565,143,"P     Speichern und laden",GOLD,16)
	var rows := [
		["WASD / Pfeile","Gehen"],["E / Klick","Benutzen"],["Strg / Shift","Schleichen / Rennen"],
		["B","Brot essen"],["Q / R","Drehen"],["Rad / + / −","Zoom"],["K","Anprobe"],["Leertaste","Zeit ×12"],
		["F4","Anzeige"],["H / Esc","Zurück"]]
	for i in range(rows.size()):
		var x := 205+300*(i%2)
		var y := 189+27*(i/2)
		_line(x,y,rows[i][0],GOLD,15)
		_line(x+116,y,rows[i][1],LIGHT,15)
	draw_rect(Rect2(205,321,580,1),RIM)
	_line(205,353,"Sättigung %d     Wasser %d     Kraft %d     Leben %d" % [state.food,state.water,state.energy,state.health],ICE)
	_line(205,382,"Brot %d     Eisen %s     Schlüssel %s" % [state.loaves,_iron(),"Lager" if state.key else "–"])
	var witness := state.watch.witnessed
	if state.city and state.city.incident:
		witness = state.city.incident+" (Zutritt)"
	_line(205,411,("Aushilfe bis 18 Uhr" if state.shift() else "Keine Schicht") + "     ·     Zeuge   " +
		(witness if witness else "keine Tat erkannt"),GOLD)
	draw_rect(Rect2(205,433,580,1),RIM)
	_line(205,467,"Markt von 8 bis 18 Uhr. Tagelohn am Brett beim Brunnen.")
	_line(205,497,"Brot am Stand im Westen, freies Strohlager im Osten.")
	_line(205,527,"Rathaus im Westen, Handel im Osten. Folge der Straße zu Fuß.")
	_line(205,552,"F2     Freies Leben in Aschenfurt starten    ·    eigener Spielstand",GOLD,14)


func _book() -> void:
	var start := menu=="Fortsetzen"
	_panel(170,85,652,502)
	_line(203,123,"LOWBORN    /    MARKTTAG",ICE,13)
	_line(201,166,"Fortsetzen" if start else "Spielstände",GOLD,30)
	_line(202,189,"Wähle einen Spielstand oder beginne neu." if start else "Die Spielzeit steht still.",SOFT,15)
	if start:
		_line(202,241,"Der manuelle Spielstand bleibt beim Neustart erhalten.",LIGHT,16)
	for i in range(choices.size()):
		var id: String = choices.keys()[i]
		var bounds := _slot(i)
		var y := int(bounds.position.y)
		var active := i==selection
		draw_rect(bounds,Color("344458") if active else Color("262636"))
		if active:
			draw_rect(Rect2(196,y,4,bounds.size.y),GOLD)
		_line(215,y+33,str(i+1),GOLD,17)
		if id in ["auto","manual"]:
			var auto := id=="auto"
			var ok := auto_ok if auto else manual_ok
			var fallback := auto_alert if auto else manual_alert
			var name := "Automatischer Spielstand" if auto else "Manueller Spielstand"
			_line(252,y+31,name,LIGHT if ok else SOFT,18)
			if ok and fallback:
				_line(631,y+30,"SICHERUNG",GOLD,13)
			elif ok and latest_auto==auto:
				_line(631,y+30,"NEUESTER",ICE,13)
			if ok:
				_line(725,y+30,"Laden",GOLD if active else LIGHT,15)
			var detail := automatic if auto else manual
			_line(252,y+61,detail,ICE if ok else (SOFT if detail=="Noch kein Spielstand." else RED),15)
		else:
			_line(252,y+34,"Manuell speichern" if id=="save" else choices[id],LIGHT,18)
	if message:
		_line(202,550,message,RED,15)
	_line(202,574,"W / S   Auswahl      E   Bestätigen      Ziffer oder Klick" + ("" if start else "      Esc   Zurück"),SOFT,14)


func _menu() -> void:
	draw_rect(Rect2(0,0,992,672),Color("0e0e1e78"))
	if menu in ["Spielstände","Fortsetzen"]:
		_book()
		return
	if choices.is_empty():
		_help()
		return
	var y := int(_slot(0).position.y)-68
	var h := 120+44*choices.size()
	_panel(234,y,524,h)
	if menu=="Bestätigen":
		_line(253,y+41,message,GOLD,14)
	else:
		_line(264,y+44,menu,RED if choices.has("confirm") else GOLD,22)
	for i in range(choices.size()):
		var key: String = choices.keys()[i]
		var r := _slot(i)
		if i == selection:
			draw_rect(r,Color("344458"))
			draw_rect(Rect2(r.position,Vector2(3,r.size.y)),GOLD)
		_line(270,int(r.position.y)+27,str(i+1),GOLD,17)
		_line(305,int(r.position.y)+27,choices[key],RED if key in ["steal","keep","confirm"] else LIGHT,17)
	_line(270,y+h-20,"W / S   Auswahl       E   Bestätigen       Esc   Zurück",ICE,15)


func _draw() -> void:
	_header()
	if menu:
		_menu()
	else:
		_awareness()
		_footer()
