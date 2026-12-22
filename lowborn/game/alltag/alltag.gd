extends "res://game/alltag/access.gd"
## Öffentlicher Vertrag zwischen Welt, Rechten, Wahrnehmung und Spielmenü.
## Alle Zeitangaben sind absolute Spielminuten. Ortswechsel kosten keine
## zweite Minute. Ein Menüeintrag allein verändert weder Besitz noch Geld.

const VERSION := 1
const City := preload("res://game/city_life.gd")


func _initial() -> Dictionary:
	return {
		"version":VERSION,"time":0,"serial":0,"cash":0,"age":18,
		"accounts":{FENNA:18,OTTO:28,MIRA:26,OSWIN:60,HANNO:24,
			"court":60,"courier":0,"wages":0,"freight":120,"caravan":500,
			"tavern":8,"landlord":20,"tailor":18,"justice":0},
		"items":_stock(),"loot":{},"notices":{},"purses":{},"alert":{},"doors":{},
		"contacts":{ANNET:1,LUZ:1,TILO:1},"introduced":false,"cloth_loss":-1,
		"job":{},"receipts":[],"skills":{"pocket":{},"search":{},"lock":{},"quiet":{}},
		"window":{"check":760,"worried":false,"result":""},
		"yard":{"delay":0,"replacement":0,"inside":false,"result":""},
		"hunger":12,"thirst":8,"tired":0,"sleep_until":0,"next_meal":0,
		"load":0,"exhausted":false,"soft":false,"wearing":false,"uses":0,
		"guest":0,"rent":0,"workday":-1,"work_until":0,"court_day":-1,"court_until":0,
		"jail":false,"sum_fines":0,"settled":0
	}


func start(ctx: Dictionary) -> void:
	data = _initial()
	Supply.start(data)
	Supply.enrol(data)
	# Die erste Ladung vor Spielbeginn berücksichtigen. Keine rückwirkenden
	# Schlafdefizite, Diebstähle oder Zeugen beim Anlegen eines Spielstandes.
	var first := int(ctx.get("time",0))
	var dawn := ctx.duplicate()
	var city: City = ctx.get("life")
	var earlier: City
	if city and first>0:
		# Für den Arbeitsbeginn zählt der Ort damals, nicht der Standort beim Spielstart.
		var path := City.Walk.new(city.walker.map,city.walker.book)
		path.minute = 0
		earlier = City.new(path,city.book,city.residents.size(),0)
		dawn.life = earlier
	for t in range(1,first+1):
		if earlier:
			earlier.jump(1)
		data.time = t
		dawn.time = t
		Supply.advance(data,dawn)
	data.window.check = first-first%DAY+760+(DAY if first%DAY>765 else 0)
	_sync()


func _valid(value: Variant,pattern: Variant) -> bool:
	if pattern is int:
		return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value))
	if typeof(value)!=typeof(pattern):
		return false
	if pattern is Dictionary:
		for key: String in pattern:
			if not value.has(key) or not _valid(value[key],pattern[key]):
				return false
	return true


func _replacement(id: String,item: Dictionary,source: Dictionary) -> bool:
	if not id.begins_with("brooch.") or not id.get_slice(".",1).is_valid_int():
		return false
	var serial := int(id.get_slice(".",1))
	if serial<2 or id!="brooch.%02d"%serial:
		return false
	for key: String in ["origin","name","value","weight","group"]:
		if item[key]!=source[key]:
			return false
	return true


func restore(raw: Dictionary,ctx: Dictionary) -> bool:
	var defaults := _initial()
	Supply.start(defaults)
	if not _valid(raw,defaults) or raw.version!=VERSION or int(raw.time)!=int(ctx.time):
		return false
	if int(raw.cash)<0 or int(raw.time)<0 or int(raw.uses)<0 or int(raw.uses)>12:
		return false
	for key: String in ["hunger","thirst","tired"]:
		if int(raw[key])<0 or int(raw[key])>100:
			return false
	for set_id: String in ["accounts","loot","purses","alert"]:
		for value: Variant in raw[set_id].values():
			if not _valid(value,0) or int(value)<0:
				return false
	for value: Variant in raw.supply.stock.values():
		if not _valid(value,0) or int(value)<0:
			return false
	var job: Dictionary = raw.job
	if not job.is_empty():
		if not _valid(job,{"type":"","serial":0,"item":"","since":0}):
			return false
		match job.type:
			"sale":
				if not _valid(job,{"trader":"","price":0}) or not BUYERS.has(job.trader):
					return false
			"probe":
				if not _valid(job,{"owner":"","stage":0,"door":"","room":""}):
					return false
			"pocket","search":
				if not _valid(job,{"stage":0,"room":"","house":"","target":"","allowed":false}):
					return false
			_: return false
		if not raw.items.has(job.item) and job.item not in ["","cash"]:
			return false
	var total := 0
	for key: String in raw.items:
		var obj: Variant = raw.items[key]
		if not _valid(obj,_piece("","","",0,0)) or obj.holder.is_empty() or obj.owner.is_empty():
			return false
		if not defaults.items.has(key) and not key.begins_with("find.B-") and not _extra_item(key,obj):
			if not _replacement(key,obj,defaults.items["brooch.01"]) or not raw.items.has("brooch.%02d"%(int(key.get_slice(".",1))-1)):
				return false
		if int(obj.weight)<0 or int(obj.weight)>LIMIT or int(obj.value)<0:
			return false
		if defaults.items.has(key):
			var base: Dictionary = defaults.items[key]
			if obj.weight!=base.weight or obj.origin!=base.origin or obj.group!=base.group or obj.value!=base.value:
				return false
		if obj.holder=="player":
			total += int(obj.weight)
		if int(obj.reserved)!=0 and (job.get("item","")!=key or job.serial!=obj.reserved):
			return false
	if total>_load_limit(raw):
		return false
	for state: Variant in raw.doors.values():
		if not _valid(state,_door_default(false,false)):
			return false
		if state.open and (state.locked or state.latched):
			return false
	var candidate := raw.duplicate(true)
	if not Supply.finances_valid(candidate):
		return false
	data = candidate
	if data.jail and not data.job.is_empty():
		_release()
	_sync()
	return true


func _jobs(list: Array) -> void:
	var j: Dictionary = data.job
	var cancel := "Nichts nehmen · der Versuch kann bemerkt worden sein"
	if j.type=="sale":
		cancel = "Du behältst die Ware und erhältst kein Geld"
	elif j.type=="probe":
		cancel = "Das Schloss bleibt zu · der Werkzeugversuch ist verbraucht"
	_option(list,"cancel","Abbrechen",cancel)
	match j.type:
		"sale":
			_option(list,"confirm","Für %d K übergeben"%j.price,"1 Min · Ware abgeben und Kupfer erhalten")
		"probe":
			if int(j.stage)==1:
				_option(list,"hold","Werkzeug halten","2/3 · 1 Min · hörbar · danach die Kerbe wählen")
				if int(data.uses)>0:
					_option(list,"rush","Schnell aufdrücken","1 Min · noch ein Versuch · deutlich lauter")
			else:
				_option(list,"align","Kerbe bestätigen","3/3 · 1 Min · öffnet das Schloss, die Tür bleibt zu")
				_option(list,"adjust","Seitlich nachsetzen","3/3 · geübt" if _trained("lock") else "3/3 · ungeübt · Werkzeug verkantet laut")
		_:
			_option(list,"confirm","Einstecken · Diebstahl","1 Min · die Beute wechselt endgültig in deine Tasche")


func _options(ctx: Dictionary) -> Array:
	var result: Array = []
	if data.jail:
		if not data.job.is_empty():
			_release()
		return result
	if not data.job.is_empty():
		_jobs(result)
	else:
		_shop_actions(ctx,result)
		_door_actions(ctx,result)
		_pocket_actions(ctx,result)
		_search_actions(ctx,result)
	return result


func actions(ctx: Dictionary) -> Array:
	var list := _options(ctx)
	for action: Dictionary in list:
		action.id = "a."+str(action.id)
	return list


func _perform(id: String,ctx: Dictionary) -> Dictionary:
	if not data.job.is_empty():
		if id=="cancel":
			return _cancel()
		return _finish(id,ctx)
	match id.get_slice("/",0):
		"probe","inspect","latch","close","cross","key":
			return _door_action(id,ctx)
		"pocket","search":
			return _attempt(id,ctx)
	return _trade(id,ctx)


func act(id: String,ctx: Dictionary) -> Dictionary:
	if int(data.time)!=int(ctx.time):
		var change := advance(ctx)
		if change.get("blocked",false):
			return change
	if not id.begins_with("a."):
		return _deny("Unbekannte Handlung")
	id = id.trim_prefix("a.")
	for entry: Dictionary in _options(ctx):
		if entry.id!=id:
			continue
		if entry.has("disabled"):
			return _deny(entry.disabled)
		var r := _perform(id,ctx)
		_sync()
		return r
	return _deny("Gelegenheit nicht mehr verfügbar")


func _needs(ctx: Dictionary) -> void:
	var now := int(data.time)
	if data.jail:
		data.sleep_until = 0
		data.hunger = mini(35,int(data.hunger))
		data.thirst = mini(30,int(data.thirst))
		data.tired = mini(40,int(data.tired))
		return
	if now<=int(data.sleep_until) and (not _bed(ctx) or ctx.get("moving",false)):
		data.sleep_until = 0
	var sleep := now<=int(data.sleep_until)
	if now%(22 if sleep else 11)==0:
		data.hunger = mini(100,int(data.hunger)+1)
	if now%(18 if sleep else 8)==0:
		data.thirst = mini(100,int(data.thirst)+1)
	if sleep and now%4==0:
		data.tired = maxi(0,int(data.tired)-1)
	elif not sleep and now%12==0:
		data.tired = mini(100,int(data.tired)+1)


func _external() -> void:
	var fine := int(data.sum_fines)-int(data.settled)
	if fine>0:
		data.accounts.justice += fine
		Supply.movement(data.supply,"player","justice",fine,"Verwahrung und Urteil")
		data.settled = data.sum_fines


func advance(ctx: Dictionary) -> Dictionary:
	var until := int(ctx.time)
	if until<int(data.time):
		return _deny("Uhrzeit läuft rückwärts")
	_external()
	while int(data.time)<until:
		data.time += 1
		_needs(ctx)
		_trade_clock(ctx)
		_controls(ctx)
		Supply.advance(data,ctx)
		if int(data.time)%10==0:
			for id: String in data.alert.keys():
				data.alert[id] = maxi(0,int(data.alert[id])-5)
				if data.alert[id]==0:
					data.alert.erase(id)
	_sync()
	var issue := _job_error(ctx)
	if not issue.is_empty():
		return _stop(issue)
	return {}


func summary(_ctx: Dictionary) -> String:
	return "%d K · Last %d/%d · Hunger %d · Durst %d · Müdigkeit %d"%[
		data.cash,data.load,_load_limit(data),data.hunger,data.thirst,data.tired]


func status(ctx: Dictionary) -> Array:
	var s: Dictionary = data.supply.stock
	var list := [summary(ctx),"18 Jahre · geflickter Rock · "+("weiche Sohlen" if soft() else "abgetragene Schuhe")]
	if exhausted():
		list.append("Ab 85 kein Sprint oder Lastenauftrag · trinken, essen oder ruhen")
	for id: String in _held("player"):
		var obj := _item(id)
		var kind := "fremd" if obj.stolen else ("anvertraut" if obj.loan else "deins")
		list.append("%s · %s · %d Last"%[obj.name,kind,obj.weight])
	if _carried(KIT):
		list.append("Werkzeug · %d Versuche · Ersatz bei Hanno in B-078"%data.uses)
	if _carried(CARGO):
		list.append("Last vor 18 Uhr bei B-002 abgeben · 3 K · Rückgabe an B-005 oder B-064")
	if _carried("pass.court"):
		list.append("Brief vor 12 Uhr in B-184 abgeben · Leertaste in der Hofküche")
	if int(data.rent)>int(data.time):
		list.append("Mietstube B-109 bis Tag %d"%(1+floori(float(data.rent)/DAY)))
	elif not _held("claim").is_empty():
		list.append("Mietende · Sachen mit Beleg in B-109 abholen")
	list.append("Übung ab 3 Zielen · Taschen %d · Schlösser %d · Schleichen %d · Fächer %d"%[
		data.skills.pocket.size(),data.skills.lock.size(),data.skills.quiet.size(),data.skills.search.size()])
	if _trained("pocket"): list.append("Taschen · weniger Unruhe beim ersten Griff")
	if _trained("lock"): list.append("Schlösser · seitliches Nachsetzen gelingt")
	if _trained("quiet"): list.append("Schleichen · leisere Schritte")
	if _trained("search"): list.append("Fächer · leiseres Einstecken")
	var sales := int(data.contacts.get(FENNA,0))
	if data.introduced:
		list.append("Mira · Ankauf B-019 · 8–18 Uhr")
	elif sales>=2:
		list.append("Fenna in B-017 um eine Vorstellung bei Mira bitten")
	elif sales>0:
		list.append("Fenna · 1 von 2 Verkäufen für die Vorstellung bei Mira")
	list.append("Luz · B-002 Suppe | Annet · B-005 Lasten | Tilo · B-054 Gastbett")
	list.append("Stroh und Wasser B-001 · Brot B-039 · Werkzeug B-078 · Miete B-109")
	list.append("Brot %d · Vorrat %d · Schalen %d"%[int(s.fresh)+int(s.old),s.bread_reserve,s.soup])
	match ctx.get("house",""):
		"B-005","B-064":
			list.append("%d Lasten · Lastenkasse %d K · Botengeld %d K"%[s.loads,data.accounts.freight,data.accounts.court])
		"B-050","B-049","B-229","B-066":
			list.append("Korn %d · Reserve %d · heute %d Brote gebacken"%[s.grain,s.reserve,data.supply.baked])
		"B-078","B-080":
			list.append("Werkstatt · Eisen %d · Kohle %d · Werkzeug %d · Tuch %d"%[s.iron,s.coal,s.tool,s.cloth])
		"B-184","B-185","B-173":
			list.append("Hofküche · %d Portionen · %s"%[s.court,data.supply.table])
		"B-002","B-003":
			list.append("Suppenhaus · %d Bohnen · %d Fisch · %d Schalen"%[s.beans,s.fish,s.soup])
	if not data.supply.transport.is_empty():
		list.append(data.supply.transport)
	if not data.supply.history.is_empty():
		list.append(data.supply.history[-1])
	for i in range(data.receipts.size()-1,maxi(-1,data.receipts.size()-4),-1):
		var receipt: Dictionary = data.receipts[i]
		list.append("Beleg %d · %s · %+d K"%[receipt.id,receipt.why,receipt.delta])
	if ctx.get("house","")=="B-051" and int(data.cloth_loss)>=0:
		list.append("Lenz vermisst ein Leinentuch.")
	return list
