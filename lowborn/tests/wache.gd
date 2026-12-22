extends SceneTree
## R05, T04/05, T10/11, T13/15 mit echten Planpersonen und Stadtwegen.
const Watch := preload("res://game/wache/wache.gd")
const Life := Watch.Life
const Atlas := Life.Book.Atlas
const Files := Watch.Files
const MARA := "npc.guard.mara"
const ELIN := "npc.clerk.elin"
var atlas: Atlas
var book: Life.Book
var life: Life
var watch: Watch
var ctx: Dictionary
var failures := 0
var count := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool,reason: String) -> void:
	count += 1
	if not ok:
		failures += 1
		if failures<=24:
			printerr("Wache ",reason," / Minute ",ctx.time)


func _start(now: int,stopped := false) -> void:
	var walker := Life.Walk.new(atlas)
	walker.minute = now
	life = Life.new(walker,book,420,now)
	ctx = {"life":life,"time":now,"tick":now*4,"house":"","room":"","inside":false,
		"pos":walker.pos,"to":"","gate":"","people":{},"coords":{},"rooms":{},
		"cover":"","dark":false,"quiet":false,"running":false,"moving":false,
		"lit":false,"district":"","blocked":false,"disruption":stopped,
		"daily":{"cash":0,"items":{},"load":0,"court_until":0}}
	watch = Watch.new()
	watch.start(ctx)


func _advance(now: int) -> Dictionary:
	life.jump(now-ctx.time)
	ctx.time = now
	ctx.tick = now*4
	return watch.advance(ctx)


func _week() -> void:
	_start(0)
	check(watch.duty.shifts==336,"Anzahl Wochenplan")
	var overlap := 0
	var seen := {}
	for now in range(7*1440):
		life.jump(now-ctx.time)
		ctx.time = now
		ctx.tick = life.tick
		watch.duty.update(ctx)
		var posts := watch.posts(ctx)
		if posts.size()!=24 and now%360>=354 and failures<2:
			for id: String in watch.duty.roster(now+6).values():
				if not posts.has(id):
					var late := life.residents[id]
					printerr("Fehlende Übergabe ",id," ",late.target," ",late.action()," ",late.due-life.tick)
		check(posts.size()==(24 if now%360>=354 else 12),"Vollständiger Dienst")
		if posts.size()==24:
			overlap += 1
		if now%360==0:
			check(watch.duty.roster(now).size()==12,"12 verschiedene Sitze")
		if now==612 or now==1335:
			for id: String in posts:
				var p: Dictionary = posts[id]
				if p.post not in Watch.Duty.ROUNDS:
					continue
				check(p.duty=="Runde" and p.pos.distance_to(atlas.points[Watch.Duty.SEATS[p.post]])>1.0,
					"Streife am Sitz "+p.post)
				check(absf(p.face.length()-1.0)<0.01,"Blickrichtung "+p.post)
				seen[p.post] = true
	check(overlap==168,"6 Minuten Übergabe")
	check(seen.size()==5,"Alle fünf Runden")


func _gates() -> void:
	_start(500,true)
	for key: String in ["61","72"]:
		ctx.gate = key
		check(not watch.gate(ctx),"Tor ohne Auftrag")
		ctx.daily.items["pass.court"] = {"holder":"player"}
		ctx.daily.court_until = 600
		check(watch.gate(ctx),"Tor mit Auftrag")
		for house: String in ["B-173","B-184"]:
			ctx.house = house
			ctx.to = "b"+house.right(3)+".stube"
			check(watch.allowed(ctx),"Lieferhalle")
			ctx.to = "b"+house.right(3)+".fach"
			check(not watch.allowed(ctx),"Brief öffnet keine Fächer")
		ctx.daily.court_until = 500
		check(not watch.gate(ctx),"Frist")
	ctx.house = "B-176"
	ctx.to = "b176.stube"
	check(not watch.allowed(ctx),"Keine Schatzfreigabe")
	ctx.to = ""
	ctx.inside = true
	check(watch.allowed(ctx),"Ausgang frei")
	ctx.inside = false
	_advance(1440+354)
	check(watch.data.absent.has(Watch.JOST),"Jost krank")
	for i in range(1440+360,1440+421):
		_advance(i)
		if i==1440+374:
			check(watch.data.gates["03"],"15 Minuten Überziehung")
		if i==1440+375:
			check(not watch.data.gates["03"],"Explizite Vakanz")
	check(watch.data.gates["03"] and watch.duty.vacancies.has("W05"),"W05 angekommen, Markt unbesetzt")
	_advance(2880+645)
	check(not watch.data.gates["61"] and life.routes.blocked.has("61.71") and watch.data.gates["72"],"Lieferpforte gesperrt")
	_advance(4320+660)
	check(watch.data.gates["61"] and not life.routes.blocked.has("61.71"),"Lieferpforte wieder offen")


func _senses() -> void:
	_start(612)
	ctx.moving = true
	var light := watch.risk(ctx)
	ctx.daily.load = 5
	var heavy := watch.risk(ctx)
	ctx.wood = true
	check(light.noise<heavy.noise and heavy.noise<watch.risk(ctx).noise,"Stein / Holz / Last")
	ctx.quiet = true
	ctx.wood = false
	check(watch.risk(ctx).noise<heavy.noise,"Schleichen")
	ctx.moving = false
	ctx.pos = atlas.points["41"]
	check(watch.risk(ctx).known,"Kontakt")
	ctx.cover = "high"
	check(not watch.risk(ctx).seen,"Hohe Deckung")
	ctx.cover = "low"
	check(not watch.risk(ctx).seen,"Niedrig und gebeugt")
	ctx.quiet = false
	check(watch.risk(ctx).seen,"Niedrig und aufrecht")
	ctx.cover = ""
	var post: Dictionary = watch.posts(ctx)[MARA]
	ctx.pos = post.pos+post.face*3.0
	var sunny := watch.risk(ctx)
	ctx.dark = true
	var dusk := watch.risk(ctx)
	check(sunny.attention>dusk.attention,"Erkennungsdauer bei Dunkelheit")
	ctx.camera = 3.14
	check(watch.risk(ctx)==dusk,"Kamera neutral")
	ctx.lit = true
	check(watch.risk(ctx)==sunny,"Laterne")
	life.walker.layer = Atlas.WALL
	check(not watch.risk(ctx).seen,"Wehrgang getrennt")
	_start(1335)
	ctx.inside = true
	ctx.house = "B-108"
	ctx.room = "b108.kammer"
	ctx.people[ELIN] = 1.0
	ctx.pos = Vector2(2,2)
	check(life.residents[ELIN].action()=="Schlaf" and not watch.risk(ctx).seen,"Schlafend")
	watch.crime({"kind":"noise","noise":3},ctx)
	check(not watch.data.eyes[ELIN].known and watch.data.files.is_empty(),"Knarren ohne Täter")
	watch.crime({"kind":"noise","noise":3},ctx)
	check(not watch.data.eyes[ELIN].seen,"Wecken ist keine Aussage")
	_advance(1336)
	check(watch.risk(ctx).seen,"Nach Aufstehen Sichtkontakt")


func _reports() -> void:
	_start(540)
	ctx.inside = true
	ctx.room = "b051.laden"
	ctx.house = "B-051"
	ctx.people = {Life.LENZ:1.0}
	watch.observe(ctx)
	ctx.cover = "high"
	watch.observe(ctx)
	ctx.cover = ""
	ctx.people = {Life.RIKA:4.0}
	ctx.blocked = true
	var event := {"kind":"theft","owner":Life.LENZ,"item":"cloth.01","noise":1}
	watch.crime(event,ctx)
	var first: Dictionary = watch.data.files[watch.data.visit]
	check(first.witnesses.size()==1 and not first.witnesses[0].named,"Separate Hand und Gesicht")
	ctx.people.clear()
	_advance(570)
	check(not first.public and first.informed.is_empty(),"Bote gesperrt")
	ctx.blocked = false
	_advance(571)
	_advance(625)
	check(first.public and first.fee==0,"Nur anonyme Aussage")
	ctx.people = {Life.LENZ:1.0}
	watch.crime(event,ctx)
	check(first.fee==0,"Kein Wissen vor Ankunft")
	ctx.people.clear()
	_advance(678)
	check(first.fee==12 and not first.informed.is_empty(),"Belastbare Zustellung")
	var expiry := int(first.expires)
	_advance(691)
	check(first.search<ctx.time and first.expires==expiry,"Kurze Suche und lange Fahndung")
	_advance(expiry)
	check(first.closed,"Fahndung endet")
	_start(445)
	ctx.daily.items[Files.RING] = {"holder":"player","taken":445}
	for minute in range(446,646):
		_advance(minute)
		if minute==485:
			check(ctx.daily.notices.is_empty(),"Noch keine Verlustmeldung")
		if minute==615:
			check(ctx.daily.notices.has(Files.GOLD) and not ctx.daily.notices.has(Files.FENCE),"Oswin vor Otto")
	check(watch.data.ring.get("loss",-1)==495 and watch.data.ring.get("sent",-1)==520,"Persönliche Meldung")
	check(watch.data.ring.get("board",-1)==610 and watch.data.ring.get("otto",-1)>=624,"Aushang und zweiter Weg")


func _trial(pay: bool) -> void:
	_start(545)
	ctx.pos = atlas.points["41"]
	ctx.daily.cash = 8 if pay else 0
	ctx.daily.items.own = {"holder":"player","owner":"npc.player","weight":1,"stolen":false}
	ctx.people[Life.LENZ] = 0.9
	ctx.coords[Life.LENZ] = ctx.pos+Vector2.RIGHT*0.9
	watch.crime({"kind":"entry","owner":Life.LENZ,"noise":1},ctx)
	check(watch.data.files.size()==1 and not watch.data.warning.is_empty(),"Mara spricht an")
	var note: Dictionary = watch.data.files.values()[0]
	check(note.fee==4 and note.witnesses.size()==2,"Zwei Zeugenaussagen, einmal vier Kupfer")
	watch.act("watch.give",ctx)
	ctx.people.clear()
	ctx.pos = atlas.doors["B-163.front"].landing
	for i in range(546,601):
		_advance(i)
	check(ctx.daily.jail and ctx.daily.items.own.holder=="custody","Aufnahme")
	if pay:
		ctx.daily.loot[Life.RIKA] = 6
		watch.act("watch.pay",ctx)
		check(ctx.daily.loot[Life.RIKA]==4,"Ausgegebene Kupfer bleiben nicht im Beutel")
		watch.act("watch.pay",ctx)
		check(ctx.daily.cash==4 and watch.data.treasury==4,"Eine Zahlung")
	else:
		check(watch.data.hearing.get("due",-1)==720,"Ersatzhaft bis zwölf")
		_advance(719)
		var loaded := Watch.new()
		var raw: Dictionary = JSON.parse_string(JSON.stringify(watch.data))
		var valid := loaded.restore(raw,ctx)
		check(valid,"Spielstand 11:59")
		if not valid:
			return
		raw.hearing.due = -1
		check(not loaded.restore(raw,ctx),"Kaputte Frist abgelehnt")
		watch = loaded
		_advance(720)
		_advance(725)
	check(not ctx.daily.jail and ctx.daily.items.own.holder=="player" and watch.data.releases==1,"Eine Entlassung")


func _reduced() -> void:
	for n in [10,40]:
		var walker := Life.Walk.new(atlas)
		walker.minute = 0
		life = Life.new(walker,book,n)
		ctx = {"life":life,"time":0,"tick":0,"house":"","room":"","inside":false,
			"pos":walker.pos,"to":"","gate":"","people":{},"coords":{},"rooms":{},
			"daily":{"cash":0,"load":0,"court_until":0}}
		watch = Watch.new()
		watch.start(ctx)
		for i in range(28):
			_advance(i*360)
			for id: String in watch.posts(ctx):
				check(life.residents.has(id),"Keine erfundene Wache")
			check(not watch.data.gates["61"] and not watch.data.gates["72"],"Bei Teilbesetzung kein Hofposten")


func _visits() -> void:
	_start(545)
	ctx.pos = atlas.points["41"]
	ctx.house = "B-051"
	watch.crime({"kind":"breakin","owner":Life.LENZ,"noise":2},ctx)
	ctx.room = "b051.laden"
	ctx.inside = true
	_advance(546)
	watch.crime({"kind":"theft","owner":Life.LENZ,"item":"cloth.01","noise":1},ctx)
	check(watch.data.files.size()==1,"Ein Besuch, ein Vorgang")
	var first: Dictionary = watch.data.files[watch.data.visit]
	check(first.fee==4 and first.items.is_empty(),"Unsichtbare Entnahme erhöht keine Strafe")
	ctx.inside = false
	ctx.room = ""
	_advance(547)
	watch.crime({"kind":"attempt","pocket":true,"item":"cash","owner":Life.LENZ},ctx)
	watch.crime({"kind":"theft","pocket":true,"item":"cash","owner":Life.LENZ,"value":2},ctx)
	check(watch.data.files.size()==2,"Eigene Tasche und ein Abschluss")
	var attempt: Dictionary = watch.data.files.values().back()
	check(attempt.fee==12 and attempt.cash==2,"Stärkste Aussage zählt")
	ctx.daily.cash = 2
	ctx.daily.loot[Life.LENZ] = 2
	watch.act("watch.give",ctx)
	ctx.pos = atlas.doors["B-163.front"].landing
	for i in range(548,601):
		_advance(i)
	check(ctx.daily.cash==0 and watch.data.recovered.get(Life.LENZ,0)==2 and ctx.daily.sum_fines==2,
		"Nur nachgewiesene Kupfer einziehen")
	check(watch.data.hearing.get("amount",-1)==16,"Getrennte Taten, gemeinsamer Vollzug")


func _reinforce() -> void:
	_start(545)
	var private := watch.duty.dispatch(ctx,"52",565,"Suche","Privat")
	var royal := watch.duty.dispatch(ctx,"71",565,"Suche","Hof")
	check(not private.is_empty() and not royal.is_empty(),"Getrennte Alarmbereiche")
	check(watch.data.jobs.has("npc.stadt.135") and watch.data.jobs.has("npc.stadt.148"),"Verstärkung angefordert")
	for id: String in ["npc.stadt.135","npc.stadt.148"]:
		if not watch.data.jobs.has(id):
			continue
		var job: Dictionary = watch.data.jobs[id]
		check(job.begin>545 and job.reach>job.begin and not watch.posts(ctx).has(id),"Anmarsch und Ausrüstung")
	_advance(566)
	check(watch.posts(ctx).has("npc.stadt.148"),"Hofhilfe angekommen")


func _faces() -> void:
	_start(540)
	ctx.inside = true
	ctx.room = "b051.laden"
	ctx.house = "B-051"
	ctx.people = {Life.LENZ:2.0}
	ctx.coords = {Life.LENZ:Vector2(3,1)}
	ctx.pos = Vector2(1,1)
	ctx.faces = {Life.LENZ:Vector2.LEFT}
	check(watch.risk(ctx).seen,"Blick des sichtbaren Bewohners")
	ctx.faces[Life.LENZ] = Vector2.RIGHT
	watch.crime({"kind":"noise","noise":7},ctx)
	check(not watch.risk(ctx).seen,"Geräusch hinter dem Rücken ergibt keinen Rundumblick")
	var clue: Dictionary = watch.data.sounds[Life.LENZ]
	var at := Vector2(3,1)
	check(Watch.Senses.listen(clue,ctx.room,at,clue.tick)==Vector2.ZERO,"Keine rückwirkende Drehung")
	check(Watch.Senses.listen(clue,ctx.room,at,clue.tick+1)==Vector2.LEFT,"Blick zum gehörten Ort")
	check(Watch.Senses.listen(clue,"",at,clue.tick+1)==Vector2.ZERO,"Keine Drehung durch die Wand")
	check(Watch.Senses.listen(clue,ctx.room,at,clue.tick+13)==Vector2.ZERO,"Blick kehrt zurück")
	ctx.faces[Life.LENZ] = Vector2.LEFT
	ctx.away = {Life.LENZ:true}
	check(watch.risk(ctx).seen,"Sichtbare Boten bleiben Zeugen")
	ctx.inside = false
	ctx.room = ""
	ctx.people.clear()
	ctx.pos = atlas.points["41"]+Vector2.RIGHT*2
	ctx.coords = {MARA:atlas.points["41"]}
	ctx.faces = {MARA:Vector2.LEFT}
	check(not watch.risk(ctx).seen,"Wachblick entspricht der Darstellung")
	ctx.faces[MARA] = Vector2.RIGHT
	check(watch.risk(ctx).seen,"Wache wendet sich um")


func _resume() -> bool:
	var loaded := Watch.new()
	ctx.daily = JSON.parse_string(JSON.stringify(ctx.daily))
	var raw: Dictionary = JSON.parse_string(JSON.stringify(watch.data))
	var valid := loaded.restore(raw,ctx)
	check(valid,"Wiederaufnahme von Griff oder Botenlauf")
	if valid:
		watch = loaded
	return valid


func _evidence(finish: String,resume: String) -> Array:
	_start(540)
	ctx.inside = true
	ctx.room = "b051.laden"
	ctx.house = "B-051"
	ctx.people = {Life.LENZ:1.0}
	ctx.coords = {Life.LENZ:Vector2(2,1)}
	ctx.pos = Vector2(1,1)
	ctx.faces = {Life.LENZ:Vector2.LEFT}
	ctx.daily.job = {"type":"search","since":540,"item":"cloth.01"}
	watch.crime({"kind":"attempt","item":"cloth.01","owner":Life.LENZ,"noise":4},ctx)
	_advance(541)
	check(watch.couriers(ctx).is_empty(),"Besitzer beobachtet den laufenden Griff")
	if resume=="job" and not _resume():
		return []
	ctx.daily.job = {}
	if finish!="abort":
		if finish=="hidden":
			ctx.faces[Life.LENZ] = Vector2.RIGHT
		watch.crime({"kind":"theft","item":"cloth.01","owner":Life.LENZ,"noise":4},ctx)
	else:
		watch.advance(ctx)
	if resume=="mail" and not _resume():
		return []
	var note: Dictionary = watch.data.files[watch.data.visit]
	check(watch.couriers(ctx).has(Life.LENZ) and watch.data.mail.size()==1,"Eine gebündelte Meldung")
	check(note.fee==0,"Kein Urteil vor der Ankunft")
	ctx.people.clear()
	_advance(600)
	check(note.fee==(12 if finish=="seen" else 8),"Nur die beobachtete Handlung zählt · "+finish)
	var evidence := [int(note.fee),int(note.expires),note.public,note.items.duplicate()]
	for trace: Dictionary in note.witnesses:
		evidence.append([trace.who,trace.kind,trace.named,trace.delivered.duplicate()])
	return evidence


func _conclusion() -> void:
	for finish: String in ["abort","hidden","seen"]:
		var direct := _evidence(finish,"")
		check(_evidence(finish,"job")==direct,"Gleiche Beweislage nach Laden im Griff · "+finish)
		check(_evidence(finish,"mail")==direct,"Gleiche Beweislage nach Laden auf dem Botenweg · "+finish)
	_start(545)
	ctx.pos = atlas.points["41"]
	watch.crime({"kind":"entry","owner":Life.LENZ},ctx)
	ctx.pos = atlas.points["41"]+watch.posts(ctx)[MARA].face*4.0
	ctx.trapped = true
	_advance(546)
	check(not ctx.daily.jail and watch.data.warning.is_empty(),"Außer Reichweite keine Festsetzung")
	_start(545)
	ctx.pos = atlas.points["03"]
	watch.crime({"kind":"entry","owner":Life.LENZ},ctx)
	check(watch.couriers(ctx).is_empty() and not watch.data.mail.is_empty(),"Kein Botengang während des Tordienstes")


func run() -> void:
	atlas = load(Atlas.FILE)
	book = load(Life.Book.FILE)
	if not atlas.prepare() or not book.prepare(atlas):
		printerr("Wache · Stadtplan nicht geladen")
		quit(1)
		return
	_week()
	_reduced()
	_gates()
	_reinforce()
	_visits()
	_senses()
	_faces()
	_conclusion()
	_reports()
	_trial(true)
	_trial(false)
	print("Wache · Fehler ",failures," / ",count)
	quit(1 if failures else 0)
