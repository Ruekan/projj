extends RefCounted
## R02, durchgehender Lauf. Einziger Ortswechsel außerhalb normaler Schritte ist E zur Rampe.
const Walk := preload("res://game/city_walk.gd")
const Atlas := Walk.Atlas
var w: Walk
var points := PackedVector2Array()
var labels := PackedStringArray()
var index := 0
var problem := ""
var metres := 0.0
var visits := 0
var slow := 0


func add(p: Vector2,name: String) -> void:
	points.append(p)
	labels.append(name)


func _door(id: String) -> void:
	var r := w.map.roads[id]
	for i in range(r.line.size()-2,0,-1):
		add(r.line[i],id)
	var key := r.a if "." in r.a else r.a+".front"
	add(w.map.doors[key].landing,key)
	for p in r.line.slice(1):
		add(p,id)


func nodes(sequence: String) -> void:
	for id in sequence.split(" "):
		add(w.map.points[id],id)


func _init(walk: Walk) -> void:
	w = walk
	add(w.map.roads["B-001.06"].line[1],"Wohnung")
	nodes("06 16 26")
	_door("B-017.26")
	nodes("36 35 34 33 43 53 54")
	_door("B-052.back.54")
	nodes("53 63")
	_door("B-054.63")
	nodes("73 72 73 83 93")
	var g := w.map.gates["east"]
	add(g.at,"Ost unten")
	add(g.at-g.inside*5,"Ost vor")
	add(g.at,"Ost zurück")
	add(g.at+g.inside*7.5,"Ost innen")
	add(g.base+g.inside*1.6,"Stufen")
	add(g.base,"Hinauf")
	add(g.top,"Oben")
	var start := w.map.wall.find(g.at)
	for i in range(1,w.map.wall.size()+1):
		add(w.map.wall[(start+i)%w.map.wall.size()],"Ring "+str(i))
	add(g.top,"Hinab")
	add(g.base,"Torweg")
	add(g.base+g.inside*1.6,"Stufen")
	add(g.at+g.inside*7.5,"Ost innen")
	nodes("93 83 73 63 53 43 33 23 13 03")
	g = w.map.gates["west"]
	for i in range(6):
		add(g.at,"West unten")
		add(g.at-g.inside*5,"Vorfeld")
		add(g.at,"West zurück")
		add(w.map.points["03"],"Wiederkehr")


func step(dt: float) -> void:
	if problem or index>=points.size():
		return
	var diff := points[index]-w.pos
	if diff.length()<0.055:
		var label := labels[index]
		if label in ["Hinauf","Hinab"] and not w.enter_ramp():
			problem = "Rampe "+label
		if label.begins_with("Ring") and w.layer!=Atlas.WALL:
			problem = "Ebene "+label
		if label=="Wiederkehr":
			visits += 1
		index += 1
		slow = 0
		return
	var d := w.walk(diff,minf(dt,diff.length()*16.0/102.0),false,true)
	metres += d
	if d<0.0001:
		slow += 1
		if slow>20:
			problem = "Blockade "+labels[index]+" "+str(w.pos)+" → "+str(points[index])+" "+w.layer
	else:
		slow = 0
