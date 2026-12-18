extends RefCounted
## Low-poly parts in bind pose. Palette sampled from A04 motion_01.openpixel.
const Look := preload("res://scenes/k02/appearance.gd")
const Slot := Look.Slot
const Craft := preload("res://scenes/k02/craft.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const PALETTE := [
	"transparent", "#19192b", "#282837", "#3d4153", "#545a68", "#727d8a", "#a8aeb0", "#100f1c",
	"#211825", "#372331", "#56343a", "#835040", "#b5734b", "#e8a663", "#0d222b", "#163036",
	"#234340", "#42604a", "#7a8649", "#aca34e", "#121c30", "#21304a", "#334860", "#506b87",
	"#7694ae", "#a7bec9", "#302936", "#4a4145", "#655557", "#917260", "#b4936c", "#e5c697",
	"#993b24", "#c35621", "#eb7a25", "#ffab3f", "#ffdb72", "#fff3c0", "#401525", "#792232",
	"#ae3032", "#dc4830", "#f8763c", "#ffaa58", "#152736", "#193c4b", "#2c5b66", "#52868b",
	"#82b6bb", "#b0d5ce", "#612b2c", "#93422f", "#ba643a", "#e38a50", "#f6b271", "#ffdda0",
	"#ece4ce", "#d83429"
]
var g := Craft.new()
var pivot := Vector3.ZERO
var rot := Basis.IDENTITY
var look: Look
var skin: Color
var cloth: Color
var boots: Color
var trim: Color
var mantle: Color


func _init(outfit: Look) -> void:
	look = outfit
	skin = [_ink(54,0.91),_ink(53,0.91),_ink(11,0.93)][look.parts[Slot.SKIN]]
	cloth = [_ink(31),_ink(22,1.14),_ink(16,1.14),_ink(11),_ink(4)][look.parts[Slot.TUNIC]]
	trim = [_ink(29),_ink(24),_ink(18),_ink(13),_ink(6)][look.parts[Slot.TUNIC]]
	boots = [_ink(10),_ink(27,0.68),_ink(11)][look.parts[Slot.SHOES]]
	mantle = [_ink(17),_ink(39),_ink(17),_ink(21)][look.parts[Slot.CLOAK]]


func _mount(parent: Node3D, origin: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var part := g.flush(parent)
	part.position = -origin
	# Layer 2 receives the K02.3 fill light, normal scene lighting stays on layer 1.
	part.set_layer_mask_value(2,true)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	pivot = Vector3.ZERO
	rot = Basis.IDENTITY
	return part


func _ink(index: int, gain: float = 1.0) -> Color:
	var c := Color(PALETTE[index])
	return Color(c.r*gain,c.g*gain,c.b*gain)


func _pos(p: Vector3) -> Vector3:
	return pivot + rot * p


# Sections from feet to crown. The first point on each ring faces the camera side of the model.
func _profile(rows: Array, col: Color, n: int = 10, phase: float = 0.5, folds: float = 0.0) -> void:
	var prev: Array[Vector3] = []
	for row: Array in rows:
		var points: Array[Vector3] = []
		for i in range(n):
			var a := (i+phase)*TAU/n
			var wave := 1.0 + folds*cos(i*PI)
			var p := Vector3(row[3]+row[1]*sin(a)*wave, row[0], row[4]+row[2]*cos(a)*wave)
			if row.size() > 5:
				p.y += row[5]*cos(a)
			if row.size() > 6:
				p.y += row[6]*sin(a)
			points.append(_pos(p))
		for i in range(n):
			var j := (i+1)%n
			if not prev.is_empty():
				var normal := (prev[j]-prev[i]).cross(points[i]-prev[i]).normalized()
				g.quad(prev[i],prev[j],points[j],points[i],normal,col,0.89)
			else:
				g.tri(_pos(Vector3(row[3],row[0],row[4])),points[j],points[i],col)
			if row == rows.back():
				g.tri(_pos(Vector3(row[3],row[0],row[4])),points[i],points[j],col)
		prev = points


func _ball(p: Vector3, size: Vector3, c: Color, n: int = 9) -> void:
	var rings := []
	for i in range(6):
		var angle := (i/5.0-0.5)*2.87
		rings.append([p.y+sin(angle)*size.y,size.x*cos(angle),size.z*cos(angle),p.x,p.z])
	_profile(rings,c,n)


func _box(p: Vector3,w: float,h: float,d: float,c: Color,turn: Basis=Basis.IDENTITY) -> void:
	g.box(_pos(p),w,h,d,c,rot*turn)


func _strap(a: Vector3,b: Vector3,w: float,c: Color,d: float) -> void:
	g.beam(_pos(a),_pos(b),w,c,d)


func head(parent: Node3D) -> void:
	var hood := look.hooded()
	var cut := look.parts[Slot.HAIR]
	var lock: Color = [_ink(10),_ink(2),_ink(12,1.23),_ink(5)][look.parts[Slot.COLOR]]
	var hair := lock.darkened(0.26)
	var dark := _ink(8)
	var k := 0.86 if hood else 1.0
	pivot = Vector3(0,1.79,0.032)
	rot = Basis(Y,0.03)*Basis(X,-0.23)*Basis.IDENTITY.scaled(Vector3.ONE*k)
	_profile([[-0.264,0.088,0.104,0,0.077],[-0.224,0.172,0.179,0,0.046],[-0.103,0.227,0.222,0,0.033],[0.061,0.232,0.236,0,0.005],[0.19,0.192,0.2,0,-0.017],[0.231,0.126,0.132,0,-0.014]],skin,12)
	for s: int in [-1,1]:
		_ball(Vector3(s*0.226,-0.063,0.007),Vector3(0.048,0.073,0.043),skin,7)
		_ball(Vector3(s*0.099,-0.048,0.236),Vector3(0.024,0.038,0.018),dark,7)
		_box(Vector3(s*0.1,0.024,0.237),0.105,0.025,0.023,hair,Basis(Y,s*0.45)*Basis(Z,s*0.11))
		_ball(Vector3(s*0.098-0.006,-0.03,0.252),Vector3(0.008,0.009,0.006),_ink(56),5)
	_profile([[-0.129,0.03,0.021,0,0.249],[-0.098,0.039,0.031,0,0.257],[-0.031,0.014,0.012,0,0.24]],skin.darkened(0.14),6)
	_box(Vector3(0,-0.177,0.246),0.072,0.012,0.01,_ink(51))
	if cut != 3:
		_ball(Vector3(0,0.099,-0.059),Vector3(0.265,0.181 if hood else 0.217,0.203 if hood else 0.232),hair)
		for s: int in [-1,1]:
			_profile([[-0.146,0.017,0.019,s*0.215,0.102],[-0.017,0.042,0.071,s*0.219,0.136],[0.133,0.066,0.112,s*0.19,0.093]],hair,6)
			_ball(Vector3(s*0.195,0.101,0.082),Vector3(0.077,0.121,0.118),hair,7)
		for i in range(6 if cut == 0 else 0):
			var x := (i-2.5)*0.073
			var offset := 0.24-absf(x)*0.35
			var low: float = [0.026,0.061,0.075,0.02,0.07,0.055][i]
			_profile([[low,0.009,0.012,x-0.048,offset+0.035],[0.14,0.074,0.06,x,offset],[0.217,0.066,0.072,x+0.033,offset-0.062]],hair if i%2 else lock,6)
	if cut == 1 and not hood:
		_profile([[0.092,0.25,0.246,0,0,0.025],[0.197,0.25,0.234,0,-0.012],[0.264,0.16,0.174,0,-0.038],[0.292,0.084,0.084,0,-0.042]],lock,10)
	elif cut == 2 and not hood:
		_ball(Vector3(0,0.118,-0.031),Vector3(0.279,0.19,0.269),hair)
		_ball(Vector3(0,0.19,-0.247),Vector3(0.123,0.118,0.128),_ink(35))
		_profile([[-0.323,0.057,0.052,0,-0.364],[-0.184,0.089,0.084,0,-0.362],[0.052,0.145,0.137,0,-0.346],[0.223,0.115,0.125,0,-0.319]],lock)
		_profile([[-0.258,0.081,0.08,0,-0.362],[-0.217,0.093,0.09,0,-0.362]],_ink(35))
	elif cut == 0 and not hood:
		_profile([[0.111,0.269,0.259,0,0],[0.217,0.254,0.24,0.012,-0.009],[0.284,0.17,0.18,0.029,-0.026],[0.32,0.084,0.091,0.073,-0.05]],lock.darkened(0.07),10)
		for j in range(9):
			var a := (j-4)*0.67
			var mid := Vector3(sin(a),0,cos(a))
			var tip := mid*0.256 + Vector3(-0.034,0.183+cos(j*4.31)*0.042,-0.042)
			_profile([[tip.y,0.057,0.064,tip.x,tip.z],[0.245,0.1,0.105,mid.x*0.19,mid.z*0.19-0.027],[0.32+0.024*cos(j*2.7),0.017,0.022,mid.x*0.126+0.058,mid.z*0.124-0.045]],lock.darkened(0.2-0.1*(j%3)),6)
	if hood:
		var c := mantle
		# Open hood, from the hem around the face over the crown to the folded nape.
		var old: Array[Vector3] = []
		for row: Array in [[0.295,0.313,0.345,-0.015,0.09],[0.259,0.342,0.379,-0.008,0.091],[0.058,0.396,0.395,-0.021,0.05],[-0.176,0.372,0.395,-0.052,0.0],[-0.34,0.24,0.287,-0.032,0],[-0.443,0.078,0.19,-0.038,0]]:
			var ring: Array[Vector3] = []
			for j in range(15):
				var a := -2.57 + j*5.14/14
				var x: float = sin(a)*row[1]
				var y: float = cos(a)*row[2]+row[3]
				var z: float = row[0]+y*0.38 + row[4]*cos(2*a)
				ring.append(_pos(Vector3(x,y,z)))
			for j in range(14):
				if old.is_empty():
					g.beam(ring[j],ring[j+1],0.033,mantle.lightened(0.14),0.031)
				else:
					for s: int in [0,1]:
						var u := j+s
						var v := j+1-s
						var normal := (old[v]-old[u]).cross(ring[u]-old[u]).normalized()
						g.quad(old[u],old[v],ring[v],ring[u],normal,c)
			old=ring
		for j in range(13):
			g.tri(old[0],old[j+1],old[j+2],c)
	_mount(parent,Vector3(0,1.79,0.032))


# Limb meshes use local -Y as the axis from the joint to its child.
func leg(thigh: Node3D, calf: Node3D, foot: Node3D) -> void:
	var pants: Color = [_ink(27),_ink(11,0.73),_ink(21)][look.parts[Slot.LEGS]]
	_profile([[-0.455,0.104,0.106,0,0],[-0.374,0.127,0.127,0,0],[-0.17,0.14,0.158,0,0],[0.033,0.136,0.142,0,0]],pants)
	_mount(thigh)
	_profile([[-0.419,0.096,0.113,0,0],[-0.273,0.109,0.122,0,0],[-0.103,0.129,0.132,0,0]],boots)
	_profile([[-0.172,0.131,0.14,0,0],[-0.087,0.137,0.147,0,0,0.022]],boots.lightened(0.08))
	_profile([[-0.122,0.116,0.125,0,0],[-0.016,0.126,0.127,0,0.013],[0.061,0.108,0.111,0,0]],pants)
	if look.parts[Slot.SHOES] == 2:
		for i in range(3):
			var base := -0.31+i*0.074
			_profile([[base,0.135,0.141,0,0,0.023],[base+0.052,0.14,0.146,0,0,0.021]],_ink(30))
	_mount(calf)
	_profile([[-0.129,0.119,0.205,0,0.062],[-0.074,0.124,0.21,0,0.062],[0.007,0.112,0.181,0,0.042,-0.027],[0.048,0.103,0.115,0,0]],boots,9)
	_profile([[-0.13,0.124,0.209,0,0.062],[-0.09,0.129,0.212,0,0.062]],_ink(8),9)
	_mount(foot)


func arm(upper: Node3D, fore: Node3D) -> void:
	var sleeve := _ink(31) if look.parts[Slot.TUNIC] < 2 else cloth
	_profile([[-0.333,0.077,0.082,0,0],[-0.234,0.099,0.108,0,0],[-0.1,0.101,0.114,0,0]],sleeve,8)
	_profile([[-0.19,0.119,0.124,0,0],[-0.038,0.134,0.145,0,0],[0.067,0.098,0.116,0,0],[0.084,0.063,0.081,0,0]],cloth,8)
	if look.parts[Slot.TUNIC] >= 3:
		_profile([[-0.135,0.155,0.167,0,0],[-0.022,0.155,0.17,0,0],[0.092,0.089,0.123,0,0]],trim,8)
	_mount(upper)
	_profile([[-0.232,0.06,0.075,0,0],[-0.13,0.084,0.092,0,0],[-0.005,0.092,0.092,0,0],[0.052,0.067,0.07,0,0]],sleeve,8)
	_profile([[-0.219,0.073,0.084,0,0],[-0.111,0.096,0.099,0,0]],_ink(11),8)
	var glove := _ink(10) if look.parts[Slot.TUNIC] >= 2 else skin
	_ball(Vector3(0,-0.268,0),Vector3(0.079,0.094,0.077),glove,8)
	_ball(Vector3(0,-0.239,0.053),Vector3(0.044,0.047,0.04),glove,6)
	_mount(fore)


func _apron() -> void:
	for s: int in [-1,1]:
		# Crossed leather straps and copper fasteners make the smith readable from behind.
		_strap(Vector3(s*0.142,1.505,-0.146),Vector3(-s*0.172,1.055,-0.194),0.055,_ink(10),0.045)
		_strap(Vector3(s*0.142,1.505,-0.146),Vector3(s*0.143,1.505,0.11),0.056,_ink(11),0.058)
		_box(Vector3(-s*0.17,1.068,-0.219),0.047,0.05,0.034,_ink(35))
		_strap(Vector3(s*0.143,1.505,0.11),Vector3(s*0.119,1.306,0.239),0.049,_ink(10),0.036)
		_box(Vector3(s*0.124,1.317,0.251),0.037,0.034,0.028,_ink(35))
	_box(Vector3(0,1.269,-0.225),0.077,0.077,0.04,_ink(13),Basis(Z,PI/4))
	_box(Vector3(0,1.162,0.217),0.358,0.345,0.049,_ink(11))
	_box(Vector3(0,0.907,0.302),0.499,0.366,0.055,_ink(10),Basis(X,-0.36))
	_box(Vector3(0,0.904,0.341),0.338,0.152,0.033,_ink(11),Basis(X,-0.36))
	_box(Vector3(-0.087,1.037,0.327),0.071,0.183,0.047,_ink(12),Basis(X,-0.28))
	_box(Vector3(-0.087,1.145,0.295),0.211,0.087,0.076,_ink(4))


func torso(parent: Node3D) -> void:
	var gear := look.parts[Slot.GEAR]
	var cape := look.parts[Slot.CLOAK] > 0
	var belt := _ink(11)
	_profile([[1.419,0.122,0.117,0,0],[1.658,0.117,0.111,0,0.032]],skin)
	_profile([[0.79,0.356,0.28,0,0.02,0.021,0.02],[0.917,0.301,0.229,0,0.005],[1.026,0.245,0.175,0,0],[1.191,0.254,0.186,0,0],[1.366,0.296,0.203,0,0],[1.46,0.27,0.178,0,0],[1.545,0.128,0.14,0,0]],cloth,16,0,0.033)
	_profile([[0.783,0.362,0.288,0,0.02,0.021,0.02],[0.814,0.351,0.278,0,0.02,0.021,0.02]],trim,16,0,0.033)
	_profile([[0.964,0.27,0.204,0,0,0,-0.027],[1.067,0.269,0.201,0,0,0,-0.027]],boots)
	_box(Vector3(0,1.018,0.205),0.127,0.086,0.024,_ink(35))
	_box(Vector3(0,1.018,0.222),0.073,0.045,0.014,belt)
	if look.parts[Slot.TUNIC] == 3:
		for i in range(3):
			var y := 1.16+i*0.093
			for s: int in [-1,1]:
				_strap(Vector3(s*0.057,y,0.2),Vector3(-s*0.057,y+0.07,0.209),0.018,trim,0.025)
	if look.parts[Slot.TUNIC] == 4:
		for i in range(4):
			for j in range(-4,5):
				var x := j*0.045+0.011*(-1 if i%2 else 1)
				var z := (0.181+i*0.004)*sqrt(1.0-pow(x/0.258,2))
				_box(Vector3(x,1.112+i*0.05,z),0.032,0.026,0.026,_ink(5),Basis(Z,PI/4))
	if gear in [1,2]:
		_strap(Vector3(-0.233,1.492,0.145),Vector3(0,1.249,0.217),0.071,belt,0.033)
		_strap(Vector3(0,1.249,0.217),Vector3(0.208,1.04,0.166),0.071,belt,0.033)
		_strap(Vector3(-0.218,1.49,-0.149),Vector3(0.215,1.05,-0.182),0.067,belt,0.042)
		pivot=Vector3(0.227,0.934,0.204)
		rot=Basis(Y,0.52)*Basis(Z,-0.09)
		_box(Vector3.ZERO,0.217,0.206,0.124,belt)
		_box(Vector3(0,0.043,0.06),0.224,0.092,0.045,_ink(12))
		_box(Vector3(0,-0.014,0.088),0.035,0.041,0.017,_ink(35))
		pivot=Vector3.ZERO
		rot=Basis.IDENTITY
	elif gear == 3:
		_apron()
	if gear == 2:
		var bag := Vector3(0,1.255,-0.305 if cape else -0.216)
		_box(bag,0.51,0.526,0.258,belt)
		_box(bag+Vector3(0,0.132,-0.137),0.527,0.221,0.06,_ink(12))
		for s: int in [-1,1]:
			_box(bag+Vector3(s*0.14,0,-0.166),0.046,0.51,0.039,boots)
			_box(bag+Vector3(s*0.14,-0.036,-0.194),0.071,0.063,0.022,_ink(35))
	_mount(parent,Vector3(0,0.88,0))
	if cape:
		_profile([[0.635,0.449,0.116,0,-0.348,0,0.076],[0.96,0.388,0.148,0,-0.241],[1.32,0.371,0.175,0,-0.16],[1.484,0.243,0.121,0,-0.115]],mantle,16,0,0.079)
		_profile([[1.307,0.45,0.278,0,0,0.026,0.054],[1.465,0.38,0.261,0,-0.013],[1.607,0.243,0.222,0,-0.019]],mantle.lightened(0.06),12)
		_ball(Vector3(-0.201,1.354,0.259),Vector3(0.058,0.062,0.028),_ink(35),8)
	if look.parts[Slot.SCARF] == 0:
		if cape:
			_mount(parent,Vector3(0,0.88,0))
		return
	var scarf: Color = [_ink(40),_ink(40),_ink(34),_ink(46)][look.parts[Slot.SCARF]]
	_profile([[1.361 if not cape else 1.423,0.24,0.254,0,0,-0.051,0.043],[1.488,0.296,0.277,0,0,0.018],[1.591,0.233,0.237,0,-0.012,-0.022]],scarf,11)
	_profile([[1.465,0.296,0.291,0,0,0,-0.042],[1.557,0.281,0.265,0,0,0,-0.042]],scarf.lightened(0.14),11)
	if not cape:
		_profile([[1.074,0.081,0.033,-0.19,0.213,0,0.061],[1.215,0.09,0.046,-0.172,0.213],[1.493,0.081,0.042,-0.105,0.256]],scarf,7)
	_mount(parent,Vector3(0,0.88,0))


func iron(parent: Node3D) -> MeshInstance3D:
	_profile([[-0.099,0.413,0.182,0,0],[-0.073,0.426,0.194,0,0],[0.07,0.364,0.151,0,0],[0.104,0.346,0.143,0,0]],_ink(5),8)
	_box(Vector3(0,0.104,0),0.163,0.009,0.081,_ink(4))
	return _mount(parent)
