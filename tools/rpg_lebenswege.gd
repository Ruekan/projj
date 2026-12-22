extends "res://tests/frei.gd"
## Regelproben an kontrollierten Begegnungen. Langzeitfälle laufen in der ganzen Stadt.
const Day := Game.Alltag
const Book := preload("res://scenes/reisebuch.gd")
const Senses := preload("res://game/wache/sinne.gd")


func _contact(id: String) -> Dictionary:
	for t in 240:
		var resident := g.life.residents[id]
		if resident.mode==0 and resident.action()!="Schlaf":
			break
		g.elapse(2)
	var c := g.context()
	c.target = id
	c.people = {id:1.0}
	c.house = "B-054"
	c.room = "b054.saal"
	c.inside = true
	c.door = ""
	c.gate = ""
	return c


func _speak(c: Dictionary,verb: String,allow := true) -> Dictionary:
	var id := "rpg."+verb+"/"+str(c.target)
	var out := g.rpg.act(id,c)
	check(allow!=bool(out.get("blocked",false)),id+" "+str(out.get("msg","")))
	if not out.get("blocked",false):
		g.rpg.completed(id,c)
	return out


func _word(id: String) -> void:
	start(420,705)
	var c := _contact(id)
	_speak(c,"ask")
	_speak(c,"promise")
	var due: int = g.rpg._relation(id).due
	var late := Game.new(g.life)
	check(late.restore(g.save().duplicate(true)),id+" Zweig kopieren")
	late.day.data.time = due
	late.rpg.advance(c,false)
	check(not late.rpg._relation(id).broke,id+" am Fristende")
	late.day.data.time += 1
	late.rpg.advance(c,false)
	check(late.rpg._relation(id).broke and not g.rpg._relation(id).broke,id+" getrennte Frist")
	check(not late.rpg.act("rpg.sorry/"+id,c).get("blocked",false),id+" entschuldigen")
	check(not late.rpg._relation(id).broke and late.rpg._relation(id).trust==0,id+" Wiedergutmachung")
	_speak(c,"favor",false)
	g.day._move(Day.BREAD,"player")
	_speak(c,"favor")
	check(g.day._item(Day.BREAD).holder==id and g.rpg._relation(id).trust==3,id+" Brot persönlich")
	_speak(c,"favor",false)
	_speak(c,"learn")
	_speak(c,"learn",false)
	check(g.rpg.state.training.get(g.rpg._lesson(id))==id and g.day.data.cash==0,id+" Unterricht gegen Gefallen")
	start(420,705)
	c = _contact(id)
	g.day._charge("caravan",-8,"Unterricht")
	_speak(c,"ask")
	g.day._move(Day.BREAD,"player")
	_speak(c,"gift")
	_speak(c,"gift",false)
	_speak(c,"learn")
	_speak(c,"learn",false)
	check(g.day.data.cash==4,id+" nur einmal bezahlt")


func _attribute() -> void:
	start(420,525)
	var c := g.context()
	c.moving = true
	c.quiet = true
	c.daily = c.daily.duplicate(true)
	c.daily.load = 5
	var steps := Senses.steps(c)
	for attr: String in ["Stärke","Geschick"]:
		g.rpg.learn(attr,"Erste Gelegenheit")
		g.rpg.learn(attr,"Erste Gelegenheit")
		g.rpg.prepare(c)
		check(is_equal_approx(steps,Senses.steps(c)),attr+" nicht doppelt")
		g.rpg.learn(attr,"Zweite Gelegenheit")
		g.rpg.prepare(c)
		check(Senses.steps(c)<steps,attr+" leiser")
		steps = Senses.steps(c)
	for trained in [false,true]:
		g.rpg.state.walk = 19
		g.day.data.tired = 24
		if trained:
			g.rpg.learn("Ausdauer","Last")
			g.rpg.learn("Ausdauer","Amboss")
		g.rpg.advance(c,false)
		check(g.day.data.tired==(23 if trained else 24),"Ausdauer bei Bewegung")
	g.day._move(Day.RING,"player")
	g.rpg.sync()
	check(g.use_item("rpg.study/"+Day.RING),"Silberring untersuchen")
	var book := Book.new()
	book.game = g
	var value: int = g.day._item(Day.RING).value
	for trained in [false,true]:
		if trained:
			g.rpg.learn("Wahrnehmung","Tilo")
			g.rpg.learn("Wahrnehmung","Fenna")
		book._piece(Day.RING,g.context())
		check(str(book.rows[-1].body).contains("Wert %d–%d K."%[value,value])==trained,"Schätzung und genauer Wert")
	book.free()
	for trained in [false,true]:
		start(420,705)
		c = _contact(Day.TILO)
		_speak(c,"ask")
		if trained:
			g.rpg.learn("Charisma",Day.ANNET)
		_speak(c,"bluff")
		check(g.rpg._relation(Day.TILO).broke!=trained,"Empfehlung mit und ohne Übung")


func _public() -> void:
	for id: String in ["","extra.smock","extra.hood",Day.SEAL]:
		for who: String in [Day.TILO,Day.MIRA]:
			start(420,705)
			var c := _contact(who)
			c.gate = "61"
			c.allowed = false
			if id:
				g.day._move(id,"player")
				g.rpg.sync()
				check(g.use_item("rpg.gear/"+id),"Anziehen "+id)
			var msg: String = _speak(c,"ask").get("msg","")
			check(not c.allowed and g.watch.data.warning.is_empty(),"Kein Recht oder Urteil "+id)
			check(msg.contains("Kapuze")==bool(id=="extra.hood"),"Kapuze "+msg)
			var recognized: bool = id==Day.SEAL and who==Day.MIRA
			check(msg.contains("Dieses Wappen kenne ich")==recognized,"Ring erkennen "+msg)
			check((int(g.day.data.alert.get(who,0))>=40)==recognized,"Verdacht "+who+" "+id)
			if id in ["","extra.smock"] and who==Day.MIRA:
				check(msg.contains("Bei einem Wappen zählt die Kerbe"),"Allgemeiner Rat bleibt erhalten")
			if id=="extra.hood":
				_speak(c,"uncover")
				check(not g.rpg.wearing(id),"Gugel ab")
			if id=="extra.smock" and who==Day.MIRA:
				g.day._charge("caravan",-4,"Unterricht nach Gespräch")
				_speak(c,"learn")
				check(g.day.data.cash==0,"sauberer Rock")


func _weeks(goal: String) -> void:
	start(420,535)
	var day := g.day
	day._charge("caravan",-24,"Gleiches Startvermögen")
	check(not g.rpg.state.goals.has(goal),"Offenes Vorhaben "+goal)
	match goal:
		"home":
			at("B-109.front")
			act("a.rent")
		"network":
			for id: String in [Day.TILO,Day.LUZ]:
				var c := _contact(id)
				_speak(c,"ask")
				_speak(c,"promise")
				day._move(Day.BREAD,"player")
				_speak(c,"favor")
		"legend":
			for opportunity: String in ["a","b","c"]:
				day._skill("pocket",opportunity)
			g.rpg.completed("a.confirm",g.context())
		"seal":
			day._move(Day.SEAL,"player")
			day._item(Day.SEAL).stolen = true
			g.rpg.completed("a.confirm",g.context())
			day._move(Day.SEAL,Day.HEDWIG)
			day._item(Day.SEAL).stolen = false
			g.rpg.sync()
	check(g.rpg.state.goals.has(goal),"Vorhaben "+goal)
	var stamp: int = g.rpg.state.goals.get(goal,-1)
	day._charge("households",day.data.cash,"Rückschlag")
	at("B-001.front")
	var begin := w.minute
	var store := Save.new("user://abnahme/Lebensweg "+goal)
	for period: int in [7,14]:
		var target := begin+period*1440
		g.elapse(target-w.minute)
		check(w.minute==target,"Weiterlauf "+goal)
		store.current = g.life
		store.active = g
		check(store.write(w,7,18),"Speichern "+goal+" "+store.problem)
		var resumed := store.read(w)
		if not resumed:
			check(false,"Rückkehr "+goal+" "+store.problem)
			return
		g = store.candidates[resumed]
		w = g.w
		check(g.rpg.state.goals.get(goal,-2)==stamp,goal+" Erinnerung")
		check(g.day.data.cash==0,"Keine automatische Auszahlung")
	if goal=="home":
		check(g.day.data.rent==0,"Mietende")
	elif goal=="legend":
		check(g.day._trained("pocket"),"Gelerntes bleibt")
	elif goal=="seal":
		check(not g.day._carried(Day.SEAL),"Erinnerung ist kein zweiter Ring")
	else:
		check(g.rpg._friends()>=2,"Netz nach zwei Wochen")
	room_at("b001.boden")
	act("a.rest")
	at("B-002.front")
	act("a.drink")
	if "a.soup" in ids():
		act("a.soup")
	at("B-005.front")
	act("a.work")
	at("B-002.front")
	act("a.deliver")
	check(g.day.data.cash==3,goal+" Weg zurück zu einem Lohn")
	print(goal," Tag ",1+w.minute/1440," · ",g.day.data.cash," K")


func _initialize() -> void:
	atlas = load(Atlas.FILE)
	week = load(Life.Book.FILE)
	if not atlas.prepare() or not week.prepare(atlas):
		quit(1)
		return
	rooms = Interior.new(atlas)
	layout = Game.Area.Layout.new(atlas)
	for who: String in [Day.ANNET,Day.LUZ,Day.TILO,Day.FENNA,Day.MIRA,Day.HANNO]:
		_word(who)
	_attribute()
	_public()
	for goal: String in Game.RPG.GOALS:
		_weeks(goal)
	print("Lebenswege · Fehler ",failures," / ",count)
	quit(1 if failures else 0)
