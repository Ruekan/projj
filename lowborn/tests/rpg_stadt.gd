extends "res://tests/frei.gd"
## G12. Keine zweite Regelwelt. Der Prüfaufbau positioniert die Figur wie P38
## nur an realen Landungen. Die Stadt verarbeitet jede Spielminute selbst.
const Town := preload("res://game/stadttag.gd")
const FIRST := ["B-001","B-039","B-052","B-078","B-108","B-138","B-158","B-188"]


func _all_doors() -> void:
	start()
	var visited := {}
	var deep := 0
	var blocks := {}
	var contacts := {}
	var outcomes := {}
	for who: String in g.life.residents:
		var resident := g.life.residents[who]
		var link: Array = g.city.contacts[who]
		check(g.life.residents.has(link[1]) and link[1]!=who and atlas.houses.has(link[2]),"Bezug "+who)
		check(rooms.beds[resident.person.bed]==rooms.places[who],"Schlafort "+who)
		contacts[who] = link
	check(contacts.size()==420 and rooms.beds.size()==421,"420 Bindungen und alle Schlafplätze")
	for day: int in range(3):
		var pending: Array[String] = []
		for house: String in atlas.houses:
			if g.city.due(house,day):
				pending.append(house)
		pending.sort_custom(func(a: String,b: String) -> bool:
			var first := g.city.deadline(a,day)
			var second := g.city.deadline(b,day)
			return a<b if first==second else first<second)
		for house: String in pending:
			var opening := g.city.start_time(house,day)
			if opening>w.minute:
				g.elapse(opening-w.minute)
			at(house+".front")
			var c := g.context(false)
			var row: Dictionary = rooms.register.houses[house]
			deep += int(row.deep)
			blocks[row.block] = true
			var case := g.city.cases[house]
			check(w.clear(w.pos) and c.house==house and c.deposit.owner==row.keeper,"Haus und Dienst "+house)
			check(g.city.phase(house,w.minute)==Town.OPEN,"Anschlag "+house)
			check(g.city.phase(house,(day+2)*1440+1190)==Town.NORMAL,"Normalbetrieb "+house)
			check(g.city.phase(house,(day+1)*1440+600)==Town.MISSED,"Ohne Eingriff "+house)
			check(not visited.has(house) and not outcomes.has(case[3]),"Eigene Folge "+house)
			visited[house] = true
			outcomes[case[3]] = true
			var before := g.city.status(c)
			check(g.act("city.defer/"+house),"Spättermin "+house+" · "+g.message)
			check(g.city.phase(house,w.minute)==Town.LATE and not g.act("city.defer/"+house),"Nur einmal "+house)
			check(g.city.status(g.context(false))!=before,"Reaktion "+house)
		var tomorrow := (day+1)*1440+435
		g.elapse(tomorrow-w.minute)
		for house: String in pending:
			at(house+".front")
			check(g.city.phase(house,w.minute)==Town.LATE,"Spättermin am Folgetag "+house)
			check(g.city.status(g.context(false))[1].contains("Nacharbeit"),"Folgespur "+house)
	blocks["33"] = atlas.wells.has("33") or atlas.points.has("33")
	check(visited.size()==252 and deep==43 and blocks.size()==63 and blocks["33"],"Alle Lose einschließlich Platz 33")
	print("G12 Lose ",blocks.size()," Häuser ",visited.size()," vertieft ",deep," Kontakte ",contacts.size()," Betten ",rooms.beds.size())


func _districts(prepared: bool) -> int:
	start()
	var duration := 0
	var funds := int(g.day.data.cash)
	if prepared:
		for key: String in Town.WORK:
			at(Town.WORK[key][0]+".front")
			check(g.act("city.practice/"+key),"Vorbereiten "+key)
			check(g.city.prepared(key) and not g.act("city.practice/"+key),"Kein Wiederholen "+key)
	for house: String in FIRST:
		at(house+".front")
		var before := w.minute
		check(g.act("city.help/"+house),"Frühe Hilfe "+house+" "+g.message)
		duration += w.minute-before
		check(g.city.phase(house,w.minute)==Town.DONE,"Hilfe "+house)
		check(not g.act("city.help/"+house),"Kein Doppelklick "+house)
		var key := g.city.cases[house][0]
		check(w.minute-before==int(Town.WORK[key][4 if prepared else 3]),"Zeitbudget "+house)
	check(funds==int(g.day.data.cash),"Keine Kupfer aus dem Nichts")
	g.elapse(1440+430-w.minute)
	var loaded := Town.new(g.area)
	check(loaded.restore(JSON.parse_string(JSON.stringify(g.city.data))),"Laden Stadt")
	for house: String in FIRST:
		at(house+".front")
		var trace := g.city.cases[house][3]
		check(loaded.status(g.context(false))[1].contains(trace),"Spur nach Laden "+house)
	var corrupted: Dictionary = g.city.data.duplicate(true)
	corrupted.choices["B-001"].choice = "unbekannt"
	check(not loaded.restore(corrupted),"Unbekannte Wahl")
	check(not loaded.restore([]),"Falscher Datentyp")
	return duration


func _public_events() -> void:
	start()
	at("B-001.front")
	check(g.act("city.defer/B-001"),"Aufschub")
	at("B-002.front")
	check(g.act("city.defer/B-002"),"Aufschub für die andere Bitte")
	g.elapse(855-w.minute)
	check(g.city.rain(),"Mittagsregen")
	g.elapse(125)
	check(not g.city.rain(),"Regen endet")
	g.elapse(1440+720-w.minute)
	at("B-001.front")
	check(g.act("city.relief/B-001") and g.city.phase("B-001",w.minute)==Town.DONE,"Spätschicht")
	check(not g.act("city.relief/B-001"),"Keine doppelte Spätschicht")
	at("B-002.front")
	check(g.act("city.relief/B-002"),"Spätschicht im Suppenhaus")
	var nominee: String = g.city.names["B-002"][1]
	check(g.city._beneficiary("B-002")==nominee and nominee!="npc.sister.luz","Spättermin hilft dem Gegenüber")
	var saved := Town.new(g.area)
	check(saved.restore(JSON.parse_string(JSON.stringify(g.city.data))) and saved._beneficiary("B-002")==nominee,"Gegenüber nach Laden")
	g.elapse(2880+509-w.minute)
	check(not g.life.routes.blocked.has(Town.MARKET),"Aufbau")
	g.elapse(1)
	var diversion := g.life.routes.find("33","43",false)
	check(g.life.routes.blocked.has(Town.MARKET) and diversion!=null and not Town.MARKET in diversion.edges,"Marktumweg")
	check(w.closed.has(Town.MARKET) and g.life.residents.size()==420,"Ein Händler je ID")
	g.elapse(300)
	check(not w.closed.has(Town.MARKET) and Town.MARKET in g.life.routes.find("33","43",false).edges,"Marktende")
	check(Town.road(6*1440+899)=="" and Town.road(6*1440+900)==Town.FEAST and Town.road(6*1440+1170)=="","Festplan")


func _interruption() -> void:
	start()
	at("B-001.front")
	g.animated = true
	check(g.act("city.help/B-001"),"Arbeitsbeginn")
	check(not g.city.data.choices.has("B-001") and g.pending_minutes>6,"Noch keine Quittung")
	at("B-002.front")
	g.elapse(g.pending_minutes)
	check(g.city.data.pending.is_empty() and not g.city.data.choices.has("B-001"),"Ort gewechselt")
	check(not g.act("city.help/B-001"),"Kein anderes Ziel")
	at("B-001.back")
	check(not g.act("city.help/B-001"),"Kein Anschlag im Hof")


func _initialize() -> void:
	atlas = load(Atlas.FILE)
	week = load(Life.Book.FILE)
	if not atlas.prepare() or not week.prepare(atlas):
		quit(1)
		return
	rooms = Interior.new(atlas)
	layout = Game.Area.Layout.new(atlas)
	_all_doors()
	var slow := _districts(false)
	var quick := _districts(true)
	check(quick<slow,"Acht Viertel früh und vorbereitet")
	_interruption()
	_public_events()
	print("G12 Stadt · Handarbeit ",slow," / vorbereitet ",quick," Min · Fehler ",failures," / ",count)
	quit(1 if failures else 0)
