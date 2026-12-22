extends Control
## Eine ruhende Ansicht auf dieselbe Partie. Die Anwendung prüft jede Aktion neu.
const Game := preload("res://game/freies_leben.gd")
const RPG := Game.RPG
const Day := Game.Alltag
const PAPER := Color("f6ead2")
const MUTED := Color("c2baab")
const GOLD := Color("ebc373")
const JADE := Color("8fd6bf")
const RED := Color("ff9c79")
const INK := Color("191c29")
const TILE := Color("272b3b")
const LINE := Color("564e46")
const CURRENT := Color("483b31")
const COURT := "res://assets/a02/schieferlicht_hof.png"
var front: Texture2D
const BADGES := {"extra.shoes":"clothes_11",Day.SOLES:"goods_02","extra.coat":"goods_01","extra.smock":"clothes_02","extra.trousers":"clothes_08",
	"extra.hood":"clothes_13","extra.cap":"goods_04","extra.pack":"clothes_19","extra.belt":"clothes_17","extra.fuel":"goods_09","extra.lamp":"goods_08",
	"extra.cloak":"goods_03","extra.bottle":"food_10","extra.thread":"raw_11","extra.leather":"raw_13",Day.IRON:"raw_09",Day.COAT:"raw_12",
	Day.KIT:"tools_11",Day.SEAL:"goods_05",Day.RING:"goods_05",Day.CARGO:"goods_10","pass.court":"goods_11","goblet.01":"goods_07"}
var badges: Dictionary = {}
var crops: Dictionary = {}
const TABS := ["Tasche","Körper","Am Ort","Können","Vorhaben","Chronik"]
const ATTR_INFO := ["Mit schwerer Last leiser tragen.","Behutsamere Schritte beim Schleichen.","Weniger Müdigkeit auf langen Wegen.","Erkennt beim Untersuchen mehr Einzelheiten.","Mehr Vertrauen bei einer Bitte."]
const SKILL_INFO := ["Schritte tragen weniger weit.","Weniger Unruhe beim ersten Griff.","Schnelles Öffnen wird leiser.","Einstecken macht weniger Lärm.","Preisnachlass bei Ausstattern.","Genauerer Wert beim Untersuchen.","Vorbehalte erkennen und Lügen besser einschätzen."]
signal dispatch(id: String,amount: int)
var game: Game
var tab := 0
var last_tab := 0
var cursor := 0
var action := -1
var qty := 1
var waiting := false
var focus_only := false
var writing := false
var input := ""
var rows: Array = []
var choices: Array = []
var notice := ""
var selected: Dictionary = {}
var hits := []
var size_index := 0
var help := false
var opened := 0
var font := ThemeDB.fallback_font
var title := ""
var subtitle := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Vector2(992,672)
	visible = false


func chapter(index: int) -> void:
	tab = index
	last_tab = index
	rows.clear()
	cursor = 0
	title = TABS[tab]
	subtitle = "ASCHENFURT    /    MEIN LEBEN"
	focus_only = false
	var r := game.rpg
	var d := r.d
	var c := game.context(false)
	match tab:
		0,1,2:
			var ids: Array = game.day._held("player") if tab==0 else r.nearby(c)
			if tab==1:
				ids = []
				for slot: String in RPG.SLOTS:
					var item := game.day.equipped(slot)
					if (game.day._carried(Day.IRON) or game.day._carried(Day.CARGO)) and slot.ends_with("Hand"):
						item = Day.IRON if game.day._carried(Day.IRON) else Day.CARGO
					if item:
						_piece(item,c,slot)
					else:
						rows.append({"title":slot,"subtitle":"Frei","body":"Wähle in der Tasche ein passendes Stück und dann Anlegen."})
			var used := {}
			for id: String in ids:
				if used.has(id) or tab==0 and r.wearing(id):
					continue
				for key: String in r.group(id,c):
					used[key] = true
				_piece(id,c)
			if tab==2:
				for place: String in r.cabinets(c):
					var opened := r.is_open(c,place)
					var count := r._on_surface(c,place)
					var summary := ("Offen · %d Stücke"%count) if opened else "Geschlossen"
					var opt := {"id":"rpg.cabinet/"+place,"label":"Schließen" if opened else "Öffnen","hint":"1 Min · nur dieses Fach","confirm":false}
					rows.append({"title":place,"subtitle":summary,"body":"Geöffnete Fächer zeigen ihre Stücke in dieser Liste. Zum Einräumen wähle ein Stück in der Tasche.","options":[opt]})
			if not rows:
				rows.append({"title":"Leere Tasche" if tab==0 else "Nichts in Reichweite","subtitle":"Hier ist noch Platz",
					"body":"Die getragenen Kleider findest du unter Körper. Mit der Leertaste kannst du vor Ort einkaufen, arbeiten oder Leute ansprechen. Besuche den Lastenhof B-005." if tab==0 else "Geh nah an die Truhe im oberen Zimmer oder ins eigene Fach. Unter Tasche kannst du dann Gegenstände einlagern. Am Boden erreichst du Dinge in 1,65 m Umkreis."})
		3:
			for i in RPG.ATTR.size():
				var label: String = RPG.ATTR[i]
				rows.append({"title":label,"subtitle":"Attribut   %d / 3"%r.attribute(label),"body":ATTR_INFO[i]+" Je zwei verschiedene passende Erfahrungen ergeben einen Schritt. Kleidung und Bedürfnisse wirken zusätzlich."})
			var i := 0
			for key: String in RPG.ABILITY:
				var count: int = d.skills[key].size()
				rows.append({"title":RPG.ABILITY[key],"subtitle":"Geübt" if count>=3 else "Übung   %d / 3"%count,"body":SKILL_INFO[i]+" Ein neues Ziel oder eine Unterrichtsstunde zählt einmal. Verschiedene Situationen führen zur Übung."})
				i += 1
		4:
			rows = r.report(c)
			for who: String in r.state.contacts:
				if not game.life.residents.has(who):
					continue
				var rel := r._relation(who)
				var bond := "Verstimmt" if rel.broke else ("Verlässlich" if rel.done else "Bekannt")
				var todo := "Brot bis Tag %d, %02d:%02d"%[int(rel.due)/1440+1,int(rel.due)/60%24,int(rel.due)%60] if rel.due else "Keine offene Zusage."
				if rel.debt:
					todo += " Pfand vor Tag %d, %02d:%02d auslösen."%[int(rel.loan)/1440+1,int(rel.loan)/60%24,int(rel.loan)%60]
				rows.append({"title":game.life.residents[who].person.title,"subtitle":bond,"body":todo})
		5:
			rows.append({"title":"Neue Notiz","subtitle":"Eigene Beobachtung","body":"Halte einen Namen, eine Zeit oder deine nächste Idee fest. Deine Notizen bleiben bei diesem Spielstand.","new_note":true})
			for note: String in r.state.notes:
				rows.append({"title":note,"subtitle":"Meine Notiz","body":note,"note":true})
			for note: String in game.city.status(c)+game.day.status(c)+game.watch.status(c):
				rows.append({"title":note,"subtitle":"Stadt und Aufträge","body":note})
			for entry: String in game.logbook:
				rows.append({"title":entry,"subtitle":"Erlebt","body":entry})
			for entry: String in r.state.records:
				var previous := entry.get_slice(" ",1)
				var age := maxi(0,int(d.time)/1440+1-int(previous))
				var stamp := "Heute notiert" if age==0 else "Vor %d Tagen · kann überholt sein"%age
				rows.append({"title":entry,"subtitle":stamp,"body":entry})
			for item: Dictionary in game.day.data.receipts.duplicate().slice(-12):
				var stamp := "Tag %d   ·   %+d K"%[int(item.time)/1440+1,item.delta]
				rows.append({"title":item.why,"subtitle":"Beleg   ·   "+stamp,"body":stamp+"   "+str(item.why)})
	select(0)


func _icon(id: String) -> String:
	if game.rpg.bread(id):
		return "food_01"
	if id.begins_with("key."):
		return "tools_12"
	return BADGES.get(id,"goods_10")


func _badge(id: String,at: Vector2,span: int) -> void:
	if not badges.has(id):
		badges[id] = load("res://assets/"+id.get_slice("_",0)+"/"+id+".png")
	var tex: Texture2D = badges[id]
	if not tex:
		return
	if not crops.has(id):
		crops[id] = Rect2(tex.get_image().get_used_rect())
	var crop: Rect2 = crops[id]
	if crop.has_area():
		var pixel := crop.size*(float(span)/maxf(crop.size.x,crop.size.y))
		draw_texture_rect_region(tex,Rect2(at-pixel/2,pixel),crop)


func _piece(id: String,c: Dictionary,part := "") -> void:
	var r := game.rpg
	var obj := game.day._item(id)
	var count: int = r.group(id,c).size()
	var label: String = obj.name
	if count>1:
		label = "%d × "%count+label
	var own := "geliehen" if obj.loan else ("fremd" if obj.stolen else "eigen")
	var caption := part if part else r.location(id)
	var place: String = obj.origin
	if game.life.residents.has(place):
		place = game.life.residents[place].person.title
	place = {"player":"Zuhause","shop":"Handel","stand":"Brotstand"}.get(place,place)
	var note := r.item_line(id)
	if r.state.facts.has(id):
		var value := int(obj.value)
		var exact := game.day._trained("lore") or r.attribute("Wahrnehmung")>=2
		note += "  Wert %d–%d K."%[maxi(0,value-(0 if exact else 2)),value+(0 if exact else 2)]
	rows.append({"title":label,"subtitle":caption+"   ·   "+own,"body":note,"item":id,
		"count":count,"source":place,"weight":obj.weight,"condition":r.condition(id),"danger":obj.stolen})


func open(target: Game,index: int) -> void:
	game = target
	visible = true
	notice = ""
	help = false
	writing = false
	opened = Time.get_ticks_msec()
	chapter(index)


func page(heading: String,caption: String,items: Array) -> void:
	tab = -1
	title = heading
	subtitle = caption
	rows = items
	visible = true
	focus_only = false
	writing = false
	help = false
	notice = ""
	select(0)


func prompt(opt: Dictionary,caption: String) -> void:
	page("Entscheidung",caption,[{"title":opt.label,"subtitle":"Vor Ort","body":opt.hint,"options":[opt]}])
	focus_only = true
	action = 0
	waiting = true
	opened = Time.get_ticks_msec()


func select(index: int) -> void:
	cursor = clampi(index,0,rows.size()-1)
	selected = rows[cursor]
	choices = selected.get("options",[])
	if selected.has("item"):
		choices = game.rpg.item_actions(game.context(false),selected.item)
	elif selected.get("new_note",false):
		choices = [{"id":"note","label":"Schreiben","hint":"Eingabe speichert die Notiz."}]
	elif selected.has("note"):
		choices = [{"id":"erase","label":"Notiz streichen","hint":"Nimmt nur diesen Eintrag aus dem Buch.","confirm":true}]
	elif selected.has("goal"):
		choices = [{"id":"goal","label":"Als Vorhaben merken","hint":"Freiwillig · kann jederzeit gewechselt werden."}]
	action = -1
	qty = 1
	waiting = false
	queue_redraw()


func _batch() -> bool:
	return action>=0 and selected.get("count",1)>1 and choices[action].id.trim_prefix("rpg.").get_slice("/",0) in ["place","store","fetch"]


func accept() -> void:
	if choices.is_empty():
		return
	if action<0:
		action = 0
		queue_redraw()
		if tab>=0:
			return
	var opt: Dictionary = choices[action]
	if opt.get("disabled",""):
		return
	if opt.get("confirm",false) and not waiting:
		waiting = true
		opened = Time.get_ticks_msec()
		queue_redraw()
		return
	if waiting and Time.get_ticks_msec()-opened<240:
		return
	match opt.id:
		"note":
			writing = true
			input = ""
		"erase":
			game.rpg.state.notes.remove_at(cursor-1)
			chapter(5)
		"goal":
			game.rpg.state.aspiration = selected.goal
			notice = "Vorgemerkt   ·   "+str(selected.title)
			select(cursor)
		_:
			dispatch.emit(opt.id,qty)
	queue_redraw()


func key(k: Key,unicode := 0) -> void:
	if writing:
		if k==KEY_ESCAPE:
			writing = false
		elif k==KEY_BACKSPACE:
			input = input.left(maxi(0,input.length()-1))
		elif k in [KEY_ENTER,KEY_KP_ENTER]:
			if input.strip_edges():
				game.rpg.state.notes.push_front(input.strip_edges())
				if game.rpg.state.notes.size()>64:
					game.rpg.state.notes.pop_back()
			writing = false
			chapter(5)
			select(1)
		elif unicode>=32 and unicode!=127 and input.length()<120:
			input += String.chr(unicode)
		queue_redraw()
		return
	if help or k==KEY_H:
		if k in [KEY_H,KEY_ESCAPE]:
			help = not help
		queue_redraw()
		return
	if k==KEY_ESCAPE:
		if focus_only:
			dispatch.emit("cancel",1)
		elif waiting:
			waiting = false
		elif action>=0:
			action = -1
		elif tab<0:
			dispatch.emit("back",1)
		else:
			visible = false
	elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_F,KEY_E,KEY_SPACE]:
		accept()
	elif not waiting:
		if k in [KEY_UP,KEY_DOWN]:
			var step := 1 if k==KEY_DOWN else -1
			if action<0:
				select(posmod(cursor+step,rows.size()))
			else:
				action = posmod(action+step,choices.size())
				qty = 1
		elif _batch() and k in [KEY_LEFT,KEY_RIGHT]:
			qty = clampi(qty+(1 if k==KEY_RIGHT else -1),1,selected.count)
		elif k==KEY_RIGHT and action<0 and choices:
			action = 0
		elif k==KEY_LEFT and action>=0:
			action = -1
		elif tab>=0:
			if k in [KEY_Q,KEY_R,KEY_TAB,KEY_LEFT,KEY_RIGHT]:
				chapter(posmod(tab+(-1 if k in [KEY_Q,KEY_LEFT] else 1),TABS.size()))
			elif k>=KEY_1 and k<=KEY_6:
				chapter(k-KEY_1)
			elif k==KEY_I:
				visible = false
	queue_redraw()


func mouse(event: InputEventMouseButton) -> void:
	if event.double_click or not event.pressed:
		return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		key(KEY_DOWN if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else KEY_UP)
		return
	if event.button_index==MOUSE_BUTTON_RIGHT and (writing or waiting or help):
		key(KEY_ESCAPE)
		return
	if event.button_index!=MOUSE_BUTTON_RIGHT and event.button_index!=MOUSE_BUTTON_LEFT:
		return
	for hit: Dictionary in hits:
		if not hit.rect.has_point(event.position):
			continue
		match hit.kind:
			"back": key(KEY_ESCAPE)
			"ok": key(KEY_ENTER)
			"tab": chapter(hit.n)
			"more": key(KEY_RIGHT)
			"less": key(KEY_LEFT)
			"line":
				var was := cursor
				select(hit.n)
				if event.button_index==MOUSE_BUTTON_RIGHT and tab<0:
					key(KEY_ESCAPE)
				elif (tab<0 and (was==cursor or title=="Aschenfurt")) or event.button_index==MOUSE_BUTTON_RIGHT:
					accept()
			"choice":
				action = hit.n
				accept()
		queue_redraw()
		return
	if event.button_index==MOUSE_BUTTON_RIGHT:
		key(KEY_ESCAPE)


func _rect(x: int,y: int,width: int,height: int,color: Color) -> Rect2:
	var bounds := Rect2(x,y,width,height)
	draw_rect(bounds,color)
	return bounds


func _hit(box: Rect2,kind: String,n := 0) -> void:
	hits.append({"rect":box,"kind":kind,"n":n})


func _text(word: String,x: int,y: int,width: int,ink := PAPER,pixels := 16,fixed := false) -> void:
	var actual := pixels if fixed else mini(pixels+8,roundi(pixels*(1.0+size_index*0.25)))
	var shown := word
	while actual>mini(pixels,13)+size_index and font.get_string_size(shown,HORIZONTAL_ALIGNMENT_LEFT,-1,actual).x>width:
		actual -= 1
	if font.get_string_size(shown,HORIZONTAL_ALIGNMENT_LEFT,-1,actual).x>width:
		while shown and font.get_string_size(shown+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,actual).x>width:
			shown = shown.left(shown.length()-1)
		shown += "…"
	draw_string(font,Vector2(x,y),shown,HORIZONTAL_ALIGNMENT_LEFT,width,actual,ink)


func _para(content: String,x: int,y: int,width: int,lines: int,ink := MUTED,pixels := 16) -> void:
	var actual := roundi(pixels*(1.0+size_index*0.25))
	var budget := lines*(pixels+6)
	if x==435 and y==508 and _batch():
		budget = 49
	if x==200 and y==306:
		budget = 99
	if x==435 and y==225 and selected.has("goal"):
		budget = 74
	while actual>pixels:
		var count := 1
		var line := ""
		for token: String in content.split(" "):
			if line and font.get_string_size(line+token,HORIZONTAL_ALIGNMENT_LEFT,-1,actual).x>width:
				count += 1
				line = ""
			line += token+" "
		if count*(actual+5)<=budget:
			break
		actual -= 1
	var last := ""
	var left := maxi(1,budget/(actual+5))
	for word: String in content.split(" "):
		if font.get_string_size(last+word,HORIZONTAL_ALIGNMENT_LEFT,-1,actual).x>width and last:
			_text(last,x,y,width,ink,actual,true)
			y += actual+5
			left -= 1
			if left==0:
				return
			last = ""
		last += word+" "
	_text(last,x,y,width,ink,actual,true)


func _ornament(at: Vector2,unit: float,tint: Color) -> void:
	var diamond := PackedVector2Array([at+Vector2.UP*unit,at+Vector2.RIGHT*unit,at+Vector2.DOWN*unit,at+Vector2.LEFT*unit])
	draw_colored_polygon(diamond,tint)
	draw_circle(at,unit*0.36,INK)


func _draw() -> void:
	if not game or rows.is_empty():
		return
	hits.clear()
	if tab<0 and title=="Aschenfurt" and not help and not waiting:
		_cover()
		return
	_rect(0,0,992,672,Color("060915bb"))
	_rect(22,18,948,634,INK)
	draw_rect(Rect2(24,20,944,630),LINE,false,1)
	_rect(24,20,944,3,GOLD)
	_ornament(Vector2(61,62),14,GOLD)
	_text(subtitle,90,52,530,GOLD,14)
	_text(title,89,85,534,PAPER,29)
	var day := game.day
	var d := day.data
	if tab>=0:
		_text("%d Kupfer"%d.cash,642,56,128,GOLD,20)
		_text("Last   %d / %d"%[day.weight(),day._load_limit(d)],785,56,130,PAPER,17)
		_rect(644,72,256,5,TILE)
		_rect(644,72,int(256.0*day.weight()/day._load_limit(d)),5,JADE)
		for i in TABS.size():
			var x := 48+i*150
			_hit(_rect(x,105,148,42,CURRENT if i==tab else TILE),"tab",i)
			_text(str(i+1)+"   "+TABS[i],x+13,132,123,GOLD if tab==i else MUTED,16)
			if tab==i:
				_rect(x,145,148,2,GOLD)
	else:
		_text("LOWBORN    /    ASCHENFURT",650,65,278,GOLD,15)
		_text(notice if notice else "Deine Entscheidungen bleiben auf diesem Rechner.",51,127,872,JADE,17)
	var first := clampi(cursor-3,0,maxi(0,rows.size()-7))
	for i in range(first,mini(first+7,rows.size())):
		var y := 164+56*(i-first)
		var data: Dictionary = rows[i]
		var current := cursor==i
		_hit(_rect(48,y,342,53,CURRENT if current else TILE),"line",i)
		if current:
			_rect(48,y,4,53,GOLD)
		if data.has("item"):
			_badge(_icon(data.item),Vector2(72,y+26),32)
			if data.danger:
				_rect(55,y+44,27,2,RED)
		else:
			_ornament(Vector2(72,y+26),6,GOLD if current else MUTED)
		_text(data.title,90,y+22,284,PAPER,17)
		_text(data.get("subtitle",""),90,y+43,284,GOLD if current else MUTED,13)
	_text("%d / %d"%[cursor+1,rows.size()],53,579,84,GOLD,15)
	_text("↑ ↓  Auswählen",210,579,180,MUTED,15)
	_rect(410,163,1,421,LINE)
	_text(selected.title,435,192,405 if selected.has("item") else 486,PAPER,23)
	if selected.has("item"):
		_badge(_icon(selected.item),Vector2(888,197),62)
	var y := 225
	if selected.has("item"):
		_text("Zustand %d   ·   %d Last   ·   %s"%[selected.condition,selected.weight,selected.source],435,y,410,JADE)
		y += 28
	_para(selected.body,435,y,490,4,MUTED,15)
	var page_size := 4
	var start := clampi(action-1,0,maxi(0,choices.size()-page_size))
	if selected.has("goal") and game.rpg.state.aspiration==selected.goal:
		_text("Als Vorhaben gemerkt",435,312,440,JADE,14)
	for i in range(start,mini(start+page_size,choices.size())):
		var choice: Dictionary = choices[i]
		var at := 332+(i-start)*38
		var hot := action==i
		_hit(_rect(433,at,491,35,CURRENT if hot else TILE),"choice",i)
		_text(("›   " if hot else "    ")+choice.label,443,at+24,455,RED if choice.get("disabled","") else (GOLD if hot else PAPER))
	if choices:
		var pick: Dictionary = choices[maxi(action,0)]
		_para(pick.get("disabled",pick.hint),435,508,494,3,RED if pick.has("disabled") else JADE,14)
		if choices.size()>page_size:
			_text("%d / %d"%[maxi(0,action)+1,choices.size()],835,321,88,MUTED,13)
		if _batch():
			_hit(_rect(435,554,38,34,TILE),"less")
			_text("−",446,577,24)
			_text("Menge %d / %d"%[qty,selected.count],488,577,165,GOLD)
			_hit(_rect(661,554,38,34,TILE),"more")
			_text("+",672,577,24)
	elif tab>=0:
		_para("Hunger %d   ·   Durst %d   ·   Müdigkeit %d"%( [d.hunger,d.thirst,d.tired] ),435,392,478,2,JADE)
		_para("Nässe %d   ·   Schmutz %d"%[game.rpg.state.wet,game.rpg.state.soil],435,450,460,2)
	_rect(47,594,898,1,LINE)
	_text(notice if notice and tab>=0 else ("Q / R   Reiter     Eingabe   Wählen     H   Hilfe" if tab>=0 else "↑ ↓   Wählen         Eingabe   Weiter"),51,627,671,MUTED,15)
	_hit(_rect(755,602,188,37,TILE),"back")
	_text("Esc   Zurück",789,627,144,GOLD)
	if waiting or writing or help:
		hits.clear()
		_rect(0,0,992,672,Color("060914df"))
		_rect(158,174,676,326,TILE)
		_rect(158,174,676,3,GOLD)
		if help:
			_text("Dein Buch",200,233,582,PAPER,25)
			_para("Q und R wechseln die Seiten. Wähle einen Eintrag, dann eine Handlung. Rechtsklick öffnet ihre Auswahl. Bei mehreren gleichen Stücken änderst du die Menge mit links und rechts. H schließt diese Hilfe. Unter Chronik kannst du Notizen schreiben.",200,274,582,7)
		elif writing:
			_text("Meine Notiz",200,233,582,PAPER,25)
			_para(input+"▏",200,274,582,6,PAPER,18)
		else:
			var option: Dictionary = choices[action]
			_para(option.label,200,234,580,2,GOLD,21)
			_para(option.hint,200,306,580,4,PAPER,17)
		if not help:
			_hit(_rect(200,414,261,53,CURRENT),"ok")
			_text("Eingabe   Bestätigen",221,447,230,GOLD,16)
		_hit(_rect(511,414,267,53,INK),"back")
		_text("Esc   Zurück",569,447,181,PAPER,16)


func _cover() -> void:
	if not front:
		front = load(COURT) as Texture2D
	_rect(0,0,992,672,Color("10131e"))
	_rect(40,38,912,596,INK)
	_rect(40,38,912,3,GOLD)
	if front:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		draw_texture_rect(front,Rect2(40,41,544,369),false)
	_rect(40,409,544,2,LINE)
	_text("A S C H E N F U R T     /     D A S   F R E I E   L E B E N",74,462,470,GOLD,14)
	_text("LOWBORN",69,539,486,PAPER,65)
	_text("Ein Dach über dem Kopf. Kein Kupfer in der Tasche.",74,588,476,MUTED,16)
	_ornament(Vector2(633,94),10,GOLD)
	_text("Deine Geschichte",657,102,265,PAPER,21)
	for i in rows.size():
		var top := 140+i*65
		var hot := cursor==i
		_hit(_rect(615,top,308,58,CURRENT if hot else TILE),"line",i)
		if hot:
			_rect(615,top,4,58,GOLD)
		_text(rows[i].title,640,top+36,259,GOLD if hot else PAPER,19)
		_text("›",894,top+36,21,GOLD,20)
	_para(notice if notice else selected.body,619,490,300,4,MUTED,15)
	_text("↑ ↓   Wählen      Eingabe   Weiter",619,596,300,JADE,14)
