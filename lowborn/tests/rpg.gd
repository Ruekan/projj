extends "res://tests/frei.gd"
## Echte Regeln mit getrennten Ausgangslagen. Wege mit Eingaben liegen in tools/.
const Day := Game.Alltag


func use(id: String,n := 1) -> void:
	check(g.use_item("rpg."+id,n),id+" · "+g.message)


func _cash(amount: int) -> void:
	g.day._charge("caravan",-amount,"Rücklage für den Prüfaufbau")


func _bag() -> void:
	start(420,505)
	at("B-005.front")
	act("a.work")
	at("B-002.front")
	act("a.deliver")
	at("B-039.front")
	act("a.bread")
	var bread: Dictionary = g.day.data.items[Day.BREAD]
	check(bread.holder=="player" and not bread.stolen,"G01 · gekauft")
	var meal_start := w.minute
	var after := maxi(0,int(g.day.data.hunger)-65)+(meal_start+5)/11-meal_start/11
	use("eat/bread.01")
	check(w.minute==meal_start+5 and g.day.weight()==0 and g.day.data.cash==1 and g.day.data.hunger==after,"G01 · Essen mit fünf Minuten Stadtzeit")
	check(not g.use_item("rpg.eat/bread.01"),"G01 · kein zweiter Verbrauch")
	_cash(24)
	at("B-006.front")
	act("a.shoes")
	use("gear/extra.shoes")
	use("gear/soles.01")
	check(g.day.soft(),"G02 · beide Schuhwechsel")
	room_at("b001.boden")
	use("store/extra.shoes")
	check(g.day._held("straw").has("extra.shoes") and g.rpg.nearby(g.context()).has("extra.shoes"),"G01 · eigenes Fach")
	_io("ausruestung")
	use("fetch/extra.shoes")
	check(g.day.soft() and g.day._carried("extra.shoes"),"G01 · Tag und Fach nach Laden")
	at("B-039.front")
	act("a.bread")
	act("a.bread")
	act("rpg.loaf")
	var loaves := []
	for id: String in g.day._held("player"):
		if g.rpg.bread(id):
			loaves.append(id)
	check(loaves.size()==3,"G01 · drei eindeutige Laibe")
	check(g.rpg.group(Day.BREAD,g.context()).size()==2,"G01 · nur zwei gleiche Herkünfte")
	if loaves.size()==3:
		check(g.rpg.group(loaves[-1],g.context()).size()==1,"G01 · fremdes Brot bleibt getrennt")
	room_at("b001.boden")
	if g.watch.data.warning.is_empty():
		check(not g.use_item("rpg.store/bread.01",3),"G01 · kein Teilverlust bei fehlerhafter Menge")
		use("store/bread.01",2)
		use("fetch/bread.01",1)
		check(g.day._held("straw").size()==1,"G01 · eine Portion zurückgelassen")
	_io("laibe")


func _equipment() -> void:
	start(420,510)
	_cash(100)
	at("B-006.front")
	for key: String in ["pack","hood","lamp"]:
		act("rpg.buy/extra."+key)
	at("B-039.front")
	act("a.bread")
	act("a.bread")
	g.day._move(Day.RING,"player")
	g.day._move(Day.PACK,"player")
	g.rpg.sync()
	check(g.day.weight()==7 and not g.day._capacity(Day.IRON).is_empty(),"G02 · sieben von neun")
	use("gear/extra.pack")
	use("gear/extra.hood")
	use("gear/extra.lamp")
	use("light/extra.lamp")
	check(g.context().lit and g.day._capacity(Day.IRON)!="","G02 · Licht, Hand und Barren")
	check(not g.use_item("rpg.gear/extra.lamp"),"G02 · brennende Laterne")
	use("light/extra.lamp")
	use("gear/extra.lamp")
	check(not g.day._capacity(Day.IRON),"G02 · beide Hände frei")
	g.day._move(Day.IRON,"player")
	g.rpg.sync()
	check(g.day.weight()==12 and not g.use_item("rpg.gear/extra.pack"),"G02 · zwölf von dreizehn")
	_io("volle_tasche")
	check(g.day.weight()==12 and g.rpg.wearing("extra.pack"),"G02 · Kapazität nach Laden")
	g.day._move(Day.IRON,"B-078")
	at("B-006.front")
	act("a.shoes")
	act("rpg.buy/extra.leather")
	g.day.data.items[Day.SOLES].condition = 38
	room_at("b001.boden")
	use("repair/soles.01")
	check(not g.day._carried("extra.leather") and g.rpg.condition(Day.SOLES)==100,"G03 · Leder verbraucht")
	check(not g.use_item("rpg.repair/soles.01"),"G03 · keine Wiederholung")
	use("place/key.pack/Schublade")
	check(not g.day._carried(Day.PACK) and g.rpg.nearby(g.context()).has(Day.PACK),"G04 · Schublade")
	room_at("b001.stube")
	check(not g.use_item("rpg.fetch/key.pack"),"G04 · andere Etage")
	_io("schublade")
	room_at("b001.boden")
	check(not g.rpg.nearby(g.context()).has(Day.PACK),"G04 · geschlossene Schublade bleibt verborgen")
	use("cabinet/Schrank")
	check(not g.use_item("rpg.fetch/key.pack"),"G04 · anderes Fach")
	use("cabinet/Schublade")
	use("fetch/key.pack")
	g.day.data.items[Day.SOLES].condition = 65
	at("B-006.front")
	var wage: int = g.day.data.cash
	use("mend/soles.01")
	check(g.day.data.cash==wage-3 and g.rpg.condition(Day.SOLES)==100,"G03 · Handwerker und Lohn")
	room_at("b001.boden")
	act("rpg.candle")
	check(g.rpg.lit_room(g.context()),"G04 · Kerze an")
	act("rpg.candle")
	check(not g.rpg.lit_room(g.context()),"G04 · Kerze aus")
	act("rpg.hide")
	check(g.context().cover=="low","G10 · Deckung")
	g.step(Vector2.RIGHT,0.12,false,false)
	check(g.rpg.state.hidden=="","G10 · Deckung verlassen")
	at("B-109.front")
	act("a.rent")
	room_at("b109.oben")
	use("place/key.pack/Tisch")
	g.day.data.rent = w.minute+1
	g.elapse(2)
	check(g.day._item(Day.PACK).holder=="claim" and not g.rpg.state.placed.has(Day.PACK),"G04 · Ablauf der Miete")
	check(g.rpg.state.goals.has("home"),"G13 · Stube war erreicht")


func _bonds() -> void:
	start(420,1110)
	var c := g.context()
	c.target = Day.TILO
	c.people = {Day.TILO:1.0}
	c.house = "B-054"
	c.room = "b054.saal"
	c.inside = true
	var before: Dictionary = g.day.data.contacts.duplicate()
	for verb: String in ["ask","promise"]:
		var answer := g.rpg.act("rpg."+verb+"/"+Day.TILO,c)
		check(not answer.get("blocked",false),"G08 · Gespräch "+verb)
	check(not g.rpg.state.contacts.has(Day.ANNET),"G08 · Annet nicht beteiligt")
	var saved: Dictionary = g.save().duplicate(true)
	var later := Game.new(g.life)
	check(later.restore(saved),"G08 · Zusage gespeichert")
	later.day.data.time += 1441
	later.rpg.advance(c,false)
	check(later.rpg._relation(Day.TILO).broke,"G08 · versäumte Frist")
	check(not g.rpg._relation(Day.TILO).broke and before.has(Day.TILO),"G08 · eigener Verlauf")
	g.day._move(Day.BREAD,"player")
	check(not g.rpg.act("rpg.favor/"+Day.TILO,c).get("blocked",false),"G08 · Brot übergeben")
	check(g.day._item(Day.BREAD).holder==Day.TILO and g.rpg._relation(Day.TILO).done,"G08 · Empfänger")
	check(not g.rpg.act("rpg.learn/"+Day.TILO,c).get("blocked",false),"G07 · Gefallen für Unterricht")
	check(g.rpg.act("rpg.learn/"+Day.TILO,c).get("blocked",false) and g.day.data.cash==0,"G07 · kein zweiter Unterricht")
	for attr: String in Game.RPG.ATTR:
		g.rpg.learn(attr,"eins")
		g.rpg.learn(attr,"zwei")
		var n := g.rpg.attribute(attr)
		g.rpg.learn(attr,"zwei")
		check(n>=2 and n==g.rpg.attribute(attr),"G07 · "+attr)
	for key: String in Game.RPG.ABILITY:
		for id: String in ["A","B","C","C"]:
			g.day._skill(key,id)
		check(g.day._trained(key) and g.day.data.skills[key].size()<=4,"G07 · "+key)
	g.day._move(Day.SEAL,"player")
	g.day.data.items[Day.SEAL].stolen = true
	g.rpg.sync()
	use("gear/ring.rabenau.01")
	_io("wappen")
	check(g.rpg.wearing(Day.SEAL) and g.day._item(Day.SEAL).owner==Day.HEDWIG,"G09 · Eigentum bleibt")
	check(g.rpg.state.goals.has("seal") and g.rpg.report(g.context()).size()==4,"G13 · Vorhaben")
	check(not g.watch.data.warning,"G11 · kein Urteil allein aus dem Ring")


func _return_and_rebuild() -> void:
	start(420,1110)
	var c := g.context()
	c.target = Day.TILO
	c.people = {Day.TILO:1.0}
	c.house = "B-054"
	c.room = "b054.saal"
	c.inside = true
	c.door = ""
	c.gate = ""
	c.height = 0
	_cash(12)
	g.day._move(Day.PACK,"player")
	var key := g.day._item(Day.PACK)
	key.stolen = true
	key.owner = Day.TILO
	var out := g.rpg.use("rpg.place/key.pack/Boden",c)
	check(not out.get("blocked",false) and g.rpg.nearby(c).has(Day.PACK),"G04 · fallengelassener Schlüssel")
	c.people[Day.TILO] = 2.0
	g.rpg.return_lost(c)
	check(key.stolen and g.rpg.nearby(c).has(Day.PACK),"G04 · Eigentümer zu weit weg")
	c.people[Day.TILO] = 1.0
	g.rpg.return_lost(c)
	check(not key.stolen and key.holder==Day.TILO and not g.rpg.nearby(c).has(Day.PACK),"G04 · Fund geht an den Eigentümer")
	var serial: int = g.day.data.serial
	g.rpg.return_lost(c)
	check(g.day.data.serial==serial,"G01 · kein zweiter Fund")
	for verb: String in ["ask","promise","favor","help"]:
		if verb=="favor":
			g.day._move(Day.BREAD,"player")
		check(not g.rpg.act("rpg."+verb+"/"+Day.TILO,c).get("blocked",false),"G08 · Vereinbarung "+verb)
	var copy := Game.new(g.life)
	check(copy.restore(g.save().duplicate(true)),"G13 · vor dem zweiten Kontakt")
	var second := g.rpg._relation(Day.LUZ)
	second.trust = 3
	second.done = true
	g.rpg.state.contacts[Day.LUZ] = second
	g.rpg.completed("rpg.favor/"+Day.LUZ,c)
	check(g.rpg.state.goals.has("network") and not copy.rpg.state.goals.has("network"),"G13 · Netzwerk")
	for run: Game in [g,copy]:
		check(not run.rpg.act("rpg.learn/"+Day.TILO,c).get("blocked",false),"G07 · bezahlte Lehre")
	check(g.day.data.cash==10 and copy.day.data.cash==8,"G13 · gleicher Anfang, anderer Preis")
	g.day._charge("households",10,"Rückschlag")
	check(g.day.data.cash==0 and g.rpg.state.training.has("pocket") and g.rpg._friends()==2,"G13 · Kontakte und Übung bleiben")


func _migration() -> void:
	start(420)
	var store := Save.new("user://abnahme/uebernahme")
	store.active = g
	store.current = g.life
	var snapshot := store._state(w,1,18).duplicate(true)
	snapshot.serial = 1
	var old := snapshot.duplicate(true)
	old.edition = Save.LEGACY
	old.play.erase("city")
	old.play.daily.erase("rpg")
	for key: String in Day.EXTRAS:
		old.play.daily.items.erase(key)
	var result := store._decode(old,w)
	check(result!=null and store.candidates[result].rpg.wearing("extra.shoes"),"G15 · alte Kleidung")
	check(not old.play.daily.has("rpg"),"G15 · Original erhalten")
	snapshot.play.daily.rpg.gear["Füße"] = "extra.lamp"
	check(store._decode(snapshot,w)==null,"G15 · fremder Platz abgelehnt")


func _initialize() -> void:
	atlas = load(Atlas.FILE)
	week = load(Life.Book.FILE)
	if not atlas.prepare() or not week.prepare(atlas):
		quit(1)
		return
	rooms = Interior.new(atlas)
	layout = Game.Area.Layout.new(atlas)
	_bag()
	_equipment()
	_bonds()
	_migration()
	_return_and_rebuild()
	_setback()
	print("RPG · Fehler ",failures," / ",count)
	quit(1 if failures>0 else 0)
