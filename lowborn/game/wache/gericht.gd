extends RefCounted
## Festsetzung, Beweisprüfung und Vollzug sind einzelne Übergänge. Die Quittung
## referenziert dieselben Stück- und Fallnummern wie Inventar und Zeugenaussage.
const Duty := preload("res://game/wache/dienst.gd")
const Life := Duty.Life
const Clock := Life.Clock
const JUDGE := "npc.dienst.107"
const TOMAS := "npc.jailer.tomas"
const CELL := "b163.fach"
const ENTRY := "b163.stube"
var state: Dictionary
var duty: Duty


func setup(service: Duty) -> void:
	duty = service
	state = service.state


func _actor(person: String,building: String) -> bool:
	var r: Life.Resident = duty.life.residents.get(person)
	if state.absent.has(person) or state.jobs.has(person) or duty.courier(person,duty.life.walker.minute):
		return false
	return r!=null and r.inside() and r.at==building and r.action() not in ["Schlaf","Mittag"]


func _active(note: Dictionary,who: String,now: int) -> bool:
	return not note.closed and note.fee>0 and note.informed.get(who,-1)>now


func _counts(ctx: Dictionary,id: String) -> Array:
	var result := []
	for note: Dictionary in state.files.values():
		if _active(note,id,ctx.time):
			result.append(note.id)
	return result


func _surrender(ctx: Dictionary) -> Dictionary:
	if not state.warning:
		return {"msg":"Keine Ansprache in Hörweite."}
	var warning: Dictionary = state.warning
	var cases := _counts(ctx,warning.who)
	if cases.is_empty():
		return {"msg":"Es liegt keine bestätigte Aussage vor."}
	var note: Dictionary = state.files[warning.number]
	var now := int(ctx.time)
	var path := duty.life.routes.find(note.node,"B-163",false)
	if not path:
		path = duty.life.routes.find(note.node,"B-163",true)
	if not path and note.node!="B-163":
		return {"msg":"Der Weg zur Aufnahme ist gesperrt."}
	var delay := 0
	var escort: String = warning.who
	var point: Dictionary = duty.posts(ctx).get(escort,{})
	if point.get("post","") not in Duty.PATROLS:
		var order := duty.dispatch(ctx,note.node,now+55,"Geleit")
		if order:
			escort = order.id
			delay = order.reach-now
		else:
			# Ein Wartetermin ersetzt niemals eine herbeigezauberte Streife.
			escort = ""
	var duration := ceili(path.time(false)*0.25) if path else 0
	state.hearing = {"cases":cases,"stage":"escort","issued":now,"escort":escort,
		"node":note.node,"duration":duration,"arrival":now+duration+delay,
		"amount":0,"due":-1,"held":[],"chosen":"","judge":""}
	ctx.daily.jail = true
	state.warning = {}
	state.visit = ""
	state.pocket = ""
	return {"msg":"Du stellst dich. Die Streife begleitet dich zur Aufnahme am Ratsberg.",
		"minutes":maxi(1,delay+duration)}


func _hold(ctx: Dictionary,h: Dictionary) -> void:
	for key: String in ctx.daily.items:
		var item: Dictionary = ctx.daily.items[key]
		if item.holder=="player":
			item.holder = "custody"
			h.held.append(key)
	ctx.daily.load = 0


func _return(ctx: Dictionary,h: Dictionary) -> void:
	for key: String in h.held:
		var item: Dictionary = ctx.daily.items[key]
		if item.holder=="custody":
			item.holder = "player"
			ctx.daily.load += int(item.weight)
	h.held.clear()


func _verify(ctx: Dictionary,h: Dictionary) -> void:
	var daily: Dictionary = ctx.daily
	for number: String in h.cases:
		var note: Dictionary = state.files[number]
		if note.closed or note.owner==h.judge:
			continue
		var amount := 0
		for trace: Dictionary in note.witnesses:
			if trace.named and not trace.delivered.is_empty():
				amount = maxi(amount,trace.fee)
		if amount<=0:
			continue
		h.amount += amount
		var receipt := {"number":number,"when":int(ctx.time),"fee":amount,"items":[],"cash":0}
		for key: String in note.items:
			if not daily.items.has(key):
				continue
			var item: Dictionary = daily.items[key]
			if item.holder=="custody" and item.stolen and item.owner==note.owner:
				item.holder = "evidence"
				receipt.items.append(key)
		var coins := mini(int(note.cash),mini(daily.cash,daily.loot.get(note.owner,0)))
		if coins>0:
			receipt.cash = coins
			daily.cash -= coins
			daily.sum_fines += coins
			daily.loot[note.owner] -= coins
			if daily.loot[note.owner]==0:
				daily.loot.erase(note.owner)
			state.recovered[note.owner] = int(state.recovered.get(note.owner,0))+coins
		state.receipts[number] = receipt


func _release(ctx: Dictionary,decision: String) -> Dictionary:
	var h: Dictionary = state.hearing
	_return(ctx,h)
	for number: String in h.cases:
		var note: Dictionary = state.files[number]
		if not note.closed:
			note.closed = true
			note.decision = decision
			note.end = int(ctx.time)
			note.search = -1
	ctx.daily.jail = false
	state.hearing = {}
	state.warning = {}
	state.releases += 1
	return {"teleport":"B-163","room":ENTRY,"msg":decision+" · Du bist frei. Deine Habe ist zurück."}


func _sentence(ctx: Dictionary,pay: bool) -> Dictionary:
	var h: Dictionary = state.hearing
	if h.is_empty() or h.stage!="choice":
		return {}
	if pay:
		if ctx.daily.cash<h.amount:
			return {"msg":"Nicht genug Kupfer für die Geldstrafe."}
		ctx.daily.cash -= h.amount
		# Wie beim Einkauf zuerst eigenes Geld verwenden. Bereits ausgegebene
		# Beute darf später nicht vom nächsten Lohn ein zweites Mal abgehen.
		var left := int(ctx.daily.cash)
		for owner: String in ctx.daily.loot.keys():
			var amount := mini(left,int(ctx.daily.loot[owner]))
			if amount>0:
				ctx.daily.loot[owner] = amount
				left -= amount
			else:
				ctx.daily.loot.erase(owner)
		ctx.daily.sum_fines += h.amount
		state.treasury += h.amount
		return _release(ctx,"Geldstrafe bezahlt")
	h.stage = "jail"
	h.due = int(ctx.time)+mini(720,int(h.amount)*30)
	return {"teleport":"B-163","room":CELL,
		"msg":"Ersatzhaft bis "+Clock.display(h.due)+" Uhr. Wasser und Essen sind gesichert."}


func act(id: String,ctx: Dictionary) -> Dictionary:
	match id:
		"watch.give":
			if not state.hearing:
				return _surrender(ctx)
		"watch.pay","watch.serve":
			return _sentence(ctx,id=="watch.pay")
		"watch.wait":
			var h: Dictionary = state.hearing
			if h:
				if h.stage=="jail":
					return {"minutes":maxi(1,h.due-int(ctx.time)),"msg":"Du wartest bis zur Entlassung."}
				if h.stage=="escort" or h.stage=="review":
					return {"minutes":maxi(1,h.due-int(ctx.time)) if h.due>ctx.time else 10,
						"msg":"Du wartest auf die nächste Prüfung."}
	return {}


func actions(ctx: Dictionary) -> Array:
	var h: Dictionary = state.hearing
	if not h:
		if state.warning:
			return [{"id":"watch.give","label":"Mich stellen","hint":"Aussagen beim Gericht prüfen lassen"}]
		return []
	if h.stage=="choice":
		var pay := {"id":"watch.pay","label":"%d Kupfer zahlen" % h.amount,"hint":"Einmalige Geldstrafe"}
		if ctx.daily.cash<h.amount:
			pay.disabled = "Zu wenig Kupfer"
		return [pay,{"id":"watch.serve","label":"%d Stunden Haft" % mini(12,int(h.amount)*30/60),
			"hint":"Anstelle der Zahlung"}]
	return [{"id":"watch.wait","label":"Bis zur Entlassung" if h.stage=="jail" else "Warten",
		"hint":"Wasser und Verpflegung sind gesichert"}]


func summary() -> String:
	var h: Dictionary = state.hearing
	if not h:
		return "Halt! Stell dich oder flieh." if state.warning else ""
	match h.stage:
		"escort": return "Geleit zur Stadthaft"
		"review": return "Aufnahme · Gericht ab "+Clock.display(h.due)
		"choice": return "Urteil · %d Kupfer oder Ersatzhaft" % h.amount
		"jail": return "Haft bis "+Clock.display(h.due)
	return ""


func advance(ctx: Dictionary,nearby: int) -> Dictionary:
	var h: Dictionary = state.hearing
	var now := int(ctx.time)
	if not h:
		var w: Dictionary = state.warning
		if w and w.close and w.last-w.first>=4 and (nearby>=2 or ctx.get("trapped",false)):
			return _surrender(ctx)
		return {}
	if h.stage=="escort":
		if now-h.issued>180:
			# Ohne Geleit gab es weder eine Aufnahme noch ein Urteil.
			ctx.daily.jail = false
			state.hearing = {}
			return {"msg":"Kein Geleit verfügbar. Du darfst gehen, die Meldung bleibt offen."}
		if not h.escort:
			var order := duty.dispatch(ctx,h.node,now+55,"Geleit")
			if order:
				h.escort = order.id
				h.arrival = order.reach+h.duration
			return {}
		if now<h.arrival or duty.life.locks.has("B-163.front"):
			return {}
		h.stage = "review"
		h.due = maxi(now+15,now-posmod(now,1440)+600)
		_hold(ctx,h)
		return {"teleport":"B-163","room":ENTRY,"msg":"Aufnahme am Ratsberg. Deine Sachen werden quittiert."}
	if h.stage=="review" and now>=h.due:
		if now-h.issued>1440:
			return _release(ctx,"Prüffrist abgelaufen")
		if not _actor(JUDGE,"B-162") or not (_actor(TOMAS,"B-163") or duty.seats.has("W08")):
			h.due = now+10
			return {}
		h.judge = JUDGE
		_verify(ctx,h)
		if h.amount==0:
			return _release(ctx,"Kein belastbarer Nachweis")
		h.stage = "choice"
		if ctx.daily.cash<h.amount:
			return _sentence(ctx,false)
		return {"msg":"Das Gericht bietet Zahlung oder Ersatzhaft an."}
	if h.stage=="jail" and h.due<=now:
		return _release(ctx,"Haft verbüßt")
	return {}
