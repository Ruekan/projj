extends "res://scenes/city_setting.gd"
## Permanent exterior, with meshes grouped by position so Godot culls distant scenery.
const Land := Map.Land
const TILE := 16
const DIRT := Color("ae8056")
const GREEN := Color("818543")
const OCHRE := Color("cda14d")
var paving: Dictionary[Vector2i,float] = {}
var edges: Dictionary[Vector2i,float] = {}
var distant: Dictionary[Node3D,Vector2] = {}
var last_focus := Vector2.INF
var stone := Color("a99a8a")


func _build() -> void:
	rng.seed = 4193
	_roads_mask()
	_meadows()
	_walls()
	_fields()
	for item in map.surroundings:
		var p := at(item.base.get_center(),0.034)
		flush(body)
		var total := triangles
		if item.art=="fence":
			_fence(p,item.base.size/16)
		elif item.art=="rocks":
			for j in range(4):
				var center := p+Vector3(rng.randf_range(-0.49,0.49),-0.034,rng.randf_range(-0.39,0.39))
				drum(center,rng.randf_range(0.35,0.55),rng.randf_range(0.22,0.66),shade(Color("80766e")),6,0.21)
			distant[flush(body)] = Vector2(p.x,p.z)
		elif item.art=="hay":
			_bales(p)
		elif item.art=="grove":
			_pine(p)
		elif item.art.begins_with("guide_"):
			_guide(p,map.land.signs[int(item.art.trim_prefix("guide_"))])
		else:
			super._prop(item)
		flush(body)
		if triangles==total:
			push_error("Kein Außenmodell für "+item.art)
		else:
			rendered += 1
	_wild()
	paving.clear()
	edges.clear()


func focus(pos: Vector2) -> void:
	if last_focus.distance_squared_to(pos)<4:
		return
	last_focus = pos
	for node in distant:
		node.visible = pos.distance_squared_to(distant[node])<50*50


func _roads_mask() -> void:
	# Rasterize only the narrow bands around each path. Negative distance is inside.
	for i in range(map.land.paths.size()):
		var line := map.land.paths[i]
		var a := Vector2(line.x,line.y)
		var b := Vector2(line.z,line.w)
		var r := map.land.widths[i]*0.5
		var lo := Vector2i((a.min(b)-Vector2.ONE*(r+2)).floor())
		var hi := Vector2i((a.max(b)+Vector2.ONE*(r+2)).ceil())
		for x in range(lo.x,hi.x):
			for z in range(lo.y,hi.y):
				var tile := Vector2i(x,z)
				var p := Vector2(x+0.5,z+0.5)
				var dist := p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))-r
				if dist<1.6:
					edges[tile] = minf(edges.get(tile,99.0),dist)
	for plaza: Rect2i in [Rect2i(1,3,28,23),Rect2i(-23,12,16,13),Rect2i(31,13,39,12),
			Rect2i(-10,39,26,8),Rect2i(-43,14,13,9),Rect2i(-4,-9,32,5)]:
		for x in range(plaza.position.x,plaza.end.x):
			for z in range(plaza.position.y,plaza.end.y):
				var offset := Vector2(x+0.5,z+0.5)-Vector2(plaza.get_center())
				var span := Vector2(plaza.size)*0.5
				paving[Vector2i(x,z)] = maxf(absf(offset.x)-span.x,absf(offset.y)-span.y)


func _meadows() -> void:
	for ix in range(-7,11):
		for iz in range(-6,9):
			var base := Vector2i(ix,iz)*TILE
			var center := Vector3(base.x+8,0,base.y+8)
			box(center-Y*0.09,TILE,0.12,TILE,Color("665347"))
			for dx in range(TILE):
				for dz in range(TILE):
					var cell := base+Vector2i(dx,dz)
					var x := cell.x
					var z := cell.y
					var p := Vector3(x+0.5,0,z+0.5)
					var outside := x<Land.WEST or x>=Land.EAST or z<Land.NORTH or z>=Land.SOUTH
					var lane: float = edges.get(cell,3.0)
					var square: float = paving.get(cell,3.0)
					var wash := 0.45+0.19*sin(x*0.37+sin(z*0.33))+0.14*cos(z*0.56-x*0.14)+0.13*sin(z*0.09+x*0.06)
					var grass := Color("586d3e").lerp(Color("ac9b4e"),wash)
					var earth := DIRT.lerp(Color("dbb777"),wash*0.71)
					var rough := rng.randf_range(-0.36,0.36)
					var dist := minf(lane,square)+rough
					var cobbled := not outside and (square<0 or absf(z-23.5)<2.1 or (z<48 and x>-21 and x<65 and lane<0))
					if cobbled and dist<0.24:
						var hue := stone.lerp(Color("c1a175"),0.37 if z>=28 or z<0 else 0.12)
						if square<0 and (x==4 or x==25 or z==25 or z==18):
							hue = hue.lightened(0.13)
						for row in range(2):
							var joint := 0.31 if row==1 else 0.64
							for part in range(2):
								var width := joint if part==0 else 1.0-joint
								var pos := Vector3(x+width/2+(joint if part else 0.0),rng.randf_range(0.007,0.018),z+0.25+row*0.5)
								_tile(pos,width-0.017,0.477,shade(hue,0.105))
					else:
						var c := earth.lerp(grass,smoothstep(-0.3,1.04,dist))
						if not outside:
							c = c.lerp(Color("967551"),0.37)
						_tile(p,1.002,1.002,shade(c,0.052))
						if dist>0.56 and outside and rng.randf()<0.025 and (x<88 or z>72 or z< -35):
							_flowers(p,c)
						elif dist>0.42 and rng.randf()<0.105:
							_tuft(p+Vector3(rough,0,0.21),c)
						elif dist<0.3 and rng.randf()<0.27:
							_tile(p+Vector3(rough,0.014,-0.17),0.17,0.093,c.lightened(0.21))
			var patch := flush(body)
			distant[patch] = Vector2(center.x,center.z)


func _tile(p: Vector3, w: float, d: float, c: Color) -> void:
	var a := X*w*0.5
	var b := Z*d*0.5
	quad(p-a+b,p+a+b,p+a-b,p-a-b,Y,c)


func _tuft(p: Vector3, c: Color) -> void:
	for j in range(3):
		var b := p+X*((j-1)*0.1)
		var tip := b+Vector3((j-1)*0.14,rng.randf_range(0.11,0.32),0.14)
		var ink := c.lightened(0.1+0.08*j)
		tri(b-X*0.047,tip,b+X*0.047,ink)
		tri(b+X*0.047,tip,b-X*0.047,ink)
	if rng.randf()<0.17:
		box(p+Y*0.19,0.11,0.14,0.115,VELLUM if rng.randf()<0.6 else WAX)


func _flowers(p: Vector3, grass: Color) -> void:
	var bloom := WAX if rng.randf()<0.46 else VELLUM
	for j in range(8):
		var root := p+Vector3(rng.randf_range(-0.89,0.89),0,rng.randf_range(-0.67,0.67))
		var tip := root+Y*rng.randf_range(0.15,0.39)
		tri(root-X*0.046,tip,root+X*0.035,grass.darkened(0.31))
		tri(root+X*0.035,tip,root-X*0.046,grass.darkened(0.31))
		_tile(tip,0.185,0.078,bloom)
		_tile(tip+Y*0.003,0.073,0.175,bloom)
		_tile(tip+Y*0.007,0.064,0.063,GOLD)


func _guide(p: Vector3, row: Array) -> void:
	var group := Node3D.new()
	body.add_child(group)
	box(p+Y*1.225,0.18,2.52,0.18,WOOD)
	box(p+Y*2.52,0.23,0.17,0.23,GOLD)
	box(p+Y*2.69,0.173,0.173,0.173,DARK,Basis(Z,PI/4))
	for j in range(2):
		var h := 2.13-j*0.62
		_board(p+Y*h+Z*0.15,row[2+j],group)
		var reverse := str(row[2+j]).replace("‹","#").replace("›","‹").replace("#","›")
		reverse = reverse.replace("↑","#").replace("↓","↑").replace("#","↓")
		_board(p+Y*h-Z*0.15,reverse,group,PI)
	neighbours[group] = AABB(p-Vector3(1.52,0,0.38),Vector3(3.04,2.88,0.76))


func _fence(p: Vector3, size: Vector2) -> void:
	var axis := X if size.x>size.y else Z
	var length := maxf(size.x,size.y)
	var n := ceili(length/1.82)
	for j in range(n+1):
		var at_post := p+axis*(length*(float(j)/n-0.5))
		box(at_post+Y*0.49,0.157,0.98,0.157,WOOD)
		box(at_post+Y*0.96,0.18,0.06,0.18,HONEY)
	for h: float in [0.35,0.75]:
		beam(p-axis*length/2+Y*h,p+axis*length/2+Y*h,0.12,WOOD)


func _pine(p: Vector3) -> void:
	var h := rng.randf_range(3.9,6.45)
	drum(p,0.31,h*0.73,WOOD,7,0.176)
	var ink := Color("285b4a").lerp(Color("7f8e47"),rng.randf()*0.7)
	if rng.randf()<0.24:
		foliage(p+Y*(h*0.65),1.88,h*0.39,shade(Color("bc7429")),8)
		foliage(p+Y*(h*0.63)+X,1.16,h*0.27,shade(OCHRE),6)
	else:
		for i in range(3):
			drum(p+Y*(0.14+i*0.18)*h,1.94-i*0.39,h*0.47,ink.lightened(0.059*i),8,0.055)
	var mesh := flush(body)
	trees[mesh] = true
	obstructions.append(mesh)
	distant[mesh] = Vector2(p.x,p.z)


func _fields() -> void:
	var idx := 0
	for r: Rect2 in Land.FIELDS:
		idx += 1
		var center := r.get_center()
		var base := Vector3(center.x,0.025,center.y)
		_tile(base,r.size.x,r.size.y,Color("825035"))
		for i in range(int(r.size.x*1.7)):
			var x := r.position.x+0.34+i*0.562
			var ridge := Vector3(x,0.055,center.y)
			box(ridge,0.423,0.056,r.size.y-0.29,shade(Color("9e643f")))
			for j in range(int((r.size.y-0.8)*2.65)):
				var p := Vector3(x+rng.randf_range(-0.09,0.09),0.065,r.position.y+0.4+j*0.375)
				if idx%3==0:
					foliage(p+Y*0.17,0.223,0.217,shade(Color("7c9941")),5)
				else:
					var height := rng.randf_range(0.47,0.86)
					var ink := OCHRE.lerp(Color("fad170"),rng.randf())
					beam(p,p+Y*height+X*0.09,0.054,ink)
					box(p+Y*height+X*0.1,0.122,0.254,0.092,ink.lightened(0.2),Basis(Z,-0.24))
		distant[flush(body)] = center


func _bales(pos: Vector3) -> void:
	for j in range(3):
		var p := pos+X*((j%2)*1.21-0.605)+Y*(j/2)*0.84+X*(j/2)*0.605
		box(p+Y*0.44,1.12,0.84,0.96,OCHRE)
		for s: int in [-1,1]:
			box(p+Y*0.44+X*s*0.31,0.054,0.875,0.985,WOOD)
	obstructions.append(flush(body))


func _walls() -> void:
	for dir: int in [-1,1]:
		var edge := Land.WEST if dir<0 else Land.EAST
		for z in range(Land.NORTH,Land.SOUTH):
			var opening := absf(z+0.5-Land.GATE)<2.5
			_span(Vector3(edge,0,z+0.5),Basis(Y,PI/2),opening,true,dir)
		_gate(edge,dir)
		var line := Land.NORTH if dir<0 else Land.SOUTH
		for x in range(Land.WEST,Land.EAST):
			_span(Vector3(x+0.5,0,line),Basis.IDENTITY,false,absf(x+0.5-Land.STAIR)>1.1,dir)
		_ramp(line,dir)
		for x: int in [Land.WEST,Land.EAST]:
			# Parapet corners keep the full width of the walkway clear.
			var tip := Vector3(x,0,line)
			box(tip+Y*1.78,2.88,3.54,2.88,Color("696075"))
			box(tip+Y*3.51,2.96,0.17,2.96,stone)
			obstructions.append(flush(body))


func _span(p: Vector3, rot: Basis, opening: bool, rail: bool, dir: int) -> void:
	var start := 3.04 if opening else 0.0
	box(p+Y*(1.73+start/2),1.01,3.46-start,2.74,Color("6b5b5e"),rot)
	if not opening:
		for i in range(6):
			var tone := shade(Color("998886"),0.19)
			box(p+Y*(0.296+i*0.567),0.978,0.541,2.79,tone,rot)
	box(p+Y*3.51,0.991,0.18,2.97,shade(stone),rot)
	# Keep the stone floor solid when only the parapet obscures someone on top.
	obstructions.append(flush(body))
	var side := rot.z*dir
	box(p+Y*4.01+side*1.29,1,0.83,0.413,shade(STONE[style]),rot)
	if int(floor(p.x+p.z))%2==0:
		box(p+Y*4.69+side*1.29,0.96,0.54,0.435,shade(STONE[style]),rot)
		box(p+Y*4.98+side*1.29,1.08,0.11,0.58,stone,rot)
	if rail:
		box(p+Y*4.02-side*1.34,1.01,0.12,0.111,WOOD,rot)
		box(p+Y*3.84-side*1.34,0.123,0.52,0.123,DARK,rot)
	obstructions.append(flush(body))


func _ramp(z: int, dir: int) -> void:
	var foot := Vector3(Land.STAIR,0,z-dir*(Land.RISE+Land.WIDTH))
	var slope := Z*dir*Land.RISE+Y*Land.DECK
	for i in range(18):
		var h := (i+1)*Land.DECK/18.0
		var point := foot+Z*dir*(i+0.5)*Land.RISE/18.0
		box(point+Y*h*0.5,2.14,h,0.39,WOOD)
		box(point+Y*h-Z*dir*0.17,2.16,0.053,0.063,HONEY)
		obstructions.append(flush(body))
	for s: int in [-1,1]:
		var edge := foot+X*s*1.06
		beam(edge+Y*0.94,edge+Y*0.94+slope,0.123,HONEY)
		for j in range(7):
			box(edge+Y*0.46+slope*j/6.0,0.137,0.97,0.135,DARK)
	flush(body)
	var board := Node3D.new()
	body.add_child(board)
	_board(foot+X*2.7+Y*1.61,"Wehrgang",board,0 if dir<0 else PI)
	box(foot+X*2.7+Y*0.76,0.138,1.53,0.14,WOOD)
	flush(board)
	neighbours[board] = AABB(foot+X*1.32,Vector3(2.84,2.18,0.51))


func _gate(x: int, dir: int) -> void:
	var center := Vector3(x,0,Land.GATE)
	for j: int in [-1,1]:
		var tower := center+Z*j*Land.TOWER_Z+X*dir*Land.TOWER_X
		drum(tower,1.52,6.06,Color("8b7b79"),10)
		for h: float in [0.24,2.21,4.46,5.91]:
			drum(tower+Y*h,1.62,0.24,stone,10)
		for i in range(10):
			var axis := Basis(Y,(i+0.5)*TAU/10)
			box(tower+axis.z*1.467+Y*4.96,0.22,0.79,0.093,DARK,axis)
			box(tower+axis.z*1.594+Y*5.73,0.24,0.41,0.33,WOOD,axis)
		drum(tower+Y*6.01,1.87,0.38,DARK,10)
		for i in range(6):
			drum(tower+Y*(6.35+i*0.53),1.93-i*0.301,0.598,ROOF[style].lightened(0.026*i),10,1.59-i*0.3)
		drum(tower+Y*9.41,0.085,1.47,GOLD)
		box(tower+Y*10.48+X*0.61,1.21,0.62,0.08,WAX)
		obstructions.append(flush(body))
		var torch := center+Z*j*2.62-X*dir*1.59
		box(torch+Y*2.23,0.32,0.72,0.34,DARK)
		box(torch+Y*2.27-X*dir*0.1,0.365,0.47,0.37,LIT)
		_lamp(torch-X*dir*0.18+Y*2.3,6,2.8,body)
		obstructions.append(flush(body))
	for s: int in [-1,1]:
		var label := Node3D.new()
		body.add_child(label)
		var above := center+Y*3.7+X*s*1.55
		_board(above,"Westtor" if dir<0 else "Osttor",label,s*PI/2)
		neighbours[label] = AABB(above-Vector3(0.42,0.79,1.46),Vector3(0.84,1.53,2.92))


func _wild() -> void:
	# Continue the tree line beyond the boundary, even at the widest normal camera angle.
	for axis in range(2):
		for dir: int in [-1,1]:
			for row in range(3):
				for j in range(48 if axis==0 else 61):
					var depth := (2+row*4+1.6*sin(j*0.43)+rng.randf_range(-1,1))*dir
					depth = dir*maxf(0.96,absf(depth))
					var along := j*3.91+rng.randf_range(-1.51,1.51)
					var pos := Vector3((Land.WEST-38 if dir<0 else 144)+depth,0,-75+along)
					if axis==1:
						pos = Vector3(-88+along,0,(-73 if dir<0 else 108)+depth)
					if row==0 or j%3!=1:
						_pine(pos)
