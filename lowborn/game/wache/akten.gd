extends RefCounted
## Beobachtung, Aussage und zugestelltes Wissen sind getrennt. Es gibt keinen
## gemeinsamen Identitätsschalter für die Wachen.
const Duty := preload("res://game/wache/dienst.gd")
const Life := Duty.Life
const GOLD := "npc.goldsmith.oswin"
const FENCE := "npc.buyer.otto"
const DIET := "npc.herald.diet"
const HEDWIG := "npc.mayor.hedwig"
const RING := "ring.rabenau.01"
const FEE := {"entry":4,"trespass":4,"breakin":4,"attempt":8,"theft":12,"offer":0}
var state: Dictionary
var service: Duty
var life: Life


func setup(duty: Duty) -> void:
	state = duty.state
	service = duty
	life = duty.life


func _at(id: String,building: String) -> bool:
	var r: Life.Resident = life.residents.get(id)
	if state.absent.has(id) or state.jobs.has(id) or service.courier(id,life.walker.minute):
		return false
	return r!=null and r.inside() and r.at==building and r.action()!="Schlaf"


func _sealed(node: String) -> bool:
	if not node.begins_with("B-"):
		return false
	var door := Life.Routes.door(node)
	var pair: Life.Walk.Interiors.Passage = life.walker.book.entries.get(door)
	return life.locks.has(door) or life.held.has(door) or (pair and life.walker.latched.get(pair.id,false))


func _node(ctx: Dictionary) -> String:
	if ctx.inside and life.walker.map.points.has(ctx.house):
		return ctx.house
	var best := INF
	var id := "41"
	for key in life.walker.map.points:
		if key.begins_with("B-"):
			continue
		var distance := life.walker.map.points[key].distance_squared_to(ctx.pos)
		if distance<best:
			best = distance
			id = key
	return id


func _queue(source: String,goal: String,who: String,kind: String,number: String,index: int,now: int) -> void:
	# Ein Zeuge trägt die Aussagen desselben Besuchs gemeinsam zur Meldestelle.
	if kind=="report":
		for pending: Dictionary in state.mail:
			if pending.who==who and pending.number==number and pending.begin<0:
				return
	state.mail.append({"source":source,"goal":goal,"who":who,"kind":kind,
		"number":number,"index":index,"created":now,"begin":-1,"due":-1,"back":-1,
		"nodes":[],"royal":false,"arrived":false})


func _busy(mail: Dictionary,ctx: Dictionary) -> bool:
	if mail.kind!="report":
		return false
	var trace: Dictionary = state.files[mail.number].witnesses[int(mail.index)]
	var job: Dictionary = ctx.daily.get("job",{})
	# Erst die laufende Handlung beobachten. Ein abgebrochener Versuch
	# bleibt meldbar, aber nur ein wirklich gesehener Abschluss zählt mehr.
	return trace.kind=="attempt" and job.get("type","") in ["search","pocket","probe"] and (
		job.get("item","")==trace.item and int(job.get("since",-1))>=int(trace["when"]))


func _send(mail: Dictionary,now: int) -> void:
	var source: String = mail.source
	var goal: String = mail.goal
	if _sealed(source) or state.absent.has(mail.who) or state.jobs.has(mail.who):
		return
	# Ein fester Posten kann sich nicht für einen zweiten Dienst fortbewegen.
	if service.seats.values().has(mail.who):
		return
	if mail.kind=="description" and not _at(mail.who,source):
		return
	for other: Dictionary in state.mail:
		if other.who==mail.who and other.begin>=0 and other.back>now:
			return
	var steps := 0
	if source!=goal:
		var path := life.routes.find(source,goal,false)
		if not path:
			mail.royal = true
			path = life.routes.find(source,goal,true)
		if not path:
			return
		steps = ceili(path.time(false)*0.25)
		mail.nodes = Array(path.nodes)
	# Die zweite Zustellung an Otto benötigt auch bei kurzem Weg Zeit für die Abschrift.
	if mail.kind=="description":
		steps = maxi(14,steps)
	# Keine neue Tour mit absehbarer Überschneidung zur eigenen Übernahme.
	for slot in range(now+6,now+2*steps+7):
		if slot%360==0 and service.roster(slot).values().has(mail.who):
			return
	mail.begin = now
	mail.due = now+steps
	mail.back = mail.due+steps


func couriers(ctx: Dictionary) -> Dictionary:
	var out := {}
	var t := float(ctx.get("tick",int(ctx.time)*4))/4.0
	for mail: Dictionary in state.mail:
		if state.absent.has(mail.who) or state.jobs.has(mail.who) or service.seats.values().has(mail.who):
			continue
		if mail.begin<0 or mail.nodes.is_empty() or t>=mail.back:
			continue
		var path := life.routes.trace(PackedStringArray(mail.nodes),mail.royal,true)
		if not path:
			continue
		var fraction := clampf((t-mail.begin)/maxf(1,mail.due-mail.begin),0,1)
		var direction := 0.001
		if mail.arrived:
			fraction = clampf((mail.back-t)/maxf(1,mail.back-mail.due),0,1)
			direction = -direction
		out[mail.who] = {"pos":path.sample(fraction),"face":path.sample(fraction-direction).direction_to(
			path.sample(fraction+direction))}
	return out


func _notify(daily: Dictionary,person: String,now: int) -> void:
	if not daily.notices.has(person):
		daily.notices[person] = {}
	if not daily.notices[person].has(RING):
		daily.notices[person][RING] = now


func _ring(ctx: Dictionary) -> void:
	var daily: Dictionary = ctx.daily
	var item: Dictionary = daily.items.get(RING,{})
	if item.is_empty() or item.holder=="B-138":
		return
	var now := int(ctx.time)
	var t := posmod(now,1440)
	var ledger: Dictionary = state.ring
	if not ledger.has("loss") and t>=495 and _at(HEDWIG,"B-138"):
		ledger.loss = now
	if not ledger.has("loss") or (ctx.get("blocked",false) and ctx.get("door","") in ["","B-074.front","B-158.front"]):
		return
	if not ledger.has("sent") and _at(HEDWIG,"B-158") and _at(DIET,"B-158"):
		_notify(daily,DIET,now)
		ledger.sent = now
	if not ledger.has("sent"):
		return
	# Diet selbst muss die Goldschmiede betreten. Eine verzögerte Tür verzögert den Aushang.
	if not ledger.has("board") and _at(DIET,"B-074") and _at(GOLD,"B-074"):
		_notify(daily,GOLD,now)
		ledger.board = now
		_queue("B-074","B-071","npc.stadt.113","description","",-1,now)


func _incident(event: Dictionary,ctx: Dictionary) -> Dictionary:
	var owner: String = event.get("owner","")
	var pocket: bool = event.get("pocket",false)
	# Die Reservierung und ihr erfolgreicher Griff sind derselbe Vorgang am Opfer.
	if pocket and event.kind=="theft" and state.pocket:
		var hand: Dictionary = state.files[state.pocket]
		state.pocket = ""
		if not hand.closed and hand.owner==owner and hand.target==event.get("item","") and int(ctx.time)-int(hand["when"])<=8:
			return hand
	var visitor: bool = (ctx.inside or ctx.house and event.kind in ["attempt","breakin"]) and not pocket and event.kind!="offer"
	if visitor and state.visit and state.files.has(state.visit):
		var same: Dictionary = state.files[state.visit]
		var matches: bool = not same.owner or not owner or same.owner==owner or ctx.house in [owner,same.owner]
		if not same.closed and same.house==ctx.house and matches:
			if owner and owner!=ctx.house:
				same.owner = owner
			return same
	state.serial += 1
	var id := "A-%06d" % int(state.serial)
	var note := {"id":id,"when":int(ctx.time),"house":ctx.house,"owner":owner,
		"node":_node(ctx),"room":ctx.room,"witnesses":[],"informed":{},"fee":0,
		"items":[],"cash":0,"closed":false,"search":-1,"last":-1,"review":-1,
		"expires":-1,"reviewed":false,"public":false,"response":"","entered":ctx.inside,
		"target":event.get("item","")}
	state.files[id] = note
	if visitor:
		state.visit = id
	elif pocket:
		state.pocket = id if event.kind=="attempt" else ""
	return note


func _authority(point: Dictionary,ctx: Dictionary) -> bool:
	if point.post=="W09":
		return ctx.house=="B-138" or ctx.get("district","")=="reich" or point.node=="52" and ctx.get("district","")==""
	if point.post>="W10":
		return ctx.get("district","") in ["burg","hof","krone"] or point.node in ["61","72","71","70","80","81"]
	return ctx.get("district","") not in ["burg","hof","krone"]


func _confirm(note: Dictionary,id: String,observed: int) -> void:
	if observed>note.last:
		note.last = observed
		note.review = observed+1440
		note.expires = observed+2880
		note.reviewed = false
	note.informed[id] = note.expires


func _deliver(note: Dictionary,trace: Dictionary,id: String,now: int,ctx: Dictionary) -> void:
	if note.closed or trace.delivered.has(id):
		return
	trace.delivered.append(id)
	var city: bool = service.seats.get("W04","")==id
	if city:
		note.public = true
	if trace.named and trace.fee>0:
		_confirm(note,id,trace["when"])
		note.fee = maxi(note.fee,trace.fee)
		if trace.kind=="theft":
			if trace.item and trace.item not in note.items:
				note.items.append(trace.item)
			note.cash = maxi(note.cash,trace.cash)
	if now>=trace["when"]+2880:
		return
	if note.search<now:
		note.search = now+12
	var home: String = service.seats.find_key(id) if service.seats.values().has(id) else ""
	if not note.response and (city or home in ["W09","W10","W11","W12"]):
		var authority := "Stadt" if city else ("Privat" if home=="W09" else "Hof")
		var order := service.dispatch(ctx,note.node,note.search,"Suche",authority)
		if not order.is_empty():
			note.response = order.id
			if note.informed.has(id):
				note.informed[order.id] = note.expires


func record(event: Dictionary,ctx: Dictionary,sense: Dictionary,guards: Dictionary) -> Dictionary:
	if not FEE.has(event.kind):
		return {}
	var note := _incident(event,ctx)
	var now := int(ctx.time)
	for id: String in sense.witnesses:
		var view: Dictionary = sense.witnesses[id]
		if not view.seen:
			continue
		var named: bool = view.known or (event.get("recognized",false) and event.get("victim","")==id)
		var trace := {"who":id,"when":now,"kind":event.kind,"fee":FEE[event.kind],
			"item":event.get("item",""),"cash":int(event.get("value",0)) if event.get("item","")=="cash" else int(event.get("cash",0)),
			"first":view.first,"room":ctx.room,"named":named,"delivered":[]}
		note.witnesses.append(trace)
		if guards.has(id) and _authority(guards[id],ctx):
			_deliver(note,trace,id,now,ctx)
		var desk: String = service.seats.get("W04","")
		if id!=desk and not ctx.get("blocked",false) and guards.has(desk) and not ctx.inside and guards[desk].pos.distance_to(ctx.pos)<=5.0:
			_deliver(note,trace,desk,now,ctx)
		elif id!=desk:
			_queue(note.node,"41",id,"report",note.id,note.witnesses.size()-1,now)
	return note


func _messages(ctx: Dictionary) -> void:
	var now := int(ctx.time)
	for mail: Dictionary in state.mail.duplicate():
		if mail.arrived:
			if now>=mail.back or state.absent.has(mail.who) or service.seats.values().has(mail.who):
				state.mail.erase(mail)
			continue
		if now-mail.created>=2880:
			state.mail.erase(mail)
			continue
		# Eine Dienstübernahme oder Krankheit unterbricht einen verspäteten Lauf.
		if state.absent.has(mail.who) or state.jobs.has(mail.who) or service.seats.values().has(mail.who) or (
				posmod(now,360)>=354 and service.roster(now+6).values().has(mail.who)):
			mail.begin = -1
			mail.nodes = []
			continue
		var blocked: bool = ctx.get("blocked",false) and ctx.get("door","") in ["",mail.source+".front",mail.goal+".front"]
		if mail.begin<0:
			var door: Dictionary = ctx.daily.get("doors",{}).get(mail.source+".front",{})
			blocked = blocked or door.get("latched",false)
		if mail.begin<0:
			if not blocked and not ctx.get("away",{}).has(mail.who) and not _busy(mail,ctx):
				_send(mail,now)
			if mail.begin<0:
				continue
		if mail.nodes.size()>1 and not life.routes.trace(PackedStringArray(mail.nodes),mail.royal):
			blocked = true
		if blocked or now>=mail.due and _sealed(mail.goal):
			mail.due += 1
			mail.back += 1
			continue
		if now<mail.due:
			continue
		if mail.kind=="report":
			var note: Dictionary = state.files[mail.number]
			if not service.seats.has("W04"):
				mail.back += 1
				continue
			for trace: Dictionary in note.witnesses:
				if trace.who==mail.who and trace["when"]<=mail.begin:
					_deliver(note,trace,service.seats.W04,now,ctx)
		elif mail.kind=="description":
			if not _at(FENCE,"B-071"):
				mail.back += 1
				continue
			_notify(ctx.daily,FENCE,now)
			state.ring.otto = now
		mail.arrived = true


func _contact(note: Dictionary,ctx: Dictionary,id: String,view: Dictionary) -> void:
	var now := int(ctx.time)
	if not view.known or note.informed.get(id,-1)<=now:
		return
	if note.last<now:
		_confirm(note,id,now)
		note.node = _node(ctx)
		note.room = ctx.room
		note.search = now+12
	if view.distance>3.5:
		return
	var tick := int(ctx.get("tick",now*4))
	var warning: Dictionary = state.warning
	if warning.is_empty() or warning.who!=id and warning.last+2<tick:
		state.warning = {"who":id,"first":tick,"last":tick,"number":note.id,"close":false}
	if state.warning.who==id:
		state.warning.last = tick
		state.warning.close = view.distance<=1.45


func advance(ctx: Dictionary,sense: Dictionary,guards: Dictionary) -> void:
	var now := int(ctx.time)
	if state.visit:
		var prior: Dictionary = state.files[state.visit]
		if prior.house!=ctx.house or (not ctx.inside and (prior.entered or now-int(prior["when"])>5)):
			state.visit = ""
		elif ctx.inside:
			prior.entered = true
	_ring(ctx)
	_messages(ctx)
	var warning: Dictionary = state.warning
	var tick := int(ctx.get("tick",now*4))
	if warning:
		var eye: Dictionary = sense.witnesses.get(warning.who,{})
		if warning.last+4<tick or not eye.get("known",false) or eye.get("distance",INF)>3.5 or (
				not guards.has(warning.who) or not _authority(guards[warning.who],ctx)):
			state.warning = {}
	for number: String in state.files.keys():
		var note: Dictionary = state.files[number]
		if note.closed:
			continue
		for trace: Dictionary in note.witnesses:
			if trace.named or trace["when"]+3<now:
				continue
			var view: Dictionary = sense.witnesses.get(trace.who,{})
			if view.get("known",false) and view.first==trace.first and ctx.room==trace.room:
				trace.named = true
				if guards.has(trace.who):
					trace.delivered.erase(trace.who)
					_deliver(note,trace,trace.who,now,ctx)
				if service.seats.has("W04") and service.seats.W04 in trace.delivered and trace.who!=service.seats.W04:
					trace.delivered.erase(service.seats.W04)
					_queue(note.node,"41",trace.who,"report",number,note.witnesses.find(trace),now)
		if note.search<=now:
			note.response = ""
		if note.review>=0 and note.review<=now:
			note.reviewed = true
		if note.expires>=0 and note.expires<=now and number not in state.hearing.get("cases",[]):
			note.closed = true
			note.decision = "verjährt"
			continue
		if note.fee<=0:
			if now-int(note["when"])>=2880:
				note.closed = true
				note.decision = "ohne Zuordnung"
			continue
		if posmod(now,360)==0 and note.public and service.seats.has("W04"):
			var outgoing: String = service.roster(now-1).get("W04","")
			if note.informed.has(outgoing) and not state.absent.has(outgoing):
				note.informed[service.seats.W04] = note.expires
		if not state.hearing.is_empty():
			continue
		for id: String in note.informed.keys():
			if guards.has(id) and sense.witnesses.has(id) and _authority(guards[id],ctx):
				_contact(note,ctx,id,sense.witnesses[id])
