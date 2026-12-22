extends RefCounted
## Eigentum, Verwahrung und Transport sind getrennt. Auch ein leerer Platz behält
## seine Stück-ID. Im Inventar existiert keine zweite Kopie des Gegenstands.

const LENZ := "npc.grocer.lenz"
const RIKA := "npc.courier.rika"
const TILO := "npc.tap.tilo"
const HANNO := "npc.smith.hanno"
const HEDWIG := "npc.mayor.hedwig"
const FENNA := "npc.fence.fenna"
const MIRA := "npc.fence.mira"
const OTTO := "npc.buyer.otto"
const OSWIN := "npc.goldsmith.oswin"
const ANNET := "npc.porter.annet"
const LUZ := "npc.sister.luz"
const IDA := "npc.baker.ida"
const PACK := "key.pack"
const COAT := "cloth.01"
const IRON := "iron.01"
const RING := "ring.01"
const SEAL := "ring.rabenau.01"
const BREAD := "bread.01"
const CARGO := "cargo.01"
const KIT := "tools.01"
const SOLES := "soles.01"
const ROOMS := "B-109"
const LIMIT := 9
const DAY := 1440
const REACH := 1.65
const Supply := preload("res://game/alltag/supply.gd")

var data: Dictionary


const EXTRAS := {
	"extra.coat":["Geflickter Rock",0,1,"Brust"], "extra.shoes":["Alte Schuhe",0,1,"Füße"],
	"extra.trousers":["Leinenhose",0,1,"Beine"], "extra.belt":["Ledergürtel",0,2,"Gürtel"],
	"extra.hood":["Wollgugel",1,5,"Kopf"], "extra.pack":["Lederranzen",1,9,"Rücken"],
	"extra.lamp":["Öllaterne",2,4,"Linke Hand"], "extra.fuel":["Lampenöl",1,2,""],
	"extra.leather":["Lederrest",1,2,""], "extra.thread":["Nähgarn",0,1,""],
	"extra.cloak":["Wollmantel",2,7,"Überwurf"], "extra.bottle":["Tonflasche",1,2,""],
	"extra.cap":["Leinenkappe",0,2,"Kopf"], "extra.smock":["Sauberer Kittel",0,6,"Brust"]
}
const SLOTS := {SOLES:"Füße",KIT:"Rechte Hand",SEAL:"Schmuck",RING:"Schmuck",
	IRON:"Beide Hände",CARGO:"Beide Hände",PACK:"Gürtel","key.shop":"Gürtel","key.court":"Gürtel","key.cellar":"Gürtel"}


func _loaf_id() -> String:
	for key: String in data.items:
		if (key==BREAD or key.begins_with("extra.bread.")) and _item(key).holder in ["stand","eaten"]:
			return key
	var id := "extra.bread.%d"%data.items.size()
	data.items[id] = _piece("Brot",IDA,"stand",1,2)
	return id


func _extra_item(id: String,item: Dictionary) -> bool:
	if id.begins_with("extra.bread."):
		return id.trim_prefix("extra.bread.").is_valid_int() and item.name=="Brot" and item.weight==1 and item.value==2 and item.origin=="stand"
	if not EXTRAS.has(id):
		return false
	var template: Array = EXTRAS[id]
	return item.name==template[0] and item.weight==template[1] and item.value==template[2] and item.origin in ["player","shop"]


func _load_limit(state: Dictionary) -> int:
	if not state.get("rpg",{}) is Dictionary or not state.get("rpg",{}).get("gear",{}) is Dictionary:
		return 0
	var worn: Dictionary = state.get("rpg",{}).get("gear",{})
	if worn.get("Rücken")!="extra.pack" or state.items.get("extra.pack",{}).get("holder")!="player":
		return LIMIT
	return 13


func _can_store(id: String) -> bool:
	if _item(id).loan or id in ["pass.court",CARGO]:
		return false
	if id=="extra.pack" and weight()-1>LIMIT:
		return false
	return id!="extra.lamp" or not data.get("rpg",{}).get("lit",false)


func _slot(id: String) -> String:
	return EXTRAS[id][3] if EXTRAS.has(id) else SLOTS.get(id,"")


func equipped(slot: String) -> String:
	var id: String = data.get("rpg",{}).get("gear",{}).get(slot,"")
	return id if _carried(id) else ""


func _piece(title: String,owner: String,holder: String,mass: int,value: int,group := "") -> Dictionary:
	return {"name":title,"owner":owner,"holder":holder,"origin":holder,"weight":mass,
		"value":value,"group":group,"stolen":false,"loan":false,"taken":-1,"reserved":0}


func _stock() -> Dictionary:
	return {
		IRON:_piece("Eisenbarren",HANNO,"B-078",5,8),
		COAT:_piece("Leinentuch",LENZ,"B-051",1,7),
		"cloth.02":_piece("Wollballen",LENZ,"B-052",3,11),
		RING:_piece("Silberring",LENZ,"B-052",1,24),
		SEAL:_piece("Wappenring mit Kerbe",HEDWIG,"B-138",1,60),
		"spoon.01":_piece("Zinnlöffel","npc.host.grete","B-054",1,4),
		"brooch.01":_piece("Brosche","npc.clerk.elin","B-108",1,8),
		"seal.01":_piece("Siegelstempel","council","B-158",2,30),
		"goblet.01":_piece("Hofpokal","court","B-173",3,36),
		PACK:_piece("Packhofschlüssel",LENZ,LENZ,0,0,"pack"),
		"key.shop":_piece("Ladenschlüssel",RIKA,RIKA,0,0,"shop"),
		"key.cellar":_piece("Kellerschlüssel",TILO,TILO,0,0,"cellar"),
		"key.court":_piece("Küchenschlüssel","npc.cook.sana","npc.cook.sana",0,0,"kitchen"),
		BREAD:_piece("Brot",IDA,"stand",1,2),
		CARGO:_piece("Traglast","B-005","B-005",5,0),
		KIT:_piece("Werkzeug",HANNO,"shop",1,8),
		SOLES:_piece("Weiche Sohlen","B-080","shop",0,6),
		"pass.court":_piece("Lieferbrief","B-064","B-064",0,0)
	}


func _item(id: String) -> Dictionary:
	return data.items.get(id,{})


func _carried(id: String) -> bool:
	return _item(id).get("holder","")=="player"


func _held(place: String) -> Array[String]:
	var ids: Array[String] = []
	for id: String in data.items:
		if _item(id).holder==place:
			ids.append(id)
	return ids


func weight() -> int:
	var total := 0
	for id: String in _held("player"):
		total += int(_item(id).weight)
	return total


func _hands() -> bool:
	return not _carried(IRON) and not _carried(CARGO) and not (equipped("Linke Hand") and equipped("Rechte Hand"))


func soft() -> bool:
	return _carried(SOLES) and bool(data.wearing) and int(_item(SOLES).get("condition",100))>0


func exhausted() -> bool:
	return int(data.hunger)>=85 or int(data.thirst)>=85 or int(data.tired)>=85


func _sync() -> void:
	data.load = weight()
	data.exhausted = exhausted()
	data.soft = soft()


func _deny(reason: String) -> Dictionary:
	return {"msg":reason,"blocked":true}


func _result(message: String,minutes := 0) -> Dictionary:
	return {"msg":message,"minutes":minutes}


func _option(list: Array,id: String,label: String,hint: String,reason := "") -> void:
	var a := {"id":id,"label":label,"hint":hint}
	if not reason.is_empty():
		a.disabled = reason
	list.append(a)


func _crime(kind: String,id: String,owner: String,noise: int,value := 0) -> Dictionary:
	return {"kind":kind,"item":id,"victim":owner,"owner":owner,"noise":noise,"value":value}


func _capacity(id: String) -> String:
	if weight()+int(_item(id).weight)>LIMIT and _item("extra.pack").get("condition",100)==0:
		return "Ranzen verschlissen · Lederrest oder Schneider nötig"
	if weight()+int(_item(id).weight)>_load_limit(data):
		return "Zu schwer · lege erst etwas ab"
	if id in [IRON,CARGO] and (equipped("Linke Hand") or equipped("Rechte Hand")):
		return "Beide Hände nötig · erst Ausrüstung verstauen"
	if not _hands():
		return "Beide Hände voll · erst Last ablegen"
	return ""


func _move(id: String,to: String) -> void:
	var obj := _item(id)
	if to!="player" and data.has("rpg"):
		var gear: Dictionary = data.rpg.gear
		for slot: String in gear.keys():
			if gear[slot]==id:
				gear.erase(slot)
		if id=="extra.lamp":
			data.rpg.lit = false
		if id==SOLES:
			data.wearing = false
	obj.holder = to
	obj.reserved = 0


func _receipt(reason: String,amount: int,id: String) -> void:
	data.serial = int(data.serial)+1
	data.receipts.append({"id":data.serial,"time":data.time,"why":reason,"delta":amount,"item":id})
	if data.receipts.size()>24:
		data.receipts.pop_front()


func _has_shift(ctx: Dictionary,id: String,place: String) -> bool:
	if ctx.get("away",{}).has(id):
		return false
	var city: Variant = ctx.get("life")
	if city==null or not city.residents.has(id):
		# Für verkleinerte Besetzungen bleibt ein vorhandener Partner notwendig.
		return ctx.get("people",{}).has(id)
	var person: Variant = city.residents[id]
	return person.inside() and person.at==place and person.mode==0 and person.action()!="Schlaf"


func _front(ctx: Dictionary) -> bool:
	return not ctx.inside and ctx.get("door","") in ["",str(ctx.house)+".front"]


func _contact(ctx: Dictionary,id: String,place: String) -> bool:
	if ctx.get("house","")!=place or not _has_shift(ctx,id,place):
		return false
	var city: Variant = ctx.get("life")
	if city!=null and city.residents.has(id):
		var worker: Variant = city.residents[id]
		if worker.person.keys[posmod(worker.day,7)]=="frei":
			return false
	# Handel an der Schwelle oder im selben Raum in Gesprächsweite.
	return _front(ctx) or (ctx.inside and float(ctx.get("people",{}).get(id,INF))<=3.8)


func _charge(account: String,price: int,reason: String,id := "") -> void:
	# Positive Beträge sind Ausgaben. Zuerst wird rechtmäßiges Geld verwendet.
	data.cash = int(data.cash)-price
	data.accounts[account] = int(data.accounts.get(account,0))+price
	if price>0:
		Supply.movement(data.supply,"player",account,price,reason)
	else:
		Supply.movement(data.supply,account,"player",-price,reason)
	var left := int(data.cash)
	for owner: String in data.loot.keys():
		var amount := mini(int(data.loot[owner]),left)
		if amount>0:
			data.loot[owner] = amount
			left -= amount
		else:
			data.loot.erase(owner)
	_receipt(reason,-price,id)


func _skill(kind: String,target: String) -> void:
	# Ein einmaliges Ziel zählt auch nach erneutem Laden nur einmal.
	data.skills[kind][target] = data.time


func _trained(kind: String) -> bool:
	return data.skills[kind].size()>=3


func _check_funds(price: int) -> String:
	return "Zu wenig Kupfer" if int(data.cash)<price else ""


func _reserve(id: String,job: Dictionary) -> void:
	data.serial = int(data.serial)+1
	job.serial = data.serial
	job.item = id
	job.since = data.time
	data.job = job
	if not id.is_empty() and data.items.has(id):
		_item(id).reserved = data.serial


func _release() -> void:
	var job: Dictionary = data.job
	if job.has("item") and data.items.has(job.item) and _item(job.item).reserved==job.serial:
		_item(job.item).reserved = 0
	data.job = {}


func _stop(reason: String) -> Dictionary:
	_release()
	return _deny(reason)


func _cancel() -> Dictionary:
	var pocket: bool = data.job.get("type","")=="pocket"
	_release()
	if pocket:
		return _result("Griff abgebrochen · nichts genommen · Unruhe bleibt")
	return _result("Abgebrochen · nichts übertragen")
