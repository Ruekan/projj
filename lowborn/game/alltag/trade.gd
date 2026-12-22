extends "res://game/alltag/stock.gd"
## Angebot, Zustimmung und Übergabe prüfen denselben Träger, Preis und Handelspartner.

const BUYERS := {
	FENNA:["Fenna","B-017",960,1260], MIRA:["Mira","B-019",480,1080],
	OTTO:["Otto","B-071",480,1080], OSWIN:["Oswin","B-074",480,1080]
}
const SALES := {IRON:4,COAT:5,"cloth.02":7,RING:14,"brooch.01":4,"spoon.01":2}
const BAKERIES := ["B-032","B-039","B-046","B-049","B-050","B-202","B-210"]
const LODGING := ["B-001","B-003","B-054",ROOMS]


func _available(ctx: Dictionary,id: String) -> bool:
	if id==MIRA and not data.introduced:
		return false
	var place: Array = BUYERS[id]
	var minute := int(data.time)%DAY
	return minute>=int(place[2]) and minute<int(place[3]) and _contact(ctx,id,place[1])


func _knows(person: String,id: String) -> bool:
	return int(data.notices.get(person,{}).get(id,2147483647))<=int(data.time)


func _demand(person: String,id: String) -> int:
	var item := _item(id)
	for other: String in _held(person):
		if other!=id and _item(other).name==item.name:
			return -1
	if int(data.supply.stock.tool)==0 and int(item.value)>=9:
		return 1
	return 0


func _ordinary(person: String,id: String) -> int:
	var item := _item(id)
	if not id.begins_with("find.") or person not in [FENNA,OTTO,MIRA]:
		return 0
	if person==OTTO and item.stolen:
		return 0
	if person==MIRA and int(item.value)<8:
		return 0
	var condition := clampi(int(item.get("condition",100)),0,100)
	var basis := int(item.value)*condition
	var percent := 70+10*_demand(person,id)
	if item.stolen:
		percent -= 20
	if person==MIRA:
		percent += 5
	if int(data.contacts.get(person,0))>=2:
		percent += 5
	var offer := floori(basis*percent/10000.0)
	return mini(offer,int(data.accounts[person]))


func _quote(person: String,id: String) -> int:
	if person==MIRA and not data.introduced:
		return 0
	if _item(id).loan or not _item(id).group.is_empty() or _item(id).value<=0:
		return 0
	if _knows(person,id):
		return 0
	if id.begins_with("find."):
		return _ordinary(person,id)
	if id.begins_with("brooch.") and id!="brooch.01":
		if person==FENNA:
			return mini(4,int(data.accounts[person]))
		if person==MIRA:
			return mini(2,int(data.accounts[person]))
		return 0
	match person:
		FENNA:
			return int(SALES.get(id,0))
		MIRA:
			if id==SEAL:
				return 12
			if id==IRON or id==RING or id=="goblet.01" or id=="brooch.01":
				return maxi(2,floori(float(_item(id).value)/3.0))
		OTTO:
			if id==SEAL:
				return 20
			if not _item(id).stolen:
				return int(SALES.get(id,0))
		OSWIN:
			if id==RING and not _item(id).stolen:
				return 16
	return 0


func _offer(person: String,id: String) -> Dictionary:
	var price := _quote(person,id)
	var trader: String = BUYERS[person][0]
	if int(data.accounts[person])==0 and not _knows(person,id):
		return _deny(trader+" hat kein Bargeld. Die Ware bleibt bei dir.")
	if price<=0:
		if _knows(person,id) or (person==OSWIN and id==SEAL):
			data.contacts[person] = -1
			var why := "Wappen und Kerbe stimmen mit dem Aushang überein." if _knows(person,id) else "Haus Rabenau · wo ist die Vollmacht?"
			var rejection := _result(trader+" lehnt ab. "+why,1)
			rejection.crime = _crime("offer",id,person,2)
			_receipt(trader+" · Angebot abgewiesen",0,id)
			return rejection
		return _deny(trader+" kauft diese Ware nicht.")
	if int(data.accounts[person])<price:
		return _deny("%s hat nur %d K · du behältst das Stück"%[trader,data.accounts[person]])
	_reserve(id,{"type":"sale","trader":person,"price":price})
	var detail := ""
	if id.begins_with("find."):
		var item := _item(id)
		var demand: String = ["gering","mittel","hoch"][_demand(person,id)+1]
		detail = "Grundwert %d · %d %% · Bedarf %s · %s · Kasse %d K · "%[
			item.value,item.get("condition",100),demand,"fremd" if item.stolen else "eigen",data.accounts[person]]
	return _result("%s bietet %d K · "%[trader,price]+detail+"Übergabe bestätigen?")


func _sale(ctx: Dictionary) -> Dictionary:
	var job: Dictionary = data.job
	var person: String = job.trader
	var id: String = job.item
	var trader: String = BUYERS[person][0]
	if not _available(ctx,person) or not _carried(id) or _item(id).reserved!=job.serial:
		return _stop("Übergabe nicht mehr möglich")
	var price := _quote(person,id)
	if price<=0 or price!=job.price or int(data.accounts[person])<price:
		return _stop("Angebot überholt · Ware bleibt bei dir")
	_release()
	_move(id,person)
	_item(id).sold = data.time
	_item(id).paid = price
	if not _item(id).stolen:
		_item(id).owner = person
	_charge(person,-price,trader+" · Ankauf",id)
	data.contacts[person] = int(data.contacts.get(person,0))+1
	return _result("%s übernimmt %s · +%d K · Beleg %d"%[trader,_item(id).name,price,data.serial],1)


func _collect() -> void:
	for id: String in _held(FENNA):
		var obj := _item(id)
		if int(obj.get("sold",-1))<0 or int(obj.sold)>=int(data.time)-360:
			continue
		var amount := mini(18-int(data.accounts[FENNA]),int(obj.paid))
		if amount<=0 or int(data.accounts.caravan)<amount:
			continue
		_move(id,"caravan")
		Supply.pay(data,"caravan",FENNA,amount,"Abholung")
		_receipt("Abholung aus Fennas Fach",0,id)


func _free_food(house: String) -> bool:
	return house=="B-002" or house=="B-003"


func delivery() -> String:
	if _carried("pass.court"):
		return "B-184"
	return "B-002" if _carried(CARGO) else ""


func _bed(ctx: Dictionary) -> bool:
	if not ctx.inside:
		return false
	var house: String = ctx.house
	match house:
		"B-001":
			return ctx.room=="b001.boden"
		"B-054":
			return ctx.room=="b054.gast" and int(data.guest)>int(data.time)
		ROOMS:
			return ctx.room=="b109.oben" and int(data.rent)>int(data.time)
		"B-003":
			return ctx.room=="b003.werk"
	return false


func _bed_limit(ctx: Dictionary,minutes: int) -> String:
	if ctx.house=="B-054" and int(data.time)+minutes>=int(data.guest):
		return "Das Gästebett ist nicht mehr so lange bezahlt"
	if ctx.house==ROOMS and int(data.time)+minutes>=int(data.rent):
		return "Verlängere zuerst deine Miete"
	return ""


func _stash(ctx: Dictionary) -> String:
	if not ctx.inside or not ctx.desk:
		return ""
	if ctx.house=="B-001" and ctx.room in ["b001.fach","b001.boden"]:
		return "straw"
	if ctx.house==ROOMS and ctx.room in ["b109.stube","b109.oben"] and int(data.rent)>int(data.time):
		return "chest"
	return ""


func _shop_actions(ctx: Dictionary,list: Array) -> void:
	var house: String = ctx.house
	var hour := int(data.time)%DAY
	var opened := hour>=480 and hour<1080
	var inside: bool = ctx.inside
	var front := _front(ctx)
	var counter: bool = front or (inside and ctx.room=="b"+house.right(3)+".stube")
	var carrying := _held("player")
	if _carried(BREAD):
		_option(list,"eat","Brot essen","5 Min · eine Portion aus deiner Tasche")
	if _carried(SOLES):
		_option(list,"wear","Alte Schuhe anziehen" if soft() else "Weiche Sohlen anlegen","1 Min · hörbar auf Stein")
	var water: bool = inside and ((ctx.get("feature","")=="Krug" and ctx.desk) or ctx.room=="b054.saal" or (counter and house in ["B-001","B-005","B-064","B-109","B-184","B-229"]))
	if ctx.get("well",false) or water or (counter and _free_food(house)):
		_option(list,"drink","Wasser trinken","Kostenlos · 1 Min")
	if _free_food(house) and counter:
		var reason := "Nächste Schale in %d Min"%(int(data.next_meal)-int(data.time)) if int(data.next_meal)>int(data.time) else ""
		var serving := "Stiftung · hier essen · 12 Min"
		if _substitute(ctx):
			serving = "Luz fehlt · Vertretung in B-002 · 18 Min oder B-003"
		if int(data.supply.stock.soup)==0:
			serving = "Vorrat leer · Westtor auf Ratsschuld · vor Ort essen"
		_option(list,"soup","Schale vom Ausgabetisch nehmen",serving,reason)
	if _bed(ctx):
		_option(list,"rest","Zwei Stunden ausruhen","Deine Sachen bleiben bei dir",_bed_limit(ctx,120))
		_option(list,"sleep","Acht Stunden schlafen","Hunger und Durst bleiben bestehen",_bed_limit(ctx,480))
	if house=="B-054" and (front or ctx.room=="b054.saal") and int(data.guest)<=int(data.time):
		_option(list,"inn","Gästebett nehmen · 2 K","Für die nächsten zwölf Stunden",_check_funds(2))
	if house==ROOMS and counter:
		_option(list,"rent","Stube für sieben Tage · 12 K","Eigenes Fach · Beleg bei Auszug",_check_funds(12))
		for id: String in _held("claim"):
			if _can_store(id):
				_option(list,"claim/"+id,"Gegen Beleg abholen · "+_item(id).name,"Aus deiner früheren Mietstube",_capacity(id))
	var stash := _stash(ctx)
	if not stash.is_empty():
		for id: String in carrying:
			if _can_store(id):
				_option(list,"store/"+id,"Verstecken · "+_item(id).name,"1 Min · Herkunft bleibt erhalten")
		for id: String in _held(stash):
			if _can_store(id):
				_option(list,"fetch/"+id,"Herausnehmen · "+_item(id).name,"1 Min · %d Last"%_item(id).weight,_capacity(id))
	if front and house in ["B-005","B-064"] and _item(CARGO).holder=="B-005" and int(data.workday)!=floori(float(data.time)/DAY):
		var work_reason := _capacity(CARGO)
		if exhausted():
			work_reason = "Erschöpft · erst essen, trinken oder ruhen"
		elif hour<360 or hour>=960:
			work_reason = "Aufträge von 6 bis 16 Uhr"
		elif int(data.accounts.freight)<3:
			work_reason = "Lastenkasse leer · Abrechnung um 16:40 · Ausgabe B-002"
		elif int(data.supply.stock.loads)<1:
			work_reason = "Kein Sack · Lieferung ab 16:40 · Ausgabe B-002"
		_option(list,"work","Lastenzettel · nach B-002","3 Min · vor 18 Uhr am Eingang abgeben · 3 K · beide Hände voll",work_reason)
	if _carried(CARGO) and (front or (ctx.room=="b002.stube" and ctx.desk)) and house in ["B-002","B-005","B-064"]:
		if house=="B-002":
			_option(list,"deliver","Last am markierten Platz ablegen · 3 K","Lohn aus dem hinterlegten Beutel · 5 Min")
		else:
			_option(list,"unload","Auftrag zurückgeben","Ohne Lohn · 2 Min")
	if house=="B-064" and front and hour>=450 and hour<630 and int(data.court_until)<=int(data.time):
		if int(data.court_day)!=floori(float(data.time)/DAY):
			var reason := "" if int(data.accounts.court)>=3 else "Botengeld fehlt · Küchenetat ab 16:40 · Lasten in B-005"
			if int(data.supply.stock.court)==0:
				reason = "Hofvorrat leer · nächste Lieferung ab 16:40"
			_option(list,"courier","Lieferbrief zur Hofküche","Vor 12 Uhr in B-184 abgeben · 3 K · Brief gilt am Hoftor",reason)
	if house=="B-184" and inside and ctx.room=="b184.stube" and _carried("pass.court") and int(data.time)<int(data.court_until):
		_option(list,"report","Lieferbrief abgeben","3 K · Recht auf Rückweg")
	if opened and ((house in BAKERIES and counter) or ctx.get("stall",false)):
		var reason := _check_funds(2)
		if int(data.supply.stock.fresh)+int(data.supply.stock.old)==0:
			reason = "Stand leer · Lieferung ab 16:40 · Suppe in B-002"
		elif reason.is_empty():
			reason = _capacity(BREAD)
		_option(list,"bread","Brot kaufen · 2 K","Eine Portion · 1 Last · danach mit Leertaste essen",reason)
	if opened and counter and house in ["B-006","B-080"] and _item(SOLES).holder=="shop":
		_option(list,"shoes","Weiche Sohlen kaufen · 6 K","Dämpfen leichte Schritte",_check_funds(6))
	if house=="B-078":
		var smith := opened and _contact(ctx,HANNO,"B-078")
		if smith and _item(IRON).holder=="B-078":
			var room := _capacity(IRON)
			if exhausted():
				room = "Erschöpft · erst essen, trinken oder ruhen"
			_option(list,"buy","Eisenbarren kaufen · 8 K","Beide Hände · 5 Last",room if not room.is_empty() else _check_funds(8))
			_option(list,"loan","Barren zum Amboss tragen","In die Werkstatt · am Amboss mit Leertaste ablegen · 4 K","Kasse leer" if int(data.accounts[HANNO])<4 else room)
		if smith and (_item(KIT).holder=="shop" or (_carried(KIT) and int(data.uses)==0)):
			var room := _capacity(KIT) if not _carried(KIT) else ""
			_option(list,"kit","Werkzeug kaufen · 8 K","Zwölf Versuche am Schloss",room if not room.is_empty() else _check_funds(8))
		if _carried(IRON) and _item(IRON).owner==HANNO and (front or ctx.room in ["b078.laden","b078.werk","b078.lager"]):
			_option(list,"return","Barren zurückgeben","Auch nach Feierabend · 1 Min")
			if _item(IRON).loan and ctx.room=="b078.werk" and ctx.desk:
				_option(list,"forge","Am Amboss ablegen · 4 K","Lohn gegen Abnahme", "" if int(data.accounts[HANNO])>=4 else "Kasse leer")
	if _carried(IRON) and _item(IRON).loan:
		_option(list,"keep","Barren unterschlagen","Unerlaubt · fremdes Eigentum")
	if not ctx.get("away",{}).has(FENNA) and (ctx.get("near","")==FENNA or _contact(ctx,FENNA,"B-017")):
		_option(list,"tip","Nach dem Ankauf fragen","Fenna Nacht · Aschenwinkel")
	if house=="B-019" and counter and not data.introduced:
		_option(list,"intro_info","Mira verlangt eine Vorstellung","Zweimal an Fenna in B-017 verkaufen, dann um Vorstellung bitten")
	for person: String in BUYERS:
		if not _available(ctx,person):
			continue
		for id: String in carrying:
			var obj := _item(id)
			if not id.begins_with("extra.") and not obj.loan and obj.group.is_empty() and id not in [BREAD,SOLES,KIT,"pass.court"]:
				_option(list,"offer/"+person+"/"+id,"%s · %s anbieten"%[BUYERS[person][0],obj.name],
					"1/2 · Erst Preis erfragen · auffällige Ware kann gemeldet werden")
		if person==FENNA and int(data.contacts.get(FENNA,0))>=2 and not data.introduced:
			_option(list,"intro","Fenna um Vorstellung bitten","Ein ruhiger Ort bei Mira")


func _purchase(id: String,account: String,amount: int) -> Dictionary:
	var obj := _item(id)
	_move(id,"player")
	obj.owner = "player"
	obj.stolen = false
	obj.loan = false
	_charge(account,amount,obj.name,id)
	var next := " · Leertaste zum Essen" if id==BREAD else ""
	return _result("%s · −%d K"%[obj.name,amount]+next,1)


func _substitute(ctx: Dictionary) -> bool:
	if ctx.house!="B-002":
		return false
	var city: Variant = ctx.get("life")
	return ctx.get("away",{}).has(LUZ) or (city!=null and city.residents.has(LUZ) and not _has_shift(ctx,LUZ,"B-002"))


func _trade(action: String,ctx: Dictionary) -> Dictionary:
	var parts := action.split("/")
	var id := parts[-1]
	match parts[0]:
		"eat":
			_move(BREAD,"eaten")
			data.hunger = maxi(0,int(data.hunger)-65)
			return _result("Brot gegessen",5)
		"drink":
			data.thirst = 0
			return _result("Frisches Wasser",1)
		"soup":
			var aid := _meal()
			data.next_meal = int(data.time)+480
			data.hunger = maxi(0,int(data.hunger)-70)
			data.thirst = maxi(0,int(data.thirst)-35)
			return _result("Vertretung für Luz · "+aid,18) if _substitute(ctx) else _result(aid,12)
		"sleep","rest":
			var duration := 480 if action=="sleep" else 120
			data.sleep_until = int(data.time)+duration
			return _result("Du ruhst dich aus",duration)
		"inn":
			data.guest = int(data.time)+720
			_charge("tavern",2,"Gästebett")
			return _result("Gästestube über dem Schankraum",2)
		"rent":
			data.rent = maxi(int(data.time),int(data.rent))+7*DAY
			_charge("landlord",12,"Miete")
			return _result("Stube in B-109 verlängert · sieben Tage",3)
		"store","fetch","claim":
			_move(id,_stash(ctx) if parts[0]=="store" else "player")
			_receipt("Verwahrung" if parts[0]=="store" else "Herausgabe",0,id)
			return _result(_item(id).name+" · "+("verborgen" if parts[0]=="store" else "eingepackt"),1)
		"work":
			data.workday = floori(float(data.time)/DAY)
			data.work_until = int(data.workday)*DAY+1080
			Supply.pay(data,"freight","wages",3,"Lohn reserviert")
			_goods("loads",-1,"Last aufgenommen")
			_move(CARGO,"player")
			_item(CARGO).loan = true
			return _result("Trage die Last bis 18 Uhr zum Suppenhaus B-002",3)
		"unload":
			_cancel_work()
			return _result("Last und Lohnfreigabe zurück",2)
		"deliver":
			_move(CARGO,"B-005")
			_item(CARGO).loan = false
			_goods("soup",1,"Lieferplatz B-002")
			_charge("wages",-3,"Lastenzettel · B-002",CARGO)
			data.supply.finance.loads += 1
			return _result("Last abgelegt · 3 K aus dem Lohnbeutel",5)
		"courier":
			_move("pass.court","player")
			data.court_day = floori(float(data.time)/DAY)
			data.court_until = int(data.court_day)*DAY+720
			Supply.pay(data,"court","courier",3,"Lohn reserviert")
			return _result("Brief nach B-184 · über das Hoftor bis Mittag",2)
		"report":
			_move("pass.court","B-064")
			_charge("courier",-3,"Hofküche")
			data.supply.finance.letters += 1
			data.court_until = 0
			return _result("Küche quittiert · 3 K · über den Lieferweg zurück",3)
		"bread":
			if not Supply.take_loaf(data,"Standverkauf"):
				return _deny("Stand leer · Suppe in B-002")
			return _purchase(_loaf_id(),IDA,2)
		"shoes":
			data.wearing = true
			return _purchase(SOLES,"tailor",6)
		"wear":
			data.wearing = not bool(data.wearing)
			return _result("Schuhe gewechselt",1)
		"kit":
			data.uses = 12
			return _purchase(KIT,HANNO,8)
		"buy":
			return _purchase(IRON,HANNO,8)
		"loan":
			_move(IRON,"player")
			_item(IRON).loan = true
			_receipt("Transport zum Amboss",0,IRON)
			return _result("Anvertraut · zum Amboss in der Werkstatt",1)
		"keep":
			_item(IRON).loan = false
			_item(IRON).stolen = true
			_item(IRON).taken = data.time
			var r := _result("Unterschlagen · Hanno bleibt Eigentümer",1)
			r.crime = _crime("theft",IRON,HANNO,5,8)
			return r
		"return","forge":
			_item(IRON).loan = false
			_item(IRON).stolen = false
			_move(IRON,"anvil" if action=="forge" else "B-078")
			if action=="forge":
				_item(IRON).delivered = data.time
				_item(IRON).pending_wage = true
				_charge(HANNO,-4,"Amboss",IRON)
				return _result("Barren am Amboss · +4 K",1)
			_receipt("Rückgabe",0,IRON)
			return _result("Hanno hat sein Eisen wieder",1)
		"offer":
			return _offer(parts[1],parts[2])
		"tip":
			return _result("Fenna · B-017, 16–21 Uhr, mittwochs frei. Nach zwei Verkäufen stellt sie dich Mira vor.")
		"intro_info":
			return _result("Mira kauft erst nach Fennas Empfehlung. Zwei Verkäufe in B-017, dann um Vorstellung bitten.")
		"intro":
			data.introduced = true
			data.contacts[MIRA] = 1
			return _result("Mira kennt dich jetzt · Ankauf in B-019 von 8 bis 18 Uhr",3)
	return _deny("Diese Gelegenheit ist vorbei")


func _cancel_work() -> void:
	_move(CARGO,"B-005")
	_item(CARGO).loan = false
	Supply.pay(data,"wages","freight",int(data.accounts.wages),"Lohn freigegeben")
	_goods("loads",1,"Last zurück")


func _replace_brooch(ctx: Dictionary) -> void:
	var original := _item("brooch.01")
	var latest := int(original.taken)
	var serial := 1
	for key: String in data.items:
		if not key.begins_with("brooch."):
			continue
		var jewel := _item(key)
		if jewel.holder==original.origin or int(jewel.taken)<0:
			return
		latest = maxi(latest,int(jewel.taken))
		serial = maxi(serial,int(key.get_slice(".",1)))
	if latest+DAY>int(data.time) or ctx.get("away",{}).has(OSWIN):
		return
	var e: Dictionary = data.supply
	if not e.finance.shift.has(OSWIN) or int(e.stock.tool)<1 or int(e.stock.worn)<1:
		return
	if not Supply._wallet(data,original.owner,"workshop",-3,"Ersatzbrosche bei Oswin"):
		return
	var id := "brooch.%02d"%(serial+1)
	Supply.goods(e,"worn",-1,"Oswin · Altmetall für "+id)
	Supply.pay(data,"workshop","staff",2,"Oswin · Arbeitslohn "+id)
	data.items[id] = _piece("Brosche",original.owner,original.origin,original.weight,original.value)
	Supply.note(e,"B-108 · Oswin liefert eine Ersatzbrosche")


func _trade_clock(ctx: Dictionary) -> void:
	var now := int(data.time)
	var bar := _item(IRON)
	if bar.holder=="anvil" and now%DAY in [480,720,960] and int(bar.get("delivered",-DAY))<now-now%DAY and _has_shift(ctx,HANNO,"B-078"):
		# Der Barren bleibt eindeutig. Erst Hannos nächste Schicht räumt ihn zurück.
		_move(IRON,"B-078")
	if int(data.rent)>0 and now>=int(data.rent):
		data.rent = 0
		for id: String in _held("chest"):
			_move(id,"claim")
			_receipt("Mietende · abholen in B-109",0,id)
	if now>=int(data.work_until) and _carried(CARGO):
		_cancel_work()
	if now>=int(data.court_until) and _carried("pass.court"):
		_move("pass.court","B-064")
		Supply.pay(data,"courier","court",int(data.accounts.courier),"Lohn freigegeben")
	if now%DAY==360:
		_collect()
	# Bevor Elin das übrige Schichtgeld zu Hause hinterlegt.
	if now%DAY==1050 and _item("brooch.01").holder!="B-108":
		_replace_brooch(ctx)


func _goods(key: String,amount: int,reason: String) -> void:
	Supply.goods(data.supply,key,amount,reason)


func _meal() -> String:
	return Supply.aid(data)
