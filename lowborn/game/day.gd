extends RefCounted

const SimClock := preload("res://game/sim_clock.gd")
const Travel := preload("res://game/travel.gd")
const Watch := preload("res://game/watch.gd")
const Map := Travel.Map
const Site := Map.Site
const City := preload("res://game/city.gd")
var city: City
const OPEN := 480
const CLOSE := 1080
const DAY := SimClock.DAY
const PRICE := 8
const BREAD_PRICE := 2
enum Iron { STOCK, OWN, LOAN, STOLEN, DELIVERED }
var t := Travel.new()
var watch := Watch.new(t)
var now := OPEN
var fraction := 0.0
var copper := 0
var loaves := 0
var bread_stock := 6
var iron := Iron.STOCK
var stashed := false
var key := ""
var shift_end := -1
var hired_today := false
var jobs := 0
var food := 68.0
var water := 65.0
var energy := 85.0
var health := 100.0
var notice := ""
var notice_failed := false
var timeout := 0.0
var audio := 0
var pace := 0.0
var sneak := false
var running := false
var fast := false
var trespass := false
var last_incident := ""
var recoveries := 0
var relief_day := 0


func enable_city() -> void:
	if not city:
		city = City.new(t,now)


func enable_world() -> void:
	enable_city()
	if not t.map.land:
		city.plan.join_streets()
		if t.map.outside(t.room):
			t.foot = city.plan.from_legacy(t.room,t.foot)
			t.room = t.map.land.district(t.foot)
		for observer in city.staff:
			observer.sync(t)


func minute() -> int:
	return now % DAY


func number() -> int:
	return now / DAY + 1


func open() -> bool:
	return minute() >= OPEN and minute() < CLOSE


func shift() -> bool:
	return now < shift_end


func loaded() -> bool:
	return not stashed and iron in [Iron.OWN, Iron.LOAN, Iron.STOLEN]


func darkness() -> float:
	return clampf(maxf((410 - minute()) / 75.0, (minute() - 1050) / 110.0), 0, 1)


func allowed(action: String, target: String) -> bool:
	for grant in Map.SITE.grants:
		if grant.action == action and grant.target == target:
			if grant.role == "worker" and shift() or grant.role == "visitor" and open():
				return true
	return false


func tell(message: String, sound: int = 23) -> void:
	notice = message
	notice_failed = false
	timeout = 3.8
	audio = sound


func reject(reason: String, sound: int = 25) -> void:
	tell(reason, sound)
	notice_failed = true


func _shortfall(price: int) -> void:
	var missing := price - copper
	reject("Dir fehlt 1 Kupfer." if missing == 1 else "Dir fehlen %d Kupfer." % missing)


func _minute(rest: bool, skip: bool = true) -> void:
	now += 1
	if city and minute()%30==0:
		city.schedule(minute())
		if t.room.begins_with("01.") and minute()==720:
			tell("Mittagsglocke. Die Wache wechselt den Posten.",14)
		if city.public_room(t.room,posmod(minute()-1,DAY)) and not city.public_room(t.room,minute()) and not trespass:
			tell("Besuchszeit vorbei. Der Rückweg bleibt frei.",25)
	if city and skip:
		city.tick(1.0,now,darkness(),trespass)
	if minute() == 0:
		jobs = 0
		hired_today = false
		bread_stock = 6
	if minute() in [360, OPEN, CLOSE]:
		t.latched[Map.GATE] = minute() == CLOSE
		t.latched[Map.FRONT] = not open()
		t.latched[Map.BACK] = minute() != 360
		t.latched[Map.INNER] = true
	if minute() in [360, 720, 840, CLOSE]:
		watch.schedule(minute())
	if now == shift_end - 30:
		tell("Noch 30 Min. Dann nur Rückgabe und Ausgang.", 25)
	if now == shift_end:
		tell("Schicht vorbei. Rückgabe vorn am Kasten.", 25)
	food = maxf(0, food - (0.016 if rest else 0.064))
	water = maxf(0, water - (0.019 if rest else 0.09))
	energy = clampf(energy + (0.22 if rest else -0.07), 0, 100)
	if not rest and minf(food, minf(water, energy)) <= 0:
		health = maxf(0, health - 0.42)
	elif rest or minf(food, water) > 40:
		health = minf(100, health + 0.045)


func advance(minutes: int, rest: bool = false, skip: bool = true) -> bool:
	for i in range(minutes):
		_minute(rest,skip)
		if health <= 0:
			for j in range(180):
				_minute(true)
			health = 45
			energy = 45
			food = maxf(food, 24)
			water = maxf(water, 24)
			t.room = Map.MARKET
			t.foot = Map.START
			t.elevated = false
			watch.leave()
			if city:
				city.leave()
			trespass = false
			recoveries += 1
			reject("Ohnmacht. Nach 3 Stunden am Brunnen erwacht.")
			return false
	return true


func tick(seconds: float, move: Vector2, quiet: bool, sprint: bool) -> void:
	timeout = maxf(0, timeout - seconds)
	sneak = quiet
	running = sprint and not quiet and energy > 15
	var distance := t.walk(move, seconds, loaded(), quiet, running, minf(energy, health) < 20)
	pace += distance
	if running:
		energy = maxf(0, energy - distance * 0.008)
	if pace >= 16:
		pace = fmod(pace, 16)
		var wooden := t.map.floorboards(t.room)
		var volume := (105 if running else (9 if quiet else 39)) + (14 if wooden else 0)
		var radius := volume + (25 if loaded() else 0)
		watch.sound(radius)
		if city:
			city.sound(radius)
		if audio == 0 and not quiet:
			audio = 12 if wooden else 10
	fraction += SimClock.minutes(seconds,1,fast)
	if fraction >= 1:
		var whole := floori(fraction)
		fraction -= whole
		advance(whole,false,false)
	watch.tick(seconds, now, darkness())
	if city:
		var warning := city.tick(seconds,now,darkness(),trespass)
		if warning:
			reject(warning)
	if trespass and watch.recognized and watch.witnessed.is_empty():
		watch.incident("Zutritt", now)
	if watch.witnessed != last_incident:
		last_incident = watch.witnessed
		tell("Schmied hat dich erkannt - " + last_incident, 25)


func _exit_route(p: Site.Passage) -> bool:
	if t.free_exit(p) and p.kind == "door":
		return true
	return t.room == Map.WORK and t.map.other(t.room, p) == Map.SHOP


func legal(p: Site.Passage) -> bool:
	if t.room not in [p.a, p.b]:
		return false
	if city and not p.id.begins_with("05."):
		return city.legal(p,minute())
	if _exit_route(p):
		return true
	if not allowed("enter", t.map.other(t.room, p)):
		return false
	return not t.latched.get(p.id, false) or allowed("unlock", p.id)


func blocked(p: Site.Passage) -> bool:
	return t.latched.get(p.id, false) and not t.free_exit(p) and key != p.lock_group


func label(id: String) -> String:
	if not t.map.edges.has(id):
		return t.map.title(id)
	var p := t.map.edges[id]
	var dest := city.sign(p) if city and not p.id.begins_with("05.") else t.map.title(t.map.other(t.room,p))
	if blocked(p):
		return dest + " - verriegelt"
	if not legal(p):
		return dest + " - unerlaubt"
	return dest


func _cross(p: Site.Passage) -> void:
	var intruding := trespass
	var authorized := legal(p)
	var rattled: bool = t.latched.get(p.id, false)
	if not t.cross(p.id, key):
		if city and city.plan.locks.has(p.id) and rattled:
			var source := city.sound(190)
			var reason := "Verriegelt. "
			if source:
				reason += source+" hört das Rütteln."
			else:
				reason += "Schlossstufe %d. Kein passender Schlüssel." % p.lock_level
			reject(reason,14)
			return
		reject("Verriegelt. Dir fehlt der passende Schlüssel." if blocked(p) else "Der Durchgang ist blockiert.", 14)
		return
	trespass = not authorized
	watch.leave()
	if city:
		city.leave()
		if not p.id.begins_with("05."):
			if t.room==Map.WORK:
				trespass = not allowed("enter",t.room)
			elif city.public_room(t.room,minute()):
				trespass = false
			elif intruding or (t.map.rooms[t.room].zone!="public" and t.room!=City.Plan.MAIL):
				trespass = true
			var sound := city.sound(158 if rattled else (63 if p.kind=="door" else 15))
			if sound:
				tell(sound+" prüft das Geräusch.",25)
			elif trespass:
				tell("Privatbereich. Zutritt unerlaubt." if t.map.rooms[t.room].zone=="private" else "Dienstbereich. Unbefugter Zutritt.",25)
			else:
				tell(t.map.title(t.room),13 if p.kind=="door" else 11)
			return
	var heard := watch.sound(158 if rattled else (63 if p.kind == "door" else 15))
	if trespass:
		watch.incident("Zutritt", now)
	if heard:
		tell("Schritte! Der Schmied prüft das Geräusch.", 25)
	elif trespass:
		tell("Zutritt unerlaubt - umkehren mit E", 25)
	else:
		tell(t.map.title(t.room), 13 if p.kind == "door" else 11)


func options() -> Dictionary:
	var id := t.near()
	var list := {}
	if t.map.edges.has(id):
		var p := t.map.edges[id]
		if blocked(p):
			list.locked = "Am Schloss rütteln · laut" if city and id in city.plan.locks else "Schloss prüfen"
		else:
			list.cross = "Weiter - " + label(id)
		if p.kind == "door" and p.lock_level>0 and t.free_exit(p) and (not city or city.plan.locks.get(id)!=6):
			list.bolt = "Riegel lösen - laut" if t.latched[id] else "Verriegeln - laut"
	match id:
		"well":
			list.drink = "Wasser trinken - frei"
			if food < 12 and copper < BREAD_PRICE and loaves == 0 and relief_day != number():
				list.relief = "Armenbrot - einmal täglich"
		"jobs":
			list.work = "Kisten tragen - 2 Std. / +12 K"
		"bread":
			list.buy = "Brot kaufen - %d K / Vorrat %d" % [BREAD_PRICE, bread_stock]
		"bed", "19.bed":
			list.sleep = "Bis 08.00 schlafen - frei"
			list.rest = "Eine Stunde ruhen"
			if id=="bed" and iron in [Iron.OWN, Iron.STOLEN]:
				list.stash = "Eisen wieder mitnehmen" if stashed else "Eisen am Stroh ablegen"
		Map.DESK:
			if not key:
				list.hire = "Aushilfe bis 18.00 - Lagerschlüssel"
			list.sale = "Eisenbarren kaufen - %d K" % PRICE if iron == Iron.STOCK else "Kein Eisen auf Lager"
		Map.IRON:
			if iron == Iron.STOCK:
				if allowed("carry", id):
					list.loan = "Zum Amboss tragen / +4 K bei Abgabe"
				list.steal = "Einstecken - Diebstahl!"
			else:
				list.empty = "Eisenfach ist leer"
		Map.ANVIL:
			list.deliver = "Anvertrautes Eisen ablegen"
	if id in ["box", Map.DESK, Map.IRON, Map.ANVIL]:
		if iron in [Iron.LOAN, Iron.STOLEN] and not stashed:
			list["return"] = "Eisen zurückgeben - ohne Lohn"
		if id in ["box", Map.DESK] and key:
			list.resign = "Schlüssel abgeben / Schicht beenden"
		if list.is_empty():
			list.empty = "Rückgabe für Schlüssel und Eisen"
	if iron == Iron.LOAN and id in [Map.IRON, Map.ANVIL, Map.FRONT, Map.GATE, "box"]:
		list.keep = "Für mich behalten - Diebstahl!"
	return list


func act(action: String) -> void:
	if action == "eat":
		if loaves <= 0:
			reject("Kein Brot dabei. Du bekommst es am Marktstand.")
		else:
			loaves -= 1
			food = minf(100, food + 54)
			tell("Brot gegessen", 26)
		return
	if not options().has(action):
		reject("Diese Aktion ist hier nicht mehr möglich.")
		return
	var id := t.near()
	match action:
		"cross", "locked":
			_cross(t.map.edges[id])
		"bolt":
			if t.bolt(id):
				if city and city.plan.locks.has(id):
					var source := city.sound(190)
					tell(source+" hört den Riegel und sucht." if source else "Der Riegel klirrt.",14)
					return
				var heard := watch.sound(190)
				if t.latched[id] == false and id in [Map.INNER, Map.BACK] and not allowed("unlock", id):
					watch.incident("Riegel geöffnet", now)
				tell("Riegel - der Schmied sucht die Quelle!" if heard else "Der Riegel klirrt.", 14)
			else:
				reject("Den Riegel erreichst du nur von innen.")
		"drink":
			water = 100
			tell("Frisches Brunnenwasser", 23)
		"relief":
			relief_day = number()
			loaves += 1
			tell("Armenbrot erhalten. B zum Essen.")
		"stash":
			stashed = not stashed
			tell("Eisen im Stroh." if stashed else "Eisen mitgenommen.", 15)
		"work":
			if jobs >= 2:
				reject("Heute schon zweimal gearbeitet. Morgen wieder.")
			elif minute() < OPEN:
				reject("Die Arbeit beginnt um 8 Uhr.")
			elif minute() + 120 > CLOSE:
				reject("Zu spät. Letzter Arbeitsbeginn ist um 16 Uhr.")
			elif shift():
				reject("Du hast noch Schicht in der Schmiede.")
			elif loaded():
				reject("Hände voll. Leg zuerst das Eisen ab.")
			elif health < 30:
				reject("Zu wenig Leben. Erhol dich im Strohlager.")
			elif energy < 30:
				reject("Zu wenig Kraft. Ruh dich im Strohlager aus.")
			elif food < 12:
				reject("Zu hungrig zum Arbeiten. Iss etwas.")
			elif water < 12:
				reject("Zu durstig zum Arbeiten. Trink am Brunnen.")
			elif advance(120):
				jobs += 1
				copper += 12
				energy -= 16
				tell("Kisten abgeladen. +12 Kupfer", 19)
		"buy":
			if not open():
				reject("Brotstand geschlossen. Öffnet um 8 Uhr.")
			elif bread_stock == 0:
				reject("Brot ausverkauft. Morgen gibt es Nachschub.")
			elif copper < BREAD_PRICE:
				_shortfall(BREAD_PRICE)
			else:
				copper -= BREAD_PRICE
				loaves += 1
				bread_stock -= 1
				tell("Brot gekauft. B zum Essen.", 20)
		"sleep", "rest":
			var duration := 60
			if action == "sleep":
				duration = posmod(OPEN - minute() - 1, DAY) + 1
			advance(duration, true)
			fast = false
			tell("Ausgeruht - Tag %d" % number(), 28)
		"hire":
			if not allowed("use", id):
				reject("Verkauf geschlossen. Öffnet um 8 Uhr.")
			elif hired_today:
				reject("Du hattest heute schon eine Schicht.")
			elif key:
				reject("Gib zuerst den alten Schlüssel zurück.")
			else:
				hired_today = true
				shift_end = now - minute() + CLOSE
				key = t.map.edges[Map.INNER].lock_group
				tell("Bis 18 Uhr - links zur Werkstatt. Eisen zum Amboss.", 14)
		"sale":
			if not allowed("use", id):
				reject("Verkauf geschlossen. Öffnet um 8 Uhr.")
			elif iron != Iron.STOCK:
				reject("Kein Eisen mehr auf Lager.")
			elif copper < PRICE:
				_shortfall(PRICE)
			else:
				copper -= PRICE
				iron = Iron.OWN
				tell("Eisen gekauft. Der Barren gehört dir.", 20)
		"loan", "steal", "keep":
			iron = Iron.LOAN if action == "loan" else Iron.STOLEN
			if iron == Iron.STOLEN:
				watch.incident("Diebstahl", now)
			var heard := watch.sound(85)
			tell(("Anvertraut" if iron == Iron.LOAN else "Gestohlen") + (" - Schritte!" if heard else " - Eisen"), 15)
		"deliver":
			if iron == Iron.DELIVERED:
				reject("Du hast den Barren schon abgeliefert.")
			elif iron == Iron.OWN or iron == Iron.STOLEN:
				reject("Für diesen Barren gibt es keinen Arbeitslohn.")
			elif iron != Iron.LOAN:
				reject("Hol das Eisen aus dem Lager." if shift() else "Nimm zuerst eine Schicht am Tresen an.")
			elif not allowed("use", id):
				iron = Iron.STOCK
				reject("Schicht vorbei. Eisen zurückgegeben, kein Lohn.")
			else:
				iron = Iron.DELIVERED
				copper += 4
				tell("Eisen am Amboss. +4 Kupfer", 19)
		"return":
			iron = Iron.STOCK
			tell("Eisen zurückgegeben.", 15)
		"resign":
			if iron == Iron.LOAN:
				reject("Gib zuerst das anvertraute Eisen zurück.")
			else:
				key = ""
				shift_end = -1
				tell("Schlüssel abgegeben.", 14)
		"empty":
			reject("Das Eisenfach ist leer." if id == Map.IRON else "Du hast nichts zum Zurückgeben.")
