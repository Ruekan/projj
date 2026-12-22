extends RefCounted
## Eine Zeitleiste und ein Entscheidungspunkt für Eingaben, Warten und Schlaf.
const Area := preload("res://game/umfeld.gd")
const Alltag := preload("res://game/alltag/alltag.gd")
const Wache := preload("res://game/wache/wache.gd")
const Life := Area.Life
const Atlas := Area.Atlas
var day := Alltag.new()
const RPG := preload("res://game/rpg.gd")
var rpg := RPG.new(day)
var watch := Wache.new()
const Town := preload("res://game/stadttag.gd")
var city: Town
var area: Area
var life: Life
var w: Life.Walk
var message := ""
var error := false
var logbook: Array[String] = []
var denied := ""
var pending_minutes := 0
var animated := false


func _init(sim: Life) -> void:
	life = sim
	w = life.walker
	area = Area.new(sim)
	city = Town.new(area)


func start() -> void:
	day.start(area.context({}, {},false))
	rpg.attach()
	watch.start(area.context(day.data,{},false))
	_assign()
	city.advance(area.context(day.data,watch.data,false))
	_record("18 Jahre · Aschenwinkel · Annet, Luz und Tilo kennen dich.")


func save() -> Dictionary:
	return {"city":city.data,"daily":day.data,"watch":watch.data,"journal":logbook,"target":area.target}


func restore(raw: Dictionary) -> bool:
	if not raw.get("daily") is Dictionary or not raw.get("watch") is Dictionary:
		return false
	if not raw.get("journal") is Array or raw.journal.size()>18 or not raw.get("target") is String:
		return false
	if raw.target and not life.residents.has(raw.target):
		return false
	for line in raw.journal:
		if not line is String or line.length()>640:
			return false
		logbook.append(line)
	if w.inspection_key or not day.restore(raw.daily,area.context({}, {},false)):
		return false
	if not rpg.attach():
		return false
	for key: String in rpg.state.opened.keys():
		if key.get_slice("/",0)!=w.room:
			rpg.state.opened.erase(key)
	if not watch.restore(raw.watch,area.context(day.data,{},false)):
		return false
	if not raw.get("city",{}) is Dictionary or not city.restore(raw.get("city",{})):
		return false
	for who: String in rpg.state.contacts:
		if not life.residents.has(who):
			return false
	city.advance(area.context(day.data,watch.data,false))
	area.target = raw.target
	_assign()
	return true


func _assign() -> void:
	var stamp := {"time":w.minute,"tick":life.now(),"life":life,"daily":day.data}
	area.posts = watch.posts(stamp)
	area.posts.merge(watch.couriers(stamp))
	area.absent = watch.data.absent
	area.watch_state = watch.data
	area.away = area.absent.duplicate()
	area.away.merge(area.posts)
	_sync_items()


func _sync_items() -> void:
	area.yard_delay = int(day.data.yard.delay)
	for key: String in ["B-051.side","B-052.back","B-052.side","B-078.side","B-108.side","B-184.side"]:
		if day.data.doors.has(key):
			w.latched[w.book.entries[key].id] = day.data.doors[key].latched
	w.loaded = day.weight()>=5


func _record(line: String,red := false) -> void:
	if line.is_empty():
		return
	message = line
	error = red
	logbook.push_front("%d · %s    %s" % [1+w.minute/1440,Life.Clock.display(w.minute),line])
	if logbook.size()>18:
		logbook.pop_back()


func context(risk := true) -> Dictionary:
	var c := area.context(day.data,watch.data)
	if c.house:
		var h := w.map.houses[c.house]
		var public_hour := h.access=="Vorraum ganztags" or (
			(h.access.begins_with("Kunden") or h.id=="B-108") and w.minute%1440 in range(480,1080))
		if h.id=="B-051":
			public_hour = life.shop_open() and not area.away.has(Life.LENZ)
		var zone: String = w.book.rooms[c.to].zone if c.to else c.zone
		c.allowed = public_hour and zone=="public" and (c.inside or c.door.ends_with(".front"))
		c.allowed = watch.allowed(c) or day.access(c)
		if not c.inside and c.door and not c.home and not c.door.ends_with(".front"):
			c.allowed = false
		if c.door:
			var p := w.threshold()
			var back := w.room==p.b
			var state := day.door_state(c)
			c.locked = state.locked
			c.latched = state.latched
			c.shut = not state.open
			if back and p.kind=="door" and p.free_from_b:
				c.allowed = true
			if back and p.kind in ["stairs","open"]:
				c.allowed = true
			if c.allowed and (back or not state.touched and c.kind=="door"):
				c.locked = false
			if back and c.kind=="door":
				c.latched = false
			if w.latched.has(p.id):
				w.latched[p.id] = state.latched if p.entrance else (c.locked or c.latched)
	rpg.prepare(c)
	if risk:
		c.risk = watch.risk(c)
	return c


func cycle() -> String:
	var c := context(false)
	if w.layer!=Atlas.GROUND:
		return "Auf dieser Höhe ist niemand in Reichweite."
	var ids: Array[String] = []
	for id: String in c.people:
		if c.people[id]<=3.8:
			ids.append(id)
	ids.sort()
	if ids.is_empty():
		area.target = ""
		return "Kein Ziel in der Nähe. Geh auf weniger als 3,8 m heran."
	area.target = ids[(ids.find(c.target)+1)%ids.size()]
	return life.residents[area.target].person.title


func actions(c: Dictionary) -> Array:
	var result := watch.actions(c)
	if day.data.jail:
		return result
	if day.data.job.is_empty() and c.door and c.allowed and not c.blocked and not c.latched and not c.locked and c.kind not in ["window","balcony","cellar"]:
		result.append({"id":"pass","label":w.target(w.threshold()),"hint":"Durchgang · frei"})
	for option: Dictionary in day.actions(c):
		if c.blocked and option.id=="a.cross":
			option.disabled = "Durchgang belegt"
		if option.id=="a.cross" and c.kind=="door" and c.allowed and not c.locked and not c.latched:
			continue
		result.append(option)
	if day.data.job.is_empty():
		if watch.data.warning.is_empty():
			result.append_array(rpg.actions(c))
			result.append_array(city.actions(c))
		result.append({"id":"wait","label":"Eine halbe Stunde warten","hint":"Die Stadt läuft weiter"})
	return result


func _teleport(out: Dictionary) -> void:
	var key: String = out.teleport+".front"
	w.pos = w.map.doors[key].landing
	w.layer = Atlas.GROUND
	w.room = out.get("room","")
	w.entry = key if w.room else ""
	w.local = Vector2(4,4) if w.room else Vector2.ZERO
	area.target = ""
	area.current_room = "-"
	area.moving = false
	w.fast = false


func _consequence(out: Dictionary) -> void:
	if day.data.jail and day.data.job:
		day.advance(area.context(day.data,watch.data,false))
	if out.get("teleport",""):
		_teleport(out)
	if out.get("msg",""):
		_record(out.msg,out.get("blocked",false))
		w.fast = false


func _update() -> void:
	_assign()
	var c := context(false)
	# Bei einer Sperrung um 10:45 muss schon die Versorgung um 10:45 umplanen.
	_consequence(watch.advance(c))
	# Neue Botengänge und Ausfälle gelten bereits für diese Minute.
	_assign()
	if c.room!=w.room:
		c = context(false)
	else:
		c.away = area.away
	_consequence(day.advance(c))
	if not day.data.jail and rpg.state.gear and day.data.items.get(rpg.state.gear.get("Schmuck",""),{}).get("holder","")=="evidence":
		rpg.sync()
	city.advance(c)
	rpg.advance(c,city.rain())
	_sync_items()


func elapse(minutes: int) -> void:
	w.fast = false
	area.moving = false
	area.running = false
	for i in range(minutes):
		var arrested: bool = day.data.jail
		var warning: String = str(watch.data.warning)
		life.jump(1)
		_update()
		if arrested!=day.data.jail or str(watch.data.warning)!=warning and not watch.data.warning.is_empty():
			if int(day.data.sleep_until)>w.minute:
				day.data.sleep_until = w.minute
			break


func _pass(c: Dictionary) -> bool:
	if c.blocked:
		_record("Durchgang belegt.",true)
		return false
	var p := w.threshold()
	if not p:
		return false
	if w.latched.has(p.id):
		w.latched[p.id] = false
	if not w.cross():
		_record("Kein freier Auftritt.",true)
		return false
	w.fast = false
	area.target = ""
	area.moving = false
	area.current_room = "-"
	_update()
	return true


func _spend(minutes: int) -> void:
	if animated and minutes>6:
		pending_minutes = minutes
	else:
		elapse(minutes)


func act(id: String) -> bool:
	message = ""
	error = false
	var c := context()
	for option: Dictionary in actions(c):
		if id!=option.id:
			continue
		if option.get("disabled",""):
			_record(option.disabled,true)
			return false
		if id=="pass":
			return _pass(c)
		if id=="wait":
			_spend(30)
			return true
		var out: Dictionary
		if id.begins_with("watch."):
			out = watch.act(id,c)
		elif id.begins_with("city."):
			out = city.act(id,c)
		elif id.begins_with("rpg."):
			out = rpg.act(id,c)
			rpg.record(out.get("msg",""))
		else:
			out = day.act(id,c)
		if not out.get("blocked",false):
			rpg.completed(id,c)
		_consequence(out)
		if out.has("crime"):
			_consequence(watch.crime(out.crime,c))
		if out.get("enter",false) and not day.data.jail:
			if not _pass(c):
				return false
		_spend(int(out.get("minutes",0)))
		_assign()
		# Eine gleichzeitige Zeugenaussage darf den Ausgang der Übergabe nicht verdecken.
		if id=="a.confirm" and not out.get("blocked",false) and out.get("msg","") and message!=out.msg and message:
			message = out.msg+"    /    "+message
		return not out.get("blocked",false)
	_record("Diese Gelegenheit ist vorbei.",true)
	return false


func use_item(id: String,amount := 1) -> bool:
	if day.data.jail or day.data.job or watch.data.warning or pending_minutes:
		_record("Erst die laufende Entscheidung abschließen.",true)
		return false
	var c := context()
	var out := rpg.use(id,c,amount)
	_consequence(out)
	if out.get("blocked",false):
		return false
	rpg.completed(id,c)
	rpg.record(out.msg)
	_spend(int(out.get("minutes",0)))
	_assign()
	return true


func _barrier(start: Vector2) -> void:
	if w.room:
		# Bei bereits belegtem Boden (etwa nach Laden) bleibt der Weg hinaus frei.
		var row: Dictionary = area.book.mats.get(w.room,{})
		for id: String in row:
			var mat := Rect2(Vector2(row[id])-Vector2(1.07,0.39),Vector2(2.14,0.78))
			if mat.has_point(w.local) and not mat.has_point(start) and area.asleep(id):
				w.local = start
				return
		return
	if w.layer!=Atlas.GROUND:
		return
	for key: String in ["61","72","03"]:
		var g := w.map.gates["west" if key=="03" else key]
		if g.at.distance_squared_to(w.pos)>12.0:
			continue
		var was := (start-g.at).dot(g.inside)
		var now := (w.pos-g.at).dot(g.inside)
		if was>=0 or now<0:
			continue
		if not watch.gate({"gate":key,"daily":day.data,"time":w.minute}):
			w.pos = start
			denied = "Tor geschlossen" if not watch.data.gates.get(key,false) else "Hofdienst · Lieferbrief am Kai"
			return


func step(direction: Vector2,dt: float,quiet: bool,run: bool) -> void:
	var old := w.current()
	var minute := w.minute
	var tick := life.tick
	if not direction.is_zero_approx():
		denied = ""
	area.quiet = quiet
	area.running = run and not quiet and not day.exhausted() and not w.loaded
	if not day.data.jail:
		w.walk(direction,dt,quiet,area.running)
		_barrier(old)
	area.moving = old!=w.current()
	if area.moving:
		rpg.state.hidden = ""
		rpg.state.sitting = ""
	w.advance(dt)
	life.sync()
	if w.minute!=minute:
		_update()
	elif life.tick!=tick:
		_assign()
		watch.observe(context(false))
	elif area.moving and not day.data.job.is_empty():
		_consequence(day.advance(context(false)))
