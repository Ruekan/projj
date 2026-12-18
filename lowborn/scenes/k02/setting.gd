extends "res://scenes/k02/craft.gd"
## K02.3 adds the selected art direction beside the three original studies.
const Map := preload("res://game/smithy_map.gd")
const SELECTED := 3
const NAMES := ["Schieferlicht", "Erntemarkt", "Kupfernacht", "Schiefer & Glut"]
const TITLES := ["A", "B", "C", "D"]
const WOOD := Color("75422e")
const DARK := Color("402733")
const HONEY := Color("bd7740")
const IRON := Color("384058")
const METAL := Color("9ba5ab")
const GOLD := Color("da993d")
const LIT := Color("ffce72")
const ICE_WATER := Color("79d5c7")
const SEA := Color("218487")
const PLASTER := [Color("e9bc85"), Color("edc9a2"), Color("a6959a"), Color("e4c398")]
const ROOF := [Color("3c5976"), Color("c85534"), Color("287778"), Color("394e69")]
const STONE := [Color("85818a"), Color("bc9b82"), Color("636782"), Color("a0968d")]
const LEAF := [Color("689042"), Color("e78b24"), Color("226869"), Color("748344")]
const CLOTH := [Color("b73d39"), Color("15868b"), Color("a73158"), Color("a33636")]
var rendered := 0
var style: int
var room: String
var body: Node3D
var roof_group: Node3D
var cutaway: Node3D
var faded: StandardMaterial3D
var leaves: StandardMaterial3D
var trees: Dictionary[MeshInstance3D, bool] = {}
var neighbours: Dictionary[Node3D, AABB] = {}
var obstructions: Array[MeshInstance3D] = []
var lanterns: Array[OmniLight3D] = []
var flames: Array[Vector3] = []
var embers: Array[MeshInstance3D] = []
var iron: MeshInstance3D
var bolts: Dictionary[String, MeshInstance3D] = {}
var map: Map
var shadow: StandardMaterial3D


func _init(layout: Map, id: String, look: int, parent: Node3D) -> void:
	super()
	map = layout
	room = map.layer(id)
	style = look
	body = parent
	rng.seed = 1873
	faded = material.duplicate()
	faded.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	faded.albedo_color = Color(1,1,1,0.19)
	# Many layers of foliage overlap. A wall's opacity would still hide the actor.
	leaves = faded.duplicate()
	leaves.albedo_color = Color(1,1,1,0.036)
	shadow = StandardMaterial3D.new()
	shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.albedo_color = Color("1e152838")
	_build()


func _build() -> void:
	_ground()
	flush(body)
	if room == Map.MARKET:
		_square()
	else:
		_inside()
	flush(body)
	for item: Map.Prop in map.props[room]:
		var before := triangles*3+indices.size()
		_prop(item)
		if triangles*3+indices.size() > before or (item.art == "buildings_05" and roof_group):
			rendered += 1
		else:
			push_error("Kein Modell für " + item.art)
	flush(body)
	_scatter()


static func at(v: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(v.x / 16.0, height, v.y / 16.0)


func contact(p: Vector3, width: float, depth: float, parent: Node3D) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = 0.5
	shape.bottom_radius = 0.5
	shape.height = 0.002
	shape.radial_segments = 12
	disc.mesh = shape
	disc.material_override = shadow
	disc.position = p + Y * 0.045
	disc.scale = Vector3(width, 1, depth)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(disc)
	return disc


func _ground() -> void:
	var size := at(map.size(room))
	var outdoors := map.outside(room)
	var floorboards := map.floorboards(room)
	var shape := Vector3(1.7, 0, 0.33) if floorboards else Vector3(0.68, 0, 0.42)
	if style == 2 and not floorboards:
		shape = Vector3(0.625, 0, 0.625)
	var pad := 5.0 if outdoors else 0.0
	box(size * 0.5 - Y*0.19, size.x + pad*2, 0.37, size.z + pad*2, DARK)
	for j in range(ceili((size.z + pad*2) / shape.z)):
		var z := j * shape.z - pad
		for i in range(-1, ceili((size.x + pad*2) / shape.x)):
			var x := (i + 0.5 * (j % 2)) * shape.x - pad
			var x0 := maxf(-pad, x)
			var dx := minf(x + shape.x, size.x + pad) - x0
			var dz := minf(shape.z, size.z + pad - z)
			if dx <= 0.05 or dz <= 0.05:
				continue
			var base: Color = Color("a76a44") if floorboards else STONE[style]
			if outdoors or map.yard(room):
				if not outdoors or (z < 16.1 and (x < 7 or x > 23 or x > 10 and x < 20)):
					base = Color("9e7858") if style != 2 else Color("614858")
				if outdoors and (z < 2.1 or z > size.z-2.3 or x < 3 or x > size.x-4):
					base = LEAF[style].darkened(0.27)
				if outdoors and room!=Map.MARKET:
					if room=="street.land":
						base = Color("a58455") if absf(z-17)<2.5 or absf(z-4)<2.2 else LEAF[style]
					elif z>14.3 and z<20:
						base = STONE[style].lerp(Color("ac8571"),0.31)
				if style == SELECTED:
					var band := minf(absf(x-15.15),absf(x-14.47))
					if outdoors and z>16.5 and z<21.5 and band<0.24:
						base = base.lightened(0.13)
					base = base.lerp(Color("726651"),0.27*smoothstep(9.0,12.0,absf(x-15.0)))
				if outdoors and (absf(z - 18.0) < 0.21 or absf(z - 24.0) < 0.21):
					base = base.lightened(0.23)
			if style == SELECTED and room == Map.WORK:
				# Soot darkens the slabs around the hearth and anvil, not the exits.
				var d := Vector2(x+0.34,z+0.21)-Vector2(12.22,4.52)
				var soot := 1.0-smoothstep(0.82,3.8,Vector2(d.x,d.y*0.77).length())
				base = base.lerp(Color("38303b"),soot*0.81)
			var col := shade(base, 0.085 if style != 2 else 0.14)
			if outdoors:
				var lane := absf(x-15.5)
				var edge := minf(absf(z-16.4), absf(z-7.5)) if lane < 4.65 else 4.0
				var ao := smoothstep(0.0, 1.9, minf(edge, maxf(0.0, minf(x, size.x-x))))
				col = col.darkened((1.0-ao)*0.34)
			var p := Vector3(x0 + dx*0.5, 0, z + dz*0.5)
			var gap := 0.013 if floorboards else (0.024 if style == SELECTED else 0.016)
			var height := 0.095 + rng.randf_range(-0.013, 0.013)
			if style == SELECTED:
				# The continuous dark foundation fills the joints at every camera angle.
				var top := p + Y*(height*0.5-0.026)
				var a := X*(dx-gap)*0.5
				var c := Z*(dz-gap)*0.5
				quad(top-a+c,top+a+c,top+a-c,top-a-c,Y,col)
			else:
				box(p - Y*0.026, dx-gap, height, dz-gap, col)
			if floorboards:
				box(p + Vector3(-dx*0.36, 0.028, 0), 0.04, 0.006, 0.04, DARK)
			elif rng.randf() < 0.28:
				box(p + Vector3(0.04, 0.029, -0.07), 0.13, 0.006, 0.052, col.lightened(0.13))


func _lamp(p: Vector3, distance: float, energy: float, parent: Node3D) -> void:
	var source := OmniLight3D.new()
	source.position = p
	source.omni_range = distance
	source.omni_attenuation = 1.5
	source.light_color = Color("ff9c45")
	source.set_meta("power", energy)
	parent.add_child(source)
	lanterns.append(source)


func _shingles(pos: Vector3, w: float, deep: float, rise: float, color: Color, close_up: bool) -> void:
	var angle := atan2(rise, w * 0.5)
	var len := Vector2(w * 0.5, rise).length()
	# Reserve the fine staggered shingles for the smithy and well.
	var slate := style == SELECTED and close_up
	var fine := style == 0 or slate
	var rows := ceili(len / (0.32 if fine else 0.49))
	var cols := ceili(deep / (0.46 if fine else 0.66))
	var pitch := len / rows
	var tile := deep / cols
	for side: int in [-1, 1]:
		var rot := Basis(Z, -side * angle)
		var peak := pos + Y*rise
		var axis := rot.x * side
		var center := peak + axis * (len * 0.5)
		box(center, len, 0.18, deep, DARK, rot)
		for j in range(rows):
			if style == 2:
				var voxel := peak + axis * (pitch * (j + 0.5))
				box(voxel, pitch*1.02, pitch, deep, shade(color))
				continue
			var stagger := slate and j%2 == 1
			for i in range(cols + int(stagger)):
				var start := maxf(0,i - 0.5*int(stagger))
				var end := minf(cols,i + 1.0 - 0.5*int(stagger))
				var t := peak + axis * ((j + 0.52) * pitch)
				t += Z * ((start+end-cols)*0.5) * tile + rot.y * 0.1
				box(t, pitch * 1.13, 0.092, tile*(end-start)-0.012, shade(color, 0.18), Basis(Z, -side * (angle - 0.09)))
		for s: int in [-1, 1]:
			box(center + Z*s*deep*0.5, len + 0.24, 0.25, 0.21, WOOD, rot)
			box(center + Z*s*(deep*0.5 + 0.115), len + 0.24, 0.065, 0.02, HONEY, rot)
	box(pos + Y*(rise+0.12), 0.26, 0.25, deep + 0.38, color.lightened(0.18))


func _window(p: Vector3, parent: Node3D, shutters: bool = true) -> void:
	box(p, 1.26, 1.55, 0.17, DARK)
	box(p - Y*0.79, 1.59, 0.13, 0.39, WOOD)
	for n: int in [-1, 1]:
		if shutters:
			box(p + X*n*0.89, 0.43, 1.37, 0.16, SEA)
			for j: int in [-1, 1]:
				box(p + X*n*0.89 + Y*j*0.5 + Z*0.092, 0.42, 0.07, 0.05, DARK)
	if style == SELECTED:
		for x: int in [-1,1]:
			for y: int in [-1,1]:
				var c := p+Vector3(x*0.265,y*0.334,0.115)
				for s: int in [-1,1]:
					beam(c-Vector3(s*0.218,0.29,0),c+Vector3(s*0.218,0.29,0),0.024,WOOD)
		if shutters:
			for s: int in [-1,1]:
				for i in range(3):
					box(p + Vector3(s*0.89+(i-1)*0.123,0,0.083),0.016,1.27,0.016,Color("193c4b"))
	flush(parent)
	for a: int in [-1, 1]:
		for b: int in [-1, 1]:
			box(p + X*a*0.265 + Y*b*0.334 + Z*0.09, 0.446, 0.584, 0.022, LIT if b == 1 else Color("fb9240"))
	flush(parent, true)


func _door(p: Vector3, yaw: float, parent: Node3D, key: String, low: bool = false) -> void:
	var rotation := Basis(Y, yaw)
	var r := rotation.x
	var f := rotation.z
	var h := 0.24 if low else 2.57
	box(p+Y*h*0.5, 1.66, h, 0.16, DARK, rotation)
	for i in range(6):
		box(p + Y*(h*0.47) + r*(i-2.5)*0.245 + f*0.09, 0.232, h*0.94, 0.08, shade(WOOD, 0.18), rotation)
	for side: int in [-1, 1]:
		box(p + r*side*0.92 + Y*h*0.5, 0.19, h+0.2, 0.35, WOOD, rotation)
		box(p + Y*(h*(0.5+side*0.3)) + f*0.14, 1.5, 0.1, 0.05, IRON, rotation)
	box(p + Y*(h+0.04), 2.2, 0.17, 0.34, DARK, rotation)
	if style == SELECTED and low:
		for side: int in [-1,1]:
			var post := p+r*0.92*side
			box(post+Y*0.51,0.23,1.01,0.36,WOOD,rotation)
			box(post+Y*0.85,0.262,0.19,0.39,IRON,rotation)
			box(post+Y*1.04,0.291,0.105,0.412,HONEY,rotation)
			box(post+Y*0.856+f*0.21,0.067,0.067,0.043,GOLD,rotation)
	if style == SELECTED and not low:
		for edge: int in [-1,1]:
			for i in range(5):
				box(p+Y*h*(0.5+edge*0.3)+f*0.18+r*(i-2)*0.31,0.048,0.048,0.047,GOLD,rotation)
			box(p+Y*0.35+r*edge*0.92,0.27,0.7,0.41,DARK,rotation)
		var loop := p+Y*h*0.43+r*0.45+f*0.19
		box(loop+Y*0.08,0.17,0.17,0.085,IRON,rotation*Basis(Z,PI/4))
		for i in range(8):
			var a := i*TAU/8
			box(loop+f*0.075+0.106*(r*cos(a)+Y*sin(a)),0.046,0.094,0.044,GOLD,rotation*Basis(Z,a))
	else:
		box(p + Y*h*0.43 + r*0.45 + f*0.19, 0.15, 0.16, 0.12, GOLD, rotation)
	box(p + Y*0.06 + f*0.36, 2.0, 0.12, 0.65, STONE[style].lightened(0.22), rotation)
	flush(parent)
	box(p + Y*h*0.52 + f*0.255, 1.85, 0.18, 0.16, Color("b74727"), rotation)
	bolts[key] = flush(parent)


func _house(parent: Node3D, pos: Vector3, width: float, depth: float, main: bool, estate: String = "") -> void:
	var eave := 4.95 if main else 4.15
	var rise := width * (0.49 if style == 1 else (0.43 if style == SELECTED else 0.39))
	var side := width/2
	var back := pos - Z*depth/2
	var plaster: Color = PLASTER[style] if main else shade(PLASTER[style], 0.13)
	var slate: Color = ROOF[style] if main else shade(ROOF[style], 0.24)
	if estate in ["16","17","18","23","25"]:
		slate = Color("a5814b").lerp(slate,0.2)
		plaster = plaster.lerp(WOOD,0.43)
		rise *= 0.81
	elif estate in ["20","21","22","09"]:
		plaster = STONE[style].lightened(0.13)
		slate = slate.darkened(0.28)
		eave = 4.65
	elif estate in ["02","06","07","11","14","24"]:
		slate = slate.lerp(Color("ab573c"),0.84)
		plaster = plaster.lerp(Color("e5b678"),0.46)
	box(back + Y*(eave*0.5), width, eave, depth, plaster)
	box(back + Y*0.4, width+0.1, 0.8, depth+0.1, STONE[style])
	for dir: int in [-1, 1]:
		var face := back + Z*dir*depth*0.5
		tri(face - X*side*dir + Y*eave, face + X*side*dir + Y*eave, face + Y*(eave+rise), plaster)
		for j in range(5):
			var x := (j-2) * side * 0.5
			var h := eave + rise*(1-absf(x)/side)
			box(face + X*x + Y*h*0.5, 0.18, h, 0.22, WOOD)
		for j in range(4):
			var base := face + X*(j-2)*side*0.5
			var other := base + X*side*0.5
			beam(base + Y*(2.87 if j%2 else eave), other + Y*(eave if j%2 else 2.87), 0.125, WOOD, 0.18)
			if j == 0 or j == 3:
				beam(base + Y*(0.73 if j else 2.8), other + Y*(2.8 if j else 0.73), 0.17, WOOD, 0.19)
		for j in range(6):
			box(back + Vector3(side*dir, eave*0.5, (j/5.0-0.5)*depth), 0.24, eave, 0.16, WOOD)
		if main:
			for z: float in [-3.6, 0.0, 3.6]:
				var center := back + Vector3(dir*(side+0.05), 3.96, z)
				box(center, 0.19, 1.37, 1.04, DARK)
				for s: int in [-1,1]:
					box(center + Vector3(dir*0.1, 0, s*0.22), 0.055, 1.08, 0.35, GOLD)
					box(center + Z*s*0.73, 0.12, 1.25, 0.31, SEA)
				box(center - Y*0.73, 0.41, 0.13, 1.21, WOOD)
	for h: float in [0.81, 2.86, eave]:
		box(back + Y*h, width+0.39, 0.18, depth+0.38, DARK)
		box(back + Y*(h+0.115), width+0.29, 0.06, depth+0.29, HONEY)
	_shingles(back + Y*(eave-0.34), width+1.04, depth+1.12, rise+0.38, slate, main)
	var chimney := back + Vector3(side*0.56, eave+rise*0.71, 0.33)
	box(chimney, 0.83, 2.8, 0.88, Color("935542"))
	for n in range(8):
		box(chimney + Vector3((n%2-0.5)*0.38, -1+n*0.29, 0.45), 0.35, 0.14, 0.06, Color("b07152"))
	box(chimney + Y*1.45, 1.0, 0.27, 1.05, DARK)
	if main:
		if style == SELECTED:
			# Eaves and climbing leaves stay within the removable facade group.
			for s: int in [-1,1]:
				for i in range(5):
					var pt := pos+Vector3(s*side, 2.88, -0.176-i*0.324)
					box(pt+X*s*0.21,0.22,0.2,0.144,DARK)
				var foot := pos+Vector3(s*(side-0.108),0.755,0.239)
				var count := 14 if s<0 else 8
				for i in range(count):
					var p := foot+Vector3(0.115*cos(i*0.8),i*0.217,0)
					var tip := p+Vector3(-s*(0.175 if i%2 else -0.122),0.206,0.031)
					beam(p,tip,0.038,WOOD)
					foliage(tip,0.198 if i%3 else 0.147,0.194,LEAF[style].darkened((i%3)*0.091),5)
			for i in range(4):
				var seam := pos+Vector3((i-1.5)*0.67,2.96,0.608)
				box(seam,0.661,0.183,1.04,slate.lightened(0.065),Basis(X,0.24))
		flames.append(chimney + Y*1.6)
		beam(pos + Vector3(-1, 3.5, 0.64), pos + Vector3(1, 3.5, 0.64), 0.1, WOOD)
		for i in range(9):
			box(pos+Vector3((i-4)*0.32, 2.94, 0.48), 0.33, 0.16, 1.08, slate, Basis(X, 0.24))
		for s: int in [-1, 1]:
			beam(pos + Vector3(s*1.16, 2.24, 0.1), pos + Vector3(s*1.16, 2.77, 0.86), 0.105, DARK)
		_sign(pos + Vector3(3.43, 3.19, 0.39))
		for s: int in [-1,1]:
			for i in range(7):
				for j in range(2):
					box(pos+Vector3(s*(1.0+i*0.49),0.21+j*0.38,0.109), 0.456, 0.333, 0.067, shade(STONE[style]))
			for i in range(3):
				var center := pos + Vector3((1.46+i*0.42)*s,4.92,0.18)
				box(center,0.287,0.25,0.39,DARK)
				box(center+Z*0.211,0.15,0.13,0.033,HONEY)
			var window := pos+Vector3(2.52*s,1.08,0.52)
			box(window,1.36,0.26,0.34,WOOD)
			for i in range(8):
				var bud := window + Vector3((i-3.5)*0.15,rng.randf_range(0.17,0.26),0.01)
				foliage(bud,0.14,0.145,shade(LEAF[style]),5)
				if i%2 == 0:
					box(bud+Y*0.13,0.09,0.14,0.11,CLOTH[style])
		_lamp(pos + Vector3(-2.32, 1.7, 0.52), 4, 1.25, parent)
		_lamp(pos + Vector3(2.44, 1.7, 0.55), 4, 1.5, parent)
	flush(parent)
	for n: int in [-1, 1]:
		_window(pos + Vector3(n*side*0.57, 1.72, 0.14), parent, main)
	_window(pos + Vector3(0, eave-0.83, 0.19), parent)
	if main:
		_door(pos - X*0.5 + Z*0.2, 0, parent, Map.FRONT)


func _sign(p: Vector3) -> void:
	box(p + Y*0.61, 1.85, 0.13, 0.23, DARK)
	for s: int in [-1,1]:
		box(p + X*0.52*s + Y*0.39, 0.055, 0.46, 0.075, IRON)
	box(p - Y*0.22, 1.49, 1.08, 0.18, GOLD)
	box(p - Y*0.22 + Z*0.1, 1.35, 0.94, 0.03, Color("254053"))
	if style == SELECTED:
		for s: int in [-1,1]:
			for n: int in [-1,1]:
				box(p+Vector3(0.592*s,-0.22+0.393*n,0.123),0.059,0.059,0.036,GOLD,Basis(Z,PI/4))
		for i in range(3):
			box(p+Vector3(-0.112+i*0.092,0.118+0.037*(i%2),0.135),0.04,0.114,0.035,LIT,Basis(Z,0.5-i*0.35))
		tri(p+Vector3(-0.608,0.01,0.14),p+Vector3(-0.192,-0.228,0.14),p+Vector3(-0.192,0.01,0.14),LIT)
		box(p+Vector3(-0.161,-0.086,0.127),0.112,0.188,0.036,LIT)
		box(p + Vector3(0.13,-0.075,0.13),0.72,0.17,0.034,LIT)
		box(p + Vector3(0.103,-0.24,0.13),0.32,0.23,0.034,LIT)
		box(p + Vector3(0.103,-0.392,0.13),0.58,0.098,0.034,LIT)
		return
	box(p + Z*0.13, 1.05, 0.18, 0.035, LIT)
	box(p + Vector3(0.07,-0.23,0.13), 0.4, 0.32, 0.035, LIT)
	box(p + Vector3(0.07,-0.45,0.13), 0.71, 0.12, 0.035, LIT)


func _neighbour(pos: Vector3, w: float, depth: float) -> void:
	var house := Node3D.new()
	body.add_child(house)
	_house(house,pos,w,depth,false)
	neighbours[house] = AABB(pos-Vector3(w/2,0,depth), Vector3(w,7.5,depth)).grow(0.52)


func _square() -> void:
	roof_group = Node3D.new()
	body.add_child(roof_group)
	_house(roof_group, Vector3(15.5, 0, 16.56), 8.86, 9.05, true)
	# Keep the rear gate and foundation readable on the approach from the lane.
	cutaway = Node3D.new()
	body.add_child(cutaway)
	for i in range(13):
		box(Vector3(11.42+i*0.68,0.08,12), 0.67,0.12,8.85,shade(STONE[style].darkened(0.31)))
	for s: int in [-1,1]:
		var edge := Vector3(15.5+s*4.32,0,12)
		box(edge+Y*0.4,0.22,0.81,9.0,STONE[style])
		box(edge+Y*0.83,0.27,0.1,9.0,DARK)
		for j in range(5):
			box(edge+Vector3(0,0.55,(j-2)*2.18),0.33,1.08,0.33,WOOD)
		for i in range(4 if s < 0 else 5):
			var plank := Vector3(15+s*(1.37+i*0.76),0.4,7.59)
			box(plank,0.69,0.76,0.21,shade(WOOD,0.2))
			box(plank+Y*0.43,0.76,0.13,0.32,DARK)
		var post := Vector3(15+s*1.12,0,7.49)
		box(post+Y*0.91,0.32,1.82,0.32,DARK)
		box(post+Y*1.99,0.27,0.39,0.28,LIT)
		box(post+Y*2.23,0.46,0.14,0.46,IRON)
		_lamp(post+Y*2.0-Z*0.3,3.8,1.3,body)
		_barrel(Vector3(15+s*2.97,0.15,8.88))
		_case(Vector3(15+s*2.12,0.15,9.8))
	box(Vector3(15.5,0.56,12.6),8.86,1.1,0.28,PLASTER[style])
	box(Vector3(15.5,1.15,12.6),8.86,0.12,0.33,DARK)
	flush(cutaway)
	_door(Vector3(15,0,7.34),PI,body,Map.GATE,true)
	if not map.land:
		for x: float in [3.4, 11.1, 19.5, 27.1]:
			_neighbour(Vector3(x,0,-0.1),7.1,5)
		for x: float in [-3.6, 33.6]:
			for z: float in [9.0, 16.0, 23.0, 30.0]:
				_neighbour(Vector3(x,0,z),6.7,6.32)
	for pos: Vector3 in [Vector3(10.2,3.8,17.1), Vector3(20.9,3.8,17.1)]:
		var s := -1.0 if pos.x < 15 else 1.0
		var a := pos + X*s*6.6 - Y*0.36 - Z*4
		beam(a-Y*3.1, a+Y*0.26, 0.12, WOOD)
		for j in range(12):
			var mid := a.lerp(pos, (j+0.5)/12.0)
			mid.y -= sin((j+0.5)*PI/12)*0.56
			box(mid, 0.72, 0.038, 0.046, DARK, Basis(Y, -s*0.53))
			var wide := Vector3(0.21,0,s*0.13)
			var flag: Color = [CLOTH[style], GOLD, SEA][j%3]
			tri(mid-wide, mid-Y*0.5, mid+wide, flag)
			tri(mid+wide, mid-Y*0.5, mid-wide, flag)
	flush(body)


func _windows(width: float) -> Array[float]:
	var result: Array[float] = [4.6,width-3.4]
	return result


func _inside() -> void:
	var size := at(map.size(room))
	var tint: Color = PLASTER[style].darkened(0.13)
	var height := 1.4 if map.yard(room) else 3.2
	var mid := Vector3(size.x*0.5, 0, size.z*0.5)
	box(mid - Y*0.32, size.x + 0.4, 0.56, size.z + 0.4, WOOD)
	for s: int in [-1, 1]:
		var far := s < 0
		var h := height if far else 0.36
		var wall := Vector3(size.x*0.5, 0, size.z*(0.5+0.5*s))
		box(wall + Y*h*0.5, size.x+0.1, h, 0.33, tint)
		box(wall + Y*h, size.x+0.23, 0.16, 0.42, DARK)
		box(wall + Y*0.25, size.x+0.23, 0.22, 0.45, WOOD)
		for j in range(int(size.x/2)+1):
			box(Vector3(j*2.0, h*0.5, wall.z), 0.21, h+0.18, 0.46, WOOD)
		for n in range(int(size.z/2)):
			var side := Vector3(size.x*(0.5+0.5*s), 0, n*2+1)
			var sh := 0.43 if n >= 3 else 1.18
			box(side+Y*sh*0.5, 0.26, sh, 2.0, tint)
			box(side+Y*sh, 0.34, 0.18, 2.0, DARK)
			box(side-Z+Y*sh*0.5, 0.4, sh+0.3, 0.2, WOOD)
	flush(body)
	if room == Map.WORK and style == SELECTED:
		_workshop()
		flush(body)
	if not map.yard(room):
		for x in _windows(size.x):
			_window(Vector3(x, 1.98, 0.26), body, false)
			_lamp(Vector3(x, 2.2, 0.82), 5, 1.65, body)
	for p in map.points[room]:
		if not map.edges.has(p):
			continue
		var center := at(map.points[room][p])
		if map.edges[p].kind=="stairs":
			_stairs(center,p)
			continue
		var yaw := 0.0
		if center.x < 2:
			yaw = PI/2
			center.x = 0.3
		elif center.x > size.x-2:
			yaw = -PI/2
			center.x = size.x-0.3
		elif center.z > size.z-2:
			yaw = PI
			center.z = size.z-0.3
		else:
			center.z = 0.3
		_door(center, yaw, body, p, yaw != 0.0)
		var rot := Basis(Y, yaw)
		for i in range(6):
			box(center + rot.z*(1.0+i*0.24) + Y*0.045, 1.54, 0.03, 0.24, GOLD if i in [0,5] else CLOTH[style], rot)
	if room == Map.SHOP:
		var rug := Vector3(6.6, 0.034, 7.67)
		box(rug, 3.6, 0.02, 3.15, CLOTH[style])
		for s: int in [-1,1]:
			box(rug + X*s*1.65+Y*0.014, 0.085, 0.01, 3, GOLD)
			box(rug + Z*s*1.44+Y*0.014, 3.4, 0.01, 0.08, GOLD)
		box(rug+Y*0.015, 1.25, 0.014, 1.25, GOLD, Basis(Y, PI/4))
		box(rug+Y*0.024, 1.05, 0.014, 1.05, CLOTH[style], Basis(Y, PI/4))


func _stairs(_center: Vector3, _id: String) -> void:
	pass


func _workshop() -> void:
	# Hand tools on a timber rail. Keep the floor and interaction points clear.
	for x: float in [9.18,15.07]:
		var rail := Vector3(x,2.1,0.28)
		box(rail,1.96,0.21,0.18,WOOD)
		for s: int in [-1,1]:
			box(rail+X*s*0.83+Z*0.1,0.066,0.075,0.024,METAL)
			var tool := rail+X*s*0.56+Z*0.185
			box(tool,0.14,0.11,0.23,IRON)
			box(tool-Y*0.36,0.085,0.82,0.095,HONEY,Basis(Z,-s*0.09))
			box(tool-Y*0.052,0.41,0.186,0.132,IRON)
			box(tool-Y*0.052+X*0.2*s,0.08,0.205,0.144,METAL)
		for i in range(-4,5):
			var a := i*0.47
			box(rail+Vector3(sin(a)*0.231,-0.21-cos(a)*0.24,0.176),0.126,0.069,0.076,IRON,Basis(Z,a))
		for s: int in [-1,1]:
			box(rail+Vector3(s*0.21,-0.041,0.174),0.106,0.092,0.1,METAL)
	for i in range(46):
		var angle := i*2.4
		var point := Vector3(12.19+cos(angle)*(0.86+0.047*(i%15)),0.041,5.17+sin(angle)*1.95)
		box(point,0.048+0.024*(i%4),0.026,0.056,Color("3c3341") if i%4 else IRON,Basis(Y,angle))
	for i in range(4):
		var foot := Vector3(12.12+(i-1.5)*0.756,0.048,4.162)
		box(foot,0.724,0.089,0.568,Color("4b4352"))
		for j in range(3):
			box(foot+Vector3((j-1)*0.189,0.046,0),0.088,0.009,0.41,DARK)


func _well(p: Vector3, group: Node3D) -> void:
	drum(p, 0.88, 0.66, Color("153145"), 16)
	drum(p + Y*0.67, 0.85, 0.018, SEA, 16)
	if style == SELECTED:
		for i in range(6):
			var angle := i*1.1
			var sparkle := Vector3(sin(angle),0,cos(angle))*0.487
			box(p+Y*0.693+sparkle,0.23 if i%2 else 0.119,0.003,0.041,Color("7db9ad"),Basis(Y,angle))
		for s: int in [-1,1]:
			beam(p+Vector3(s*0.85,1.65,0),p+Vector3(s*0.319,2.25,0),0.11,WOOD)
			box(p+Vector3(s*0.85,1.74,0),0.22,0.206,0.205,IRON)
			for i in range(4):
				box(p+Vector3(s*0.85,0.93+i*0.054,0),0.149,0.043,0.21,HONEY)
		for i in range(7):
			box(p+Vector3((i-3)*0.073,1.73,0),0.067,0.209,0.21,Color("d3a463"),Basis(X,i*0.03))
	for layer in range(3):
		for i in range(14):
			var rot := Basis(Y, TAU*(i+0.5*(layer%2))/14)
			var brick := p + rot.z*0.92 + Y*(0.15+layer*0.27)
			box(brick, 0.422, 0.26, 0.38, shade(STONE[style].lightened(0.19)), rot)
	for n: int in [-1,1]:
		box(p + X*n*0.85 + Y*1.32, 0.13, 2.52, 0.18, WOOD)
	box(p + Y*1.73, 2.24, 0.14, 0.15, HONEY)
	drum(p + Y*0.78, 0.18, 0.41, WOOD, 9, 0.245)
	drum(p + Y*1.13, 0.25, 0.052, IRON)
	box(p + Y*1.44, 0.046, 0.55, 0.046, HONEY)
	# Avoid a single bounding box extending the eaves down to street level.
	if style == SELECTED:
		flush(group)
	_shingles(p + Y*2.21, 2.75, 1.91, 0.85, ROOF[style], true)


func _stall(p: Vector3) -> void:
	for s: int in [-1,1]:
		for z in [-0.73, 0.81]:
			box(p + Vector3(2.13*s, 1.35, z), 0.12, 2.7, 0.13, WOOD)
		beam(p + Vector3(2.13*s, 2.24, 1.11), p + Vector3(2.13*s, 2.9, -0.81), 0.115, DARK)
	for i in range(13):
		var mid := p + X*(i-6)*0.378
		var fabric: Color = CLOTH[style] if i%2 == 0 else Color("ffe6ac")
		if style == SELECTED:
			if i%2:
				fabric = Color("e9cf9f")
			box(mid + Vector3(0,2.045,1.295),0.38,0.042,0.024,GOLD)
			if i%2 == 0:
				box(mid + Vector3(0,2.17,1.295),0.083,0.083,0.023,LIT,Basis(Z,PI/4))
		box(mid + Vector3(0, 2.62, 0.14), 0.38, 0.09, 2.36, fabric, Basis(X, 0.325))
		box(mid + Vector3(0, 2.12, 1.25), 0.38, 0.29, 0.075, fabric)
		box(mid + Vector3(0, 1.95, 1.25), 0.264, 0.078, 0.06, fabric)
		box(mid + Vector3(0, 0.43, 0.73), 0.36, 0.76, 0.16, shade(WOOD))
	box(p + Vector3(0, 0.81, 0.47), 4.93, 0.15, 0.98, HONEY)
	for n in range(5):
		var start := p + Vector3((n-2)*0.91, 0.93, 0.42)
		box(start, 0.87, 0.15, 0.76, WOOD)
		for i in range(8):
			var bread := n%2 == 0
			var fruit := start + Vector3((i%3-1)*0.257, 0.134 + (i/6)*0.14, (i/3-0.5)*0.28)
			var c: Color = [GOLD, Color("d13732"), Color("f1ac58"), Color("83af39"), GOLD][n]
			drum(fruit-Y*0.09, 0.128, 0.15, shade(c), 7, 0.09 if bread else 0.135)
			box(fruit + Y*0.07, 0.1 if bread else 0.034, 0.04, 0.07, LIT if bread else LEAF[style])


func _barrel(p: Vector3, r: float = 0.5, h: float = 1.05) -> void:
	drum(p, r*0.85, h*0.5, WOOD, 12, r)
	drum(p+Y*h*0.5, r, h*0.5, HONEY.darkened(0.17), 12, r*0.85)
	for a: float in [0.11, 0.45, 0.83]:
		drum(p+Y*h*a, r*(1.04 if a < 0.6 and a > 0.3 else 0.96), h*0.09, IRON, 12)
	drum(p+Y*h, r*0.82, 0.04, WOOD, 12)


func _case(p: Vector3, width: float = 1.24, h: float = 1.05) -> void:
	box(p+Y*h*0.5, width, h, 0.76, WOOD)
	for s: int in [-1,1]:
		box(p+Vector3(s*(width*0.5-0.11), h/2.0, 0.0), 0.102, h+0.07, 0.82, IRON)
	box(p+Y*(h+0.043), width+0.03, 0.085, 0.75, HONEY)
	box(p+Vector3(0, h*0.73, 0.403), 0.24, 0.25, 0.08, GOLD)


func _hammer(p: Vector3, angle: float) -> void:
	var basis := Basis(Y, angle)
	box(p, 0.94, 0.083, 0.087, HONEY, basis)
	box(p + basis.x*0.41, 0.18, 0.17, 0.44, IRON, basis)
	for signum: int in [-1,1]:
		box(p+basis.x*0.41+basis.z*signum*0.22,0.2,0.19,0.055,METAL,basis)


func _rack(p: Vector3, w: float) -> void:
	box(p+Y*1.05, w, 2.14, 0.52, DARK)
	for s: int in [-1,1]:
		box(p+X*s*(w/2-0.06)+Y*1.11, 0.14, 2.22, 0.7, HONEY)
	for i in range(4):
		var rack := p+Y*(0.18+i*0.66)
		box(rack, w+0.09, 0.12, 0.77, WOOD)
		if i == 3:
			break
		if room in [Map.STORE, Map.WORK] or (style == SELECTED and room == Map.SHOP):
			if i == 2:
				for side: int in [-1,1]:
					_hammer(rack + Vector3(side*0.53,0.16,0.34), 0.07*side)
			elif i == 1:
				for j in range(3):
					var pot := rack + Vector3((j-1)*0.63,0.06,0.32)
					drum(pot,0.21,0.32,shade(HONEY),9,0.24)
					drum(pot+Y*0.31,0.24,0.055,IRON)
					drum(pot+Y*0.37,0.17,0.055,DARK)
			else:
				for j in range(6):
					box(rack+Vector3((j%3-1)*0.64,0.15+0.19*(j/3),0.33),0.54,0.17,0.28,shade(METAL))
			continue
		for j in range(8):
			var c: Color = [SEA, CLOTH[style], HONEY, IRON, GOLD][rng.randi_range(0,4)]
			box(rack+Vector3((j-3.5)*0.24, 0.26, 0.215), 0.18, rng.randf_range(0.31,0.49), 0.29, c)


func _table(p: Vector3, w: float, h: float) -> void:
	for s: int in [-1, 1]:
		for n: int in [-1,1]:
			box(p+Vector3(s*(w/2-0.15), h/2, n*0.23), 0.16, h, 0.14, WOOD)
	for i in range(3):
		box(p+Vector3(0, h, (i-1)*0.32), w, 0.135, 0.31, shade(HONEY))


func _furnace(p: Vector3, parent: Node3D) -> void:
	box(p+Y*1.45, 2.47, 2.85, 1.34, STONE[style].darkened(0.38))
	box(p+Y*3.1, 1.52, 1.22, 1.0, Color("7a4734"))
	for j in range(3):
		for i in range(4):
			box(p+Vector3((i-1.5)*0.39,3.0+j*0.24,0.5),0.36,0.21,0.12,shade(HONEY))
	box(p+Y*3.76,1.77,0.21,1.24,IRON)
	box(p+Y*2.88,2.77,0.13,2.13,DARK)
	if style == SELECTED:
		for s: int in [-1,1]:
			box(p+Vector3(s*1.168,1.42,0.977),0.128,2.83,0.09,IRON)
			for i in range(5):
				box(p+Vector3(s*1.166,0.25+i*0.53,1.048),0.067,0.078,0.058,METAL)
		box(p+Vector3(0,2.59,1.03),2.52,0.127,0.137,IRON)
		for i in range(9):
			box(p+Vector3((i-4)*0.257,2.59,1.107),0.067,0.062,0.052,METAL)
		for i in range(8):
			box(p+Vector3((i-3.5)*0.259,2.992,0.81),0.24,0.069,0.36,IRON)
	box(p+Vector3(0,1.37,0.69),1.58,1.46,0.055,Color("221927"))
	for j in range(8):
		for i in range(5):
			if j in [2,3,4,5] and i in [1,2,3]:
				continue
			box(p + Vector3((i-2)*0.49, 0.19+j*0.352, 0.78), 0.47, 0.33, 0.44, shade(STONE[style]))
	box(p + Vector3(0, 0.71, 0.97), 2.9, 0.16, 0.86, IRON)
	for i in range(10):
		var angle := (i+0.5)*PI/10
		var point := p+Vector3(cos(angle)*0.89,1.48+sin(angle)*0.83,1.014)
		box(point,0.39,0.258,0.24,shade(Color("bc7450")),Basis(Z,angle))
	for i in range(7):
		box(p+Vector3((i-3)*0.23,0.842,1.21),0.19,0.15,0.21,DARK,Basis(Y,i*1.1))
	flush(parent)
	for i in range(14):
		var pos := p + Vector3(rng.randf_range(-0.57,0.57), 0.83, 1.01)
		drum(pos, 0.15, rng.randf_range(0.28,1.04), Color("ff661e") if i%2 else LIT, 5, 0.018)
	flush(parent, true)
	flames.append(p + Vector3(0, 1.21, 1.02))
	_lamp(p+Vector3(0, 1.5, 1.45), 6.5, 3.6, parent)


func _tree(p: Vector3) -> void:
	drum(p, 0.34, 3.8, WOOD, 8, 0.18)
	for i in range(9):
		var radial := Vector3(cos(i*2.4), 0, sin(i*2.4))
		var limb := p + radial * rng.randf_range(0.65,1.42) + Y*rng.randf_range(2.9,4.6)
		beam(p+Y*1.8, limb, 0.175, WOOD)
		var tone := shade(LEAF[style], 0.29)
		if style == SELECTED:
			tone = tone.lerp(Color("d28a2f"), 0.17+0.73*absf(sin(p.x*0.29+0.61*p.z+i*0.24)))
		if style == 2:
			box(limb, 1.62, 1.49, 1.7, tone)
		else:
			foliage(limb, 1.45, 1.18, tone)
	foliage(p+Y*4.86, 1.66, 1.34, LEAF[style].lightened(0.11))


func _grindstone(p: Vector3) -> void:
	var hub := p+Y*0.93
	for side: int in [-1,1]:
		var post := p+Z*side*0.37
		box(post+Y*0.13,1.79,0.22,0.21,WOOD)
		for s: int in [-1,1]:
			beam(post+X*s*0.69,post+Y*0.94,0.16,HONEY)
		box(post+Y*0.93,0.42,0.18,0.22,DARK)
	for i in range(18):
		var axis := Basis(Z,i*TAU/18)
		box(hub+axis.y*0.33,0.244,0.66,0.46,Color("988376"),axis)
		box(hub+axis.y*0.66,0.243,0.065,0.49,Color("c4b8a7"),axis)
	box(hub,0.16,0.16,1.27,IRON)
	box(hub+Vector3(0.13,0,0.63),0.38,0.1,0.1,METAL)
	box(hub+Vector3(0.32,0,0.72),0.11,0.11,0.27,HONEY)


func _bellows(p: Vector3, w: float) -> void:
	_table(p,w,0.58)
	for i in range(6):
		var v := p+Vector3(-0.49,0.71+0.072*i,0)
		var c := HONEY if i in [0,5] else (DARK if i%2 else WOOD)
		drum(v,0.43,0.076,c,9)
		for j in range(5):
			box(v+X*(0.1+0.22*j),0.235,0.076,0.845-0.16*j,c)
	for side: int in [-1,1]:
		box(p+Vector3(-0.96,0.89+0.174*side,0),0.62,0.089,0.12,WOOD,Basis(Z,-side*0.16))
	box(p+Vector3(1.13,0.94,0),0.73,0.143,0.15,IRON)
	for i in range(6):
		var a := PI*i/5
		box(p+Vector3(-0.49+0.36*cos(a),1.173,0.36*sin(a)),0.052,0.027,0.052,GOLD)


func _supply(p: Vector3, id: String, w: float) -> bool:
	match id:
		"forge_03":
			_bellows(p,w)
		"forge_04":
			_barrel(p,0.74,0.83)
			drum(p+Y*0.875,0.563,0.024,SEA,12)
			for i in range(3):
				box(p+Vector3(0.18*i-0.19,0.9,0.17*i-0.15),0.32,0.015,0.034,ICE_WATER)
			beam(p+Vector3(-0.42,0.85,0.18),p+Vector3(0.69,1.06,0.26),0.08,IRON)
		"forge_07":
			_grindstone(p)
		"forge_08":
			for s: int in [-1,1]:
				box(p+Y*0.11+Z*s*0.54,w,0.23,0.096,WOOD)
				box(p+Y*0.11+X*s*(w/2-0.048),0.096,0.23,1.08,WOOD)
			for i in range(34):
				var r := sqrt(i/34.0)
				var at_coal := p+Vector3(0.89*r*cos(i*2.4),0.16+0.49*(1-r),0.39*r*sin(i*2.4))
				box(at_coal,0.38,0.31,0.32,Color("242034").lightened(0.035*(i%4)),Basis(Z,i)*Basis(Y,i*1.52))
		"furniture_10":
			_table(p,w,0.89)
			_hammer(p+Y*1.08+Z*0.15,-0.23)
			for i in range(4):
				box(p+Vector3(-0.57+0.11*i,0.99,-0.19),0.055,0.062,0.47,METAL)
			box(p+Vector3(0.81,0.9,0.5),0.39,0.57,0.23,IRON)
			box(p+Vector3(0.81,0.82,0.65),0.105,0.75,0.074,METAL,Basis(Z,0.63))
		"furniture_07":
			box(p+Y*1.06,w,2.1,0.69,DARK)
			for s: int in [-1,1]:
				for i in range(4):
					box(p+Vector3(s*(i+0.52)*w/8,1.1,0.36),w/8-0.023,1.89,0.064,WOOD.lightened(0.033*(i%3)))
				for h: float in [0.46,1.73]:
					box(p+Vector3(s*w*0.25,h,0.42),w*0.46,0.107,0.085,IRON)
				box(p+Vector3(s*0.143,1.1,0.46),0.087,0.22,0.09,GOLD)
			box(p+Y*2.15,w+0.17,0.14,0.94,HONEY)
		"street_02":
			box(p+Y*0.33,w,0.62,1.06,STONE[style])
			box(p+Y*0.65,w-0.16,0.038,0.9,SEA)
			for s: int in [-1,1]:
				box(p+Y*0.65+Z*s*0.47,w+0.025,0.19,0.145,Color("cbb593"))
				box(p+Y*0.65+X*s*(w/2-0.07),0.16,0.19,0.86,Color("cbb593"))
				box(p+Y*0.672+Z*s*0.21+X*s*0.3,0.53,0.01,0.04,ICE_WATER)
		"street_09":
			drum(p,w*0.38,0.53,HONEY,9,w*0.5)
			for i in range(4):
				drum(p+Y*(0.08+0.14*i),w*(0.414+i*0.033),0.044,WOOD,9)
			for s: int in [-1,1]:
				var sack := p+Vector3(0.21*s,0.5,0.08*s)
				drum(sack,0.234,0.33,Color("dbc38f"),7,0.093)
				drum(sack+Y*0.33,0.094,0.055,DARK,7)
				drum(sack+Y*0.38,0.078,0.093,Color("ffe2aa"),7,0.144)
		"decor_02":
			drum(p+Y*0.96,0.17,0.053,GOLD)
			drum(p+Y*1.01,0.099,0.33,Color("ffefb6"))
			drum(p+Y*1.34,0.064,0.19,LIT,6,0.0)
		"decor_11":
			var jug := p+Y*0.956
			drum(jug,0.16,0.21,HONEY,9,0.235)
			drum(jug+Y*0.21,0.235,0.21,WOOD,9,0.102)
			drum(jug+Y*0.42,0.136,0.072,GOLD)
			drum(jug+Y*0.49,0.106,0.01,DARK)
			for i in range(7):
				var a := PI*i/6
				box(jug+Vector3(0.15+0.19*sin(a),0.265+0.137*cos(a),0),0.107,0.06,0.065,HONEY,Basis(Z,-a))
		_:
			return false
	return true


func _prop(item: Map.Prop) -> void:
	var p := at(item.base.get_center() if item.base.has_area() else item.foot, 0.034)
	var w := item.base.size.x / 16.0
	var group := body
	if item.art == "buildings_05":
		return
	if item.base.has_area():
		contact(p, w+0.31, item.base.size.y/16.0+0.54, body)
	# Paving belongs to the ground. Its width must not enlarge the well's occlusion box.
	if style == SELECTED and item.art == "street_01":
		for i in range(24):
			var axis := Basis(Y,i*TAU/24)
			var color := Color("786864") if i%3 else Color("b8956a")
			box(p+axis.z*1.285-Y*0.018,0.327,0.038,0.29,color,axis)
			box(p+axis.z*1.491-Y*0.018,0.37,0.037,0.104,Color("756558"),axis)
	if item.high or item.art in ["street_04","wood_01","wood_02"]:
		flush(body)
		group = Node3D.new()
		body.add_child(group)
	if style == SELECTED and _supply(p,item.art,w):
		return
	match item.art:
		"wood_01", "wood_02":
			_tree(p)
		"wood_04", "wood_05":
			for i in range(4):
				foliage(p + Vector3((i-1.5)*0.55, 0.5, rng.randf_range(-0.2,0.2)), 0.61, 0.58, shade(LEAF[style]))
		"town_03":
			_stall(p)
		"street_01":
			_well(p,group)
		"street_05":
			for s: int in [-1, 1]:
				box(p + X*s*0.74 + Y, 0.127, 2.1, 0.15, WOOD)
			box(p+Y*1.43, 1.84, 1.08, 0.124, DARK)
			for i in range(3):
				var slip := p+Vector3(0.48*(i-1), 1.44+0.081*(i%2), 0.077)
				box(slip, 0.41, 0.67, 0.025, Color("ffe1a0"))
				for j in range(3):
					box(slip+Vector3(0, 0.15-j*0.105, 0.021), 0.29, 0.033, 0.023, WOOD)
			box(p+Y*2.13, 2.12, 0.16, 0.59, ROOF[style], Basis(X, 0.2))
		"street_04":
			box(p+Y*1.43, 0.135, 2.84, 0.13, DARK)
			box(p+Vector3(0,2.77,0.24), 0.17, 0.16, 0.82, WOOD)
			var center := p+Vector3(0,2.39,0.46)
			if style == SELECTED:
				beam(p+Y*2.08,p+Vector3(0,2.77,0.55),0.075,WOOD)
				drum(center+Y*0.326,0.314,0.163,IRON,4,0.086)
				drum(center-Y*0.442,0.057,0.13,GOLD,6,0.186)
				for s: int in [-1,1]:
					for n: int in [-1,1]:
						box(center+Vector3(s*0.145,0,n*0.14),0.043,0.479,0.043,IRON)
			for n: int in [-1,1]:
				box(center+Y*0.27*n, 0.41, 0.115, 0.42, IRON)
			flush(group)
			box(center, 0.29, 0.45, 0.28, LIT)
			flush(group, true)
			_lamp(center+Z*0.15, 5.2, 2.05, group)
		"street_07","forge_04","street_09","forge_06":
			_barrel(p, w*0.41, 0.76 if item.art != "street_07" else 1.03)
			if item.art == "forge_04":
				_hammer(p+Y*1.17,-0.27)
			if item.art == "forge_06":
				for i in range(9):
					box(p+Vector3(cos(i)*0.41, 0.85, sin(i)*0.31), 0.31, 0.21, 0.3, shade(IRON), Basis(Z, i*0.34))
		"street_08", "storage_01", "street_02":
			_case(p, w, 0.8 if item.art == "storage_01" else 1.03)
			if style == SELECTED and room == Map.MARKET and item.art == "storage_01":
				box(p+Y*0.906,1.23,0.048,0.229,DARK)
				box(p+Y*0.92,1.07,0.042,0.116,IRON)
				box(p+Vector3(0,0.43,0.411),1.05,0.51,0.06,SEA)
				box(p+Vector3(0,0.43,0.46),0.59,0.11,0.08,LIT)
				for s: int in [-1,1]:
					box(p+Vector3(0.16,0.43+0.084*s,0.46),0.36,0.11,0.082,LIT,Basis(Z,-s*0.59))
			if room == Map.STORE and item.art == "storage_01":
				flush(body)
				box(p+Y*1.02, 0.97, 0.27, 0.43, METAL, Basis(Y, 0.23))
				iron = flush(body)
		"wood_08":
			for i in range(4):
				for j in range(4-i):
					box(p+Vector3(0, 0.175+i*0.28, (j-1.5+i*0.5)*0.295), w, 0.26, 0.276, shade(WOOD, 0.3))
		"street_03", "furniture_03", "street_12", "furniture_10":
			_table(p, w, 0.47 if item.art == "street_03" else 0.92)
			if item.art == "street_12":
				box(p+Vector3(0,0.45,0.33), w, 0.88, 0.18, DARK)
				box(p+Vector3(0,0.53,0.46), w-0.2, 0.61, 0.08, WOOD)
		"street_14":
			box(p+Y*1.08, 0.13, 2.16, 0.16, WOOD)
			for n: int in [-1,1]:
				box(p+Vector3(0.22*n, 1.65+0.18*n, 0.1), 1.34, 0.29, 0.16, HONEY)
		"furniture_01":
			box(p+Y*0.13, 2.3, 0.21, 1.07, WOOD)
			box(p+Y*0.31, 2.22, 0.22, 1.02, Color("e6b951"))
			box(p+Vector3(0.35,0.44,0), 1.34, 0.17, 1.11, SEA)
			box(p+Vector3(-0.75,0.47,0), 0.5, 0.14, 0.8, Color("fff0c1"))
			if style == SELECTED:
				for i in range(22):
					var straw := p+Vector3(-1.06+i*0.1,0.32+0.064*cos(i),0.533)
					box(straw,0.37,0.044,0.039,GOLD if i%2 else LIT,Basis(Z,sin(i)*0.36))
				for side: int in [-1,1]:
					box(p+Vector3(0.35+0.51*side,0.532,0),0.053,0.023,1.097,LIT)
					box(p+Vector3(0.35+0.51*side,0.435,0.56),0.053,0.174,0.023,GOLD)
		"street_06":
			_table(p, w, 0.59)
			_case(p+Y*0.66, w, 0.55)
			for side: int in [-1, 1]:
				for i in range(6):
					var spoke := Vector3(cos(i*PI/6), sin(i*PI/6), 0)*0.56
					var pt := p+Vector3(0,0.6,side*0.59)
					beam(pt-spoke, pt+spoke, 0.084, DARK)
					for s: int in [-1,1]:
						box(pt+spoke*s, 0.115, 0.31, 0.16, IRON, Basis(Z,i*PI/6))
		"forge_01":
			_furnace(p,group)
		"forge_02":
			drum(p, 0.49, 0.72, WOOD)
			box(p+Y*0.75, 1.0, 0.16, 0.68, IRON)
			box(p+Y*0.99, 0.59, 0.39, 0.52, IRON)
			box(p+Y*1.24, 1.53, 0.24, 0.63, METAL)
			box(p+Vector3(-0.9,1.25,0), 0.36, 0.19, 0.27, IRON)
			box(p+Vector3(0.19,1.38,0.02), 0.79, 0.09, 0.14, Color("ff7734"), Basis(Y,-0.21))
			drum(p+Y*0.56,0.5,0.09,IRON)
			if style == SELECTED:
				drum(p+Y*0.143,0.51,0.081,IRON)
				for i in range(12):
					var axis := Basis(Y,i*TAU/12)
					box(p+axis.z*0.484+Y*0.359,0.028,0.631,0.036,DARK,axis)
					box(p+axis.z*0.5+Y*0.604,0.057,0.046,0.029,METAL,axis)
				_hammer(p+Vector3(-0.261,1.45,-0.175),0.18)
		"forge_05","furniture_07","furniture_08":
			_rack(p,w)
		"forge_03","forge_07","forge_08":
			_case(p, w, 0.53)
			if item.art == "forge_03":
				_hammer(p+Y*0.68, 0.13)
				for s: int in [-1,1]:
					box(p+Vector3(-0.49,0.66,s*0.03),0.88,0.06,0.07,IRON,Basis(Y,s*0.24))
			else:
				drum(p+Y*0.55,0.51,0.38,WOOD,12,0.63)
				drum(p+Y*0.84,0.64,0.1,IRON,12)
				drum(p+Y*0.94,0.56,0.012,SEA,12)
				box(p+Vector3(0.13,0.96,0.11),0.46,0.013,0.06,Color("7acab4"),Basis(Y,0.3))
		"raw_09":
			box(p+Y*1.1, 0.83, 0.23, 0.41, METAL)
		"decor_11","decor_02":
			drum(p+Y*0.99, 0.17, 0.46, GOLD, 7, 0.085)
	if group != body:
		flush(group)
		for child in group.get_children():
			if child is MeshInstance3D and child.material_override == material:
				obstructions.append(child)
				if item.art in ["wood_01","wood_02"]:
					trees[child as MeshInstance3D] = true


func _scatter() -> void:
	if room == Map.MARKET and not map.land:
		for x in range(14):
			_tree(Vector3(x*2.7-2,0,34.2+rng.randf()))
		box(Vector3(15,-0.23,35), 45,0.42,5.0,LEAF[style].darkened(0.43))
		for i in range(700):
			var p := Vector3(rng.randf_range(0,30), 0.04, rng.randf_range(0,28))
			if p.x > 3.75 and p.x < 26.25 and p.z > 3.3 and p.z < 25.3:
				if i%6 == 0:
					box(p, 0.11, 0.02, 0.055, GOLD, Basis(Y, i))
				continue
			for i2 in range(3):
				var blade := p+X*(i2-1)*0.076
				beam(blade, blade+Vector3((i2-1)*0.095, rng.randf_range(0.15,0.36),0), 0.045, shade(LEAF[style]))
			if i%5 == 0:
				box(p+Y*0.29, 0.116, 0.115, 0.11, LIT if i%3 else CLOTH[style])
		flush(body)
	for origin in flames:
		for i in range(11):
			var size := 0.043 if room == Map.WORK else 0.24
			box(Vector3.ZERO, size, size, size, LIT if room == Map.WORK else Color("aaa1a0"))
			var ember := flush(body, room == Map.WORK)
			ember.set_meta("start", origin)
			embers.append(ember)
