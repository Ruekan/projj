extends RefCounted
## Hilfe an Haus und Hof. Keine zweite Person, Ware oder Kasse im Anschlag.
## Die Ansicht liest ausschließlich diese Fälle, den Wochenplan und die Warenbücher.
const Area := preload("res://game/umfeld.gd")
const Cases := preload("res://game/stadttag_faelle.gd")
const Life := Area.Life
const Clock := Life.Clock
const DAY := Clock.DAY
const MARKET := "33.43"
const FEAST := "34.44"
const ANCHORS := ["B-001","B-002","B-039","B-052","B-078","B-108","B-138","B-158","B-184","B-188"]
# Fester Übungsort, passende Straßenmöbel, Vorbereitung, Zeit ohne / mit Vorbereitung,
# Folge der selbständigen Nacharbeit, wenn niemand einspringt.
const WORK := {
	"W":["B-010",["well"],"Wasserlauf am Brunnen prüfen",17,5,"Wassereimer und Schrubber an der Rinne"],
	"S":["B-081",["holz","anbau"],"Keile am Holzstoß einpassen",24,8,"Der Holzstoß wird nachgeschichtet"],
	"F":["B-004",["schauer","laden"],"Musternaht am Saum üben",21,7,"Eine zweite Wäscheleine sperrt den Trockenplatz"],
	"T":["B-005",["wagen","stapel"],"Hebegurt an der Last prüfen",26,9,"Der Ersatzkarren wartet im Hof"],
	"K":["B-002",["stand","herd"],"Schalenfolge für die Ausgabe üben",16,4,"Die erste Ausgabe braucht eine zweite Hand"],
	"P":["B-159",["banner"],"Marken am Brett vergleichen",14,4,"Zwei Kerbhölzer warten auf Abgleich"],
	"U":["B-078",["esse"],"Werkzeuggriff an der Esse üben",23,6,"Ein Werkzeug wartet auf Nacharbeit"],
	"V":["B-003",["garten","baum","pferd"],"Warteplätze am Rand abgehen",12,3,"Die Wartenden kommen eine Stunde später"]
}
const CLAIM := {
	"W":"braucht dasselbe Wasser für die erste Wäsche",
	"S":"beansprucht das trockene Holz zum Anfeuern",
	"F":"wartet mit der eigenen Ausbesserung",
	"T":"braucht den Stellplatz für die nächste Fuhre",
	"K":"hat die erste Schale für den Haushalt bestellt",
	"P":"wartet auf das freie Schreibbrett",
	"U":"will das Werkzeug für die eigene Arbeit abholen",
	"V":"verlangt einen eigenen Platz für die Frühschicht"
}
const DISTRICTS := {
	"arm":"Ausgabe und Waschhöfe", "markt":"Mehl, Gewichte und Brot", "handel":"Kran, Karren und Zoll",
	"handwerk":"Mahlgang und Glut", "burger":"Unterricht und Pflege", "reich":"Gärten und Diensthöfe",
	"amt":"Boten und Vorsprachen", "burg":"Pferde, Küchen und Tafel"
}
const OPEN := "offen"
const DONE := "geholfen"
const LATE := "verschoben"
const MISSED := "versäumt"
const NORMAL := "regulär"
const SOON := "angekündigt"

var area: Area
var life: Life
var w: Life.Walk
var data := {"version":1,"practice":{},"choices":{},"pending":{},"road":""}
var daily: Dictionary
var cases: Dictionary[String,PackedStringArray] = {}
var contacts: Dictionary[String,Array] = {}
var schedules: Dictionary[String,PackedInt32Array] = {}
var names: Dictionary[String,Array] = {}


func _init(context: Area) -> void:
	area = context
	life = area.life
	w = area.w
	for id: String in Cases.CASES:
		var row: Dictionary = area.book.register.houses[id]
		var who: String = row.keeper if id!="B-001" else "npc.player"
		var other := "npc.sister.luz"
		# Bei den betroffenen Häusern beginnen die Bitten beim zuständigen Dienst.
		if who!="npc.player":
			var ties: Array = area.book.register.ties[who]
			other = ties.back()[1]
			for tie: Array in ties:
				var peer := life.book.people[tie[1]]
				if area.book.register.houses[peer.work].block!=row.block:
					other = peer.id
					break
		names[id] = [who,other]
		cases[id] = str(Cases.CASES[id]).split("|")
		var times := PackedInt32Array()
		for weekday in range(7):
			var first := 540
			if who!="npc.player":
				# Gesucht wird die erste passende Anwesenheit, kein geplanter Weg.
				for slot: Life.Book.Slot in life.book.people[who].block(weekday):
					if slot.target==id and slot.action not in ["Weg","Schlaf"] and slot.end>390:
						first = clampi(slot.start,420,1020)
						break
			times.append(420 if id in ANCHORS else first)
		schedules[id] = times
	# Jeder wirkliche Gesprächspartner kennt einen eigenen Bezug. Auch zwei
	# Personen in derselben Werkstatt unterscheiden sich durch Ziel und Kontakt.
	for who: String in area.book.register.ties:
		var person := life.book.people[who]
		var ties: Array = area.book.register.ties[who]
		var tie: Array = ties.back()
		var peer := life.book.people[tie[1]]
		var destination := peer.work if peer.work!=person.work else peer.home
		contacts[who] = [tie[0],peer.id,destination,cases[destination][0]]


func arrange() -> void:
	# Die vorhandene Parzellenprüfung hält Türen, Wegachsen, Wenden und
	# Wasserstellen frei. Alle Körper verwenden danach dieselbe Kollision.
	var layout := area.layout
	if not layout or layout.counts.has("herd") or layout.counts.has("pferd"):
		return
	for house: String in ["B-001","B-002","B-005","B-052","B-064","B-188","B-189","B-252"]:
		var number := int(house.right(3))
		var fireplace := number<3
		var door := w.map.doors[house+".front"]
		var kind := "herd" if fireplace else "pferd"
		var side := door.normal.orthogonal()
		for i in range(56):
			var p := door.at+side*(2.5+float((i/2)%4)*1.25)*(-1 if i%2 else 1)
			p += door.normal*(1.1+float(i/8)*0.82)
			if not w.room and p.distance_squared_to(w.pos)<4.0:
				continue
			if layout._place(kind,number,p,door.normal,1.08 if fireplace else 2.50,1.04):
				break


func _number(value: Variant,upper: int) -> bool:
	return (value is float or value is int) and value>=0 and value<=upper and int(value)==value


func restore(raw: Variant) -> bool:
	if not raw is Dictionary:
		return false
	if raw.is_empty():
		return true # P38 hatte noch keine Entscheidungen an Anschlägen.
	if raw.get("version")!=1 or not raw.get("choices") is Dictionary or not raw.get("practice") is Dictionary:
		return false
	if not raw.get("pending") is Dictionary or not raw.get("road") in ["",MARKET,FEAST]:
		return false
	if raw.road and (raw.road!=road(w.minute) or not life.routes.blocked.has(raw.road)):
		return false
	var today := w.minute/DAY
	for key: Variant in raw.practice:
		if not WORK.has(key) or not _number(raw.practice[key],w.minute):
			return false
	for id: Variant in raw.choices:
		var row: Variant = raw.choices[id]
		if not cases.has(id) or not row is Dictionary or not _number(row.get("day"),today):
			return false
		if row.get("choice") not in [DONE,LATE] or not row.get("ready") is bool or not row.get("thanks") is bool:
			return false
		if not row.get("late",false) is bool or (row.get("late",false) and (row.choice!=DONE or int(row.day)>=today)):
			return false
		if not due(id,int(row.day)) or (row.thanks and (row.choice!=DONE or int(row.day)>=today)):
			return false
	var job: Dictionary = raw.pending
	if job:
		if not cases.has(job.get("house")) or job.get("choice") not in [DONE,LATE] or not job.get("ready") is bool:
			return false
		if not _number(job.get("until"),w.minute+30) or job.until<=w.minute or int(job.until)/DAY!=today:
			return false
		var prior: Dictionary = raw.choices.get(job.house,{})
		if prior and int(prior.day)==today-1 and prior.choice==LATE:
			if w.minute%DAY<720 or int(job.until)%DAY>960 or job.choice!=DONE:
				return false
		elif not due(job.house,today) or w.minute<start_time(job.house,today) or job.until>deadline(job.house,today) or prior:
			return false
	data = raw.duplicate(true)
	return true


func rain() -> bool:
	var m := w.minute%DAY
	match posmod(w.minute/DAY,7):
		0: return m>=855 and m<980
		1: return m>=290 and m<540
		3: return m>=1050 and m<1280
		5: return m>=640 and m<915
	return false


static func road(minute: int) -> String:
	var m := minute%DAY
	match posmod(minute/DAY,7):
		2,5: return MARKET if m>=510 and m<810 else ""
		6: return FEAST if m>=900 and m<1170 else ""
	return ""


func event() -> String:
	var m := w.minute%DAY
	var weekday := posmod(w.minute/DAY,7)
	if weekday in [2,5]:
		if m>=390 and m<510:
			return "Wochenmarkt · Aufbau an der Waage"
		if road(w.minute)==MARKET:
			return "Wochenmarkt · Fuhrwerke bis 13.30 Uhr über die Südgasse"
		if m>=810 and m<900:
			return "Wochenmarkt · Karren rollen ab"
	if weekday==6:
		if m>=810 and m<900:
			return "Lindenfest · Bänder an den Ständen"
		if road(w.minute)==FEAST:
			return "Lindenfest · Umzug und Umleitung bis 19.30 Uhr"
	if rain():
		return "Regen · Stoff wird nass"
	var onset := int({0:855,1:290,3:1050,5:640}.get(weekday,-1))
	if m<onset and m>=onset-40:
		return "Aufziehender Regen"
	return "Nachtwache" if m<390 or m>=1130 else "Werktag"


func advance(c: Dictionary) -> void:
	daily = c.daily
	if area.layout and not area.layout.counts.has("herd") and not area.layout.counts.has("pferd"):
		arrange()
	var now := int(c.time)
	var next := road(now)
	# Die Marktzufahrt ist für die Verkehrsplanung gesperrt. Laufende Wege
	# dürfen ausfahren, zu Fuß bleiben die Marktstände erreichbar.
	if next!=data.road:
		if data.road:
			life.routes.close(data.road,false)
			w.closed.erase(data.road)
			data.road = ""
		if next and not life.routes.blocked.has(next):
			life.routes.close(next,true)
			w.closed[next] = true
			data.road = next
	if now%DAY==0:
		for id: String in data.choices.keys():
			if int(data.choices[id].day)<now/DAY-1:
				data.choices.erase(id)
		for key: String in data.practice.keys():
			if now-int(data.practice[key])>=DAY:
				data.practice.erase(key)
	if not data.pending:
		return
	var job: Dictionary = data.pending
	if c.daily.jail or not _front(c) or c.house!=job.house or c.moving:
		data.pending = {}
		return
	if now>=int(job.until):
		var prior: Dictionary = data.choices.get(job.house,{})
		var day := int(prior.get("day",now/DAY))
		data.choices[job.house] = {"day":day,"choice":job.choice,"ready":job.ready,"thanks":false,
			"late":prior.get("choice","")==LATE}
		data.pending = {}


func due(id: String,day: int) -> bool:
	return day>=0 and day%3==(0 if id in ANCHORS else int(id.right(3))%3)


func start_time(id: String,day: int) -> int:
	return day*DAY+schedules[id][posmod(day,7)]


func deadline(id: String,day: int) -> int:
	return start_time(id,day)+(450 if id in ANCHORS else 240)


func phase(id: String,now: int) -> String:
	var today := now/DAY
	var row: Dictionary = data.choices.get(id,{})
	if row and int(row.day)>=today-1 and int(row.day)<=today:
		if row.choice==LATE and int(row.day)<today and now%DAY>=960:
			return NORMAL
		return row.choice
	if due(id,today):
		if now<start_time(id,today):
			return SOON
		return OPEN if now<deadline(id,today) else MISSED
	if due(id,today-1) and now%DAY<960:
		return MISSED
	return NORMAL


func prepared(key: String) -> bool:
	var at := int(data.practice.get(key,-2*DAY))
	return w.minute>=at and w.minute-at<DAY


func _front(c: Dictionary) -> bool:
	return c.house and not c.inside and c.door==c.house+".front" and c.height==0


func _title(person: String) -> String:
	return "Du" if person=="npc.player" else life.book.people[person].title


func _workplace(c: Dictionary,key: String) -> bool:
	if c.inside or c.height!=0:
		return false
	var row: Array = WORK[key]
	if _front(c) and c.house==row[0]:
		return true
	if c.well and "well" in row[1]:
		return true
	return c.shelter!=null and c.shelter.kind in row[1]


func _awake(c: Dictionary) -> bool:
	if not c.target or c.distance>2.2 or not life.residents.has(c.target):
		return false
	return not area.absent.has(c.target) and not area.asleep(c.target) and not life.residents[c.target].trail


func _beneficiary(id: String) -> String:
	var later: bool = data.choices.get(id,{}).get("late",false)
	return names[id][1] if later or names[id][0]=="npc.player" else names[id][0]


func _credit(who: String) -> String:
	for id: String in data.choices:
		var row: Dictionary = data.choices[id]
		if int(row.day)+1==w.minute/DAY and not row.thanks and row.choice==DONE:
			if who==_beneficiary(id):
				return id
	return ""


func _item(list: Array,verb: String,key: String,label: String,detail: String,reason := "") -> void:
	var option := {"id":"city."+verb+"/"+key,"label":label,"hint":detail}
	if reason:
		option.disabled = reason
	list.append(option)


func actions(c: Dictionary) -> Array:
	var result := []
	if c.daily.jail or c.daily.job or data.pending:
		return result
	if _front(c):
		var id: String = c.house
		var parts := cases[id]
		var state := phase(id,w.minute)
		var key := parts[0]
		var row: Array = WORK[key]
		var ready := prepared(key)
		var minutes := int(row[4 if ready else 3])
		var day := w.minute/DAY
		if state==OPEN:
			var reason := ""
			if w.minute+minutes>deadline(id,day):
				reason = "Nicht mehr rechtzeitig · bis "+Clock.display(deadline(id,day))
			elif not ready and key in ["S","T","U"] and c.daily.exhausted:
				reason = "Erst ausruhen oder den Handgriff vorbereiten"
			_item(result,"help",id,parts[2],"%d Min · %s · %s"%[minutes,"vorbereitet" if ready else "ohne Hilfe",parts[1]],reason)
			if w.minute+2<=deadline(id,day):
				_item(result,"defer",id,"Spättermin für "+_title(names[id][1]),"2 Min · morgen Mittag helfen · "+str(CLAIM[key]))
		elif state==LATE and int(data.choices[id].day)<day and w.minute%DAY>=720 and w.minute%DAY<960:
			_item(result,"relief",id,"Spätschicht · "+parts[2],"Nachholen · "+str(minutes)+" Min",
				"Zu spät für die Ablösung" if w.minute%DAY+minutes>960 else "")
		_item(result,"read",id,"Hauszeichen · "+parts[1],"Anschlag lesen · "+state+" · I für den Folgetag")
	for key: String in WORK:
		if _workplace(c,key) and not prepared(key):
			_item(result,"practice",key,WORK[key][2],"4 Min · derselbe Handgriff geht einen Tag lang schneller")
	if _awake(c):
		var link: Array = contacts[c.target]
		var credit := _credit(c.target)
		if credit:
			_item(result,"thanks",credit,"Von der Hilfe erzählen · "+credit,_title(c.target)+" · 2 Min")
		if not prepared(link[3]):
			_item(result,"contact",c.target,"Nach einem Handgriff fragen",_title(c.target)+" · "+_title(link[1])+" · 5 Min")
	return result


func _result(line: String,minutes := 0,blocked := false) -> Dictionary:
	return {"msg":line,"minutes":minutes,"blocked":blocked}


func act(id: String,c: Dictionary) -> Dictionary:
	if w.minute!=int(c.time) or c.room!=w.room or w.current().distance_squared_to(c.pos)>0.001:
		return _result("Der Ort hat sich geändert.",0,true)
	for option: Dictionary in actions(c):
		if option.id!=id:
			continue
		if option.has("disabled"):
			return _result(option.disabled,0,true)
		var key := id.get_slice("/",1)
		var verb := id.get_slice("/",0)
		match verb:
			"city.practice":
				data.practice[key] = w.minute
				return _result("Geübt · "+str(WORK[key][2]),4)
			"city.contact":
				var link: Array = contacts[key]
				data.practice[link[3]] = w.minute
				return _result("%s zeigt dir den Griff für %s · %s"%[
					_title(key),_title(link[1]),cases[link[2]][2]],5)
			"city.thanks":
				data.choices[key].thanks = true
				# Kein Kauf und kein zweiter Verkauf für eine Händler-Empfehlung.
				if not c.daily.contacts.has(c.target):
					c.daily.contacts[c.target] = 1
				return _result("%s erkennt deine Arbeit an. Ihr kennt euch jetzt."%_title(c.target),2)
			"city.read":
				return _result(_headline(key))
			"city.help","city.defer","city.relief":
				var parts := cases[key]
				var work := parts[0]
				var ready := prepared(work)
				var minutes := 2 if verb=="city.defer" else int(WORK[work][4 if ready else 3])
				var branch := LATE if verb=="city.defer" else DONE
				data.pending = {"house":key,"until":w.minute+minutes,"choice":branch,"ready":ready}
				return _result("Morgen 12 bis 16 Uhr wiederkommen." if branch==LATE else
					parts[2]+" · "+str(minutes)+" Min",minutes)
	return _result("Die Gelegenheit ist vorbei.",0,true)


func _headline(id: String) -> String:
	var phase_id := phase(id,w.minute)
	var parts := cases[id]
	var work: Array = WORK[parts[0]]
	var day := w.minute/DAY
	match phase_id:
		DONE:
			return parts[3]+(" · vorbereitet" if data.choices[id].ready else "")
		LATE:
			return "Nacharbeit · ab Mittag für "+_title(names[id][1]) if int(data.choices[id].day)<day else "Morgen zwischen zwölf und vier nachholen"
		MISSED:
			return "Ohne Hilfe · "+str(work[5])
		NORMAL:
			return "Regulärer Betrieb · nächster Anschlag am Tag "+str(next_day(id)+1)
	return "%s · %s–%s · %s"%[parts[1],Clock.display(start_time(id,day)),Clock.display(deadline(id,day)),parts[2]]


func next_day(id: String) -> int:
	var day := w.minute/DAY
	while not due(id,day) or w.minute>=deadline(id,day):
		day += 1
	return day


func _local(id: String) -> String:
	if not daily:
		return ""
	var supply: Dictionary = daily.supply
	match id:
		"B-002":
			return "Ausgabe · %d Schalen · %s"%[supply.stock.soup,
				"Vertretung" if area.absent.has("npc.sister.luz") else "Ersatzweg am Westtor"]
		"B-029","B-030","B-039","B-049","B-050":
			return "Brot · %d frisch · %d vom Vortag · %d Reserve"%[
				supply.stock.fresh,supply.stock.old,supply.stock.bread_reserve]
		"B-064","B-066","B-229","B-230":
			return "%s · Korn %d · Mehl %d"%[supply.transport,supply.stock.grain,supply.stock.flour]
		"B-078":
			return "Barren am Platz" if hammer() else "Arbeitspause · Amboss still"
		"B-052":
			return daily.yard.result
		"B-051":
			return daily.window.result
		"B-173","B-184","B-185":
			return supply.table
	return ""


func hammer() -> bool:
	if not daily or daily.items.get("iron.01",{}).get("holder","")!="B-078":
		return false
	var who := "npc.smith.hanno"
	var smith := life.residents.get(who) as Life.Resident
	return smith!=null and not area.away.has(who) and smith.at=="B-078" and smith.mode==Life.Mode.STAY and smith.action() not in ["Schlaf","Frühstück","Mittag","Essen","Abendessen","Freizeit","Mahlzeit","Ruhe"]


func hint(c: Dictionary) -> String:
	if _front(c):
		return "Leertaste · "+_headline(c.house)
	if c.inside or c.height!=0:
		return ""
	if c.stall and daily:
		return "Brot · %d frisch · %d alt"%[daily.supply.stock.fresh,daily.supply.stock.old]
	for key: String in WORK:
		if _workplace(c,key) and not prepared(key):
			return "Leertaste · "+str(WORK[key][2])
	if rain() or data.road:
		return event()
	return ""


func status(c: Dictionary) -> Array[String]:
	var result: Array[String] = []
	result.append("%s · %s"%[DISTRICTS.get(c.district,"Aschenfurt"),event()])
	if _front(c) or c.inside:
		var id: String = c.house
		var parts := cases[id]
		var row: Array = WORK[parts[0]]
		var people := names[id]
		var day := next_day(id)
		result.append("%s · %s"%[id,_headline(id)])
		result.append("Hilfe für %s · %s %s"%["dich" if id=="B-001" else _title(people[0]),_title(people[1]),CLAIM[parts[0]]])
		result.append("Tag %d · %s–%s an der Haustür · %s"%[
			day+1,Clock.display(start_time(id,day)),Clock.display(deadline(id,day)),parts[1]])
		result.append("Vorbereitung · %s · %s (%s)"%[row[2],w.map.houses[row[0]].title,row[0]])
		if phase(id,w.minute)==DONE and not data.choices[id].thanks:
			result.append("Am Folgetag persönlich ansprechen · "+_title(_beneficiary(id)))
		var local := _local(id)
		if local:
			result.append(local)
	if _awake(c):
		var link: Array = contacts[c.target]
		result.append("%s · %s · %s (%s)"%[link[0],_title(link[1]),w.map.houses[link[2]].title,link[2]])
	return result
