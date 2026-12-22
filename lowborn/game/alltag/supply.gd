extends RefCounted
## Gekochtes und gebackenes Essen kommt aus dem Warenbuch. Jede Buchung
## verändert ein bestimmtes Konto bzw. Los, niemals den gesamten Tagesvorrat.
const DAY := 1440
const IDA := "npc.baker.ida"
const ANNET := "npc.porter.annet"
const URS := "npc.miller.urs"
const JOBS := {
	URS:"B-229","npc.handwerk.103":"B-230",IDA:"B-050","npc.stadt.104":"B-049",
	"npc.haendler.064":"B-049","npc.dienst.125":"B-187",ANNET:"B-064","npc.stadt.040":"B-065"
}
const REST := {URS:5,"npc.handwerk.103":3,IDA:7,"npc.stadt.104":4,
	"npc.haendler.064":1,"npc.dienst.125":3,ANNET:7,"npc.stadt.040":5}


static func start(d: Dictionary) -> void:
	d.accounts.merge({IDA:20,"bakery":400,"outside":8000,"mill":0,"porters":0,"wood":0,
		"water":0,"council":3400,"fund":850,"households":16000,"kitchen":900,
		"waste":0,"workshop":500,"customs":0,"staff":0,"emergency":0})
	d.supply = {"stock":{"grain":0,"reserve":280,"flour":0,"bran":0,"ash":0,
		"water":0,"wood":0,"fresh":432,"old":0,"bread_reserve":842,"soup":421,
		"beans":600,"fish":242,"loads":2,"fodder":0,"cleaning":0,"waste":0,
		"meal":0,"coal":0,"iron":0,"tool":1,"cloth":0,"scraps":0,"court":5,
		"bag":0,"annets":0,"worn":0,"parcel":0,"export":0},
		"log":[],"close":[],"stock_open":{},"changes":{},"money_open":{},"debits":{},
		"order":0,"relief":0,"debts":0,"missing":0,"held":0,"ship":true,
		"transport":"","table":"","minutes":{},"baked":0,"imported":0,"sold":0,
		"history":[],"day":1,"width":0,"short":false,"diversion":false}
	_open(d)


static func _open(d: Dictionary) -> void:
	var e: Dictionary = d.supply
	e.stock_open = e.stock.duplicate()
	e.money_open = d.accounts.duplicate()
	e.money_open.player = d.cash
	e.changes = {}
	e.debits = {}
	e.minutes = {}
	e.held = 0
	e.baked = 0
	e.imported = 0
	e.sold = 0
	e.table = ""
	e.transport = ""
	e.diversion = false
	e.short = false


static func _record(e: Dictionary,why: String,source: String,to: String,n: int) -> void:
	e.order += 1
	e.log.append([e.order,why,source,to,n])
	if e.log.size()>40:
		e.log.pop_front()


static func note(e: Dictionary,s: String) -> void:
	e.history.append("Tag %d · %s"%[e.day,s])
	if e.history.size()>14:
		e.history.pop_front()


static func goods(e: Dictionary,key: String,n: int,why: String) -> bool:
	if int(e.stock.get(key,0))+n<0:
		return false
	e.stock[key] = int(e.stock.get(key,0))+n
	e.changes[key] = int(e.changes.get(key,0))+n
	_record(e,why,key if n<0 else why,why if n<0 else key,absi(n))
	return true


static func movement(e: Dictionary,source: String,to: String,n: int,why: String) -> void:
	e.debits[source] = int(e.debits.get(source,0))-n
	e.debits[to] = int(e.debits.get(to,0))+n
	_record(e,why,source,to,n)


static func pay(d: Dictionary,source: String,to: String,n: int,why: String) -> bool:
	if n<0 or int(d.accounts[source])<n:
		return false
	d.accounts[source] -= n
	d.accounts[to] += n
	movement(d.supply,source,to,n,why)
	return true


static func _close(d: Dictionary) -> void:
	var e: Dictionary = d.supply
	var diff := 0
	var money := 0
	var gap := {}
	for k: String in e.stock:
		var count := int(e.stock[k])-int(e.stock_open.get(k,0))-int(e.changes.get(k,0))
		if count!=0 or int(e.stock[k])<0:
			gap[k] = count
			diff += absi(count)+1
	for k: String in d.accounts:
		var count := int(d.accounts[k])-int(e.money_open.get(k,0))-int(e.debits.get(k,0))
		if count!=0 or int(d.accounts[k])<0:
			gap[k] = count
			money += absi(count)+1
	var player := int(d.cash)-int(e.money_open.player)-int(e.debits.get("player",0))
	if player!=0:
		gap.player = player
		money += absi(player)
	e.close.append({"day":e.day,"goods":diff,"money":money,"gap":gap,"baked":e.baked,
		"imported":e.imported,"hours":e.minutes.duplicate(),"sold":e.sold,"table":e.table,
		"transport":e.transport,"diversion":e.diversion,"reserve":e.stock.bread_reserve})
	if e.close.size()>7:
		e.close.pop_front()
	e.day += 1
	_open(d)


static func _present(ctx: Dictionary,id: String,house: String) -> bool:
	if ctx.get("away",{}).has(id):
		return false
	var city: Variant = ctx.get("life")
	if city==null or not city.residents.has(id):
		return false
	var r: Variant = city.residents[id]
	return r.inside() and r.at==house and r.mode==0


static func _labour(ctx: Dictionary,e: Dictionary,m: int) -> void:
	var city: Variant = ctx.get("life")
	for id: String in JOBS:
		if ctx.get("away",{}).has(id):
			continue
		var work := false
		if city!=null and city.residents.has(id):
			if _present(ctx,id,JOBS[id]):
				var task: String = city.residents[id].action()
				work = task not in ["Schlaf","Frühstück","Mittag","Essen","Abendessen","Freizeit","Mahlzeit","Ruhe"]
		elif posmod(int(e.day)-1,7)+1!=int(REST[id]):
			# Dieselben Vertragszeiten als zusammengefasste Leistung im kleinen Ensemble.
			work = m>=450 and m<900
		if work:
			e.minutes[id] = int(e.minutes.get(id,0))+5


static func procure(d: Dictionary,buyer: String,planned: int,landed: int) -> void:
	var e: Dictionary = d.supply
	if landed>0 and pay(d,buyer,"outside",10*landed,"Kornladung"):
		goods(e,"grain",10*landed,"Vom Kai")
		goods(e,"reserve",2*landed,"Speicheranteil")
	if pay(d,buyer,"wood",2*planned,"Westtor · Holz"):
		goods(e,"wood",2*planned,"Holzhof")
	if pay(d,buyer,"water",planned,"Wasserträger"):
		goods(e,"water",4*planned,"Brunnen")


static func _grain(d: Dictionary,ctx: Dictionary,m: int) -> void:
	var e: Dictionary = d.supply
	var city: Variant = ctx.get("life")
	var on_duty: bool = not ctx.get("away",{}).has(ANNET) and (_present(ctx,ANNET,"B-064") or city==null or not city.residents.has(ANNET))
	match m:
		360:
			var missing: bool = not bool(e.ship) or (int(e.day)==1 and ctx.get("missing_ship",true))
			if missing:
				e.missing += 1
				e.transport = "06:00 · Kornkahn fehlt am Steg"
				note(e,e.transport)
			var n := 13 if missing else 14
			procure(d,"bakery",14,n)
			if missing and on_duty and int(e.stock.reserve)>=10:
				e.held = 10
		417:
			if int(e.held)>0 and not ctx.get("away",{}).has(ANNET) and goods(e,"reserve",-10,"Ersatz für Annet"):
				goods(e,"annets",10,"Ersatz am Steg")
				e.transport = "06:57 · Annet trägt Ersatz"
			e.held = 0
		455:
			var reached: bool = not ctx.get("away",{}).has(ANNET) and (_present(ctx,ANNET,"B-229") or city==null or not city.residents.has(ANNET))
			if reached and goods(e,"annets",-10,"Übergabe in der Mühle"):
				goods(e,"grain",10,"Annet an Urs")
				e.transport = "07:35 · Ersatz bei Urs"
				note(e,e.transport)


static func _kitchen(d: Dictionary,ctx: Dictionary,m: int) -> void:
	var e: Dictionary = d.supply
	var city: Variant = ctx.get("life")
	var trial := city==null
	var standin := posmod(int(e.day)-1,7)==2
	if m==645:
		if not ctx.get("watch",{}).get("gates",{}).get("61",not standin):
			e.diversion = true
			note(e,"Lieferpforte gesperrt · Umweg über W10")
		e.table = "Vorrat prüfen"
	if standin:
		if m==670 and (trial or _present(ctx,"npc.steward.uta","B-185")):
			e.table = "Uta übernimmt"
		if m==680 and e.table=="Uta übernimmt" and (trial or _present(ctx,"npc.dienst.116","B-185")):
			if goods(e,"court",-1,"Uta an Pera"):
				goods(e,"parcel",1,"Kalte Speisen")
				e.table = "Pera übernimmt"
		if m==715 and e.table=="Pera übernimmt" and (trial or _present(ctx,"npc.dienst.116","B-173")):
			if goods(e,"parcel",-1,"Pera beim König"):
				e.table = "11:55 · Kalte Tafel"
	else:
		if m==660 and (trial or (_present(ctx,"npc.cook.sana","B-184") and _present(ctx,"npc.page.ivo","B-184"))):
			if goods(e,"court",-1,"Sana an Ivo"):
				goods(e,"parcel",1,"Warme Speisen")
				e.table = "Ivo übernimmt"
		if m==710 and e.table=="Ivo übernimmt" and (trial or _present(ctx,"npc.page.ivo","B-173")):
			if goods(e,"parcel",-1,"Ivo beim König"):
				e.table = "11:50 · Warme Tafel"
	if m==720:
		if not e.table.begins_with("11:"):
			e.table = "Tafel verspätet"
		note(e,e.table)


static func batches(d: Dictionary,buyer: String,capacity: int) -> int:
	var e: Dictionary = d.supply
	var s: Dictionary = e.stock
	var lots := capacity
	lots = mini(lots,mini(floori(float(s.grain)/10.0),mini(floori(float(s.water)/4.0),floori(float(s.wood)/2.0))))
	lots = mini(lots,floori(float(d.accounts[buyer])/6.0))
	if int(s.waste)>120:
		lots = mini(lots,6)
	if lots>0:
		pay(d,buyer,"mill",2*lots,"Mahlgänge")
		pay(d,buyer,"porters",3*lots,"Karren und Lasten")
		pay(d,buyer,"council",lots,"Standabgabe")
		goods(e,"grain",-lots*10,"Mühle")
		goods(e,"flour",lots*8,"Mühle")
		goods(e,"bran",lots*2,"Mühle")
		goods(e,"flour",-lots*8,"Ofen")
		goods(e,"water",-lots*4,"Ofen")
		goods(e,"wood",-lots*2,"Ofen")
		goods(e,"ash",lots,"Ofen")
		goods(e,"fresh",lots*24,"Backhäuser und Hof")
		e.baked = lots*24
	return lots


static func _bake(d: Dictionary) -> void:
	var e: Dictionary = d.supply
	var s: Dictionary = e.stock
	var labour: Dictionary = e.minutes
	var mill := int(labour.get(URS,0))+int(labour.get("npc.handwerk.103",0))
	var ovens := mini(6,floori(float(labour.get(IDA,0))/50.0))
	ovens += mini(6,floori(float(labour.get("npc.stadt.104",0)+labour.get("npc.haendler.064",0))/50.0))
	ovens += mini(2,floori(float(labour.get("npc.dienst.125",0))/50.0))
	batches(d,"bakery",mini(ovens,2*floori(mill/40.0)))
	if pay(d,"bakery","outside",96,"Westtor · vier Lose"):
		goods(e,"fresh",96,"Westtor")
		e.imported = 96
	if int(s.fresh)<421:
		e.short = true
		note(e,"Weniger Brot · %d Reserveportionen"%s.bread_reserve)
	if pay(d,"kitchen","outside",75,"Bohnen vom Südtor"):
		goods(e,"beans",300,"Südtor")
	if int(labour.get("npc.stadt.040",0))>=120 and pay(d,"kitchen","outside",40,"Fisch B-065"):
		goods(e,"fish",121,"Fischkai")
	var pots := mini(300,int(s.beans))
	var fish := mini(121,int(s.fish))
	goods(e,"beans",-pots,"Suppenhaus")
	goods(e,"fish",-fish,"Suppenhaus")
	goods(e,"soup",pots+fish,"Zweite Mahlzeit")
	if int(s.court)<5 and int(s.soup)>1 and pay(d,"council","kitchen",3,"Hoflieferung"):
		goods(e,"soup",-1,"Hoflieferung")
		goods(e,"court",1,"Hofvorrat")
	if int(s.loads)<2 and int(s.beans)>0:
		goods(e,"beans",-1,"Lastenhof")
		goods(e,"loads",1,"Lastenhof")


static func _bread(e: Dictionary,n: int) -> int:
	var left := n
	for key: String in ["old","fresh","bread_reserve"]:
		var portions := mini(int(e.stock[key]),left)
		if portions>0:
			goods(e,key,-portions,"Brot an Haushalte")
			left -= portions
	return n-left


static func distribute(d: Dictionary,baker: String,quantity: int,lots: int) -> int:
	var e: Dictionary = d.supply
	var served := _bread(e,quantity)
	var self_use := mini(2*lots,served)
	var fund := mini(4*lots,served-self_use)
	var sales := served-self_use-fund
	if not pay(d,"households",baker,sales*2,"Brotstand"):
		if not pay(d,"council",baker,sales*2,"Stiftung · Ratshilfe"):
			e.debts += sales*2
	if not pay(d,"fund",baker,fund,"Ausgabe"):
		e.debts += fund
	pay(d,"council","fund",fund,"Stiftungszuschuss")
	e.sold = sales
	return served


static func _feed(d: Dictionary) -> void:
	var e: Dictionary = d.supply
	var served := distribute(d,"bakery",420,14)
	var meals := mini(int(e.stock.soup),420)
	goods(e,"soup",-meals,"Zweite Mahlzeit")
	goods(e,"meal",meals+served,"Verzehr der Haushalte")
	pay(d,"households","kitchen",meals,"Zweite Mahlzeit")
	if int(e.stock.bread_reserve)<421:
		if pay(d,"council","outside",421,"Südtor · Ersatzauftrag"):
			goods(e,"bread_reserve",421,"Südtor · Ersatzwagen")
			note(e,"Ersatzwagen durch das Südtor")
	if served+meals<840:
		_relief(d,840-served-meals)
		goods(e,"soup",-(840-served-meals),"Notausgabe")


static func _relief(d: Dictionary,n: int) -> void:
	var e: Dictionary = d.supply
	e.relief += n
	e.debts += n
	goods(e,"soup",n,"Nothilfe über das Westtor")
	note(e,"Nothilfe Westtor · %d Rationen auf Ratsschuld"%n)


static func aid(d: Dictionary) -> String:
	var e: Dictionary = d.supply
	if int(e.stock.soup)==0:
		_relief(d,1)
		goods(e,"soup",-1,"Notausgabe vor Ort")
		return "Nothilfe vom Westtor · auf Ratsschuld"
	goods(e,"soup",-1,"Essen vor Ort")
	if not pay(d,"fund","kitchen",1,"Suppenhaus"):
		e.debts += 1
		return "Schale auf Ratsschuld · vor Ort gegessen"
	return "Schale gegessen · die Stiftung zahlt"


static func _industry(d: Dictionary) -> void:
	var e: Dictionary = d.supply
	var s: Dictionary = e.stock
	if pay(d,"workshop","outside",12,"Eisen, Kohle und Tuch über den Zoll"):
		goods(e,"iron",1,"Schmiede")
		goods(e,"coal",2,"Kohlenstube")
		goods(e,"cloth",1,"Tuchspeicher")
		pay(d,"workshop","customs",1,"Zoll")
	if int(s.tool)>0:
		goods(e,"tool",-1,"Abnutzung")
		goods(e,"worn",1,"Altmetall zu Mira")
	if int(s.iron)>=1 and int(s.coal)>=2 and pay(d,"workshop","staff",2,"Schmiedelohn"):
		goods(e,"iron",-1,"Ersatzwerkzeug")
		goods(e,"coal",-2,"Ersatzwerkzeug")
		goods(e,"tool",1,"Ersatzwerkzeug")
	if int(s.cloth)>0 and pay(d,"council","workshop",16,"Schneiderei · Hof und Rabenau"):
		goods(e,"cloth",-1,"B-053 an B-080")
		goods(e,"scraps",1,"Flickstube")
		goods(e,"export",1,"Gewand zum Hof")
	if int(s.old)>0:
		goods(e,"waste",int(s.old),"Verderb")
		goods(e,"old",-int(s.old),"Verderb")
	goods(e,"old",int(s.fresh),"Brot von gestern")
	goods(e,"fresh",-int(s.fresh),"Tageswechsel")
	if pay(d,"bakery","waste",3,"Abfuhr"):
		goods(e,"fodder",int(s.bran),"Stall")
		goods(e,"bran",-int(s.bran),"Stall")
		goods(e,"cleaning",int(s.ash),"Wäsche")
		goods(e,"ash",-int(s.ash),"Wäsche")
		goods(e,"waste",-int(s.waste),"Südtor")
	for id: String in ["mill","porters","wood","water","waste","staff"]:
		pay(d,id,"households",int(d.accounts[id]),"Lohn an Haushalte")
	for id: String in ["bakery","kitchen"]:
		pay(d,id,"households",maxi(0,int(d.accounts[id])-500),"Arbeit und Entnahmen")


static func advance(d: Dictionary,ctx: Dictionary) -> void:
	var m := int(d.time)%DAY
	var e: Dictionary = d.supply
	if m%5==0 and m>=270 and m<=990:
		_labour(ctx,e,m)
	if m in [360,417,455]:
		_grain(d,ctx,m)
	if m in [645,660,670,680,710,715,720]:
		_kitchen(d,ctx,m)
	match m:
		750: _feed(d)
		1000: _bake(d)
		1439:
			_industry(d)
			_close(d)
