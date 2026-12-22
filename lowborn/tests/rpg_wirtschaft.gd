extends SceneTree
## P39.0 und G05/G06. Aktionen laufen über denselben Katalog wie im freien Leben.
const Game := preload("res://game/alltag/alltag.gd")
const Supply := preload("res://game/alltag/supply.gd")
const DAY := Game.DAY
const RPG := preload("res://game/rpg.gd")
var failures := 0
var checks := 0


func check(ok: bool,detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures<=20:
			printerr("WIRTSCHAFT · "+detail)


func at(time: int,house: String,room := "",person := "") -> Dictionary:
	var people := {}
	if not person.is_empty():
		people[person] = 0.8
	return {"time":time,"house":house,"room":room,"inside":not room.is_empty(),"feature":"Fach",
		"desk":not room.is_empty(),"allowed":false,"dark":false,"quiet":false,"running":false,
		"door":"","kind":"door","locked":false,"latched":false,"near":person,"target":person,
		"people":people,"district":"arm","watch":{},"risk":{},"distance":0.8,
		"home":false,"well":false,"stall":false,"target_name":"","moving":false}


func setup(c: Dictionary) -> Game:
	var g := Game.new()
	g.start(c)
	return g


func ready(g: Game,id: String,c: Dictionary) -> bool:
	g.advance(c)
	for a: Dictionary in g.actions(c):
		if a.id=="a."+id and not a.has("disabled"):
			return true
	return false


func perform(g: Game,id: String,c: Dictionary) -> Dictionary:
	var r := g.act("a."+id,c)
	check(not r.get("blocked",false),"%d %s · %s"%[c.time,id,r.get("msg","")])
	c.time += int(r.get("minutes",0))
	g.advance(c)
	return r


func money(g: Game) -> int:
	var total := int(g.data.cash)
	for entries: Dictionary in [g.data.accounts,g.data.purses]:
		for value: Variant in entries.values():
			total += int(value)
	return total


func restored(g: Game,c: Dictionary) -> Game:
	var copy := Game.new()
	var raw: Dictionary = JSON.parse_string(JSON.stringify(g.data))
	if not copy.restore(raw,c):
		check(false,"Übernahme bei %d"%c.time)
		return g
	check(money(copy)==money(g) and copy.data.supply.order==g.data.supply.order,"Kein Zufluss beim Laden")
	return copy


func series() -> Array:
	var g := setup(at(420,"B-005"))
	var opening := money(g)
	var loads := 0
	var letters := 0
	for day: int in range(41):
		var t := day*DAY
		var c := at(t+425,"B-005")
		g.advance(c)
		var before := int(g.data.cash)
		var freight := int(g.data.accounts.freight)
		if ready(g,"work",c):
			perform(g,"work",c)
			check(g.data.accounts.freight==freight-3 and g.data.accounts.wages==3,"G05 · Lastenlohn reserviert")
			perform(g,"deliver",at(t+455,"B-002"))
			check(g.data.cash==before+3 and g.data.accounts.wages==0,"G05 · Last vergütet")
			loads += 1
		c = at(t+520,"B-064")
		var court := int(g.data.accounts.court)
		if ready(g,"courier",c):
			perform(g,"courier",c)
			check(g.data.accounts.court==court-3 and g.data.accounts.courier==3,"G05 · Botengeld reserviert")
			perform(g,"report",at(t+655,"B-184","b184.stube"))
			check(g.data.cash==before+6 and g.data.accounts.courier==0,"G05 · Brief vergütet")
			letters += 1
		perform(g,"soup",at(t+675,"B-002"))
		perform(g,"drink",at(t+700,"B-002"))
		perform(g,"soup",at(t+1180,"B-003"))
		perform(g,"drink",at(t+1195,"B-003"))
		perform(g,"sleep",at(t+1210,"B-001","b001.boden"))
		check(money(g)==opening and g.data.accounts.freight==120 and g.data.accounts.court==60,
			"Tag %d · quittierte Aufträge finanziert"%(day+1))
		var close: Dictionary = g.data.supply.close.back()
		check(close.goods==0 and close.money==0,"G05 · Tagesabschluss "+str(close.gap))
	check(g.data.supply.finance.transport==41 and g.data.supply.finance.demand==41,"G05 · Einnahmen je Leistung")
	return [loads,letters,g.data.accounts.freight,g.data.accounts.court,g.data.supply.relief,g.data.supply.debts]


func quotes() -> Array:
	var g := setup(at(1110,"B-017"))
	var prices := []
	for value: int in [4,12]:
		var id := "find.B-%03d"%value
		g.data.items[id] = g._piece("Hausfund",Game.LENZ,"player",1,value)
		g.data.items[id].stolen = true
		prices.append(g._quote(Game.FENNA,id))
	return prices


func shortage() -> void:
	var c := at(500,"B-005")
	var g := setup(c)
	var before := money(g)
	Supply.pay(g.data,"freight","outside",120,"Mangelprobe")
	Supply.pay(g.data,"court","outside",60,"Mangelprobe")
	check(not ready(g,"work",c) and not ready(g,"courier",at(510,"B-064")),"G05 · Auftrag ohne Deckung")
	check(g.data.accounts.wages==0 and g.data.accounts.courier==0 and g.data.cash==0,"G05 · keine Reservierung")
	check(money(g)==before,"G05 · Mangelzweig ausgeglichen")
	g = setup(c)
	perform(g,"work",c)
	perform(g,"unload",c)
	perform(g,"courier",at(540,"B-064"))
	g.advance(at(1010,"B-064"))
	check(g.data.accounts.freight==120 and g.data.accounts.court==60 and g.data.cash==0,
		"G05 · Rückgabe und Fristablauf")
	check(g.data.supply.finance.loads==0 and g.data.supply.finance.transport==0 and g.data.supply.finance.demand==0,
		"G05 · keine Nachforderung nach Rückgabe")
	c = at(500,"B-039")
	g = setup(c)
	var e: Dictionary = g.data.supply
	Supply.goods(e,"fresh",-int(e.stock.fresh),"Stand leer")
	g.data.hunger = 100
	g.data.thirst = 100
	g.data.tired = 100
	check(not ready(g,"bread",c) and not ready(g,"work",at(510,"B-005")),"G06 · Erschöpfung und leerer Stand")
	c = at(525,"B-002")
	c.away = {Game.LUZ:true}
	perform(g,"drink",c)
	var meal := perform(g,"soup",c)
	check(meal.minutes==18 and g.data.cash==0,"G06 · Vertretung mit Wartezeit")
	perform(g,"rest",at(555,"B-001","b001.boden"))
	perform(g,"work",at(690,"B-005"))
	perform(g,"deliver",at(720,"B-002"))
	check(g.data.cash==3 and int(e.stock.fresh)==0,"G06 · erneuter Verdienst trotz Ausfall")
	g.advance(at(1005,"B-039"))
	check(int(e.stock.fresh)>0,"G06 · erst nach dem Ofen neue Ware")


func purses() -> void:
	var g := setup(at(420,"B-064"))
	var d := g.data
	var before := money(g)
	check(d.purses.size()==420 and d.purses[Game.LUZ]==0,"G05 · echter leerer Beutel")
	g.advance(at(999,"B-064"))
	var balance := int(d.purses[Game.ANNET])
	g.advance(at(1000,"B-064"))
	check(int(d.purses[Game.ANNET])==balance+3,"G05 · Annet erhält den Trägeranteil")
	var log: Array = d.supply.finance.events[Game.ANNET]
	check(log.back()[3]=="porters" and log.back()[4]==balance and log.back()[5]==balance+3,"G05 · Lohnquittung")
	var stolen := restored(g,at(1000,"B-064"))
	var c := at(1001,"B-064","",Game.ANNET)
	perform(stolen,"pocket/cash/"+Game.ANNET,c)
	perform(stolen,"confirm",c)
	stolen = restored(stolen,c)
	stolen.advance(at(DAY+749,"B-064"))
	check(stolen.data.purses[Game.ANNET]==0 and stolen.data.cash==balance+3,"G05 · Warten füllt keine Tasche")
	g.advance(at(DAY+749,"B-064"))
	var pocket := int(d.purses[Game.ANNET])
	var support := int(stolen.data.supply.finance.support)
	g.advance(at(DAY+750,"B-064"))
	stolen.advance(at(DAY+750,"B-064"))
	check(pocket>=2 and d.purses[Game.ANNET]==pocket-2,"G05 · eigener Einkauf nach Lohn")
	check(stolen.data.supply.finance.support>support and stolen.data.purses[Game.ANNET]==0,"G05 · Ersatz aus Haushalt")
	check(money(stolen)==before and money(g)==before,"G05 · Summe nach beiden Wegen")
	g = setup(at(420,"B-054"))
	before = money(g)
	check(Supply.pawn(g.data,Game.TILO,3) and Supply.pawn(g.data,Game.TILO,-3),"G05 · Pfand und Rückkauf")
	g.advance(at(DAY,"B-054"))
	check(money(g)==before and g.data.supply.close.back().money==0,"G05 · Pfand ausgeglichen")


func counter() -> void:
	var c := at(420,"B-005")
	var g := setup(c)
	perform(g,"work",c)
	perform(g,"deliver",at(450,"B-002"))
	c = at(505,"B-039")
	g.advance(c)
	var e: Dictionary = g.data.supply
	Supply.goods(e,"fresh",1-int(e.stock.fresh),"Letztes Brot")
	var bought := restored(g,c)
	var theft := restored(g,c)
	perform(bought,"bread",c)
	check(bought.data.cash==1 and bought.data.supply.stock.fresh==0 and bought._carried(Game.BREAD),"G06 · Kauf")
	var rpg := RPG.new(theft)
	check(rpg.attach(),"G06 · Tasche")
	c = at(505,"B-039")
	var picked := rpg.act("rpg.loaf",c)
	check(picked.has("crime") and theft.data.supply.stock.fresh==0 and theft.data.cash==3,"G06 · Griff")
	check(not ready(theft,"bread",c) and rpg.act("rpg.loaf",c).get("blocked",false),"G06 · kein zweiter Abgang")
	check(g.data.cash==3 and g.data.supply.stock.fresh==1 and not g._carried(Game.BREAD),"G06 · Verzicht")


func valuation() -> void:
	var c := at(1020,"B-017","",Game.FENNA)
	var g := setup(c)
	var id := "find.B-099"
	var obj := g._piece("Becher",Game.LENZ,"player",1,12)
	obj.stolen = true
	g.data.items[id] = obj
	check(g._quote(Game.FENNA,id)==6 and g._quote(Game.OTTO,id)==0,"G05 · Eigentum")
	obj.condition = 50
	check(g._quote(Game.FENNA,id)==3,"G05 · Gebrauchsspuren")
	obj.condition = 100
	g.data.items["find.B-098"] = g._piece("Becher",Game.LENZ,Game.FENNA,1,12)
	check(g._quote(Game.FENNA,id)<6,"G05 · Käufer bereits versorgt")
	Supply.pay(g.data,Game.FENNA,"outside",16,"Leere Kasse")
	check(g._quote(Game.FENNA,id)==2,"G05 · Bargeldgrenze")
	perform(g,"offer/"+Game.FENNA+"/"+id,c)
	g.data.notices[Game.FENNA] = {id:c.time}
	check(g.act("a.confirm",c).get("blocked",false) and g.data.cash==0 and g._carried(id),"G05 · Kenntnis vor Übergabe")
	g = setup(at(500,"B-108","b108.kammer"))
	c = at(500,"B-108","b108.kammer")
	perform(g,"search/brooch.01",c)
	perform(g,"confirm",c)
	g.advance(at(4*DAY,"B-108"))
	check(g._carried("brooch.01") and g._item("brooch.02").get("holder","")=="B-108",
		"G05 · Ersatzbrosche nach Material und Arbeit")
	g = restored(g,at(4*DAY,"B-108"))
	check(not g.data.items.has("brooch.03") and not g.data.items.has("ring.rabenau.02"),"G05 · kein Zusatzstück")


func interruptions() -> void:
	# Drei Zweige ab derselben Öffnungsbilanz. Ohne Trägerin fehlt auch bei
	# vollem Speicher die Liefermenge in der Mühle.
	var source := setup(at(0,"B-064"))
	var rows: Array[Dictionary] = []
	for route: int in range(3):
		var c := at(0,"B-064")
		c.missing_ship = route!=0
		if route==2:
			c.away = {Game.ANNET:true}
		var g := restored(source,c)
		c.time = 417
		g.advance(c)
		check(g.data.supply.stock.annets==(10 if route==1 else 0),"S06 · Ladung in der Hand")
		c.time = 455
		g.advance(c)
		check(g.data.supply.stock.grain==(130 if route==2 else 140),"S06 · Korn bei Urs")
		c.time = DAY
		g.advance(c)
		var e: Dictionary = g.data.supply
		rows.append(e.close.back())
		check(e.close.back().money==0 and e.close.back().goods==0,"S06 · erster Abschluss")
		c = at(DAY+1000,"B-050")
		g.advance(c)
		check(e.baked==336 and e.imported==96 and e.relief==0,"S06 · Erholung der Backstube")
	check(rows[0].baked==336 and rows[1].baked==336 and rows[2].baked==312,"S06 · Ersatz oder ein Los weniger")
	check(rows[0].transport=="" and rows[1].transport.contains("Urs") and rows[2].transport.contains("fehlt"),
		"S06 · drei örtliche Meldungen")


func migration() -> void:
	var c := at(0,"B-005")
	var g := Game.new()
	var old := g._initial()
	Supply.start(old)
	old.purses[Game.LENZ] = 0
	var source := old.duplicate(true)
	check(g.restore(old,c) and old==source,"G05 · alter Stand bleibt unangetastet")
	check(g.data.purses[Game.LENZ]==0 and g.data.purses.size()==420,"G05 · alte leere Tasche bleibt leer")
	var before := money(g)
	g = restored(g,c)
	var tampered := g.data.duplicate(true)
	tampered.purses[Game.TILO] += 1
	check(not g.restore(tampered,c) and money(g)==before,"G05 · ungeklärtes Geld abweisen")
	tampered = g.data.duplicate(true)
	tampered.supply.erase("finance")
	check(not g.restore(tampered,c) and money(g)==before,"G05 · keine zweite Erstverteilung")
	tampered = source.duplicate(true)
	tampered.purses["npc.unknown"] = 2
	check(not g.restore(tampered,c) and money(g)==before,"G05 · unbekannte alte Börse sperrt Übernahme")


func _initialize() -> void:
	var result := series()
	var pair := quotes()
	print("P39.0 Lasten Briefe Lastenkasse Hofkasse Nothilfe Schuld ",result," · Fenna ",pair)
	check(result==[41,41,120,60,0,0] and pair==[2,6],"P39a/P44 · Vergleich")
	purses()
	migration()
	interruptions()
	shortage()
	counter()
	valuation()
	print("G05/G06 Fehler ",failures," / ",checks)
	quit(1 if failures>0 else 0)
