extends RefCounted
## Ein Zugang für Spiel und Zeitsprung. Der Speicher enthält nur IDs, Zahlen und
## Aussagen. Fächer, Zuständigkeiten und Sicht werden am aktuellen Ort berechnet.
const Duty := preload("res://game/wache/dienst.gd")
const Senses := preload("res://game/wache/sinne.gd")
const Files := preload("res://game/wache/akten.gd")
const Court := preload("res://game/wache/gericht.gd")
const Life := Duty.Life
const Clock := Life.Clock
const JOST := "npc.guard.jost"
const BREAK := 1440+354
const DELAY := 2880+645
var data: Dictionary
var duty := Duty.new()
var files := Files.new()
var court := Court.new()


func _empty() -> Dictionary:
	return {"version":1,"serial":0,"visit":"","pocket":"","files":{},"mail":[],"absent":{},
		"jobs":{},"rest":{},"gates":{},"eyes":{},"sounds":{},"ring":{},"warning":{},
		"hearing":{},"treasury":0,"recovered":{},"receipts":{},"releases":0,
		"closure":false,"sick":false,"read":0}


func _setup(ctx: Dictionary) -> void:
	duty.setup(ctx,data)
	files.setup(duty)
	court.setup(duty)
	var daily: Dictionary = ctx.daily
	for key: String in ["items","notices","loot"]:
		if not daily.has(key):
			daily[key] = {}
	daily.jail = not data.hearing.is_empty()
	daily.sum_fines = int(daily.get("sum_fines",0))
	_disruption(ctx)
	duty.update(ctx)


func start(ctx: Dictionary) -> void:
	data = _empty()
	_setup(ctx)


func absent(person: String,until: int) -> void:
	if duty.life.residents.has(person):
		data.absent[person] = until


func _disruption(ctx: Dictionary) -> void:
	var now := int(ctx.time)
	if ctx.get("disruption",true) and now>=BREAK and now<1440+765 and not data.sick:
		data.sick = true
		absent(JOST,1440+765)
	var shut: bool = ctx.get("disruption",true) and now>=DELAY and now<DELAY+195
	var edge := duty.life.walker.map.gates["61"].edge
	if shut and (data.closure or not duty.life.routes.blocked.has(edge)):
		duty.life.routes.close(edge,true)
		duty.life.walker.closed[edge] = true
		data.closure = true
	elif not shut and data.closure:
		duty.life.routes.close(edge,false)
		duty.life.walker.closed.erase(edge)
		data.closure = false


func _pass(ctx: Dictionary) -> bool:
	return int(ctx.daily.get("court_until",0))>int(ctx.time) and (
		ctx.daily.items.get("pass.court",{}).get("holder","")=="player")


func gate(ctx: Dictionary) -> bool:
	var key: String = ctx.get("gate","")
	if key.is_empty():
		var gates := duty.life.walker.map.gates
		key = "72" if gates["72"].at.distance_to(ctx.pos)<gates["61"].at.distance_to(ctx.pos) else "61"
	if not data.gates.get(key,false):
		return false
	return key=="03" or _pass(ctx)


func allowed(ctx: Dictionary) -> bool:
	var to: String = ctx.get("to","")
	if ctx.inside and to.is_empty():
		return true
	var time := posmod(int(ctx.time),1440)
	match ctx.house:
		"B-158":
			return to in ["","b158.halle","b158.post"] and time>=480 and time<1080
		"B-161":
			return to in ["","b161.stube"]
		"B-163":
			return to in ["","b163.stube"] or ctx.daily.jail and to==Court.CELL
		"B-173","B-184":
			return to in ["","b173.stube","b184.stube"] and _pass(ctx)
		"B-172","B-176":
			return false
	if ctx.get("district","")=="burg":
		return false
	return ctx.get("home",false) or ctx.get("allowed",false)


func posts(ctx: Dictionary) -> Dictionary:
	return duty.posts(ctx)


func couriers(ctx: Dictionary) -> Dictionary:
	return files.couriers(ctx)


func risk(ctx: Dictionary) -> Dictionary:
	var sense := Senses.observe(ctx,posts(ctx),data,0.0,false)
	sense.erase("witnesses")
	return sense


func observe(ctx: Dictionary) -> void:
	Senses.observe(ctx,posts(ctx),data,0.0,true)


func crime(event: Dictionary,ctx: Dictionary) -> Dictionary:
	var guards := posts(ctx)
	var sense := Senses.observe(ctx,guards,data,float(event.get("noise",0)),true)
	var note: Dictionary = files.record(event,ctx,sense,guards)
	if not note:
		return {}
	files.advance(ctx,sense,guards)
	if data.warning:
		return {"msg":"Halt! Stell dich oder flieh."}
	if sense.seen:
		return {"msg":"Jemand hat die Bewegung gesehen."}
	return {}


func advance(ctx: Dictionary) -> Dictionary:
	_disruption(ctx)
	duty.update(ctx)
	var guards := posts(ctx)
	var sense := Senses.observe(ctx,guards,data,0.0,true)
	var before: bool = not data.warning.is_empty()
	files.advance(ctx,sense,guards)
	var near := 0
	for id: String in guards:
		var view: Dictionary = sense.witnesses.get(id,{})
		if view.get("known",false) and view.get("distance",INF)<=1.45:
			near += 1
	var result := court.advance(ctx,near)
	if result.is_empty() and not before and data.warning:
		result.msg = "Halt! Stell dich oder flieh."
	return result


func _board(ctx: Dictionary) -> bool:
	return ctx.inside and ctx.room in ["b161.stube","b158.post","b158.halle","b074.stube"]


func actions(ctx: Dictionary) -> Array:
	var choices := court.actions(ctx)
	if not ctx.daily.jail and _board(ctx):
		choices.append({"id":"watch.read","label":"Aushang lesen","hint":"Nur eingegangene Berichte"})
	return choices


func act(id: String,ctx: Dictionary) -> Dictionary:
	if id=="watch.read" and _board(ctx) and not ctx.daily.jail:
		data.read = int(ctx.time)
		var count := 0
		for note: Dictionary in data.files.values():
			if note.public and not note.closed and note.expires>ctx.time:
				count += 1
		var seal := " · Wappenring mit Kerbe gesucht" if data.ring.has("board") else ""
		return {"msg":"%d offene Personenmeldungen" % count+seal}
	return court.act(id,ctx)


func summary(ctx: Dictionary) -> String:
	var action := court.summary()
	if action:
		return action
	if ctx.get("gate",""):
		if not data.gates.get(ctx.gate,false):
			return "Tor geschlossen"
		return "Lieferbrief gültig" if gate(ctx) else "Hofdienst · Lieferbrief am Kai"
	var sense: Dictionary = ctx.get("risk",{})
	if not sense.has("attention"):
		sense = risk(ctx)
	return "Blick %d %% · Schritt %.1f m" % [roundi(float(sense.attention)*100),sense.noise]


func status(ctx: Dictionary) -> Array:
	var lines := []
	if court.summary():
		lines.append(court.summary())
	if data.warning:
		var note: Dictionary = data.files[data.warning.number]
		lines.append("Forderung %d Kupfer · %s" % [note.fee,note.id])
	if data.hearing:
		lines.append("Verfahren "+" · ".join(data.hearing.cases))
	if data.read>0:
		lines.append("Aushang gelesen um "+Clock.display(data.read))
	for id: String in data.receipts:
		var receipt: Dictionary = data.receipts[id]
		lines.append("%s · %d Kupfer · Verwahrung %d Stück, %d Kupfer" % [
			id,receipt.fee,receipt.items.size(),receipt.cash])
	if ctx.get("gate",""):
		lines.append("Lieferbrief vormittags am Kai B-064 · Empfang B-184")
		lines.append("Rathaus B-158 · am Ratsberg von 8 bis 18 Uhr")
	return lines


func restore(raw: Dictionary,ctx: Dictionary) -> bool:
	if not _valid(raw,ctx):
		return false
	data = raw.duplicate(true)
	_setup(ctx)
	return true


func _valid(raw: Dictionary,ctx: Dictionary) -> bool:
	var defaults := _empty()
	if raw.size()!=defaults.size() or raw.get("version")!=1:
		return false
	for key: String in defaults:
		if not raw.has(key):
			return false
		if typeof(defaults[key])==TYPE_INT:
			if typeof(raw[key]) not in [TYPE_INT,TYPE_FLOAT] or int(raw[key])!=raw[key] or raw[key]<0:
				return false
		elif typeof(raw[key])!=typeof(defaults[key]):
			return false
	if raw.files.size()>4096 or raw.mail.size()>4096 or raw.serial<raw.files.size():
		return false
	var life: Life = ctx.life
	for key: String in ["absent","rest","eyes","sounds","jobs"]:
		for id: String in raw[key]:
			if not life.residents.has(id):
				return false
	for job: Variant in raw.jobs.values():
		if not job is Dictionary or not job.has_all(["post","task","seat","begin","start",
				"origin","goal","x","z","reach","leave","end","there","home"]):
			return false
		if not Duty.SEATS.has(job.post) or not life.walker.map.points.has(job.goal) or not life.walker.map.points.has(job.origin):
			return false
		for step: String in ["there","home"]:
			if not job[step] is Array or (job[step].size()>0 and not life.routes.trace(PackedStringArray(job[step]),true,true)):
				return false
	if (raw.visit and not raw.files.has(raw.visit)) or (raw.pocket and not raw.files.has(raw.pocket)):
		return false
	for key: String in raw.files:
		var note: Variant = raw.files[key]
		if not note is Dictionary or not note.has_all(["id","when","house","owner","node","room",
				"witnesses","informed","fee","items","cash","closed","search","last","review",
				"expires","reviewed","public","response","entered","target"]) or note.id!=key:
			return false
		if typeof(note.fee) not in [TYPE_INT,TYPE_FLOAT] or int(note.fee)!=note.fee:
			return false
		if not life.walker.map.points.has(note.node) or int(note.fee) not in [0,4,8,12] or not note.witnesses is Array:
			return false
		for trace: Variant in note.witnesses:
			if not trace is Dictionary or not trace.has_all(["who","when","kind","fee","item",
					"cash","first","room","named","delivered"]):
				return false
			if not life.residents.has(trace.who) or Files.FEE.get(trace.kind,-1)!=trace.fee:
				return false
	for m: Variant in raw.mail:
		if not m is Dictionary or not m.has_all(["number","index","who","nodes","kind","created",
				"begin","due","back","source","goal","royal","arrived"]):
			return false
		if not life.residents.has(m.who) or not life.walker.map.points.has(m.source) or not life.walker.map.points.has(m.goal):
			return false
		if m.kind=="report" and (not raw.files.has(m.number) or m.index<0 or m.index>=raw.files[m.number].witnesses.size()):
			return false
	if raw.warning and (not raw.warning.has_all(["who","number","last","first","close"]) or not raw.files.has(raw.warning.number)):
		return false
	var h: Dictionary = raw.hearing
	if not h.is_empty():
		if not h.has_all(["cases","stage","issued","escort","node","duration","arrival","amount",
				"due","held","chosen","judge"]) or h.stage not in ["escort","review","choice","jail"]:
			return false
		if not h.cases is Array or h.cases.is_empty() or not h.held is Array:
			return false
		for id: String in h.cases:
			if not raw.files.has(id) or raw.files[id].closed:
				return false
		for item: String in h.held:
			if ctx.daily.items.get(item,{}).get("holder","") not in ["custody","evidence"]:
				return false
		if h.stage=="jail" and (h.due<=ctx.time or h.due>ctx.time+720 or h.amount<=0):
			return false
	return true
