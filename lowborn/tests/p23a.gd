extends SceneTree
const Life := preload("res://game/city_life.gd")
const Atlas := Life.Book.Atlas
const STEP := Life.STEP
var atlas: Atlas
var book: Life.Book
var bad := 0
var count := 0


func check(ok: bool,reason: String) -> void:
	count += 1
	if not ok:
		bad += 1
		if bad<14:
			printerr("P23a ",reason)


func _initialize() -> void:
	run.call_deferred()


func fresh(minute: int) -> Life:
	var w := Life.Walk.new(atlas)
	w.minute = minute
	var life := Life.new(w,book,10,minute)
	check(life.failed.is_empty() and life.residents.size()==10,"Zehn IDs")
	return life


func comparison(speed: int) -> PackedStringArray:
	var life := fresh(1079)
	life.record = true
	life.hold("B-051.front",17)
	life.walker.fast = speed==12
	if speed==0:
		life.jump(241)
	else:
		for i in range(241*240/speed):
			life.walker.advance(1.0/60)
			life.sync()
	check(life.tick==1320*STEP,"Uhr "+str(speed)+" / "+str(life.tick))
	check(life.residents[Life.LENZ].action()=="Schlaf","Rückkehr")
	return life.logbook


func check_day() -> void:
	var life := fresh(1079)
	var l := life.residents[Life.LENZ]
	var r := life.residents[Life.RIKA]
	check(life.shop_open() and l.at=="B-051","Verkauf")
	life.jump(1)
	check(not life.shop_open() and l.action()=="Ladenschluss" and not l.trail,"18 Uhr")
	check(r.at=="B-054" and r.action()=="Abendessen","Rika 18 Uhr")
	life.jump(10)
	check(l.trail!=null and l.edge(life.tick)=="B-051.64" and l.due==1100*STEP,"18:10")
	var before := l.position(atlas,life.tick)
	life.jump(6)
	check(l.trail!=null and before.distance_to(l.position(atlas,life.tick))>32,"Auf dem Weg")
	life.jump(4)
	check(l.inside() and l.at=="B-054" and r.at==l.at and l.action()=="Essen und Würfel","Treffen")
	life.jump(99)
	check(l.trail!=null and l.target=="B-052","19:59")
	life.jump(11)
	check(l.at=="B-052" and l.action()=="Hofkontrolle","20:10")
	life.jump(40)
	check(l.at=="B-051" and l.action()=="Abrechnung","20:50")
	life.jump(5*1440+600-1250)
	check(l.action()=="Frühstück" and not life.shop_open(),"Ruhetag")
	var stop := fresh(1089)
	var grocer := stop.residents[Life.LENZ]
	stop.hold("B-051.front",7)
	stop.jump(5)
	check(grocer.mode==Life.Mode.EXIT and grocer.at=="B-051","Belegte Schwelle")
	stop.jump(1)
	check(grocer.trail!=null and grocer.at=="B-051.back" and grocer.due>1100*STEP,"Nach Wartezeit Hoftür")
	stop.jump(20)
	check(grocer.inside() and grocer.at=="B-054","Über Hof angekommen")
	var barred := fresh(1089)
	barred.lock("B-051.front",true)
	barred.lock("B-051.back",true)
	barred.jump(15)
	check(barred.residents[Life.LENZ].mode==Life.Mode.REST and barred.residents[Life.LENZ].at=="B-051","Keine Geisterfahrt")
	var delay := fresh(1099)
	delay.hold("B-054.front",3)
	delay.jump(1)
	check(delay.residents[Life.LENZ].mode==Life.Mode.ENTRY,"Tür am Ziel besetzt")
	delay.jump(2)
	check(delay.residents[Life.LENZ].inside(),"Eintritt nach Freigabe")
	var one := comparison(1)
	check(one.size()>10 and one==comparison(12) and one==comparison(0),"Ereignisfolge")


func run() -> void:
	atlas = load(Atlas.FILE)
	book = load(Life.Book.FILE)
	if not atlas.prepare() or not book.prepare(atlas):
		printerr("P23a Import ",atlas.problem," ",book.problem)
		quit(1)
		return
	check_day()
	print("P23a Fehler ",bad," / ",count)
	quit(1 if bad else 0)
