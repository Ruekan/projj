extends SceneTree
## Einmal vor dem Prozessstart. Kein A* und kein Versetzen in der gemessenen Szene.
const Day := preload("res://game/day.gd")
const Map := Day.Map
const Land := Map.Land
var day := Day.new()
var grid := AStarGrid2D.new()
var route: Array[Dictionary] = []
var previous := Map.START
const Motion := preload("res://p20_motion.gd")


func _dry_walk() -> bool:
	var walker := Day.Travel.new(day.t.map)
	var right := Vector2.RIGHT.rotated(-deg_to_rad(23.0))
	for lap in range(2):
		for step: Dictionary in route:
			var dest := Vector2(step.x,step.y)
			for i in range(60*41):
				var diff := dest-walker.foot
				if diff.length()<1.25:
					break
				var keys := Motion.keys(diff,right)
				walker.walk(right*keys.x+Vector2(-right.y,right.x)*keys.y,1.0/60,false,false,false,false)
			if walker.foot.distance_to(dest)>=1.25 or walker.elevated!=step.deck or (str(step.action).contains(".") and walker.near()!=step.action):
				printerr("Wegprüfung ",step," statt ",walker.foot," ",walker.elevated)
				return false
	return true


func _way(p: Vector2, dest: String, action := "", deck := false) -> void:
	route.append({"x":p.x, "y":p.y, "target":dest, "action":action, "deck":deck})
	previous = p


func _to(goal: Vector2, label: String) -> void:
	var src := Vector2i((previous / 4).round())
	var dst := Vector2i((goal / 4).round())
	var path := grid.get_point_path(src,dst)
	if path.is_empty():
		printerr("P20 kein Pfad ",src," → ",dst," ",label)
		quit(1)
		return
	for j in range(1,path.size()-1):
		if path[j]-path[j-1] != path[j+1]-path[j]:
			_way(path[j],label)
	_way(goal,label,label if "." in label else "")


func _initialize() -> void:
	day.enable_world()
	var m := day.t.map
	grid.region = Rect2i(-16,-150,290,430)
	grid.cell_size = Vector2(4,4)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for y in range(grid.region.position.y,grid.region.end.y):
		for x in range(grid.region.position.x,grid.region.end.x):
			var cell := Vector2i(x,y)
			var p := Vector2(cell)*4
			for shift: Vector2 in [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
				if not m.clear(Map.MARKET,p+shift*2):
					grid.set_point_solid(cell)
					break
	for id: String in ["02.front","03.back","17.front"]:
		var goal: Vector2 = m.points[m.fronts[id.left(2)]][id]
		print(id, " ",goal/16)
		_to(goal,id)
	_to(Map.START,"Brunnen")
	_way(Vector2(15,Land.GATE)*16,"Markt")
	for x: float in [Land.WEST,Land.EAST]:
		_way(Vector2(x,Land.GATE)*16,"Durchfahrt","Tor")
		_way(Vector2(x+(-7 if x<0 else 7),Land.GATE)*16,"Vorfeld")
	_way(Vector2(15,Land.GATE)*16,"Rückweg")
	_way(Map.START,"Brunnen")
	_to(Vector2(15,-33)*16,"Treppenweg")
	_way(Vector2(15,Land.NORTH)*16,"Aufstieg","oben",true)
	_way(Vector2(Land.WEST,Land.NORTH)*16,"Nordwest","",true)
	_way(Vector2(Land.WEST,Land.GATE)*16,"Westwehr","Tor",true)
	_way(Vector2(Land.WEST,Land.SOUTH)*16,"Südwest","",true)
	_way(Vector2(Land.EAST,Land.SOUTH)*16,"Südost","",true)
	_way(Vector2(Land.EAST,Land.GATE)*16,"Ostwehr","Tor",true)
	_way(Vector2(Land.EAST,Land.NORTH)*16,"Nordost","",true)
	_way(Vector2(15,Land.NORTH)*16,"Nordwehr","",true)
	_way(Vector2(15,-33)*16,"Abstieg","unten")
	_to(Map.START,"Brunnen")
	var f := FileAccess.open("res://p20_route.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(route))
	f.close()
	if not _dry_walk():
		quit(1)
		return
	print("P20 Wegpunkte ",route.size())
	quit()
