extends "res://tests/rpg_wirtschaft.gd"
## R13 und die Bilanzprofile aus QUALITY. Für P50 mit -- --jahr starten.
## Vorgegebene Standorte isolieren die Ökonomie. Der Stadtlauf prüft Wege und Uhr separat.
const SHORT := ["Arm","Arbeit","Kleiner Griff","Oberschicht","Haft"]
const LONG := ["Tagelohn","Karriere","Handel","Diebstahl","Mischweg","Sparer","Verschwender","Rundkauf","Passiv","Armut"]
const PEOPLE := [Game.LENZ,Game.RIKA,Game.TILO,Game.FENNA,Game.HANNO,Game.IDA]
const Watch := preload("res://game/wache/wache.gd")
const Life := Watch.Life
const Atlas := Life.Book.Atlas
var atlas: Atlas
var book: Life.Book
var watch: Watch
var city: Life


func _custody(g: Game,now: int) -> int:
	# Derselbe Eingang am Ratsberg wie S04. Die Frist setzt das Gericht.
	if not city:
		var walker := Life.Walk.new(atlas)
		walker.minute = now
		city = Life.new(walker,book,420,now)
	else:
		city.jump(now-city.walker.minute)
	var c := at(now,"")
	c.merge({"life":city,"tick":now*4,"pos":atlas.points["41"],"to":"","gate":"","coords":{},
		"rooms":{},"cover":"","lit":false,"blocked":false,"daily":g.data})
	g.advance(c)
	if not watch:
		watch = Watch.new()
		watch.start(c)
	else:
		watch.advance(c)
	var releases := int(watch.data.releases)
	watch.crime({"kind":"entry","owner":Life.LENZ,"noise":1},c)
	watch.act("watch.give",c)
	check(g.data.jail,"R13 · Geleit um %d"%now)
	c.pos = atlas.doors["B-163.front"].landing
	for tick: int in range(now+1,now+420):
		if not g.data.jail:
			break
		city.jump(1)
		c.time = tick
		c.tick = city.tick
		watch.advance(c)
		g.advance(c)
	check(not g.data.jail and watch.data.releases==releases+1,"R13 · Entlassung um %d"%c.time)
	return int(g.data.time)-now


func _snatch(g: Game,id: String,now: int) -> int:
	var c := at(now,"B-054","b054.saal",id)
	var before := int(g.data.cash)
	if ready(g,"pocket/cash/"+id,c):
		perform(g,"pocket/cash/"+id,c)
		perform(g,"confirm",c)
	return int(g.data.cash)-before


func _job(g: Game,now: int) -> int:
	var c := at(now,"B-005")
	if g.data.thirst>=85:
		var water := at(now-5,"B-005")
		water.well = true
		check(not ready(g,"work",water),"R13 · Durst sperrt Last")
		perform(g,"drink",water)
	if not ready(g,"work",c):
		return 0
	var before := int(g.data.cash)
	perform(g,"work",c)
	perform(g,"deliver",at(now+40,"B-002"))
	return int(g.data.cash)-before


func _sell(g: Game,id: String,person: String,c: Dictionary) -> int:
	var offer := "offer/"+person+"/"+id
	var before := int(g.data.cash)
	if ready(g,offer,c):
		perform(g,offer,c)
		if not g.data.job.is_empty():
			perform(g,"confirm",c)
	return int(g.data.cash)-before


func _meal_at(g: Game,now: int,buy: bool) -> int:
	var c := at(now,"B-039")
	if buy and ready(g,"bread",c):
		perform(g,"bread",c)
		perform(g,"eat",c)
	else:
		c = at(now,"B-002")
		perform(g,"soup",c)
	perform(g,"drink",at(now+20,"B-002"))
	return int(g.data.time)-now


func _report(g: Game,label: String,day: int,stats: Dictionary) -> void:
	var assets := int(g.data.cash)
	for id: String in g._held("player"):
		if g._item(id).owner=="player":
			assets += int(g._item(id).value)
	var e: Dictionary = g.data.supply
	print("BILANZ ",label," Tag=",day," K=",g.data.cash," Vermögen=",assets,
		" Schulden=",e.debts," Hilfe=",e.relief," Vorrat=",e.stock.bread_reserve,
		" Haushalt=",g.data.accounts.households," Rat=",g.data.accounts.council,
		" Tuchangebot=",g._quote(Game.FENNA,Game.COAT)," Übungsziele=",g.data.skills.pocket.size(),
		" Lasten=",e.finance.loads," Briefe=",e.finance.letters," ",JSON.stringify(stats))


func _game(profile: String,variant: int,days: int) -> void:
	watch = null
	city = null
	var label := "%s/%d"%[profile,variant]
	var began_ms := Time.get_ticks_msec()
	var g := setup(at(0,"B-001"))
	var opening := money(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = 39001+variant
	var stats := {"Lohn":0,"Kosten":0,"Beute":0,"Haft":0,"Haftminuten":0,"Brot":0,"Suppe":0,
		"Miete_ab":-1,"Hauskauf_ab":-1,"Fehlende_Last":0,"Verkäufe":0,"Ruhe":0,"Werkstatt":0,"Ausfälle":0,
		"Brot_fehlt":0,"Lebenshaltung":0,"Verkaufserlös":0,"Laufzeit_ms":0}
	for day: int in range(days):
		var t := day*DAY
		var cash := int(g.data.cash)
		var loss := int(g.data.sum_fines)
		var wage := 0
		var loot := 0
		var proceeds := 0
		var jail := 0
		var meals := int(stats.Brot)+int(stats.Suppe)
		var rest := int(stats.Ruhe)
		var began := t+420
		if day==0 and variant==1:
			began = t+650
		var start := at(began,"B-005")
		if day==0 and variant==2:
			g.data.supply.ship = false
			start.away = {Game.ANNET:true}
		elif day==1:
			g.data.supply.ship = true
		g.advance(start)
		if day==0 and variant==2:
			check(g.data.supply.missing==1 and g.data.supply.stock.annets==0,label+" · Ausfall")
		var option := ready(g,"work",start)
		if profile!="Passiv":
			if profile=="Haft" and day in [0,2,5]:
				jail = _custody(g,maxi(began,t+545))
				stats.Haft += 1
				stats.Haftminuten += jail
			if profile in ["Kleiner Griff","Diebstahl","Mischweg"]:
				loot += _snatch(g,PEOPLE[rng.randi_range(0,PEOPLE.size()-1)],began+2)
			if profile=="Oberschicht":
				if day==0:
					var room := at(began+5,"B-138","b138.siegel")
					perform(g,"search/"+Game.SEAL,room)
					perform(g,"confirm",room)
				else:
					loot += _snatch(g,Game.HEDWIG,began+5)
			if profile in ["Arbeit","Tagelohn","Karriere","Handel","Mischweg","Sparer","Verschwender","Rundkauf"] or (profile=="Arm" and day==6):
				wage += _job(g,began+10)
				if wage==0:
					stats.Fehlende_Last += 1
			if profile=="Handel" and int(g.data.time)<=t+480:
				g.advance(at(t+480,"B-078","",Game.HANNO))
			if profile in ["Karriere","Sparer"] and began<t+510:
				var port := at(t+530,"B-064")
				if ready(g,"courier",port):
					perform(g,"courier",port)
					perform(g,"report",at(t+655,"B-184","b184.stube"))
					wage += 3
			var first := maxi(t+705,int(g.data.time)+5)
			var buy := profile in ["Arbeit","Mischweg","Verschwender"] and int(g.data.cash)>=2
			if first<t+850:
				var price := int(g.data.cash)
				_meal_at(g,first,buy)
				if price>int(g.data.cash):
					check(price-int(g.data.cash)==2,label+" · Brotpreis")
					stats.Lebenshaltung += price-int(g.data.cash)
					stats.Brot += 1
				else:
					stats.Suppe += 1
					if buy:
						stats.Brot_fehlt += 1
			else:
				perform(g,"drink",at(first,"B-002"))
			if profile=="Oberschicht" and day==0:
				loot += _sell(g,Game.SEAL,Game.OTTO,at(t+930,"B-071","",Game.OTTO))
			if profile=="Handel":
				var shop := at(t+800,"B-078","",Game.HANNO)
				if ready(g,"loan",shop):
					perform(g,"loan",shop)
					perform(g,"forge",at(t+835,"B-078","b078.werk",Game.HANNO))
					wage += 4
					stats.Werkstatt += 1
			if profile=="Rundkauf":
				var shop := at(t+815,"B-078","",Game.HANNO)
				if ready(g,"buy",shop):
					var value := int(g.data.cash)
					perform(g,"buy",shop)
					var sold := _sell(g,Game.IRON,Game.FENNA,at(t+987,"B-017","",Game.FENNA))
					check(sold==4 and g.data.cash<value,"Rundkauf · kein Gewinn")
					stats.Verkäufe += 1
					proceeds += sold
					check(not ready(g,"offer/"+Game.FENNA+"/"+Game.IRON,at(t+995,"B-017","",Game.FENNA)),
						"Rundkauf · Stück nicht ein zweites Mal anbieten")
			if profile in ["Karriere","Verschwender","Handel"] and int(g.data.rent)<=t+1300 and int(g.data.cash)>=12:
				perform(g,"rent",at(t+1045,Game.ROOMS))
				stats.Lebenshaltung += 12
				if stats.Miete_ab<0:
					stats.Miete_ab = day+1
			if profile=="Verschwender" and int(g.data.cash)>=2:
				perform(g,"inn",at(t+1070,"B-054"))
				stats.Lebenshaltung += 2
			var last := maxi(t+1200,int(g.data.next_meal))
			_meal_at(g,last,false)
			stats.Suppe += 1
			perform(g,"sleep",at(maxi(t+1260,last+30),"B-001","b001.boden"))
			stats.Ruhe += 480
		else:
			g.advance(at(t+DAY,"B-001"))
		var diff := int(g.data.cash)-cash
		stats.Kosten += wage+loot+proceeds-diff
		stats.Verkaufserlös += proceeds
		stats.Beute += loot
		stats.Lohn += wage
		var close: Dictionary = g.data.supply.close.back()
		if int(close.goods)!=0 or int(close.money)!=0 or money(g)!=opening:
			check(false,label+" Tag %d · Bilanz %s"%[day+1,str(close.gap)])
			return
		if int(g.data.supply.debts)>0 or int(g.data.supply.relief)>0:
			stats.Ausfälle += 1
		if days==7:
			print("R13 ",label," Tag=",day+1," Beginn=",began," Ende=",g.data.time," Netto=",diff,
				" Mahlzeiten=",int(stats.Brot)+int(stats.Suppe)-meals," Ruhe=",int(stats.Ruhe)-rest," Haft=",jail,
				" Einzug=",int(g.data.sum_fines)-loss," Alternative=",("Last" if option else "Wasser"),
				" Ausweg=",("B-002" if g.exhausted() else "B-005 ab 06:00"))
		if day+1 in [7,30,100,365]:
			stats.Laufzeit_ms = Time.get_ticks_msec()-began_ms
			_report(g,label,day+1,stats)
			g = restored(g,at(g.data.time,"B-001"))
	check(int(stats.Ausfälle)==0 and int(stats.Fehlende_Last)==0,label+" · Versorgung")
	if profile=="Haft":
		check(stats.Haft==3 and int(stats.Haftminuten)>0,label+" · wiederholte Haft")
	if profile=="Armut":
		check(g.data.cash==0 and not g.exhausted(),label+" · kein Ausschluss von Arbeit")


func _initialize() -> void:
	atlas = load(Atlas.FILE)
	book = load(Life.Book.FILE)
	if not atlas.prepare() or not book.prepare(atlas):
		quit(1)
		return
	for profile: String in SHORT:
		for variant: int in range(3):
			_game(profile,variant,7)
	print("R13 ENDE Fehler ",failures," / ",checks)
	if "--jahr" in OS.get_cmdline_user_args():
		for profile: String in LONG:
			for variant: int in [0,2]:
				_game(profile,variant,365)
		print("P50 WIRTSCHAFT ENDE Fehler ",failures," / ",checks)
	quit(1 if failures>0 else 0)
