extends "res://tests/frei.gd"
## R15 · -- --tage=3 für eine Laufzeitprobe, ansonsten 3 × 100 Tage.
## Nur der Prüfaufbau setzt die Figur an Schwellen und Möbel.
const PROFILES := ["Ruhe","Diebstahl","Mittellos"]
var root_folder := ""


func _init_world() -> bool:
	atlas = load(Atlas.FILE)
	week = load(Life.Book.FILE)
	if not atlas.prepare() or not week.prepare(atlas):
		return false
	rooms = Interior.new(atlas)
	layout = Game.Area.Layout.new(atlas)
	root_folder = "user://abnahme/r15-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	return true


func _same_world() -> Array:
	return [g.life.tick,g.life.events,g.life.trips,g.day.data.accounts.duplicate(),g.day.data.purses.duplicate(),
		g.day.data.supply.stock.duplicate(),g.day.data.supply.order,g.day.data.window.duplicate(),
		g.watch.data.files.duplicate(true),g.watch.data.gates.duplicate(),g.life.residents[Life.LENZ].at]


func _canonical(value: Variant) -> String:
	# JSON liefert auch ganzzahlige Spielminuten als float zurück. Beide
	# Seiten durchlaufen denselben Leser, keine Felder werden ausgeblendet.
	return JSON.stringify(JSON.parse_string(JSON.stringify(value)))


func _persist(label: String) -> Game:
	var store := Save.new(root_folder.path_join(label))
	store.active = g
	store.current = g.life
	var written := 0
	for generation: int in range(2):
		var before := Time.get_ticks_msec()
		if not store.write(w,7,18):
			check(false,label+" speichern "+store.problem)
			return null
		written = maxi(written,Time.get_ticks_msec()-before)
	var size := 0
	for index: int in range(2):
		var file := FileAccess.open(store.path_at(index),FileAccess.READ)
		if file:
			size = maxi(size,file.get_length())
			file.close()
		else:
			check(false,label+" · Generation fehlt")
	var begin := Time.get_ticks_msec()
	var result := store.read(w)
	var read_ms := Time.get_ticks_msec()-begin
	check(result!=null and not store.recovered,label+" · aktuelle Generation")
	if not result:
		return null
	var copy: Game = store.candidates[result]
	copy.area.layout = layout
	check(copy.life.tick==g.life.tick and copy.life.residents.size()==420,label+" · 420 Personen")
	check(_canonical(copy.day.data.supply)==_canonical(g.day.data.supply),label+" · Versorgung")
	check(_canonical(copy.watch.data.files)==_canonical(g.watch.data.files),label+" · offene Fälle")
	check(_canonical(copy.day.data.purses)==_canonical(g.day.data.purses),label+" · private Beutel")
	check(copy.day.data.hunger==g.day.data.hunger and copy.day.data.cash==g.day.data.cash,label+" · Figur")
	check(size>0 and size<=Save.BUDGET and written<=1000 and read_ms<=3000,label+" · Speicherbudget")
	print("R15 SPEICHER ",label," Bytes=",size," Schreiben_ms=",written," Lesen_ms=",read_ms)
	return copy


func _time_comparison() -> void:
	var states := []
	for mode: int in range(5):
		start(420,745)
		room_at("b001.boden")
		if mode<2:
			w.fast = mode==1
			for frame: int in range(240 if mode==1 else 2880):
				g.step(Vector2.ZERO,1.0/60,false,false)
		elif mode==2:
			g.elapse(12)
		elif mode==3:
			g.elapse(6)
			var resumed := _persist("Vergleich")
			if resumed:
				g = resumed
				w = g.w
			g.elapse(6)
		else:
			g.animated = true
			act("a.sleep")
			g.elapse(12)
		states.append(_canonical(_same_world()))
		check(states.front()==states.back(),"R15 · Einkauf, Dienste und Uhr · Modus %d"%mode)


func _checkpoint(label: String) -> void:
	var d := g.day.data
	var e: Dictionary = d.supply
	check(g.life.failed.is_empty() and g.life.residents.size()==420,label+" · Besetzung")
	var posts := g.watch.posts(g.context(false))
	if w.minute==1440+420:
		check(g.watch.data.absent.has(Game.Wache.JOST) and g.watch.duty.vacancies.has("W05")
			and g.watch.data.gates["03"] and posts.size()==11,label+" · W05 vertritt den erkrankten Jost")
	else:
		check(posts.size()==12 and g.watch.duty.vacancies.is_empty(),label+" · zwölf Posten")
	check(d.hunger>=0 and d.hunger<=100 and d.thirst>=0 and d.thirst<=100,label+" · Bedürfnisse")
	check(int(e.relief)==0 and int(e.debts)==0,label+" · Versorgung ohne laufende Nothilfe")
	for file: Dictionary in g.watch.data.files.values():
		check(file.closed or int(file.expires)>w.minute,label+" · Verfallsfrist")
		for person: String in file.informed:
			check(g.life.residents.has(person),label+" · Empfänger der Meldung")
	print("R15 STADT ",label," Minute=",w.minute," Fälle=",g.watch.data.files.size()," Hunger=",d.hunger,
		" K=",d.cash," Reserve=",e.stock.bread_reserve," Hilfe=",e.relief," Schulden=",e.debts)
	var original := g
	var copy := _persist(label)
	if not copy:
		return
	g = copy
	w = g.w
	# Rückkehr im geladenen Zweig, der Kontrolllauf behält seine eigenen Eingaben.
	var target := g.life.residents[Life.LENZ]
	var before := target.serial
	g.elapse(420)
	check(target.serial>before,label+" · Lenz folgt seinem Termin")
	at("B-002.front")
	act("a.drink")
	check(g.day.data.thirst<=1,label+" · nach dem Laden Wasser trinken")
	g = original
	w = g.w


func _season(profile: String,days: int) -> void:
	start(420)
	var start_ms := Time.get_ticks_msec()
	if profile=="Diebstahl":
		g.elapse(504-w.minute)
		room_at("b051.laden")
		act("a.search/cloth.01")
		act("a.confirm")
		check(g.day.data.items[Game.Alltag.COAT].holder=="player","R15 · Leinentuch")
		at("B-001.front")
	for day: int in range(1,days+1):
		var t := (day-1)*1440
		if profile=="Mittellos":
			at("B-002.front")
			act("a.soup")
			act("a.drink")
			g.elapse(t+985-w.minute)
			at("B-003.front")
			act("a.soup")
			act("a.drink")
			g.elapse(t+1210-w.minute)
			room_at("b001.boden")
			act("a.sleep")
			check(g.day.data.cash==0 and not g.day.exhausted(),"R15 · mittellos nach der Nacht")
		g.elapse(day*1440+420-w.minute)
		if w.minute!=day*1440+420 or g.day.data.supply.close.is_empty():
			check(false,profile+" · Unerwartete Unterbrechung "+g.message)
			return
		var line: Dictionary = g.day.data.supply.close.back()
		check(line.day==day and line.goods==0 and line.money==0,profile+" · Abschluss "+str(line))
		if day in [7,30,100] or day==days:
			_checkpoint(profile+"-"+str(day))
		if day in [1,3,7] or day%10==0 or day==days:
			print("R15 LAUF ",profile," Tag=",day," ms=",Time.get_ticks_msec()-start_ms," Fehler=",failures)


func _initialize() -> void:
	if not _init_world():
		printerr("R15 · Stadtplan ungültig")
		quit(1)
		return
	var days := 100
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tage="):
			days = clampi(int(arg.get_slice("=",1)),1,100)
	_time_comparison()
	for profile: String in PROFILES:
		_season(profile,days)
	print("R15 STADT ENDE ",days," Tage je Profil · Fehler ",failures," / ",count)
	quit(1 if failures>0 else 0)
