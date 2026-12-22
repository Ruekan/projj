extends RefCounted
## Die Auswahl ist nur eine Sicht auf die Stücke des Alltags. Jeder Auftrag wird
## am aktuellen Ort aus den verfügbaren Handlungen erneut aufgebaut.
const Day := preload("res://game/alltag/alltag.gd")
const CLOSED := ["Schublade","Versteck","Schrank"]
const SLOTS := ["Kopf","Brust","Beine","Füße","Überwurf","Gürtel","Rücken","Schmuck","Linke Hand","Rechte Hand"]
const START := {"Brust":"extra.coat","Beine":"extra.trousers","Füße":"extra.shoes","Gürtel":"extra.belt"}
const EFFECT := {
	"extra.coat":"Geflicktes Leinen. Bei der Werkbank lässt sich eine Innentasche einnähen.",
	"extra.belt":"Hier kannst du einen Schlüssel griffbereit tragen.",
	"extra.shoes":"Harte Sohlen. Auf Pflaster deutlich hörbar.",
	"extra.hood":"Hält Regen ab. Bedeckt Kopf und Schultern. Am Tor auffällig.",
	"extra.cap":"Hält die Haare aus dem Gesicht. Schützt kaum vor Nässe.",
	"extra.cloak":"Hält Regen ab. Braucht Platz auf den Schultern.",
	"extra.smock":"Saubere Kleidung erleichtert die erste Bitte um Hilfe.",
	"extra.pack":"Angelegt vier Last mehr. Ab zehn Last trägst du besonders laut.",
	"extra.lamp":"Licht erleichtert die Suche und verrät deinen Standort. Braucht eine freie Hand.",
	"extra.fuel":"Füllt die gelöschte Öllaterne für drei Stunden.",
	"extra.bottle":"An einer Wasserstelle auffüllen. Trinken senkt deinen Durst.",
	"extra.leather":"Für Sohlen oder eine zerrissene Tasche. Am Werktisch verwenden.",
	"extra.thread":"Mit Tuch am Werktisch zu einer Innentasche verarbeiten.",
	Day.IRON:"Belegt beide Hände. Einen anvertrauten Barren am Amboss abgeben oder zurückbringen.",
	Day.SOLES:"Weich auf Stein. Wenn sie durchgelaufen sind, hilft ein Lederrest.",
	Day.PACK:"Öffnet das passende Schloss im Packhof. Der Innenriegel ist davon unabhängig.",
	Day.KIT:"Zum Abtasten eines Schlosses. Zwei freie Hände machen den Lastentransport möglich.",
	Day.COAT:"Zum Verkauf, zur Rückgabe oder mit Garn für eine Innentasche.",
	Day.SEAL:"Ein Wappen und eine feine Kerbe. Wer das Zeichen kennt, könnte das Stück wiedererkennen."
}
var day: Day
var d: Dictionary
var state: Dictionary


func _init(source: Day) -> void:
	day = source


func attach() -> bool:
	d = day.data
	if not d.has("rpg"):
		var gear := START.duplicate()
		if day.soft():
			gear["Füße"] = Day.SOLES
		d.rpg = {"version":1,"gear":gear,"oil":90,"lit":false,"wet":0,"soil":0,
			"records":[],"notes":[],"contacts":{},"goals":{},"last_paid":{},"facts":{},
			"candle":{},"training":{},"pocket":false,"drink":false,"hidden":"","placed":{},
			"pace":0,"walk":0,"practice":{},"sitting":"","aspiration":"","opened":{}}
		for id: String in Day.EXTRAS:
			var raw: Array = Day.EXTRAS[id]
			var home := START.values().has(id)
			d.items[id] = day._piece(raw[0],"player" if home else "tailor","player" if home else "shop",raw[1],raw[2])
	if not d.rpg is Dictionary:
		return false
	state = d.rpg
	if not day._valid(state,{"version":1,"gear":{},"oil":0,"lit":false,"wet":0,"soil":0,"records":[],
		"notes":[],"contacts":{},"goals":{},"last_paid":{},"facts":{},"candle":{},"training":{},
		"pocket":false,"drink":false,"hidden":"","placed":{},"pace":0,"walk":0,"practice":{},
		"sitting":"","aspiration":"","opened":{}}) or state.version!=1:
		return false
	if state.notes.size()>64 or state.records.size()>32 or not d.items.has_all(Day.EXTRAS.keys()):
		return false
	for line: Variant in state.notes+state.records:
		if not line is String or line.length()>400:
			return false
	for slot: String in state.gear:
		var id: Variant = state.gear[slot]
		if not id is String or not slot in SLOTS or day._slot(id)!=slot or (not day._carried(id) and not (d.jail and day._item(id).get("holder","")=="custody")):
			return false
	if state.lit and (state.oil<=0 or not wearing("extra.lamp")):
		return false
	for id: String in state.placed:
		var p: Variant = state.placed[id]
		if not day._valid(p,{"room":"","holder":"","floor":0,"type":""}):
			return false
		if not p.has_all(["x","y"]) or typeof(p.x) not in [TYPE_FLOAT,TYPE_INT] or typeof(p.y) not in [TYPE_FLOAT,TYPE_INT] or day._item(id).get("holder","")!=p.holder:
			return false
	for id: String in d.items:
		var condition: Variant = d.items[id].get("condition",100)
		if not day._valid(condition,0) or condition<0 or condition>100:
			return false
	for who: String in state.contacts:
		if not day._valid(state.contacts[who],{"trust":0,"gift":0,"due":0,"met":0,"debt":0,"loan":0,"broke":false,"done":false,"asked":false,"gossip":""}):
			return false
	for key: String in state.opened:
		if not day._valid(state.opened[key],0):
			return false
	for key: String in state.practice:
		if not state.practice[key] is Dictionary:
			return false
	for skill: String in ["trade","lore","speech"]:
		if not d.skills.has(skill):
			d.skills[skill] = {}
		elif not d.skills[skill] is Dictionary:
			return false
	return true


func wearing(id: String) -> bool:
	return state.gear.values().has(id) and day._carried(id)


func condition(id: String) -> int:
	return int(day._item(id).get("condition",100))


func bread(id: String) -> bool:
	return id==Day.BREAD or id.begins_with("extra.bread.")


func sync() -> void:
	if d.jail:
		state.lit = false
		return
	for slot: String in state.gear.keys():
		if not day._carried(state.gear[slot]):
			state.gear.erase(slot)
	if d.wearing and day._carried(Day.SOLES):
		state.gear["Füße"] = Day.SOLES
	elif state.gear.get("Füße") == Day.SOLES:
		state.gear.erase("Füße")
		if day._carried("extra.shoes"):
			state.gear["Füße"] = "extra.shoes"
	if not wearing("extra.lamp"):
		state.lit = false
	day._sync()


func record(line: String) -> void:
	if not line:
		return
	var t := int(d.time)
	state.records.push_front(("Tag %d   %02d:%02d   "%[1+t/1440,t/60%24,t%60]+line).left(400))
	if state.records.size()>32:
		state.records.pop_back()


func row(rows: Array,id: String,label: String,hint: String,reason := "",danger := false) -> void:
	var r := {"id":"rpg."+id,"label":label,"hint":hint,"confirm":danger}
	if reason:
		r.disabled = reason
	rows.append(r)


func _free(item: String) -> String:
	if not day._can_store(item):
		return "Erst abladen, die Leihe beenden oder das Licht löschen"
	return ""


func _fit(item: String,slot: String) -> String:
	if item=="extra.pack" and wearing(item) and day.weight()>Day.LIMIT:
		return "Erst Last ablegen · ohne Ranzen höchstens 9"
	if slot.ends_with("Hand") and (day._carried(Day.IRON) or day._carried(Day.CARGO)):
		return "Die Last braucht beide Hände"
	if item=="extra.lamp" and state.lit:
		return "Vor dem Verstauen löschen"
	if item=="extra.hood" and day.equipped("Überwurf"):
		return "Erst den Mantel ablegen"
	if item=="extra.cloak" and wearing("extra.hood"):
		return "Erst die Gugel abnehmen"
	return ""


func item_line(id: String) -> String:
	var obj := day._item(id)
	var text: String = EFFECT.get(id,"")
	if id=="extra.coat" and state.pocket:
		text = "Die Innentasche dämpft das Klappern. Das eingenähte Tuch bleibt erkennbar."
	if bread(id):
		text = "Eine Portion. In fünf Minuten sinkt der Hunger um bis zu 65."
	elif id=="extra.lamp":
		text += " Noch %d Minuten Öl."%state.oil
	elif id==Day.KIT:
		text += " %d Versuche."%d.uses
	if obj.stolen:
		text += " Fremdes Eigentum · eine Kontrolle kann zum Verlust führen."
	if obj.loan:
		text += " Nur geliehen."
	return text


func _on_surface(c: Dictionary,place: String) -> int:
	var total := 0
	for p: Dictionary in state.placed.values():
		if p.room==c.room and p.type==place:
			total += 1
	return total


func _local(c: Dictionary,id: String) -> bool:
	if not state.placed.has(id):
		return false
	var p: Dictionary = state.placed[id]
	if p.room!=c.room or p.floor!=c.height:
		return false
	if p.type=="Boden":
		return c.pos.distance_to(Vector2(p.x,p.y))<=1.65
	return c.desk and (not p.type in CLOSED or is_open(c,p.type))


func cabinets(c: Dictionary) -> Array:
	if c.desk and (c.home or (c.house==Day.ROOMS and d.rent>d.time)):
		return CLOSED
	return []


func is_open(c: Dictionary,part: String) -> bool:
	return state.opened.has(c.room+"/"+part) and part in cabinets(c)


func return_lost(c: Dictionary) -> void:
	for id: String in state.placed.keys():
		var p: Dictionary = state.placed[id]
		if p.type!="Boden" or not _local(c,id):
			continue
		var obj := day._item(id)
		var who: String = obj.owner
		if not obj.stolen or not c.people.has(who) or c.people[who]+c.pos.distance_to(Vector2(p.x,p.y))>1.65:
			continue
		if not c.life.residents.has(who) or c.life.residents[who].action()=="Schlaf":
			continue
		state.placed.erase(id)
		day._move(id,who)
		obj.stolen = false
		day._receipt("Wiedergefunden",0,id)
		record(c.life.residents[who].person.title+" nimmt das eigene Stück wieder an sich · "+str(obj.name))


func nearby(c: Dictionary) -> Array:
	var list: Array = []
	var stash := day._stash(c)
	if stash:
		list.append_array(day._held(stash))
	for id: String in state.placed:
		if _local(c,id):
			list.append(id)
	return list


func _bench(c: Dictionary) -> bool:
	return c.desk and (c.home or c.house=="B-078" or c.house=="B-080" or (c.house==Day.ROOMS and int(d.rent)>int(d.time)))


func item_actions(c: Dictionary,id: String) -> Array:
	var rows := []
	var obj := day._item(id)
	if obj.is_empty() or d.jail or d.job or int(obj.reserved)>0:
		return rows
	var suffix := "/"+id
	if not day._carried(id):
		if id in nearby(c):
			row(rows,"fetch"+suffix,"Einpacken","1 Min · aus "+location(id),day._capacity(id))
		return rows
	var slot := day._slot(id)
	if slot and slot!="Beide Hände":
		var old := day.equipped(slot)
		var title := "Ablegen" if old==id else "Anlegen"
		var note := "1 Min · "+slot
		if old and old!=id:
			note += " · ersetzt "+str(day._item(old).name)
		if id=="extra.pack":
			note += " · Grenze %d → %d"%[day._load_limit(d),9 if wearing(id) else 13]
		row(rows,"gear"+suffix,title,note,_fit(id,slot))
	if bread(id):
		row(rows,"eat"+suffix,"Essen","5 Min · Hunger %d → %d"%[d.hunger,maxi(0,int(d.hunger)-65)],"",true)
	if id=="extra.bottle":
		if state.drink:
			row(rows,"drink"+suffix,"Trinken","1 Min · löscht den Durst","",true)
		else:
			row(rows,"fill"+suffix,"Auffüllen","1 Min · Brunnen oder Wasserstelle","Eine Wasserstelle suchen" if not _water(c) else "")
	if id=="extra.lamp":
		if wearing(id):
			row(rows,"light"+suffix,"Löschen" if state.lit else "Anzünden","1 Min · Licht macht dich sichtbar","Öl fehlt" if state.oil<=0 and not state.lit else "")
		if not state.lit and day._carried("extra.fuel"):
			row(rows,"refill"+suffix,"Öl einfüllen","2 Min · für 180 Minuten","",true)
	if id in [Day.SOLES,"extra.pack"] and condition(id)<100:
		if _bench(c):
			row(rows,"repair"+suffix,"Flicken","15 Min · ein Lederrest","Lederrest fehlt" if not day._carried("extra.leather") else "",true)
		if _tailor(c):
			row(rows,"mend"+suffix,"Flicken lassen","8 Min · 3 K",day._check_funds(3),true)
	if id==Day.COAT and not state.pocket and _bench(c):
		row(rows,"sew"+suffix,"Innentasche nähen","25 Min · Tuch und Garn · Herkunft bleibt","Garn fehlt" if not day._carried("extra.thread") else "",true)
	if obj.stolen and c.people.has(obj.owner) and c.people[obj.owner]<=2.0:
		row(rows,"return"+suffix,"Zurückgeben","2 Min · Eigentümer erhält das Stück",_free(id),true)
	if day._stash(c):
		row(rows,"store"+suffix,"Einlagern","1 Min · "+("eigenes Fach" if c.home else "Miettruhe"),_free(id))
	if c.desk and (c.home or (c.house==Day.ROOMS and d.rent>d.time)):
		for place: String in ["Tisch","Schublade","Versteck","Regal","Schrank"]:
			var check := _free(id)
			if place in ["Regal","Tisch"] and _on_surface(c,place)>=3:
				check = "Hier ist kein Platz mehr"
			row(rows,"place"+suffix+"/"+place,"In die Schublade" if place=="Schublade" else "Ablegen · "+place,"1 Min · bleibt in diesem Raum",check)
	if not c.door and not c.gate and c.height==0:
		row(rows,"place"+suffix+"/Boden","Auf den Boden legen","1 Min · an dieser Stelle zurücklassen",_free(id),true)
	row(rows,"study"+suffix,"Untersuchen","2 Min · Zustand, Herkunft und Wert")
	return rows


func _water(c: Dictionary) -> bool:
	for a: Dictionary in day.actions(c):
		if a.id=="a.drink":
			return true
	return false


func _tailor(c: Dictionary) -> bool:
	return c.house in ["B-006","B-080"] and int(d.time)%1440 in range(480,1080) and (day._front(c) or c.desk)


func location(id: String) -> String:
	if wearing(id):
		return day._slot(id)
	if state.placed.has(id):
		return state.placed[id].type
	return {"straw":"Heimfach","chest":"Miettruhe","player":"Tasche","claim":"Beleg"}.get(day._item(id).holder,"In Verwahrung")


func _consume(id: String) -> void:
	day._move(id,"used")
	day._receipt("Verarbeitet",0,id)


func _transfer(verb: String,id: String,place: String,c: Dictionary) -> void:
	match verb:
		"fetch":
			state.placed.erase(id)
			day._move(id,"player")
		"store":
			day._move(id,day._stash(c))
		"place":
			if place in CLOSED:
				state.opened[c.room+"/"+place] = d.time
			day._move(id,"place:"+id)
			state.placed[id] = {"holder":"place:"+id,"room":c.room,"x":c.pos.x,"y":c.pos.y,
				"floor":c.height,"type":place,"lease":c.house==Day.ROOMS and c.inside and d.rent>d.time}
	day._receipt(location(id),0,id)


func group(id: String,c: Dictionary) -> Array:
	var same := [id]
	if not bread(id):
		return same
	var item := day._item(id)
	for other: String in day._held(item.holder):
		if other==id or not bread(other):
			continue
		var b := day._item(other)
		if b.owner==item.owner and b.stolen==item.stolen and b.origin==item.origin and not b.reserved and condition(other)==condition(id) and (b.holder=="player" or other in nearby(c)):
			same.append(other)
	return same


func use(action: String,c: Dictionary,amount := 1) -> Dictionary:
	var parts := action.trim_prefix("rpg.").split("/")
	var verb := parts[0]
	var id := parts[1] if parts.size()>1 else ""
	if verb=="cabinet" and id in cabinets(c):
		var key: String = c.room+"/"+id
		if is_open(c,id):
			state.opened.erase(key)
			return day._result(id+" geschlossen.",1)
		state.opened[key] = d.time
		return day._result(id+" offen. Unter Am Ort siehst du die erreichbaren Dinge.",1)
	var live := false
	for opt: Dictionary in item_actions(c,id):
		if opt.id==action and not opt.has("disabled"):
			live = true
	if not live:
		return day._deny("Stück oder Ziel nicht mehr erreichbar.")
	var obj := day._item(id)
	var label: String = obj.name
	if verb in ["store","fetch","place"]:
		var ids := group(id,c)
		if verb=="place" and parts[2] in ["Regal","Tisch"] and _on_surface(c,parts[2])+amount>3:
			return day._deny("Die ganze Menge passt dort nicht hin.")
		if amount<1 or amount>ids.size() or (verb=="fetch" and day.weight()+int(obj.weight)*amount>day._load_limit(d)):
			return day._deny("Menge oder Platz reicht nicht.")
		for i in range(amount):
			_transfer(verb,ids[i],parts[2] if parts.size()>2 else "",c)
		return day._result("%d × %s · %s"%[amount,label,location(id)],amount)
	match verb:
		"gear":
			var slot := day._slot(id)
			if wearing(id):
				state.gear.erase(slot)
			else:
				state.gear[slot] = id
			d.wearing = wearing(Day.SOLES)
			return day._result(label+" · "+location(id),1)
		"light":
			state.lit = not state.lit
			return day._result("Laterne leuchtet" if state.lit else "Licht gelöscht",1)
		"refill":
			_consume("extra.fuel")
			state.oil = 180
			return day._result("Öl nachgefüllt",2)
		"eat":
			day._move(id,"eaten")
			day._receipt("Brot gegessen",0,id)
			d.hunger = maxi(0,int(d.hunger)-65)
			return day._result("Brot gegessen",5)
		"fill","drink":
			state.drink = verb=="fill"
			if verb=="drink":
				d.thirst = 0
			return day._result("Flasche gefüllt" if state.drink else "Wasser getrunken",1)
		"sew":
			_consume("extra.thread")
			day._move(Day.COAT,"sewn")
			state.pocket = true
			return day._result("Die Innentasche dämpft das Klappern kleiner Stücke beim Tragen.",25)
		"repair","mend":
			if verb=="repair":
				_consume("extra.leather")
			else:
				day._charge("tailor",3,"Ausgebessert",id)
			obj.condition = 100
			return day._result(label+" · ausgebessert",15 if verb=="repair" else 8)
		"return":
			day._move(id,obj.owner)
			obj.stolen = false
			day._receipt("Zurückgegeben",0,id)
			return day._result(label+" · zurückgegeben. Zeugen behalten ihre Erinnerung.",2)
		"study":
			day._skill("lore",id)
			state.facts[id] = d.time
			var know := day._trained("lore") or day._trained("trade")
			return day._result(label+" · Zustand %d · ca. %d–%d K"%[condition(id),maxi(0,int(obj.value)-(0 if know else 2)),int(obj.value)+(0 if know else 2)],2)
	return day._deny("Keine gültige Handlung")
