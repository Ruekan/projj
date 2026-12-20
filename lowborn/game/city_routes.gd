extends RefCounted
## Wege in Metern. Die Karte behält ihre IDs, die Suche verwendet sortierte Indizes.
const Atlas := preload("res://rules/city_atlas.gd")
const Clock := preload("res://game/sim_clock.gd")

class Graph extends AStar2D:
	var price: Dictionary[int,float] = {}

	func _compute_cost(a: int,b: int) -> float:
		return price[a*1024+b]

class Trail:
	var nodes: PackedStringArray
	var edges := PackedStringArray()
	var points := PackedVector2Array()
	var ends := PackedFloat64Array()
	var corners := PackedFloat64Array()
	var metres := 0.0
	var cost := 0.0

	func time(loaded: bool) -> int:
		var step := Clock.WALK*Clock.PACE/Atlas.METRE
		return maxi(1,ceili(Clock.STEP*cost/(step*Clock.LOAD_FACTOR if loaded else step)))

	func sample(progress: float) -> Vector2:
		var mark := clampf(progress,0,1)*metres
		var i := mini(ends.bsearch(mark),ends.size()-1)
		var prev := 0.0 if i==0 else ends[i-1]
		return points[i].lerp(points[i+1],(mark-prev)/maxf(0.00001,ends[i]-prev))

	func leg(progress: float) -> int:
		return mini(corners.bsearch(clampf(progress,0,1)*metres),edges.size()-1)

var atlas: Atlas
var public_graph := Graph.new()
var court_graph := Graph.new()
var index: Dictionary[String,int] = {}
var keys: Array[String]
var blocked: Dictionary[String,bool] = {}
var cache: Dictionary[String,Trail] = {}
var version := 0


func _init(plan: Atlas) -> void:
	atlas = plan
	keys = atlas.points.keys()
	keys.sort()
	for i in range(keys.size()):
		index[keys[i]] = i
		var pos := plan.points[keys[i]]
		public_graph.add_point(i,pos)
		court_graph.add_point(i,pos)
	var ids := atlas.roads.keys()
	ids.sort()
	for id in ids:
		_link(atlas.roads[id],true)


func _link(r: Atlas.Road,enable: bool) -> void:
	var a := index[r.a]
	var b := index[r.b]
	var slope := atlas.height(r.line[-1])-atlas.height(r.line[0])
	for graph: Graph in [public_graph,court_graph]:
		if graph==public_graph and r.court:
			continue
		if enable:
			graph.price[a*1024+b] = r.length+maxf(0,slope)*0.34
			graph.price[b*1024+a] = r.length+maxf(0,-slope)*0.34
			graph.connect_points(a,b)
		else:
			graph.disconnect_points(a,b)


func close(id: String,value: bool) -> void:
	if not atlas.roads.has(id) or blocked.has(id)==value:
		return
	if value:
		blocked[id] = true
	else:
		blocked.erase(id)
	_link(atlas.roads[id],not value)
	version += 1


func find(start: String,finish: String,royal: bool) -> Trail:
	if start==finish or not index.has(start) or not index.has(finish):
		return null
	var graph := court_graph if royal else public_graph
	var ids := graph.get_id_path(index[start],index[finish])
	if ids.is_empty():
		return null
	var nodes := PackedStringArray()
	for id in ids:
		nodes.append(keys[id])
	return trace(nodes,royal)


func trace(nodes: PackedStringArray,royal: bool,existing := false) -> Trail:
	if nodes.size()<2 or nodes.size()>atlas.points.size():
		return null
	var key := ("H" if royal else "S")+"|".join(nodes)
	var path: Trail = cache.get(key)
	if not path:
		path = Trail.new()
		path.nodes = nodes
		for i in range(1,nodes.size()):
			var a := nodes[i-1]
			var b := nodes[i]
			var edge: Atlas.Road = atlas.roads.get(a+"."+b,atlas.roads.get(b+"."+a))
			if not edge or (edge.court and not royal):
				return null
			var line := edge.line.duplicate()
			if edge.b==a:
				line.reverse()
			if i==1 and a.begins_with("B-"):
				line[0] = atlas.doors[door(a)].landing
			if i==nodes.size()-1 and b.begins_with("B-"):
				line[-1] = atlas.doors[door(b)].landing
			if path.points.is_empty():
				path.points.append(line[0])
			for j in range(1,line.size()):
				path.metres += line[j].distance_to(line[j-1])
				path.points.append(line[j])
				path.ends.append(path.metres)
			path.corners.append(path.metres)
			path.cost += court_graph.price[index[a]*1024+index[b]]
			path.edges.append(edge.id)
		if cache.size()>=4096:
			cache.clear()
		cache[key] = path
	if not existing and not blocked.is_empty():
		for edge in path.edges:
			if blocked.has(edge):
				return null
	return path


static func door(node: String) -> String:
	return node if "." in node else node+".front"


static func house(node: String) -> String:
	return node.get_slice(".",0)
