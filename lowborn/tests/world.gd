extends "res://tests/p04.gd"

const Land := Map.Land
const Travel := preload("res://game/travel.gd")


func _routes(d: Day) -> void:
	var m := d.t.map
	var grid := AStarGrid2D.new()
	# Grid spacing is smaller than the feet. A post cannot fit between two samples.
	grid.region = Rect2i(Land.EXTENT.position*4,Land.EXTENT.size*4)
	grid.cell_size = Vector2(4,4)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for y in range(grid.region.position.y,grid.region.end.y):
		for x in range(grid.region.position.x,grid.region.end.x):
			if not m.clear(Map.MARKET,Vector2(x,y)*4):
				grid.set_point_solid(Vector2i(x,y))
	var start := Vector2i((Map.START/4).round())
	var anchors := 0
	var targets: Dictionary[String,Vector2] = {}
	for room in m.rooms:
		if m.outside(room):
			check(m.layer(room)==Map.MARKET,"gemeinsame Außenebene "+room)
			for id: String in m.points[room]:
				var pos: Vector2 = m.points[room][id]
				check(m.land.district(pos)==room and m.clear(room,pos) and m.nearest(room,pos)==id,"Ziel "+id)
				targets[id] = pos
				anchors += 1
		else:
			_anchors(d,room)
	for z: float in [Land.NORTH+9.0,Land.SOUTH-9.0]:
		targets["Aufgang "+str(z)] = Vector2(Land.STAIR,z)*16
	for p: Vector2 in [Vector2(-58,22),Vector2(-50,-52),Vector2(94,-38),Vector2(92,23.5),Vector2(95,70),Vector2(-45,81)]:
		targets[str(p)] = p*16
	for label in targets:
		var goal := targets[label]
		var cell := Vector2i((goal/4).round())
		var reached := false
		for delta: Vector2i in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			if grid.is_point_solid(cell+delta):
				continue
			var route := grid.get_point_path(start,cell+delta)
			if route.is_empty():
				continue
			route.append(goal)
			var walker := Travel.new(m)
			for p in route:
				var diff := p-walker.foot
				walker.walk(diff,diff.length()/66,false,false,false,false)
				if walker.foot.distance_to(p)>0.01:
					break
			if walker.foot.distance_to(goal)<0.01 and not walker.elevated:
				reached = true
				break
		check(reached,"Fußweg ab Brunnen "+label)
	print("Welt Außenpunkte ",anchors," Wege ",targets.size())
	check(anchors==50 and m.land.pins.size()==25,"Außenpunkte und Häuser")


func _doors(d: Day) -> void:
	d.advance(240,true)
	check(d.t.map.edges.size()==129,"Türen und Treppen")
	for id in d.t.map.edges:
		var edge := d.t.map.edges[id]
		check(not id.begins_with("road."),"alte Straße "+id)
		for room: String in [edge.a,edge.b]:
			_at(d,room,id)
			var dest := d.t.map.other(room,edge)
			if id in [Map.INNER,Map.BACK]:
				d.key = d.t.map.edges[Map.INNER].lock_group
			d.act("cross")
			check(d.t.room==dest and d.t.foot==d.t.map.points[dest][id],"Wechsel "+room+" "+id)
			d.key = ""


func _place(t: Travel, pos: Vector2) -> void:
	t.foot = pos*16
	t.room = t.map.land.district(t.foot)
	t.elevated = false
	check(t.map.clear(t.room,t.foot),"Start "+str(pos))


func _leg(t: Travel, x: float, z: float, deck: bool) -> void:
	var goal := Vector2(x,z)*16
	var delta := goal-t.foot
	t.walk(delta,delta.length()/66,false,false,false,false)
	check(t.foot.distance_to(goal)<0.08 and t.elevated==deck,"Ziel %s, erreicht %s, oben %s" % [goal/16,t.foot/16,t.elevated])


func _wall() -> void:
	var d := Day.new()
	d.enable_world()
	var t := d.t
	_place(t,Vector2(-55,Land.GATE))
	_leg(t,Land.WEST,Land.GATE,false)
	_leg(t,Land.EAST,Land.GATE,false)
	var under := _restore(d)
	check(not under.t.elevated and under.t.foot==t.foot,"unter dem Osttor laden")
	var below := under.t.foot
	_leg(under.t,90,Land.GATE,false)
	_place(t,Vector2(-41,20))
	t.walk(Vector2.LEFT,4,false,false,false,false)
	check(t.foot.x/16>Land.WEST,"keine Abkürzung durch die Mauer")
	check(not Land.ground(Vector2(Land.WEST-Land.TOWER_X,Land.GATE+Land.TOWER_Z)),"Turmfuß")
	_place(t,Vector2(Land.STAIR,-33))
	_leg(t,Land.STAIR,-39,false)
	var mid := _restore(d)
	check(Land.height(mid.t.foot,false)>1.5,"halbe Treppe laden")
	_leg(t,Land.STAIR,Land.NORTH,true)
	_leg(t,Land.EAST,Land.NORTH,true)
	_leg(t,Land.EAST,Land.GATE,true)
	var above := _restore(d)
	check(above.t.elevated and above.t.foot.distance_to(below)<0.08,"über dem Osttor laden")
	above.t.walk(Vector2.RIGHT,1,false,false,false,false)
	check(above.t.elevated and Land.ring(above.t.foot/16),"Brüstung schützt vor Absturz")
	_leg(t,Land.EAST,Land.SOUTH,true)
	_leg(t,Land.WEST,Land.SOUTH,true)
	_leg(t,Land.WEST,Land.NORTH,true)
	_leg(t,Land.STAIR,Land.NORTH,true)
	_leg(t,Land.STAIR,-33,false)
	_place(t,Vector2(Land.STAIR,63))
	_leg(t,Land.STAIR,Land.SOUTH,true)
	_leg(t,Land.STAIR,63,false)
	var damage := _capture(d)
	damage.elevated = true
	check(not State.new().restore(damage,Game.Look.OPTIONS,Game.Look.SETS[1]),"erfundene Mauerhöhe")


func _outside_loop() -> void:
	var d := Day.new()
	d.enable_world()
	d.advance(960,true)
	var t := d.t
	var trail: Array = Land.LOOP
	var first := Vector2(trail[0][0],trail[0][1])
	_place(t,first)
	for i in range(1,trail.size()):
		_leg(t,trail[i][0],trail[i][1],false)
	check(t.foot.distance_to(first*16)<0.08 and t.room=="street.land","Waldweg bei Nacht")


func _migration() -> void:
	var old := Day.new()
	old.t.foot = Vector2(91,414)
	var market := _restore(old)
	market.enable_world()
	check(market.t.foot.distance_to(old.t.foot)<20 and market.t.map.clear(Map.MARKET,market.t.foot),"alter Markt am neuen Schild")
	old.enable_city()
	for room in old.t.map.rooms:
		if not old.t.map.outside(room) or old.t.map.old_street(room):
			continue
		for id: String in old.t.map.points[room]:
			if id.ends_with(".front"):
				_at(old,room,id)
				var migrated := _restore(old)
				migrated.enable_world()
				check(migrated.t.near()==id and migrated.t.room==room,"alte Straße "+room)
				break
	_at(old,Plan.HALL,Plan.CITY_HALL)
	var hall := _restore(old)
	hall.enable_world()
	hall.act("cross")
	check(hall.t.room==Plan.SQUARE and hall.t.near()==Plan.CITY_HALL,"alter Innenraum in neuer Stadt")


func _run() -> void:
	var d := Day.new()
	d.enable_world()
	_routes(d)
	_doors(d)
	_wall()
	_outside_loop()
	_migration()
	print("Welt Fehler ",errors," / ",count)
	quit(1 if errors else 0)
