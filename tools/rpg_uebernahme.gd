extends SceneTree
## G15. Derselbe externe Leser läuft an beiden echten Paketen. Nur mit isoliertem Profil verwenden.
const Game := preload("res://game/freies_leben.gd")
const Save := preload("res://game/frei_save.gd")
const Life := Game.Life
const Walk := Life.Walk
const Atlas := Walk.Atlas
const Interior := Game.Area.Record
var atlas: Atlas
var week: Life.Book
var rooms: Interior
var layout: Game.Area.Layout
var g: Game
var w: Walk
var count := 0
var failures := 0
const CASES := ["anfang","griff","leihe","handel","miete","haft"]


func check(ok: bool,reason: String) -> void:
	count += 1
	if not ok:
		failures += 1
		if failures<=24:
			print("FEHLER ",reason)


func start(size := 420,minute := 420) -> void:
	w = Walk.new(atlas,rooms)
	w.street_blocked = layout.blocked
	w.minute = minute
	g = Game.new(Life.new(w,week,size,minute))
	g.area.layout = layout
	g.start()
	check(g.life.failed.is_empty() and g.life.residents.size()==size,"Besetzung %d" % size)


func at(key: String) -> void:
	w.room = ""
	w.local = Vector2.ZERO
	w.entry = ""
	w.pos = atlas.doors[key].landing
	g.area.current_room = "-"
	g.area.target = ""
	check(w.threshold()==rooms.entries[key],"Schwelle "+key)


func act(id: String) -> bool:
	var ok := g.act(id)
	check(ok,"%s %s %d %s %s" % [id,w.room,w.minute,g.message,w.pos])
	return ok


func room_at(id: String) -> void:
	var house := rooms.houses[id]
	at(house+".front")
	w.entry = house+".front"
	w.room = id
	w.local = rooms.bounds[id].get_center()+Vector2(1.35,0)
	check(rooms.clear(id,w.local) and g.context(false).desk,"Möbel "+id)


func snapshot(label: String) -> void:
	var store := Save.new("user://Vergleich mit Umlauten/Früher/"+label)
	store.active = g
	store.current = g.life
	g.life.sync()
	check(store.write(w,7,18),label+" schreiben "+store.problem)


func build() -> void:
	start()
	snapshot("anfang")
	at("B-005.front")
	act("a.work")
	snapshot("leihe")
	start()
	at("B-002.front")
	act("a.soup")
	g.elapse(504-w.minute)
	at("B-051.front")
	act("pass")
	room_at("b051.laden")
	act("a.search/cloth.01")
	snapshot("griff")
	act("a.confirm")
	at("B-017.front")
	g.elapse(998-w.minute)
	act("a.offer/npc.fence.fenna/cloth.01")
	snapshot("handel")
	start(420,1110)
	g.day._charge("caravan",-24,"Gegenprobe")
	at("B-109.front")
	act("a.rent")
	snapshot("miete")
	start(420,545)
	w.pos = atlas.points["41"]
	g.watch.crime({"kind":"entry","owner":Life.LENZ,"noise":1},g.context())
	act("watch.give")
	g.elapse(719-w.minute)
	snapshot("haft")


func inspect_save(label: String,old: bool) -> void:
	start()
	var store := Save.new("user://Vergleich mit Umlauten/Früher/"+label)
	store.active = g
	store.current = g.life
	var before := [FileAccess.get_sha256(store.path_at(0)),FileAccess.get_sha256(store.path_at(1))]
	var loaded := store.read(w)
	check(loaded!=null,label+" übernehmen "+store.problem)
	if not loaded:
		return
	g = store.candidates[loaded]
	w = g.w
	g.area.layout = layout
	check(g.day.data.has("rpg")!=old,label+" Datenfamilie")
	if not old:
		var newer := Save.new("user://Vergleich mit Umlauten/Heute/"+label)
		newer.active = g
		newer.current = g.life
		check(newer.write(w,7,18) and newer.read(w)!=null,label+" neue Generation")
	match label:
		"anfang":
			check(w.minute==420 and g.day.data.cash==0 and g.day.weight()==0,"Start")
		"leihe":
			check(g.day._carried(Game.Alltag.CARGO),"Last")
			at("B-002.front")
			act("a.deliver")
			check(g.day.data.cash==3 and not g.act("a.deliver"),"Lohn genau einmal")
		"griff":
			act("a.cancel")
			check(g.day.weight()==0,"Abbruch")
		"handel":
			act("a.confirm")
			check(g.day.data.cash==5 and not g.act("a.confirm"),"Erlös genau einmal")
		"miete":
			check(g.day.data.rent>w.minute,"Laufende Miete")
		"haft":
			check(g.day.data.jail and w.minute==719,"Laufende Frist")
			g.elapse(1)
			check(not g.day.data.jail and g.watch.data.releases==1,"Eine Entlassung")
	check(before==[FileAccess.get_sha256(store.path_at(0)),FileAccess.get_sha256(store.path_at(1))],label+" frühere Generationen unverändert")


func _initialize() -> void:
	atlas = load(Atlas.FILE)
	week = load(Life.Book.FILE)
	if not atlas.prepare() or not week.prepare(atlas):
		quit(1)
		return
	rooms = Interior.new(atlas)
	layout = Game.Area.Layout.new(atlas)
	var mode := OS.get_cmdline_user_args()[-1]
	if mode=="schreiben":
		build()
	for label: String in CASES:
		inspect_save(label,mode!="lesen")
	print("Übernahme ",mode," · Fehler ",failures," / ",count)
	quit(1 if failures>0 else 0)
