extends "res://game/rpg_gepaeck.gd"
## An dieselben Stadtminuten, Einwohner, Gegenstände und Zeugenaussagen gebunden.
const ATTR := ["Stärke","Geschick","Ausdauer","Wahrnehmung","Charisma"]
const ABILITY := {"quiet":"Schleichen","pocket":"Taschendiebstahl","lock":"Schlosskunde",
	"search":"Durchsuchen","trade":"Feilschen","lore":"Warenkunde","speech":"Menschenkenntnis"}
const GOALS := {"home":"Eine eigene Stube","network":"Vertraute gewinnen","legend":"Von sich reden machen","seal":"Der Wappenring"}
const GOAL_TEXT := {
	"home":"12 K in der Mietstiege B-109 zahlen. Das Fach verkürzt den Heimweg. Bei Ablauf bleiben Belege und das Bett zu Hause.",
	"network":"Zwei Zusagen bei verschiedenen Menschen einlösen oder von Fenna vorgestellt werden. Freunde helfen dir später bei der Lehre.",
	"legend":"Drei verschiedene Gelegenheiten nutzen. Lokale Gerüchte können dir beim Handeln helfen, sie machen dich auch auffälliger.",
	"seal":"Haus Rabenau B-138 erkunden. Das Wappen lässt sich untersuchen, tragen, zurückgeben oder einem Käufer zeigen."
}
const KNOW := {
	Day.ANNET:"Am Steg gibt es morgens Tragearbeit. B-064 nimmt auch Hofbriefe an.",
	Day.LUZ:"Auch ohne Geld bekommst du bei uns Suppe. Im Obdach liegt der Schlafsaal hinter der Wärmestube.",
	Day.TILO:"Manche Gäste lassen den Schlüssel am Gürtel. Wer dich dabei sieht, muss erst die Wache erreichen.",
	Day.HANNO:"Schwere Lasten brauchen beide Hände. Ein Leihstück bleibt auch im Versteck mein Eigentum.",
	Day.FENNA:"Bring mir zwei verschiedene Stücke. Danach reden wir über Mira.",
	Day.MIRA:"Bei einem Wappen zählt die Kerbe mehr als der Glanz des Silbers."
}


func attribute(title: String) -> int:
	return 1+mini(2,state.practice.get(title,{}).size()/2)


func learn(title: String,key: String) -> void:
	var practice: Dictionary = state.practice.get(title,{})
	if practice.size()<4 and not practice.has(key):
		practice[key] = d.time
		state.practice[title] = practice


func report(_c: Dictionary) -> Array:
	var result := []
	for goal: String in GOALS:
		var flag := "Offen"
		if state.goals.has(goal):
			flag = "Erreicht an Tag %d"%(1+int(state.goals[goal])/1440)
		if goal=="home" and state.goals.has(goal):
			flag += " · gemietet" if int(d.rent)>int(d.time) else " · Beleg in B-109"
		result.append({"title":GOALS[goal],"subtitle":flag,"body":GOAL_TEXT[goal],"goal":goal})
	return result


func _relation(who: String) -> Dictionary:
	return state.contacts.get(who,{"trust":1 if d.contacts.has(who) else 0,"gift":-1,"due":0,
		"met":-1,"debt":0,"loan":0,"broke":false,"done":false,"asked":false,"gossip":""})


func _social(c: Dictionary,list: Array) -> void:
	var who: String = c.target if c.target else c.near
	if not who or not c.people.has(who) or c.people[who]>2.5 or not c.life.residents.has(who):
		return
	if c.life.residents[who].action()=="Schlaf" or day._moving(c,who):
		return
	var npc: String = c.life.residents[who].person.title
	var r := _relation(who)
	var suffix := "/"+who
	var clean: bool = state.soil<60 and wearing("extra.smock")
	var standing := int(r.trust)+(1 if clean else 0)+attribute("Charisma")-1
	if (c.gate or c.house in ["B-158","B-173","B-184","B-138"]) and wearing("extra.hood"):
		standing -= 1
		row(list,"uncover"+suffix,"Gesicht zeigen","Gugel abnehmen · erleichtert ein Gespräch")
	if state.goals.has("legend") and r.gossip!="berichtigt" and int(d.alert.get(who,0))>0:
		standing -= 1
	if int(r.met)>=0 and not r.broke:
		for key: String in d.notices.get(who,{}):
			if day._carried(key) and day._item(key).stolen:
				row(list,"deny"+suffix,"Verlust bestreiten","Das vermisste Stück ist noch bei dir. Es könnte dich verraten.","",true)
				break
	var today := int(d.time)/1440
	row(list,"ask"+suffix,"Gespräch · "+npc,"2 Min · nach Arbeit und dem Viertel fragen")
	if c.people[who]<=1.65:
		row(list,"watch"+suffix,"Beobachten · "+npc,"2 Min · auf Schlüssel und Geld achten")
	if r.broke:
		row(list,"sorry"+suffix,"Um Verzeihung bitten","5 Min · erst die Sache wiedergutmachen")
	elif int(r.due)>0:
		row(list,"favor"+suffix,"Verabredung einlösen","Bis Tag %d · eine Portion Brot übergeben"%(1+int(r.due)/1440),"Brot fehlt" if not _loaf() else "",true)
	elif not r.done and int(r.met)>=0:
		row(list,"promise"+suffix,"Einen Botengang zusagen","Bis morgen zur selben Zeit Brot zurückbringen · 1 Min","",true)
	if int(r.gift)!=today and _loaf():
		row(list,"gift"+suffix,"Brot schenken","2 Min · kein Versprechen damit eingelöst","",true)
	if int(r.debt)>0:
		row(list,"repay"+suffix,"Schuld begleichen","3 K · das Pfand zurücknehmen",day._check_funds(3) if day.weight()<day._load_limit(d) else "Erst Platz schaffen",true)
	elif r.done and int(r.trust)>0 and int(d.purses.get(who,0))>=3 and day._carried(Day.KIT) and not wearing(Day.KIT):
		row(list,"credit"+suffix,"Drei Kupfer leihen","Werkzeug für zwei Tage als Pfand abgeben","",true)
	if not r.asked and int(r.met)>=0 and not r.broke:
		if standing>=2 or (not r.broke and int(r.trust)>0):
			row(list,"help"+suffix,"Um einen Hinweis bitten","3 Min · deine Bekanntschaft nutzen")
		row(list,"bluff"+suffix,"Eine Empfehlung vortäuschen","2 Min · eine Lüge kann Vertrauen kosten","",true)
	if (r.done or int(r.met)>=0 and standing>=1) and not r.broke:
		var lesson := _lesson(who)
		if not state.training.has(lesson):
			var use_favor: bool = r.done and not r.asked
			row(list,"learn"+suffix,"Unterricht · "+str(ABILITY[lesson]),"30 Min · "+("Gefallen einlösen" if use_favor else "%d K"%_tuition(r)),
				"" if use_favor else day._check_funds(_tuition(r)),true)
	if int(r.met)>=0 and int(d.alert.get(who,0))>0:
		row(list,"bribe"+suffix,"Schweigegeld anbieten","3 K · kann abgelehnt werden · keine Löschung von Beweisen",day._check_funds(3),true)
	if int(r.met)>=0 and state.goals.has("legend") and int(d.alert.get(who,0))>0 and not str(r.gossip).begins_with("denied/") and r.gossip!="berichtigt":
		row(list,"rumor"+suffix,"Über Gerüchte reden","3 Min · persönlich richtigstellen")


func _friends() -> int:
	var total := 0
	for person: Dictionary in state.contacts.values():
		if person.done and not person.broke and int(person.trust)>0:
			total += 1
	return total


func _tuition(person: Dictionary) -> int:
	return 2 if person.done and _friends()>=2 else 4


func _lesson(who: String) -> String:
	match who:
		Day.TILO: return "pocket"
		Day.LUZ: return "speech"
		Day.ANNET: return "quiet"
		Day.HANNO: return "lock"
		Day.FENNA: return "trade"
		Day.MIRA: return "lore"
	return ABILITY.keys()[posmod(who.hash(),ABILITY.size())]


func _loaf() -> String:
	for id: String in day._held("player"):
		if bread(id):
			return id
	return ""


func _talk(c: Dictionary,verb: String,who: String) -> Dictionary:
	var r := _relation(who)
	state.contacts[who] = r
	var npc: String = c.life.residents[who].person.title
	var start := npc+" · "
	var subject: String = KNOW.get(who,"Ich bin hier als "+str(c.life.residents[who].person.role)+". Versuch es für Arbeit am Lastenhof B-005.")
	match verb:
		"uncover":
			state.gear.erase("Kopf")
			return day._result(start+"Danke. So kann ich mit dir sprechen.",1)
		"deny":
			for key: String in d.notices.get(who,{}):
				if day._carried(key) and day._item(key).stolen:
					r.gossip = "denied/"+key
					break
			return day._result(start+"Du weißt also von nichts? Ich werde noch einmal nachsehen.",2)
		"ask":
			if str(r.gossip).begins_with("denied/"):
				var hidden := str(r.gossip).get_slice("/",1)
				if wearing(hidden) or day._item(hidden).holder in [who,"evidence"]:
					r.broke = true
					r.trust = -1
					r.gossip = "widerlegt"
					return day._result(start+"Du hast mich angelogen. Dieses Stück erkenne ich.",1)
			r.met = d.time
			d.contacts[who] = maxi(1,int(d.contacts.get(who,0)))
			day._skill("speech",who)
			learn("Charisma",who)
			if wearing(Day.SEAL) and who in [Day.OTTO,Day.OSWIN,Day.HEDWIG,Day.MIRA]:
				d.alert[who] = maxi(40,int(d.alert.get(who,0)))
				return day._result(start+"Dieses Wappen kenne ich. Woher hast du den Ring?",2)
			if r.broke:
				return day._result(start+"Ich warte noch auf eine Entschuldigung.",1)
			if wearing("extra.hood") and (c.gate or c.house in ["B-158","B-173","B-184","B-138"]):
				return day._result(start+"Nimm die Kapuze ab, wenn du mehr erfahren willst.",1)
			return day._result(start+subject,2)
		"watch":
			var hints := []
			if day._trained("speech"):
				hints.append("hält Abstand" if r.trust<1 or int(d.alert.get(who,0))>20 else "wirkt offen")
			for id: String in day._held(who):
				if day._item(id).group:
					hints.append("Schlüssel am Gürtel")
			hints.append("Münzen klimpern" if int(d.purses.get(who,0))>0 else "kein Klimpern")
			learn("Wahrnehmung",who)
			return day._result(start+" · ".join(hints)+". Eine Momentaufnahme.",2)
		"promise":
			r.due = int(d.time)+1440
			return day._result(start+"Bring mir bis morgen um diese Zeit ein Brot. Hier oder unterwegs.",1)
		"gift","favor":
			var id := _loaf()
			day._move(id,who)
			day._receipt("Übergeben",0,id)
			r.gift = int(d.time)/1440
			if verb=="favor":
				r.done = true
				r.due = 0
				r.trust = 3
				return day._result(start+"Auf dich ist Verlass. Ich schulde dir einen Gefallen.",2)
			r.trust = maxi(1,int(r.trust))
			return day._result(start+"Hab Dank. Du solltest selbst auch etwas essen.",2)
		"sorry":
			r.broke = false
			r.trust = 0
			r.done = false
			r.asked = false
			return day._result(start+"Schon gut. Zeig mir, dass ich mich auf dich verlassen kann.",5)
		"help","bluff":
			if verb=="bluff" and not day._trained("speech") and attribute("Charisma")<2:
				r.trust = -1
				r.broke = true
				return day._result(start+"Die Geschichte glaube ich dir nicht.",2)
			r.asked = true
			if not str(r.gossip).begins_with("denied/"):
				r.gossip = str(c.time)+"/"+str(c.house)
			if who==Day.ANNET:
				subject = "Am Steg ist heute noch Arbeit." if d.supply.stock.loads>0 and d.accounts.freight>=3 else "Man hat gerade keine Last übrig."
			elif who==Day.TILO:
				subject = "Lenz schaut am Abend nach dem Packhof. Im Schankraum kann man ihn vorher treffen."
			elif who==Day.LUZ:
				subject = "Ich halte dir hier Wasser bereit."
				d.thirst = 0
			else:
				subject = "Für einen stillen Zugang achte auf den Schichtwechsel. "+subject
			return day._result(start+"Hinweis · "+subject,3)
		"learn":
			var lesson := _lesson(who)
			if r.done and not r.asked:
				r.asked = true
			else:
				day._charge("households",_tuition(r),"Unterricht",who)
			state.training[lesson] = who
			day._skill(lesson,"Unterricht."+who)
			return day._result(start+str(ABILITY[lesson])+" geübt. Wende es jetzt selbst an.",30)
		"bribe":
			if int(r.trust)<2 or c.life.residents[who].person.role.to_lower().contains("wach"):
				r.trust -= 1
				var out := day._result(start+"Behalt dein Geld. Das werde ich melden.",1)
				out.crime = day._crime("attempt","",who,5)
				return out
			day._charge("households",3,"Schweigegeld",who)
			d.alert[who] = maxi(0,int(d.alert[who])-20)
			return day._result(start+"Ich höre dir noch einmal zu. Die Aussage bleibt.",3)
		"credit":
			if not Day.Supply.pawn(d,who,3):
				return day._deny("Keine Deckung für das Pfand.")
			day._move(Day.KIT,"pledge:"+who)
			r.loan = int(d.time)+2880
			r.debt = 3
			day._receipt("Pfandkredit",3,who)
			return day._result(start+"In zwei Tagen verfällt dein Pfand.",2)
		"repay":
			if not Day.Supply.pawn(d,who,-3):
				return day._deny("Zu wenig Kupfer.")
			r.debt = 0
			day._move(Day.KIT,"player")
			day._receipt("Ausgelöst",-3,who)
			return day._result(start+"Hier ist dein Werkzeug.",2)
		"rumor":
			r.gossip = "berichtigt"
			return day._result(start+"Ich habe deine Seite gehört. Die anderen musst du selbst überzeugen.",3)
	return day._deny("Gespräch beendet.")


func actions(c: Dictionary) -> Array:
	var list := []
	if d.jail or d.job:
		return list
	var hour := int(d.time)%1440
	var open := hour>=480 and hour<1080
	var counter: bool = day._front(c) or (c.inside and c.room=="b"+str(c.house).right(3)+".stube")
	if open and ((c.house in Day.BAKERIES and counter) or c.stall):
		var why := day._capacity(Day.BREAD)
		if int(d.supply.stock.old)+int(d.supply.stock.fresh)<=0:
			why = "Auslage leer"
		row(list,"loaf","Brot vom Stand nehmen","1 Last · 1 Min · Diebstahl · sichtbar",why,true)
	if _tailor(c) or (open and counter and c.house in ["B-051","B-032"]):
		for id: String in Day.EXTRAS:
			var obj := day._item(id)
			if obj.holder not in ["shop","used"]:
				continue
			var why := day._capacity(id)
			var price := _price(id)
			if not why:
				why = day._check_funds(price)
			row(list,"buy/"+id,"Kaufen · "+str(obj.name)+" · %d K"%price,"1 Min · %d Last · "%obj.weight+str(EFFECT.get(id,"")),why,true)
	if _water(c):
		row(list,"wash","Waschen","6 Min · Schmutz entfernen")
	if c.desk:
		row(list,"sit","Aufstehen" if state.sitting else "Hinsetzen und verschnaufen","1 Min · aufstehen" if state.sitting else "10 Min · etwas Müdigkeit abbauen")
		row(list,"look","Genauer hinsehen · "+str(c.feature),"2 Min · Einrichtung und erreichbare Dinge")
		if c.home or (c.house==Day.ROOMS and d.rent>d.time):
			row(list,"candle","Kerze löschen" if lit_room(c) else "Kerze anzünden","1 Min · Licht für zwei Stunden")
			row(list,"dry","Kleider trocknen","20 Min · am Herd oder im eigenen Raum")
		if c.feature in ["Truhe","Bett","Tisch","Theke","Schrank"] or c.home:
			row(list,"hide","Deckung verlassen" if state.hidden else "In Deckung gehen","1 Min · Bewegung hebt die Deckung auf")
	if c.door and c.kind in ["window","balcony"]:
		row(list,"peer","Durch das Fenster sehen","1 Min · im Dunkeln hilft Licht")
	if day._carried("pass.court"):
		row(list,"read","Lieferbrief lesen","1 Min · Ziel und Frist")
	_social(c,list)
	return list


func _price(id: String) -> int:
	return maxi(1,int(day._item(id).value)-(1 if day._trained("trade") and day._item(id).value>=4 else 0))


func act(id: String,c: Dictionary) -> Dictionary:
	for entry: Dictionary in actions(c):
		if entry.id!=id:
			continue
		if entry.get("disabled",""):
			return day._deny(entry.disabled)
		var verb := id.trim_prefix("rpg.").get_slice("/",0)
		var key := id.get_slice("/",1)
		match verb:
			"buy":
				var payment := _price(key)
				day._skill("trade",key)
				return day._purchase(key,"tailor",payment)
			"loaf":
				if not Day.Supply.take_loaf(d,"Brotgriff"):
					return day._deny("Kein Laib mehr da.")
				var piece := day._loaf_id()
				var item := day._item(piece)
				day._move(piece,"player")
				item.owner = Day.IDA
				item.stolen = true
				item.taken = d.time
				day._receipt("Brotgriff",0,piece)
				var result := day._result("Brot eingesteckt · fremdes Eigentum",1)
				result.crime = day._crime("theft",piece,Day.IDA,3,2)
				return result
			"look":
				learn("Wahrnehmung",c.room)
				return day._result("%s · %d eigene Dinge hier · I öffnet die Tasche"%[c.feature,nearby(c).size()],2)
			"wash":
				state.soil = 0
				return day._result("Gesicht und Hände sind sauber.",6)
			"sit":
				if state.sitting:
					state.sitting = ""
					return day._result("Aufgestanden.",1)
				state.sitting = c.room
				d.tired = maxi(0,int(d.tired)-6)
				return day._result("Kurz ausgeruht.",10)
			"dry":
				state.wet = 0
				return day._result("Kleidung getrocknet.",20)
			"hide":
				state.hidden = "" if state.hidden else c.room
				return day._result("In Deckung · bleib stehen" if state.hidden else "Deckung verlassen",1)
			"candle":
				state.candle[c.room] = 0 if lit_room(c) else int(d.time)+120
				return day._result("Ein Licht brennt." if lit_room(c) else "Licht gelöscht.",1)
			"peer":
				var status := "Dunkel · du erkennst wenig"
				if not c.dark or c.lit:
					status = ("Riegel vorgelegt" if c.latched else "Riegel offen")+" · "+("Bewegung in der Nähe" if c.people else "Niemand in Sicht")
				return day._result(status,1)
			"read":
				return day._result("Einlass am Liefertor. Hofküche B-184, vor 12 Uhr gegen 3 Kupfer abgeben.",1)
			_: return _talk(c,verb,key)
	return day._deny("Diese Gelegenheit ist vorbei.")


func lit_room(c: Dictionary) -> bool:
	return int(state.candle.get(c.room,0))>int(c.time)


func prepare(c: Dictionary) -> void:
	if not state:
		return
	if lit_room(c) or state.lit and wearing("extra.lamp"):
		c.lit = true
	if c.room and state.hidden==c.room and not c.moving:
		c.cover = "low"
		c.quiet = true
	c.lined = state.pocket and wearing("extra.coat")
	c.hood = wearing("extra.hood")
	c.steady = attribute("Geschick")>1
	c.strong = attribute("Stärke")>1
	c.wet = state.wet>50


func _milestones() -> void:
	var goals: Dictionary = state.goals
	if d.rent>d.time and not goals.has("home"):
		goals.home = d.time
	if not goals.has("network") and (d.introduced or _friends()>=2):
		goals.network = d.time
	if day._carried(Day.SEAL) and not goals.has("seal"):
		goals.seal = d.time
	if d.skills.pocket.size()+d.skills.search.size()>=3 and not goals.has("legend"):
		goals.legend = d.time


func completed(id: String,c: Dictionary) -> void:
	sync()
	if id in ["a.deliver","a.forge","a.report"]:
		learn("Stärke",id+str(int(d.time)/1440))
		learn("Ausdauer",id+str(int(d.time)/1440))
		state.soil = mini(100,int(state.soil)+18)
	if id in ["a.confirm","a.rush","a.align"]:
		learn("Geschick",c.target if c.target else c.house)
	if id=="a.confirm" and d.receipts and d.receipts[-1].delta>0:
		day._skill("trade",d.receipts[-1].item)
	_milestones()


func advance(c: Dictionary,rain: bool) -> void:
	if state.opened:
		for key: String in state.opened.keys():
			if not c.desk or d.jail or key.get_slice("/",0)!=c.room:
				state.opened.erase(key)
	if state.placed and c.people:
		return_lost(c)
	if c.moving or c.room!=state.sitting or d.jail:
		state.sitting = ""
	if c.moving or c.room!=state.hidden:
		state.hidden = ""
	if d.jail:
		state.lit = false
	if state.lit:
		state.oil = maxi(0,int(state.oil)-1)
		if state.oil==0:
			state.lit = false
			record("Deine Laterne ist erloschen.")
	if rain and not c.inside and not wearing("extra.hood") and not wearing("extra.cloak"):
		state.wet = mini(100,int(state.wet)+3)
	elif int(d.time)%3==0:
		state.wet = maxi(0,int(state.wet)-1)
	if c.moving:
		state.walk += 1
		if int(state.walk)%20==0:
			state.soil = mini(100,int(state.soil)+2)
			if day.soft():
				d.items[Day.SOLES].condition = maxi(0,condition(Day.SOLES)-4)
			if wearing("extra.pack") and day.weight()>=10:
				d.items["extra.pack"].condition = maxi(0,condition("extra.pack")-2)
			if attribute("Ausdauer")>1:
				d.tired = maxi(0,int(d.tired)-1)
	for who: String in state.contacts:
		var r: Dictionary = state.contacts[who]
		if r.due and int(d.time)>int(r.due):
			r.due = 0
			r.broke = true
			r.trust = -1
			record("Eine Zusage ist verfallen · "+c.life.residents[who].person.title)
		if r.debt and int(d.time)>=int(r.loan):
			r.debt = 0
			day._move(Day.KIT,"shop")
			record("Dein Pfand ist verfallen. Werkzeug ist wieder in der Schmiede erhältlich.")
	if not d.rent:
		for id: String in state.placed.keys():
			if state.placed[id].get("lease",false):
				state.placed.erase(id)
				day._move(id,"claim")
				day._receipt("Mietende",0,id)
