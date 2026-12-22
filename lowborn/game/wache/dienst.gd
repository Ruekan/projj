extends RefCounted
## Die 336 Dienste werden aus demselben Wochenbuch wie die Wege der Bewohner gelesen.
## Der Sitz bezeichnet einen Dienstbereich, keine zusätzliche Person.
const Life := preload("res://game/city_life.gd")
const Routes := Life.Routes
const SEATS := {
	"W01":"03","W02":"93","W03":"48","W04":"41","W05":"43","W06":"65",
	"W07":"16","W08":"42","W09":"52","W10":"72","W11":"61","W12":"71"
}
const LOOK := {
	"W01":"13","W02":"83","W03":"47","W04":"31","W05":"33","W06":"55",
	"W07":"15","W08":"41","W09":"51","W10":"71","W11":"71","W12":"81"
}
const ROUNDS := {
	"W05":["43","33","34","44","43"],"W06":["65","55","56","66","65"],
	"W07":["16","15","25","26","16"],"W09":["52","51","61","62","52"],
	"W12":["71","81","80","70","71"]
}
const DURATIONS := {"W05":17,"W06":18,"W07":18,"W09":18,"W12":20}
const RELIEF := {"W01":"W05","W08":"W06","W10":"W12","W11":"W12"}
const GATES := {"03":"W01","61":"W11","72":"W10"}
const PATROLS := ["W05","W06","W07"]
var week: Array[Dictionary] = []
var life: Life
var state: Dictionary
var vacancies: Dictionary = {}
var seats: Dictionary = {}
var shifts := 0


func setup(ctx: Dictionary,save: Dictionary) -> void:
	life = ctx.life
	state = save
	week.clear()
	shifts = 0
	for i in range(28):
		week.append({})
	for id in life.residents:
		var person := life.residents[id].person
		for day in range(7):
			var post := person.keys[day]
			if not SEATS.has(post):
				continue
			for slot: Life.Book.Slot in person.block(day):
				if slot.action.begins_with("Dienst") and slot.target==SEATS[post]:
					var k := floori(float(day*1440+slot.start)/360)
					week[posmod(k,28)][post] = id
					shifts += 1


func roster(now: int) -> Dictionary:
	return week[posmod(floori(float(now)/360),28)]


func _present(id: String,post: String,now: int) -> bool:
	if not life.residents.has(id) or int(state.absent.get(id,-1))>now:
		return false
	var who := life.residents[id]
	return who.mode==Life.Mode.STAY and who.at==SEATS[post] and who.action() in [
		"Dienst mit Wegzehrung","Übernahme","Ablösen"]


func _standing(post: String,now: float,duty: String) -> Dictionary:
	var p := life.walker.map.points[SEATS[post]]
	var face := p.direction_to(life.walker.map.points[LOOK[post]])
	return {"pos":p,"face":face.rotated(sin(now*0.52)*0.43),"post":post,
		"duty":duty,"node":SEATS[post],"range":22 if post>="W10" else 16}


func _regular(post: String,now: float) -> Dictionary:
	var out := _standing(post,now,"Posten")
	var t := fposmod(now,60.0)-10.0
	if not ROUNDS.has(post) or t<0 or t>=DURATIONS[post]:
		return out
	var route := life.routes.trace(PackedStringArray(ROUNDS[post]),post=="W12")
	if not route:
		out.duty = "Runde gesperrt"
		return out
	# Zwei Minuten am gegenüberliegenden Eckpunkt halten und umschauen.
	var span := float(DURATIONS[post])-2.0
	var corner := route.corners[1]/route.metres
	var at := span*corner
	var f := clampf((t-clampf(t-at,0,2))/span,0,1)
	out.pos = route.sample(f)
	var face := route.sample(f-0.002).direction_to(route.sample(f+0.002))
	out.face = face.rotated(sin((t-at)*PI)*1.13) if t>=at and t<at+2 else face
	out.node = route.nodes[route.leg(f)]
	out.duty = "Runde"
	return out


func _arrival(a: String,b: String,royal: bool) -> int:
	if a==b:
		return 0
	var path := life.routes.find(a,b,royal)
	return ceili(path.time(false)*0.25) if path else -1


func _assign(id: String,post: String,origin: String,goal: String,now: int,until: int,task: String,at: Vector2,seat := "") -> int:
	if not id or state.jobs.has(id):
		return -1
	var royal := post>="W10"
	var distance := at.distance_to(life.walker.map.points[origin])
	var cost := _arrival(origin,goal,royal)
	var back := _arrival(goal,SEATS[post],royal)
	if cost<0 or back<0:
		return -1
	var start := now+ceili(distance/16.5)
	var reach := start+cost
	var leave := mini(until,now+360-posmod(now,360)-back)
	if leave<=reach:
		return -1
	var there := life.routes.find(origin,goal,royal)
	var home := life.routes.find(goal,SEATS[post],royal)
	state.jobs[id] = {"post":post,"task":task,"seat":seat,"begin":now,"start":start,
		"origin":origin,"goal":goal,"x":at.x,"z":at.y,"reach":reach,"leave":leave,
		"end":leave+back,"there":Array(there.nodes) if there else [],
		"home":Array(home.nodes) if home else []}
	return reach


func _assignment(job: Dictionary,now: float) -> Dictionary:
	var out := _standing(job.post,now,job.task)
	var points := life.walker.map.points
	if now<job.start:
		var from := Vector2(job.x,job.z)
		out.face = from.direction_to(points[job.origin])
		out.pos = from.lerp(points[job.origin],(now-job.begin)/(job.start-job.begin))
		out.node = job.origin
	elif now>=job.reach and now<job.leave:
		if job.seat:
			out = _standing(job.seat,now,job.task)
		else:
			out.node = job.goal
			out.pos = points[job.goal]
			out.face = Vector2.RIGHT.rotated(now*0.85)
	else:
		var returning: bool = now>=job.leave
		var nodes := PackedStringArray(job.home if returning else job.there)
		var path := life.routes.trace(nodes,job.post>="W10",true)
		if path:
			var start := float(job.leave if returning else job.start)
			var stop := float(job.end if returning else job.reach)
			var f := clampf((now-start)/maxf(0.01,stop-start),0,1)
			out.pos = path.sample(f)
			out.face = path.sample(f-0.001).direction_to(path.sample(f+0.001))
			out.node = path.nodes[path.leg(f)]
	out.duty = "Rückweg" if now>=job.leave else ("Anmarsch" if now<job.reach else job.task)
	return out


func posts(ctx: Dictionary) -> Dictionary:
	var now := int(ctx.time)
	var t := maxf(now,float(ctx.get("tick",now*4))/4.0)
	var out := {}
	for post: String in seats:
		var id: String = seats[post]
		if state.jobs.has(id):
			out[id] = _assignment(state.jobs[id],t)
		elif id!=roster(now).get(post,""):
			out[id] = _standing(post,t,"Überziehung")
		else:
			out[id] = _regular(post,t)
	for id: String in state.jobs:
		var extra: Dictionary = state.jobs[id]
		if extra.get("helper",false) and t>=extra.begin and t<extra.end:
			var aid := _assignment(extra,t)
			if t>=extra.reach and t<extra.leave and seats.has(extra.post):
				aid.pos += aid.face.orthogonal()*1.25
			out[id] = aid
	if posmod(now,360)>=354:
		var upcoming := roster(now+6)
		for post: String in upcoming:
			var id: String = upcoming[post]
			if out.has(id) or state.absent.has(id) or state.jobs.has(id):
				continue
			var hand := _standing(post,t,"Übernahme")
			var r := life.residents[id]
			if _present(id,post,now):
				hand.pos += hand.face.orthogonal()*1.20
			elif r.trail and r.target==SEATS[post]:
				# Eine belegte Haustür kann den Aufbruch um einen Vierteltakt
				# verschieben. Im letzten Schritt ist ein Zuruf schon möglich.
				var at := r.position(life.walker.map,t*4.0)
				if at.distance_to(hand.pos)>4.25:
					continue
				hand.face = at.direction_to(hand.pos)
				hand.pos = at
			else:
				continue
			out[id] = hand
	return out


func courier(id: String,now: int) -> bool:
	for mail: Dictionary in state.mail:
		if mail.who==id and mail.begin>=0 and mail.back>now:
			return true
	return false


func _reserve(post: String,now: int) -> bool:
	# Ein Springer, der heute einen anderen Sitz deckt, ist nicht verfügbar.
	if not roster(now).has(post):
		return false
	var shift := posmod(now,1440)/360
	for id in life.residents:
		var r := life.residents[id]
		var p := r.person
		if p.role!="Ablösung" or not post in p.keys or p.keys[posmod(r.day,7)]!="frei":
			continue
		if posmod(p.offset+90,1440)/360!=shift or not r.inside() or r.at!=p.home:
			continue
		if state.jobs.has(id):
			if state.jobs[id].seat==post:
				return true
			continue
		if state.absent.has(id) or r.action()!="Ruhetag" or state.rest.has(id):
			continue
		if _help(id,p.home,post,now,now+360-posmod(now,360),1,"Ablösung"):
			state.rest[id] = 360-posmod(now,360)
			return true
	return false


func _help(id: String,origin: String,post: String,now: int,until: int,gear: int,task: String) -> bool:
	var r: Life.Resident = life.residents.get(id)
	if not r or state.absent.has(id) or state.jobs.has(id) or courier(id,now) or not r.inside() or r.at!=origin:
		return false
	if life.locks.has(origin+".front") or r.action() in ["Schlaf","Mittag"]:
		return false
	var royal := post>="W10"
	var to := life.routes.find(origin,SEATS[post],royal)
	var back := life.routes.find(SEATS[post],origin,royal)
	if not to or not back:
		return false
	# Erst die Nachricht zum Haus, dann ausrüsten, dann tatsächlicher Hinweg.
	var begin := now+ceili(back.time(false)*0.25)+gear
	var reach := begin+ceili(to.time(false)*0.25)
	var end := until+ceili(back.time(false)*0.25)
	if reach>=until or r.due<end*4 and task!="Ablösung":
		return false
	var point := life.walker.map.points[origin]
	state.jobs[id] = {"post":post,"task":task,"seat":post,"begin":begin,"start":begin,
		"origin":origin,"goal":SEATS[post],"x":point.x,"z":point.y,"reach":reach,
		"leave":until,"end":end,"there":Array(to.nodes),"home":Array(back.nodes),"helper":true}
	return true


func _cover(post: String,now: int) -> void:
	if not roster(now).has(post) or _reserve(post,now) or not RELIEF.has(post):
		return
	var substitute: String = RELIEF[post]
	var id: String = seats.get(substitute,"")
	if not id or state.jobs.has(id):
		return
	var order := _arrival(SEATS[post],SEATS[substitute],post>="W10")
	if order<0 or now<floori(float(now)/360)*360+order:
		return
	var at := _regular(substitute,now)
	_assign(id,substitute,at.node,SEATS[post],now,now+360,"Vertretung",at.pos,post)


func update(ctx: Dictionary) -> void:
	var now := int(ctx.time)
	var elapsed := posmod(now,360)
	for id: String in state.jobs.keys():
		if state.jobs[id].end<=now:
			state.jobs.erase(id)
	for id: String in state.absent.keys():
		if state.absent[id]<=now:
			state.absent.erase(id)
	seats.clear()
	vacancies.clear()
	var current := roster(now)
	var previous := roster(now-360)
	for post: String in SEATS:
		var id: String = current.get(post,"")
		if _present(id,post,now):
			seats[post] = id
			continue
		var old: String = previous.get(post,"")
		if elapsed<15 and _present(old,post,now):
			seats[post] = old
			state.rest[old] = elapsed+1
		else:
			vacancies[post] = "unbesetzt"
	# Erst alle Sitze prüfen. Sonst übernimmt eine Wache irrtümlich zweimal.
	for post: String in SEATS:
		if not seats.has(post) or seats[post]!=current.get(post,""):
			_cover(post,now)
	for id: String in state.jobs:
		var job: Dictionary = state.jobs[id]
		if not job.get("helper",false):
			vacancies[job.post] = job.task
		if job.seat and now>=job.reach and now<job.leave:
			vacancies.erase(job.seat)
	for key: String in GATES:
		var shut: bool = vacancies.has(GATES[key])
		if key!="03":
			var edge := life.walker.map.gates[key].edge
			shut = shut or life.walker.closed.has(edge) or life.routes.blocked.has(edge)
		state.gates[key] = not shut


func dispatch(ctx: Dictionary,goal: String,until: int,task := "Suche",authority := "Stadt") -> Dictionary:
	var here := posts(ctx)
	var best := INF
	var id := ""
	for who: String in here:
		var spot: Dictionary = here[who]
		if state.jobs.has(who) or spot.duty=="Übernahme":
			continue
		if authority=="Hof":
			if spot.post!="W12":
				continue
		elif authority=="Privat":
			if spot.post!="W09":
				continue
		elif spot.post not in PATROLS:
			continue
		var minutes := _arrival(spot.node,goal,authority=="Hof")
		var extra: float = spot.pos.distance_to(life.walker.map.points[spot.node])/16.5
		if minutes>=0 and minutes+extra<best:
			id = who
			best = minutes+extra
	if not id:
		return {}
	var at: Dictionary = here[id]
	var now := int(ctx.time)
	var reach := _assign(id,at.post,at.node,goal,now,until,task,at.pos)
	if reach<0:
		return {}
	if at.post=="W06" and seats.has("W05"):
		var helper: String = seats.W05
		var market: Dictionary = here[helper]
		_assign(helper,"W05",market.node,"65",now,until,"Kaiwache",market.pos,"W06")
	if at.post=="W09":
		_help("npc.stadt.135","B-138","W09",now,now+30,1,"Hausdienst")
	elif at.post=="W12":
		_help("npc.stadt.148","B-180","W12",now,now+30,3,"Verstärkung")
	return {"id":id,"reach":reach}
