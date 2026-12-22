extends SceneTree
## Aufruf im Spielverzeichnis mit --headless --script res://tests/alltag.gd
const Game := preload("res://game/alltag/alltag.gd")
const Supply := preload("res://game/alltag/supply.gd")
const Life := preload("res://game/city_life.gd")
var checks := 0
var failures := 0


func check(ok: bool,detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("ALLTAG · "+detail)


func at(time: int,house: String,room := "",person := "") -> Dictionary:
	var people := {}
	if not person.is_empty():
		people[person] = 0.8
	return {"time":time,"house":house,"room":room,"inside":not room.is_empty(),"feature":"Fach",
		"desk":not room.is_empty(),"allowed":false,"dark":false,"quiet":false,"running":false,
		"door":"","kind":"door","locked":false,"latched":false,"near":person,"target":person,
		"people":people,"district":"arm","watch":{},"risk":{},"distance":0.8}


func setup(ctx: Dictionary) -> Game:
	var game := Game.new()
	game.start(ctx)
	return game


func ready(game: Game,id: String,ctx: Dictionary) -> bool:
	for action: Dictionary in game.actions(ctx):
		if action.id=="a."+id and not action.has("disabled"):
			return true
	return false


func perform(game: Game,id: String,ctx: Dictionary) -> Dictionary:
	var result := game.act("a."+id,ctx)
	check(not result.get("blocked",false),"%s · %s"%[id,result.get("msg","")])
	ctx.time += int(result.get("minutes",0))
	game.advance(ctx)
	return result


func loaded(game: Game,ctx: Dictionary) -> Game:
	var copy := Game.new()
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(game.data))
	check(copy.restore(snapshot,ctx),"Spielstand bei %d"%ctx.time)
	return copy


func ownership() -> void:
	var c := at(500,"B-078","b078.laden",Game.HANNO)
	var g := setup(c)
	check(g.data.cash==0 and g.weight()==0 and g.data.age==18,"R07 · leerer Anfang")
	check(not ready(g,"buy",c),"T03 · Kauf ohne Kupfer gesperrt")
	g.data.cash = 8
	perform(g,"buy",c)
	check(g.data.cash==0 and g.weight()==5 and g.data.items[Game.IRON].owner=="player","T03 · Kauf")
	check(g.act("a.buy",c).get("blocked",false),"T03 · doppelter Kauf")
	var home := at(c.time,"B-001","b001.fach")
	perform(g,"store/"+Game.IRON,home)
	check(g.weight()==0 and g.data.items[Game.IRON].holder=="straw","T03 · einziges Versteck")
	g = loaded(g,home)
	perform(g,"fetch/"+Game.IRON,home)
	check(g.weight()==5 and not ready(g,"fetch/"+Game.IRON,home),"T03 · leeres Versteck")
	g = setup(c)
	perform(g,"loan",c)
	check(g.data.items[Game.IRON].loan,"T03 · anvertraut")
	var fork := loaded(g,c)
	var late := at(1100,"B-078")
	perform(fork,"return",late)
	check(fork.weight()==0 and fork.data.items[Game.IRON].holder=="B-078","T03 · Rückgabe nach Dienst")
	fork = loaded(g,c)
	var anvil := at(c.time,"B-078","b078.werk",Game.HANNO)
	perform(fork,"forge",anvil)
	check(fork.data.cash==4 and not ready(fork,"forge",anvil),"T03 · Lieferung genau einmal")
	var result := perform(g,"keep",c)
	check(result.crime.kind=="theft" and g.data.items[Game.IRON].stolen,"T03 · behalten")
	var corrupt := g.data.duplicate(true)
	corrupt.items[Game.IRON].weight = -1
	check(not g.restore(corrupt,c) and g.weight()==5,"Fehlerhafte Masse beschädigt laufendes Spiel nicht")


func life() -> void:
	var c := at(400,"B-005")
	var g := setup(c)
	var aid := loaded(g,c)
	var soup := at(401,"B-002")
	perform(aid,"soup",soup)
	check(aid.data.cash==0 and not ready(aid,"soup",soup),"R07 · mittellos essen ohne doppelte Ausgabe")
	perform(g,"work",c)
	check(g.data.cash==0 and g.data.accounts.wages==3,"R07 · reservierter Lohn")
	soup = at(445,"B-002")
	perform(g,"deliver",soup)
	check(g.data.cash==3 and g.data.accounts.wages==0 and not ready(g,"deliver",soup),"R07 · Lohn")
	var market := at(510,"B-039")
	perform(g,"bread",market)
	perform(g,"eat",market)
	check(g.data.cash==1 and g.data.hunger<10,"R08 · Brot und Geld")
	var water := at(1070,"B-001","b001.stube")
	perform(g,"drink",water)
	var bed := at(water.time,"B-001","b001.boden")
	check(not ready(g,"drink",bed),"R07 · Krug nur in der Stube")
	perform(g,"sleep",bed)
	check(g.data.tired==0 and g.data.supply.close[0].money==0,"R08 · Schlaf und bezahlter Tag")
	check(not g.status(bed).is_empty() and not g.summary(bed).is_empty(),"Tagebuch")
	var c2 := at(500,"B-051","b051.laden")
	var g2 := setup(c2)
	perform(g2,"search/"+Game.COAT,c2)
	check(g2.weight()==0 and g2.data.items[Game.COAT].reserved>0,"T04 · Reservierung")
	perform(g2,"confirm",c2)
	var f := at(970,"B-017","",Game.FENNA)
	perform(g2,"offer/"+Game.FENNA+"/"+Game.COAT,f)
	perform(g2,"confirm",f)
	check(g2.data.cash==5 and g2.data.accounts[Game.FENNA]==13,"R08 · Erlös für Tuch")
	c2 = at(1080,"B-051","",Game.LENZ)
	g2.advance(c2)
	check(g2.data.cloth_loss==1080,"R08 · Verlust nur bei Anwesenheit")
	c2.time = 1800
	g2.advance(c2)
	check(g2.data.items[Game.COAT].holder=="caravan" and g2.data.accounts[Game.FENNA]==18,"R08 · einmalige Abholung")
	check(g2.data.supply.close[0].money==0,"R08 · Tagesabschluss Diebstahl")


func window() -> void:
	for blocked: bool in [false,true]:
		for mode in range(4):
			var c := at(710,"B-051","b051.kammer",Game.LENZ)
			c.door = "B-051.side"
			var g := setup(c)
			perform(g,"latch",c)
			check(not g.door_state(c).latched and not g.door_state(c).open,"S01 · geschlossen und entriegelt")
			c.window_blocked = blocked
			c.time = 725
			g.advance(c)
			if mode==0:
				g = loaded(g,c)
			elif mode==1:
				c.time = 759
				g.advance(c)
				g = loaded(g,c)
			elif mode==2:
				for i in range(726,769):
					c.time = i
					g.advance(c)
			else:
				c.room = ""
				c.inside = false
			c.time = 1335
			g.advance(c)
			check(g.door_state(c).latched!=blocked and g.data.window.worried!=blocked,"S01 · Verlauf %d"%mode)
			check(g.data.window.check==2200,"S01 · nächste Kontrolle genau einmal")
			c.dark = true
			check(ready(g,"inspect",c),"S01 · Riegel im Dunkeln prüfen")


func locks() -> void:
	var c := at(1110,"B-052")
	c.door = "B-052.back"
	c.locked = true
	var g := setup(c)
	g.data.items[Game.KIT].holder = "player"
	g.data.uses = 3
	var first := perform(g,"probe",c)
	perform(g,"hold",c)
	perform(g,"cancel",c)
	check(g.door_state(c).locked and first.crime.noise>0 and g.data.uses==2,"T06 · Abbruch und Geräusch")
	perform(g,"probe",c)
	perform(g,"hold",c)
	var fail := g.act("a.adjust",c)
	check(fail.get("blocked",false) and fail.crime.noise==10 and g.door_state(c).locked,"T06 · Fehlgriff")
	perform(g,"probe",c)
	perform(g,"hold",c)
	perform(g,"align",c)
	check(not g.door_state(c).locked and not g.access(c),"T06 · Schloss ändert keine Berechtigung")
	g.data.items[Game.IRON].holder = "player"
	c.door = "B-138.side"
	c.house = "B-138"
	check(not ready(g,"cross",c),"S01 · mit Eisen kein Balkon")


func pickup_hints() -> void:
	var c := at(1110,"B-054","b054.saal",Game.LENZ)
	var g := setup(c)
	var action := "pocket/cash/"+Game.LENZ
	c.people[Game.LENZ] = 1.66
	check(g.pocket_reason(c,Game.LENZ).contains("1,65") and not ready(g,action,c),"Tasche · Abstand statt Zugriff")
	c.people[Game.LENZ] = 1.65
	check(g.pocket_reason(c,Game.LENZ).is_empty() and ready(g,action,c),"Tasche · Reichweite inklusive Grenze")
	c.moving = true
	check("stehen" in g.pocket_reason(c,Game.LENZ) and not ready(g,action,c),"Tasche · bewegtes Ziel")
	c.moving = false
	g.data.items[Game.CARGO].holder = "player"
	check("Hände" in g.pocket_reason(c,Game.LENZ) and not ready(g,action,c),"Tasche · Last zuerst ablegen")
	g.data.items[Game.CARGO].holder = "B-005"
	g.data.alert[Game.LENZ] = 100
	check("aufgebracht" in g.pocket_reason(c,Game.LENZ) and not ready(g,action,c),"Tasche · Unruhe erklärt")
	g.data.alert.clear()
	perform(g,action,c)
	check(g.data.cash==0 and ready(g,"cancel",c) and ready(g,"confirm",c),"Tasche · vor Bestätigung kein Kupfer")
	var saved := loaded(g,c)
	perform(g,"cancel",c)
	check(g.data.cash==0 and g.data.alert[Game.LENZ]>0,"Tasche · Abbruch lässt Unruhe")
	c.time = saved.data.time
	perform(saved,"confirm",c)
	check(saved.data.cash==2 and not ready(saved,"confirm",c),"Tasche · nach Laden nur einmal einstecken")


func pocket() -> void:
	var c := at(1110,"B-054","b054.saal",Game.LENZ)
	var g := setup(c)
	var key := "pocket/"+Game.PACK+"/"+Game.LENZ
	perform(g,key,c)
	perform(g,"cancel",c)
	check(g.data.items[Game.PACK].holder==Game.LENZ and g.data.alert[Game.LENZ]>0,"S03 · Berührung bleibt")
	perform(g,key,c)
	c.people[Game.LENZ] = 3.0
	check(g.advance(c).get("blocked",false) and g.data.job.is_empty(),"T07 · Reichweite verloren")
	c.people[Game.LENZ] = 0.6
	perform(g,key,c)
	g.data.alert[Game.LENZ] = 100
	check(g.act("a.confirm",c).get("blocked",false) and g.data.items[Game.PACK].holder==Game.LENZ,"T07 · volle Unruhe")
	g = setup(c)
	perform(g,"pocket/cash/"+Game.LENZ,c)
	perform(g,"confirm",c)
	check(g.data.cash==2 and g.data.items[Game.PACK].holder==Game.LENZ and not ready(g,"pocket/cash/"+Game.LENZ,c),"T07 · nur Kupfer")
	for id: String in [Game.RIKA,Game.TILO]:
		c = at(c.time,"B-054","b054.saal",id)
		perform(g,"pocket/cash/"+id,c)
		perform(g,"confirm",c)
	check(g.data.skills.pocket.size()==3,"T14 · drei unterschiedliche Ziele")
	c = at(1110,"B-054","b054.saal",Game.LENZ)
	g = setup(c)
	perform(g,key,c)
	g = loaded(g,c)
	perform(g,"confirm",c)
	check(c.time==1112 and g.data.cash==0,"S03 · Schlüssel um 18:32")
	c = at(1127,"B-052")
	c.locked = true
	c.door = "B-052.back"
	g.data.items["key.shop"].holder = "player"
	check(g.act("a.key/key.shop",c).get("blocked",false),"S03 · falsche Gruppe")
	perform(g,"key/"+Game.PACK,c)
	perform(g,"cross",c)
	var shut := loaded(g,c)
	perform(shut,"close",c)
	perform(shut,"key/"+Game.PACK,c)
	c.time = 1210
	c.people[Game.LENZ] = 0.5
	g.advance(c)
	shut.advance(c)
	check(g.data.yard.inside and not shut.data.yard.inside and shut.data.yard.delay>1250,"S03 · Hof offen oder erneut verschlossen")
	c.time = 1260
	g.advance(c)
	shut.advance(c)
	check(g.door_state(c).latched and not shut.door_state(c).latched,"T08 · Riegel nur mit Schließdienst")


func search() -> void:
	var c := at(1120,"B-052","b052.pack")
	for reason: String in ["shift","weight","source"]:
		var g := setup(c)
		c.allowed = false
		perform(g,"search/"+Game.RING,c)
		match reason:
			"shift": c.allowed = true
			"weight":
				for item: String in [Game.IRON,"cloth.02",Game.COAT]:
					g.data.items[item].holder = "player"
			"source": g.data.items[Game.RING].holder = "evidence"
		check(g.act("a.confirm",c).get("blocked",false) and g.data.items[Game.RING].reserved==0,"T09 · "+reason)
	var g := setup(c)
	perform(g,"search/"+Game.RING,c)
	perform(g,"confirm",c)
	check(not ready(g,"search/"+Game.RING,c),"T08 · Fach leer")
	var trained := setup(c)
	for id: String in [Game.COAT,"cloth.02","cloth.02"]:
		trained._skill("search",id)
	check(not trained._trained("search"),"Fächer · doppelte Quelle zählt nur einmal")
	trained._skill("search","spoon.01")
	trained = loaded(trained,c)
	perform(trained,"search/"+Game.RING,c)
	var quiet := perform(trained,"confirm",c)
	check(quiet.crime.noise==3 and trained.data.skills.search.size()==4,"Fächer · vierter Fund leiser")
	g.advance(c)
	g.data.items[Game.COAT].holder = "player"
	c = at(1200,"B-017","",Game.FENNA)
	perform(g,"offer/"+Game.FENNA+"/"+Game.RING,c)
	g = loaded(g,c)
	perform(g,"confirm",c)
	check(g.data.cash==14 and g.data.accounts[Game.FENNA]==4,"T12 · Fenna bleiben vier")
	check(g.act("a.confirm",c).get("blocked",false) and g.data.cash==14,"T12 · keine zweite Auszahlung")
	check(g.act("a.offer/"+Game.FENNA+"/"+Game.COAT,c).get("blocked",false) and g.data.items[Game.COAT].holder=="player","T12 · Kasse reicht nicht")


func seal() -> void:
	var c := at(444,"B-138","b138.siegel")
	var g := setup(c)
	perform(g,"search/"+Game.SEAL,c)
	perform(g,"confirm",c)
	for person: String in [Game.OTTO,Game.MIRA,Game.OSWIN]:
		for known: bool in [true,false]:
			var fork := loaded(g,c)
			var counter := at(660 if person==Game.MIRA else 485,Game.BUYERS[person][1],"",person)
			if person==Game.MIRA:
				check(not ready(fork,"offer/"+person+"/"+Game.SEAL,counter),"S02 · Mira ohne Vorstellung gesperrt")
				fork.data.introduced = true
				fork.data.contacts[Game.MIRA] = 1
			if known:
				fork.data.notices[person] = {Game.SEAL:480}
			var offer := fork.act("a.offer/"+person+"/"+Game.SEAL,counter)
			if known or person==Game.OSWIN:
				check(offer.has("crime") and fork.data.job.is_empty() and fork.data.cash==0,"S02 · Ablehnung "+person)
			else:
				perform(fork,"confirm",counter)
				var price := 20 if person==Game.OTTO else 12
				var left := 8 if person==Game.OTTO else 14
				var item: Dictionary = fork.data.items[Game.SEAL]
				check(fork.data.cash==price and fork.data.accounts[person]==left and item.holder==person and item.owner==Game.HEDWIG,"S02 · Eigentum "+person)


func rent() -> void:
	var c := at(505,"B-109","b109.stube")
	var g := setup(c)
	g.data.cash = 12
	g.data.items[Game.COAT].holder = "player"
	perform(g,"rent",c)
	perform(g,"store/"+Game.COAT,c)
	check(g.access(c),"R10 · Mietrecht")
	c.time = g.data.rent
	g.advance(c)
	check(not g.access(c) and g.data.items[Game.COAT].holder=="claim","R10 · Mietverlust")
	c.inside = false
	c.room = ""
	perform(g,"claim/"+Game.COAT,c)
	check(g.data.items[Game.COAT].holder=="player" and g.access(at(c.time,"B-001")),"R10 · belegte Abholung und Heimweg")


func supply() -> void:
	var c := at(0,"B-001")
	var g := setup(c)
	c.time = 417
	g.advance(c)
	check(g.data.supply.stock.annets==10,"S06 · Annet übernimmt Ersatz")
	c.time = 455
	g.advance(c)
	check(g.data.supply.stock.annets==0 and g.data.supply.stock.grain==140,"S06 · Übergabe bei Urs")
	c.time = 7*1440
	g.advance(c)
	check(g.data.supply.close.size()==7,"R09 · sieben Tagesabschlüsse")
	for row: Dictionary in g.data.supply.close:
		check(row.money==0 and row.goods==0 and row.imported==96,"R09 · Tag %d %s"%[row.day,str(row.gap)])
	check(g.data.supply.close[0].baked==336 and g.data.supply.relief==0,"R09 · 14 Lose und keine Dauernothilfe")
	check(g.data.supply.close[2].diversion and g.data.supply.close[2].table=="11:55 · Kalte Tafel","S06 · Pera und Umweg")
	check(g.data.supply.close[3].table=="11:50 · Warme Tafel","S06 · Ivo wieder im Dienst")
	g = loaded(g,c)
	Supply.goods(g.data.supply,"soup",-int(g.data.supply.stock.soup),"Ausfall")
	c = at(c.time,"B-002")
	perform(g,"soup",c)
	check(g.data.supply.relief==1 and g.data.supply.debts==1,"R09 · Nothilfe mit Gegenbuchung")


func custody() -> void:
	var c := at(500,"B-051","b051.laden")
	var game := setup(c)
	perform(game,"search/"+Game.COAT,c)
	game.data.jail = true
	var pending := loaded(game,c)
	check(pending.data.job.is_empty() and pending.data.items[Game.COAT].reserved==0,"Haft · keine Reservierung nach Laden")
	check(game.advance(c).get("blocked",false) and game.data.job.is_empty(),"Haft · laufenden Griff unterbrechen")
	c.time += 120
	game.advance(c)
	check(game.data.items[Game.COAT].holder=="B-051" and not ready(game,"confirm",c),"Haft · nichts übertragen")
	game.data.jail = false
	check(game.data.hunger<=35 and game.data.thirst<=30,"Haft · Grundversorgung")
	c = at(c.time,"B-017","",Game.FENNA)
	c.time = 970
	game.data.items[Game.RING].holder = "player"
	perform(game,"offer/"+Game.FENNA+"/"+Game.RING,c)
	game.data.jail = true
	game.data.items[Game.RING].holder = "custody"
	check(game.act("a.confirm",c).get("blocked",false) and game.data.job.is_empty(),"Haft · kein Verkauf aus Verwahrung")
	check(game.data.cash==0 and game.data.items[Game.RING].reserved==0,"Haft · Kassen und Ware unverändert")


func bakers_lot() -> void:
	for stolen: int in [0,1]:
		var game := setup(at(0,"B-050"))
		var d := game.data
		var e: Dictionary = d.supply
		Supply.goods(e,"fresh",-432,"Eröffnungsbestand an Haushalte")
		Supply.procure(d,Game.IDA,1,1)
		check(Supply.batches(d,Game.IDA,1)==1 and e.stock.fresh==24,"Brotlos · 24 Portionen")
		check(e.stock.reserve==282 and e.stock.bran==2 and e.stock.ash==1,"Brotlos · Kleie, Reserve und Asche")
		check(Supply.batches(d,Game.IDA,1)==0 and d.accounts[Game.IDA]==1,"Brotlos · einmal bezahlt und gemahlen")
		if stolen>0:
			Supply.goods(e,"fresh",-1,"Diebstahl")
			d.items[Game.BREAD].holder = "player"
			d.items[Game.BREAD].stolen = true
		Supply.distribute(d,Game.IDA,22,1)
		check(d.accounts[Game.IDA]==37 and e.sold==16,"Brotlos · Kasse Ida")
		check(e.stock.fresh==2-stolen,"Brotlos · Rest nach Verlust")


func service_locations() -> void:
	var c := at(500,"B-003")
	var game := setup(c)
	game.data.tired = 100
	game.data.thirst = 100
	game.data.hunger = 100
	check(not ready(game,"sleep",c) and not ready(game,"rest",c),"Obdach · keine Betten auf der Straße")
	for house: String in ["B-001","B-005","B-064","B-109","B-184","B-229"]:
		var door := at(c.time,house)
		door.door = house+".front"
		check(not ready(game,"drink",door),"Kein Wasser durch geschlossene Tür · "+house)
		door.well = true
		check(ready(game,"drink",door),"Freies Wasser am Brunnen · "+house)
	check(not ready(game,"work",at(c.time,"B-005")),"Erschöpft · keine neue Last")
	check(not ready(game,"loan",at(c.time,"B-078","",Game.HANNO)),"Erschöpft · kein neuer Auftrag")
	c = at(c.time,"B-003","b003.stube")
	check(not ready(game,"sleep",c) and not ready(game,"rest",c),"Obdach · Wärmestube")
	perform(game,"drink",c)
	perform(game,"soup",c)
	c = at(c.time,"B-003","b003.werk")
	check(not ready(game,"soup",c),"Obdach · kein Ausgabetisch im Schlafsaal")
	perform(game,"rest",c)
	check(game.data.cash==0 and not game.exhausted(),"Obdach · Notversorgung und Erholung")
	c = at(c.time,"B-005","b005.stube")
	check(not ready(game,"work",c),"Lastenzettel · kein Auftrag im Haus")
	c = at(c.time,"B-005")
	c.door = "B-005.back"
	check(not ready(game,"work",c),"Lastenzettel · nur vorn")
	c.door = "B-005.front"
	perform(game,"work",c)
	check(game.delivery()=="B-002" and loaded(game,c).delivery()=="B-002","Lastenzettel · Ziel nach Laden")
	var late := loaded(game,c)
	var deadline := at(1080,"B-005")
	late.advance(deadline)
	check(late.delivery().is_empty() and late.data.cash==0,"Lastenzettel · kein Ziel nach Frist")
	game.data.tired = 95
	check(ready(game,"unload",c),"Lastenzettel · Rückgabe trotz Erschöpfung")
	c = at(c.time,"B-002","b002.fach")
	check(not ready(game,"deliver",c),"Lastenzettel · keine Abgabe im Fach")
	c = at(c.time,"B-002")
	c.away = {Game.LUZ:true}
	perform(game,"deliver",c)
	check(game.delivery().is_empty(),"Lastenzettel · Ziel bei Abgabe entfernt")
	check(game.data.cash==3 and game.data.accounts.wages==0,"Lastenzettel · markierter Platz bei abwesender Luz")
	c = at(c.time,"B-109")
	game.data.rent = c.time+1200
	check(not ready(game,"sleep",c),"Miete · nicht vor dem Haus")
	c.door = "B-109.side"
	c.to = "b109.oben"
	check(not game.access(c),"Miete · keine Erlaubnis am Seitenzugang")
	c = at(c.time,"B-109","b109.stube")
	c.to = "b109.fach"
	check(not game.access(c) and not ready(game,"rest",c),"Miete · fremde Fächer und Stiege")
	c.to = "b109.oben"
	check(game.access(c),"Miete · Treppe zur Stube")
	c = at(c.time,"B-109","b109.oben")
	check(ready(game,"rest",c) and ready(game,"sleep",c),"Miete · Bett oben")
	game.data.rent = c.time+160
	check(ready(game,"rest",c) and not ready(game,"sleep",c),"Miete · nur kurze Rast vor Mietende")
	var tavern := at(c.time,"B-054","b054.gast")
	game.data.guest = c.time+90
	check(not ready(game,"rest",tavern) and not ready(game,"sleep",tavern),"Taverne · kein Schlaf über Buchungsende")
	game.data.rent = c.time+1200
	check(game.act("a.sleep",c).get("minutes",0)==480,"Miete · ganze Nacht bezahlt")
	var before := int(game.data.tired)
	c = at(c.time+4,"B-109")
	game.advance(c)
	check(game.data.tired>=before and game.data.sleep_until==0,"Erholung endet beim Verlassen")


func contacts() -> void:
	var c := at(500,"B-078","",Game.HANNO)
	var game := setup(c)
	c.away = {Game.HANNO:true}
	check(not ready(game,"loan",c),"Schmied · abwesend")
	c.away.clear()
	perform(game,"loan",c)
	c = at(c.time,"B-078","b078.werk",Game.HANNO)
	perform(game,"forge",c)
	c.time = 1440+480
	c.away = {Game.HANNO:true}
	game.advance(c)
	check(game.data.items[Game.IRON].holder=="anvil","Schmied · keine Rücklagerung bei Abwesenheit")
	c.away.clear()
	c.time = 1440+720
	game.advance(c)
	check(game.data.items[Game.IRON].holder=="B-078" and game.data.cash==4,"Schmied · erneuter Auftrag erst bei Rücklagerung")
	c = at(970,"B-017","",Game.FENNA)
	game = setup(c)
	for id: String in [Game.COAT,"spoon.01"]:
		game.data.items[id].holder = "player"
		game.data.items[id].stolen = true
		check(not ready(game,"intro",c),"Fenna · zwei bestätigte Übergaben erforderlich")
		perform(game,"offer/"+Game.FENNA+"/"+id,c)
		perform(game,"confirm",c)
	perform(game,"intro",c)
	c = at(c.time,"B-019","",Game.MIRA)
	game.data.items[Game.SEAL].holder = "player"
	var offer := "offer/"+Game.MIRA+"/"+Game.SEAL
	check(ready(game,offer,c),"Mira · nach Vorstellung")
	c.door = "B-019.back"
	check(not ready(game,offer,c) and not game.access(c),"Mira · kein Hintereingang")
	c.door = "B-019.front"
	perform(game,offer,c)
	c.away = {Game.MIRA:true}
	check(game.act("a.confirm",c).get("blocked",false) and game.data.job.is_empty(),"Mira · Weggang vor Bestätigung")
	check(game.data.items[Game.SEAL].holder=="player" and game.data.accounts[Game.MIRA]==26,"Mira · keine Fernübergabe")
	c = at(759,"B-051","b051.kammer",Game.LENZ)
	game = setup(c)
	c.away = {Game.LENZ:true}
	c.time = 765
	game.advance(c)
	check(game.data.window.result=="Kontrolle ausgefallen","Lenz · beim Botengang keine Kontrolle")


func weekly() -> void:
	var atlas: Life.Book.Atlas = load(Life.Book.Atlas.FILE)
	var book: Life.Book = load(Life.Book.FILE)
	if not atlas.prepare() or not book.prepare(atlas):
		check(false,"Wochenplan laden")
		return
	var world := Life.new(Life.Walk.new(atlas),book,420,0)
	world.walker.minute = 0
	var c := at(0,"B-001","b001.stube")
	c.life = world
	var game := setup(c)
	for minute in range(1,7*1440+1):
		world.jump(1)
		c.time = minute
		game.advance(c)
		if minute==455:
			check(game.data.supply.stock.annets==0 and game.data.supply.stock.grain==140,"S06 · Annet real")
		if minute==760:
			check(game.data.window.result=="Riegel in Ordnung","S01 · Lenz real")
		if minute==1210:
			check(game.data.yard.inside,"S03 · Lenz am Hof real")
		if minute==2*1440+690:
			game = loaded(game,c)
	var rows: Array = game.data.supply.close
	check(rows.size()==7 and world.failed.is_empty(),"Sieben Tage mit allen Bewohnern")
	for row: Dictionary in rows:
		check(row.money==0 and row.goods==0,"R09 · 420 Bewohner · Tag %d %s"%[row.day,str(row.gap)])
	check(rows[0].baked==336 and rows[0].imported==96,"R09 · echte Arbeitsstunden "+str(rows[0]))
	check(rows[2].table=="11:55 · Kalte Tafel" and rows[2].baked<336,"S06 · Ersatzdienst "+str(rows[2]))
	check(rows[3].table=="11:50 · Warme Tafel","S06 · Regelbetrieb "+str(rows[3]))
	check(game.data.supply.relief==0,"R09 · Reserve trägt die reale Woche")


func _initialize() -> void:
	ownership()
	life()
	window()
	locks()
	pickup_hints()
	pocket()
	search()
	seal()
	rent()
	supply()
	bakers_lot()
	custody()
	service_locations()
	contacts()
	weekly()
	print("ALLTAG checks=%d failures=%d"%[checks,failures])
	quit(1 if failures>0 else 0)
