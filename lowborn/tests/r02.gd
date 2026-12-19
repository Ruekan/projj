extends SceneTree
const Course := preload("res://tests/circuit.gd")
const Walk := Course.Walk
const Atlas := Walk.Atlas
var errors := 0
var count := 0


func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		printerr("R02 ",label)
		errors += 1


func _initialize() -> void:
	run.call_deferred()


func _ramp(w: Walk,g: Atlas.Gate) -> void:
	w.layer = Atlas.GROUND
	w.pos = g.base
	check(w.clear(w.pos) and w.enter_ramp(),g.id+" Zugang")
	w.walk(g.top-g.base,3.55)
	check(w.layer==Atlas.WALL and w.on_wall(w.pos),g.id+" Aufstieg "+w.layer)
	w.walk(g.at-w.pos,w.pos.distance_to(g.at)*16.0/66.0)
	check(w.pos.distance_to(g.at)<0.05 and w.level()-w.map.height(g.at)>4.7,g.id+" oben")
	w.walk(g.top-w.pos,w.pos.distance_to(g.top)*16.0/66.0)
	check(w.enter_ramp(),g.id+" Abstieg")
	w.walk(g.base-g.top,3.55)
	check(w.layer==Atlas.GROUND,g.id+" unten")
	w.pos = g.at+g.inside*4
	w.walk(-g.inside,2.0)
	check(w.pos.distance_to(g.at-g.inside*4.25)<0.02 and w.layer==Atlas.GROUND,g.id+" Durchfahrt")


func run() -> void:
	var map := load(Atlas.FILE) as Atlas
	check(map.prepare(),"Import")
	check(Atlas.cell(Vector2(-0.2,-64.01))==Vector2i(-1,-2),"negative Zellen")
	var walk := Walk.new(map)
	for key: String in Atlas.GATES:
		_ramp(walk,map.gates[key])
	for pace: int in [3,4]:
		var w := Walk.new(map)
		w.seconds_per_minute = pace
		var course := Course.new(w)
		var frames := 0
		while course.index<course.points.size() and frames<45000 and not course.problem:
			course.step(1.0/60)
			w.advance(1.0/60)
			frames += 1
		check(course.index==course.points.size() and course.visits==6,
			"Rundgang "+course.problem+" "+str(course.index)+" "+str(w.pos))
		check(w.minute==480+floori(frames/(60.0*pace)),"Takt")
		print("R02 ",pace," s Strecke ",course.metres," m in ",frames/60.0," s Minute ",w.minute)
	print("R02 Fehler ",errors," / ",count)
	quit(1 if errors else 0)
