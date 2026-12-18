extends "res://scenes/k02/setting.gd"
## Permanent signs, projecting guild boards and matching wax seals, all in world space.
const WAX := Color("bd4334")
const VELLUM := Color("f5d894")
const BLUE := Color("245877")
var foundations: Dictionary[Node3D,Node3D] = {}
var hour_hand: MeshInstance3D
var minute_hand: MeshInstance3D


func set_time(minute: int) -> void:
	if hour_hand:
		hour_hand.rotation.z = -TAU*(minute%720)/720.0
		minute_hand.rotation.z = -TAU*(minute%60)/60.0


func _board(p: Vector3, text: String, parent: Node3D, yaw: float = 0.0) -> void:
	var rot := Basis(Y,yaw)
	var width := maxf(1.95,text.length()*0.16+0.52)
	box(p,width,0.57,0.125,DARK,rot)
	box(p+rot.z*0.072,width-0.085,0.485,0.04,Color("573331"),rot)
	for s: int in [-1,1]:
		box(p+rot.y*s*0.247+rot.z*0.086,width,0.034,0.043,HONEY,rot)
		box(p+rot.x*s*(width/2-0.11)+rot.z*0.101,0.06,0.06,0.02,GOLD,rot)
	flush(parent)
	var label := Label3D.new()
	label.text = text
	label.font_size = 45
	label.pixel_size = 0.0058
	label.modulate = Color("ffe6af")
	label.outline_size = 4
	label.outline_modulate = DARK
	label.position = p+rot.z*0.114
	label.rotation.y = yaw
	label.double_sided = false
	parent.add_child(label)


func _roads(area: String) -> void:
	for key: String in map.points[area]:
		if not key.begins_with("road."):
			continue
		var point := at(map.points[area][key])
		var sign := map.street_signs[area+key]
		var side := 1 if point.x<map.size(area).x/32.0 else -1
		var post := point+Vector3(side*1.6,0,-0.5)
		for j in range(5):
			box(point+Vector3(0,0.038,(j-2)*0.43),1.81,0.015,0.39,shade(Color("be9b78")))
		flush(body)
		var group := Node3D.new()
		body.add_child(group)
		box(post+Y*1.12,0.16,2.25,0.16,WOOD)
		box(post+Y*2.28,0.24,0.15,0.24,GOLD)
		box(post+Y*2.42,0.17,0.14,0.17,DARK,Basis(Z,PI/4))
		_board(post+Y*1.81+Z*0.09,sign,group)
		_board(post+Y*1.81-Z*0.09,sign,group,PI)
		neighbours[group] = AABB(post-Vector3(1.65,0,0.24),Vector3(3.3,2.45,0.48))


func _ground() -> void:
	# The continuous outdoor terrain also supplies the ground beneath the old square.
	if not (map.land and map.outside(room)):
		super._ground()


func _square() -> void:
	super._square()
	if map.land:
		return
	_roads(Map.MARKET)
	_roads(Map.LANE)


func _windows(width: float) -> Array[float]:
	var windows := super._windows(width)
	if room in map.room_art:
		for key: String in map.rooms[room].passages:
			var door := at(map.points[room][key])
			if door.z>2.6:
				continue
			for i in range(windows.size()):
				if absf(door.x-windows[i])<1.88:
					windows[i] = 2.44 if i==0 else width-2.22
	return windows


func _inside() -> void:
	if map.outside(room):
		_avenue()
		return
	super._inside()
	if room not in map.room_art:
		return
	var art := map.room_art[room]
	var size := at(map.size(room))
	var mid := size.x*0.5
	if art in ["hall","council","gallery","guard","church","vault"]:
		var ink := BLUE if art in ["hall","gallery","vault"] else WAX
		for s: int in [-1,1]:
			var p := Vector3(mid+s*(mid-1.42),2.02,0.38)
			_banner(p,ink)
		if art=="hall":
			_board(Vector3(mid,2.07,0.3),"Bürgerhalle",body)
		_rug(Vector3(mid,0.04,8.75),3.05,3.8,ink)
	if art=="post":
		_letter(Vector3(2.12,2.05,0.41))
		_letter(Vector3(10.21,2.05,0.41))
	if art=="landing":
		_rug(Vector3(8.5,0.04,8.83),3.05,3.6,BLUE)
		_board(Vector3(8.5,2.27,0.32),"Dienstflur",body)
	if art in ["archive","vault","jail","cellar"]:
		for x in _windows(size.x):
			for j in range(5):
				box(Vector3(x+0.235*(j-2),1.96,0.59),0.065,1.53,0.085,IRON)
		for i in range(int(size.x)):
			box(Vector3(i+0.5,0.51,0.26),0.96,0.56,0.16,shade(STONE[style]))
	if art in ["office","home","lounge","bedroom","inn"]:
		_rug(Vector3(mid,0.04,7.15),4.4,2.83,SEA if art=="home" else WAX)


func _rug(p: Vector3, w: float, d: float, ink: Color) -> void:
	box(p,w,0.014,d,ink)
	for s: int in [-1,1]:
		box(p+X*s*(w/2-0.13)+Y*0.012,0.054,0.01,d-0.21,GOLD)
		box(p+Z*s*(d/2-0.13)+Y*0.012,w-0.21,0.01,0.054,GOLD)
	for i in range(3):
		box(p+Y*(0.012+i*0.01),1.31-i*0.37,0.01,1.31-i*0.37,GOLD if i%2==0 else ink,Basis(Y,PI/4))


func _letter(p: Vector3, yaw: float = 0) -> void:
	var rot := Basis(Y,yaw)
	box(p,1.19,0.84,0.11,DARK,rot)
	box(p+rot.z*0.062,1.09,0.735,0.04,VELLUM,rot)
	for s: int in [-1,1]:
		beam(p+rot.x*s*0.509+Y*0.321+rot.z*0.09,p-Y*0.06+rot.z*0.09,0.048,WOOD)
	box(p+rot.z*0.125-Y*0.069,0.19,0.19,0.057,WAX,rot*Basis(Z,PI/4))


func _banner(p: Vector3, ink: Color) -> void:
	box(p+Y*0.95,1.43,0.105,0.11,HONEY)
	box(p,0.98,1.87,0.085,ink)
	for s: int in [-1,1]:
		box(p+X*s*0.433+Z*0.053,0.05,1.86,0.024,GOLD)
		box(p+X*s*0.245-Y*0.916,0.341,0.342,0.073,ink,Basis(Z,PI/4))
	box(p+Z*0.063,0.49,0.49,0.03,GOLD,Basis(Z,PI/4))
	box(p+Z*0.085,0.31,0.31,0.032,ink,Basis(Z,PI/4))
	box(p+Z*0.105,0.11,0.11,0.03,LIT,Basis(Z,PI/4))


func _stairs(center: Vector3, id: String) -> void:
	flush(body)
	var other := map.other(room,map.edges[id])
	var up := ".og." in other or ".ug." in room
	var rot := Basis(Y,0.0 if center.z<6 and not map.outside(room) else PI)
	var base := center-rot.z*1.02
	box(base,2.18,0.092,2.24,DARK,rot)
	for i in range(7):
		var h := 0.19+i*0.243 if up else 0.075
		var point := base+rot.z*(0.95-i*0.315)
		box(point+Y*(h/2),1.86,h,0.31,WOOD if up else DARK.lerp(STONE[style],(7-i)*0.12),rot)
		box(point+Y*h+rot.z*0.118,1.85,0.05,0.076,HONEY if up else WOOD,rot)
	for s: int in [-1,1]:
		var edge := base+rot.x*s
		for i in range(4):
			var post := edge+rot.z*(0.92-i*0.61)
			var h := (1.01+i*0.483) if up else 0.82
			box(post+Y*h*0.5,0.109,h,0.11,DARK)
			box(post+Y*h,0.164,0.107,0.164,GOLD)
		beam(edge+rot.z*0.966+Y*(1.05 if up else 0.84),edge-rot.z*0.95+Y*(2.54 if up else 0.84),0.133,HONEY)
	obstructions.append(flush(body))
	if center.z<6 and not map.outside(room):
		_board(Vector3(center.x,2.63,0.49),map.title(other),body)


func _avenue() -> void:
	var size := at(map.size(room))
	_roads(room)
	if room=="street.wall":
		_wall()
	for x in range(1,int(size.x),6):
		if room=="street.land":
			_tree(Vector3(x,0,-1.7))
		else:
			_neighbour(Vector3(x,0,-0.17),5.65,5.25)
	for s: int in [-1,1]:
		for z in range(3,27,5):
			var x := size.x+3.4 if s==1 else -3.4
			if room=="street.land":
				_tree(Vector3(x,0,z))
			elif room!="street.wall":
				_neighbour(Vector3(x,0,z),5.84,4.87)
	for i in range(18):
		var x := (i+0.5)*size.x/18.0
		foliage(Vector3(x,0.64,24.6),1.36,0.97,shade(LEAF[style]),6)
	flush(body)


func _wall() -> void:
	for s: int in [-1,1]:
		var origin := Vector3(23+s*22.48,0,17.5)
		for z in range(-18,8):
			if abs(z)<2:
				continue
			for i in range(6):
				box(origin+Vector3(0,0.338+i*0.62,z),0.81,0.604,0.994,shade(STONE[style]))
			if z%2==0:
				box(origin+Z*z+Y*4.132,0.85,0.85,0.86,STONE[style])
		for j: int in [-1,1]:
			var tower := origin+Z*j*2.8
			drum(tower+Y*2.52,1.26,5,STONE[style],8)
			drum(tower+Y*5.02,1.42,0.42,DARK,8)
			drum(tower+Y*6.51,1.661,2.72,ROOF[style],8,0.119)
			drum(tower+Y*7.9,0.111,0.46,GOLD)
		box(origin+Y*3.44,1.36,0.931,4.87,WOOD)
		for n in range(7):
			box(origin+Z*(n-3)*0.47+Y*2.83,0.216,0.569,0.129,IRON)
	flush(body)


func _facade(item: Map.Prop) -> void:
	flush(body)
	var id := item.art.right(2)
	var group := Node3D.new()
	body.add_child(group)
	var front := at(item.foot)
	var w := item.base.size.x/16.0
	var depth := item.base.size.y/16.0
	var street := map.fronts[id]
	var rear := front-Z*depth
	_house(group,front,w,depth,false,id)
	neighbours[group] = AABB(front-Vector3(w/2,0,depth),Vector3(w,10.5,depth)).grow(0.61)
	_door(front+Z*0.22,0,group,id+".front")
	_board(front+Vector3(0,3.02,0.3),map.building_titles[id],group)
	if id=="01":
		_tower(front,group)
		for s: int in [-1,1]:
			_banner(front+Vector3(s*1.89,2.66,0.27),WAX)
			_banner(front+Vector3(s*4.54,2.66,0.27),BLUE)
		_letter(front+Vector3(-4.59,1.05,0.38))
		_letter(rear+Vector3(-1.6,1.45,-0.3),PI)
		flush(group)
		_lamp(front+Vector3(1.46,2.46,0.97),6,1.7,group)
		_lamp(front+Vector3(-1.46,2.46,0.97),6,1.7,group)
		for z in range(11):
			var pt := front+Vector3(-6.6,0.039,0.96-z*1.03)
			box(pt,0.73,0.018,0.78,shade(Color("c3a47a")))
			box(pt+X*0.436,0.08,0.022,0.75,STONE[style])
		for i in range(3):
			box(front+Vector3(0,0.046,0.39+i*0.286),3.71+0.47*i,0.095,0.28,shade(STONE[style]))
		flush(body)
	else:
		_detail(id,front,group)
	if id in map.backs:
		var key := map.backs[id]
		var p := at(map.points[street][key])
		p.z = rear.z-0.23
		if map.edges[key].kind=="stairs":
			_stairs(at(map.points[street][key]),key)
		else:
			_door(p,PI,group,key)
		_lamp(p+Vector3(-1.26,2.16,-0.67),5,1.46,group)
		# A waist-high threshold remains visible when the camera hides the roof.
		for s: int in [-1,1]:
			box(p+X*s*1.0+Y*0.39,0.18,0.76,0.24,DARK)
			box(p+X*s*1.0+Y*0.81,0.23,0.11,0.26,GOLD)
		box(p-Y*0.013-Z*0.49,1.98,0.18,0.72,HONEY)
		flush(body)
		if id=="01":
			_board(p+Vector3(0,2.99,0.0),"Poststelle",group,PI)
	var foundation := Node3D.new()
	body.add_child(foundation)
	foundations[group] = foundation
	box(front-Z*depth/2+Y*0.14,w,0.23,depth,STONE[style].darkened(0.28))
	for s: int in [-1,1]:
		box(front-Z*depth/2+X*s*(w/2-0.1)+Y*0.44,0.21,0.88,depth,PLASTER[style])
		box(front-Z*depth/2+X*s*(w/2-0.1)+Y*0.91,0.26,0.11,depth,DARK)
	box(front-Z*depth/2+Y*0.69,w,1.3,0.22,PLASTER[style])
	box(front-Z*depth/2+Y*1.39,w,0.12,0.34,DARK)
	if id in map.backs:
		var entry := at(map.points[street][map.backs[id]])+Z*1.15
		for s: int in [-1,1]:
			box(entry+X*s*1.14+Y*0.62,0.23,1.2,0.23,WOOD)
			box(entry+X*s*1.14+Y*1.31,0.23,0.27,0.23,LIT)
		box(entry+Y*0.42,1.96,0.81,0.24,WOOD)
		if id=="01":
			_letter(entry-X*1.97+Y*0.91)
			_letter(entry-X*1.97+Y*0.91,PI)
		_board(entry+Z*1.07+Y*0.82,map.title(map.edges[map.backs[id]].b),foundation)
	flush(foundation)
	box(front-Y*0.013+Z*0.78,1.98,0.18,0.72,HONEY)
	flush(body)


func _tower(front: Vector3, group: Node3D) -> void:
	var at_clock := front+Vector3(0,5.7,0.32)
	box(at_clock,2.29,4.36,0.42,BLUE)
	for s: int in [-1,1]:
		box(at_clock+X*s*1.12+Z*0.23,0.144,4.66,0.18,HONEY)
	for i in range(12):
		var a := PI*i/6.0
		var radial := Vector3(sin(a),cos(a),0)
		box(at_clock+radial*0.95+Z*0.26,0.49,0.12,0.15,GOLD,Basis(Z,-a))
		box(at_clock+radial*0.74+Z*0.28,0.048,0.166,0.104,VELLUM,Basis(Z,-a))
	flush(group)
	beam(Vector3.ZERO,Y*0.67,0.067,VELLUM)
	minute_hand = flush(group)
	minute_hand.position = at_clock+Z*0.45
	beam(Vector3.ZERO,Y*0.49,0.102,GOLD)
	hour_hand = flush(group)
	hour_hand.position = at_clock+Z*0.36
	var peak := front+Vector3(0,8.15,-3.3)
	box(peak,2.16,3.2,2.15,PLASTER[style])
	for i in range(4):
		var rot := Basis(Y,i*PI/2)
		box(peak+rot.z*1.06+Y*0.63,1.08,1.18,0.19,DARK,rot)
		for j in range(4):
			box(peak+rot.z*1.19+Y*(0.2+j*0.26),1.14,0.083,0.14,HONEY,rot)
	for i in range(8):
		var w := 2.92-0.344*i
		box(peak+Y*(1.68+0.27*i),w,0.32,w,shade(SEA))
	drum(peak+Y*4.07,0.135,1.04,GOLD)
	box(peak+Vector3(0.47,4.39,0),0.95,0.47,0.082,WAX)
	flush(group)


func _detail(id: String, front: Vector3, group: Node3D) -> void:
	var w := 2.92 if id in ["16","17","18"] else 3.91
	var accent := [WAX,SEA,BLUE,Color("968040"),Color("925036")][int(id)%5] as Color
	if id in ["20","21","22","04","09"]:
		for s: int in [-1,1]:
			_banner(front+Vector3(s*1.52,2.52,0.28),BLUE if id in ["21","22"] else WAX)
			for i in range(4):
				box(front+Vector3(s*3.5,0.48+i*0.98,0.27),0.49,1.02,0.48,shade(STONE[style]))
		if id=="20":
			var tower := front+Vector3(0,5.7,0.51)
			box(tower,1.83,5.23,1.25,STONE[style])
			box(tower+Y*1.02+Z*0.64,1.18,1.43,0.15,DARK)
			drum(tower+Y*0.95+Z*0.76,0.53,0.68,GOLD,10,0.276)
			for i in range(9):
				var side := 2.52-i*0.264
				box(tower+Y*(2.61+i*0.32),side,0.34,side,shade(SEA))
			beam(tower+Y*5.2,tower+Y*6.72,0.123,GOLD)
			beam(tower+Y*6.14-X*0.48,tower+Y*6.14+X*0.48,0.123,GOLD)
		elif id=="22":
			for s: int in [-1,1]:
				for i in range(5):
					box(front+Vector3(s*2.85+(i-2)*0.245,1.74,0.42),0.065,1.74,0.094,IRON)
		else:
			var p := front+Y*4.68+Z*0.3
			box(p,1.33,1.33,0.17,accent,Basis(Z,PI/4))
			box(p+Z*0.12,0.79,0.79,0.10,GOLD,Basis(Z,PI/4))
	elif id in ["02","03","06","07","08","19"]:
		for i in range(17):
			var base := front+Vector3((i-8)*0.394,3.54,0.73)
			var tone := VELLUM if i%2 else accent
			box(base,0.398,0.105,1.57,tone,Basis(X,0.28))
			box(base+Vector3(0,-0.314,0.74),0.398,0.21,0.092,tone)
		for s: int in [-1,1]:
			beam(front+Vector3(3.21*s,2.49,0.16),front+Vector3(3.21*s,3.35,1.5),0.103,WOOD)
	elif id in ["23","24","25"]:
		for i in range(26):
			box(front+Vector3((i-12.5)*0.302,0.41,0.093),0.289,0.79,0.13,shade(HONEY))
		if id=="24":
			var hub := front+Vector3(0,5.75,0.95)
			for j in range(4):
				var axis := Basis(Z,0.41+j*PI/2)
				box(hub+axis.x*1.82,3.64,0.156,0.16,WOOD,axis)
				for k in range(8):
					box(hub+axis.x*(1.01+k*0.337)+axis.y*0.34,0.28,0.617,0.085,VELLUM,axis)
			box(hub,0.49,0.49,0.51,GOLD)
	else:
		for s: int in [-1,1]:
			var p := front+Vector3(w*0.57*s,0.82,0.29)
			box(p,1.64,0.29,0.46,WOOD)
			for i in range(7):
				var bud := p+Vector3((i-3)*0.209,0.24+0.07*cos(i),0)
				foliage(bud,0.196,0.142,LEAF[style],5)
				box(bud+Y*0.129,0.111,0.138,0.109,accent if i%2 else LIT)
	flush(group)
	_lamp(front+Vector3(1.05,2.25,1.04),4.3,1.38,group)


func _goods(p: Vector3, art: String, w: float) -> void:
	var top := p+Y*1.06
	match art:
		"oven":
			var hearth := Node3D.new()
			body.add_child(hearth)
			_furnace(p,hearth)
			for child in hearth.get_children():
				if child is MeshInstance3D and child.material_override==material:
					obstructions.append(child)
			return
		"bars":
			for i in range(8):
				box(p+X*(i-3.5)*0.36+Y*1.23,0.097,2.46,0.151,IRON)
			for h: float in [0.19,1.96,2.5]:
				box(p+Y*h,w,0.12,0.18,DARK)
		"stone":
			drum(p+Y*0.39,0.83,0.78,WOOD)
			for i in range(3):
				drum(p+Y*(0.78+i*0.214),0.936,0.204,shade(STONE[style]),14)
			box(p+Y*1.72,0.28,0.93,0.28,DARK)
			beam(p+Y*2.16-X*0.64,p+Y*2.16+X*0.64,0.14,HONEY)
		"mannequin":
			drum(p+Y*0.67,0.125,1.3,WOOD)
			drum(p+Y*1.392,0.347,0.81,SEA,8,0.435)
			drum(p+Y*1.997,0.244,0.41,HONEY)
			box(p+Y*1.744,1.18,0.21,0.37,WAX)
			box(p+Y*0.11,1.16,0.21,0.62,WOOD)
		"bale":
			for j in range(3):
				box(p+Y*(0.22+0.405*j),w,0.39,0.95,shade(GOLD))
				for side: int in [-1,1]:
					box(p+Y*(0.22+0.405*j)+X*side*0.62,0.064,0.41,0.98,WOOD)
		_:
			_table(p,w,0.92)
			match art:
				"bread":
					for i in range(7):
						var loaf := top+X*((i%4-1.6)*0.59)+Z*(0.24-i/4*0.49)
						drum(loaf,0.249,0.185,HONEY,9,0.196)
						box(loaf+Y*0.098,0.073,0.031,0.295,VELLUM,Basis(Y,0.46))
				"bolts":
					for i in range(6):
						box(top+X*(i%3-1)*0.77+Y*(i/3*0.197),0.73,0.18,0.72,[WAX,BLUE,GOLD,VELLUM,SEA,WOOD][i])
				"altar":
					for s: int in [-1,1]:
						drum(top+X*0.62*s,0.12,0.8,VELLUM)
						drum(top+X*0.62*s+Y*0.49,0.09,0.23,LIT,6,0)
					box(top+Y*0.52,0.12,1.14,0.1,GOLD)
					box(top+Y*0.773,0.659,0.115,0.1,GOLD)
				"scale":
					box(top+Y*0.536,0.119,1.25,0.132,WOOD)
					box(top+Y*0.94,1.82,0.095,0.123,GOLD)
					for side: int in [-1,1]:
						var dish := top+X*side*0.712+Y*0.29
						drum(dish,0.193,0.142,GOLD,9,0.346)
						for k: int in [-1,1]:
							beam(dish+X*k*0.31,dish+Y*0.63,0.036,IRON)
				_:
					for i in range(4):
						var mug := top+X*(i-1.5)*0.579
						drum(mug,0.191,0.318,shade(HONEY),9)
						drum(mug+Y*0.159,0.181,0.043,VELLUM,9)


func _prop(item: Map.Prop) -> void:
	if item.art.begins_with("buildings_") and item.art!="buildings_05":
		_facade(item)
		return
	if item.art not in ["files","writings","council","arms","coins","parcels",
			"stone","bread","pan","bolts","mannequin","scale","bar","oven","bars","altar","bale"]:
		super._prop(item)
		return
	flush(body)
	var p := at(item.base.get_center(),0.034)
	var w := item.base.size.x/16.0
	contact(p,w+0.18,1.23,body)
	match item.art:
		"stone","bread","pan","bolts","mannequin","scale","bar","oven","bars","altar","bale":
			_goods(p,item.art,w)
		"files":
			var count := maxi(1,roundi(w/2.5))
			for j in range(count):
				_rack(p+X*(j-(count-1)*0.5)*w/count,w/count)
		"arms":
			box(p+Y*0.81,w,1.57,0.36,WOOD)
			for i in range(5):
				var pole := p+X*(i-2)*0.54+Z*0.23
				box(pole+Y*1.14,0.068,2.18,0.067,HONEY)
				box(pole+Y*2.23,0.22,0.22,0.12,METAL,Basis(Z,PI/4))
			box(p+Y*0.95+Z*0.33,1.18,1.23,0.19,BLUE)
			box(p+Y*0.95+Z*0.44,0.69,0.69,0.073,GOLD,Basis(Z,PI/4))
		"parcels":
			_case(p,w,0.67)
			_case(p+Y*0.747+X*0.4,w*0.64,0.57)
			_letter(p+Vector3(0.4,1.07,0.51))
		_:
			_table(p,w,0.92)
			var top := p+Y*1.039
			if item.art=="coins":
				_case(top,w*0.65,0.57)
				for i in range(15):
					drum(top+Vector3(-1.46+i%3*0.15,i/3*0.049,0.14*i/3-0.28),0.141,0.052,GOLD,8)
			else:
				for i in range(maxi(1,int(w/2))):
					var sheet := top+X*(i*1.35-w/2+0.66)
					box(sheet,0.81,0.069,0.64,VELLUM,Basis(Y,0.2))
					for j in range(3):
						box(sheet+Vector3(-0.1,0.043,j*0.116-0.16),0.48,0.012,0.02,WOOD)
					drum(sheet+Vector3(0.26,0.041,0.12),0.091,0.035,WAX)
				var candle := top+X*(w/2-0.27)
				drum(candle,0.183,0.11,GOLD)
				drum(candle+Y*0.21,0.084,0.43,VELLUM)
				drum(candle+Y*0.49,0.065,0.18,LIT,6,0.0)
	var mesh := flush(body)
	if item.high and mesh:
		obstructions.append(mesh)
