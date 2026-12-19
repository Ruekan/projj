extends SceneTree
const Atlas := preload("res://rules/city_atlas.gd")
const Walk := preload("res://game/city_walk.gd")
var failures := 0
var count := 0
var plan: Atlas
var walker: Walk


func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		failures += 1
		if failures<=30:
			printerr("R01 ",label)


func _initialize() -> void:
	run.call_deferred()


func _line(a: Vector2,b: Vector2,tag: String) -> void:
	var n := maxi(1,ceili(a.distance_to(b)/0.22))
	for i in range(n+1):
		var p := a.lerp(b,float(i)/n)
		if not walker.clear(p):
			check(false,tag+" gesperrt "+str(p))
			return
	check(true,tag)


func roads() -> void:
	for r in plan.roads.values():
		var way: Atlas.Road = r
		var line := way.line.duplicate()
		if way.a.begins_with("B-"):
			var id := way.a if "." in way.a else way.a+".front"
			line[0] = plan.doors[id].landing
		var distance := 0.0
		for i in range(1,line.size()):
			distance += way.line[i-1].distance_to(way.line[i])
			_line(line[i-1],line[i],way.id)
		check(absf(distance-way.length)<0.02,way.id+" Länge")
	for id in plan.doors:
		var door := plan.doors[id]
		check(walker.clear(door.landing) and walker.door_near(door.landing)==door,id+" Zugang "+str(door.landing))
	for h in plan.houses.values():
		var house: Atlas.Building = h
		check(not walker.clear(house.centre),house.id+" Volumen")
		check(walker.route("06",house.id,house.district=="burg").size()>1,house.id+" erreichbar")


func alternatives() -> void:
	for r in plan.bridges:
		walker.closed[r.id] = true
		check(not walker.clear(r.line[0].lerp(r.line[-1],0.5)),r.id+" Sperre")
		check(walker.route(r.a,r.b).size()>2,r.id+" Umweg")
		walker.closed.erase(r.id)
	for id: String in Atlas.POSTERNS:
		var gate := plan.gates[id]
		check(not walker.route("06",id).is_empty() and walker.route("06","71").is_empty(),id+" öffentlich")
		walker.closed[gate.edge] = true
		check(not walker.clear(gate.at) and walker.route("06","71",true).size()>1,id+" einzelne Sperre")
		walker.closed.clear()
	walker.closed = {"61.71":true,"71.72":true}
	check(walker.route("06","71",true).is_empty(),"beide Hoftore zu")
	walker.closed.clear()
	for key: String in Atlas.GATES:
		var g := plan.gates[key]
		_line(g.at-g.inside*6,g.at+g.inside*6,key)
	for key: String in plan.source.heights:
		check(absf(plan.height(plan.points[key])-plan.source.heights[key])<0.08,key+" Höhe")


func run() -> void:
	plan = load(Atlas.FILE) as Atlas
	if not plan or not plan.prepare():
		printerr("R01 Import")
		quit(1)
		return
	walker = Walk.new(plan)
	check(plan.houses.size()==252 and plan.names.size()==8 and plan.roads.size()==501 and plan.points.size()==439,"Bestand")
	check(plan.bridges.size()==4 and plan.gates.size()==5,"Bauwerke")
	roads()
	alternatives()
	print("R01 Fehler ",failures," / ",count)
	quit(1 if failures else 0)
