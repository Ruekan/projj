extends "res://scenes/city_scenery.gd"
## Fachwerk, Giebel und steinerne Großbauten für die getrennte F6-Ansicht.
const Layout := preload("res://rules/tour_frontages.gd")
const UP := Vector3.UP
const TIMBER := Color("50362b80")
const OAK := Color("79523280")
const CHAR := Color("302422")
const ASHLAR := Color("9485774d")
const IRON := Color("38363a")
const GLASS := Color("34404c99")
const FIRE := Color("ffbf64b3")
const LINEN := Color("e4cda3")
const MADDER := Color("8c3430")
const WOAD := Color("365969")
const MOSS := Color("647041")
const BRASS := Color("bd8c43")
var layout: Layout
var nearby: Dictionary[Vector2i,Array] = {}
var lamps := PackedVector3Array()
var hearths := PackedVector3Array()


func _init(front: Layout) -> void:
	layout = front


func _panel(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tone: Color) -> void:
	m.uv.resize(m.vertices.size())
	var w := a.distance_to(b)
	var h := a.distance_to(d)
	m.uv.append(Vector2.ZERO)
	m.uv.append(Vector2(w,0))
	m.uv.append(Vector2(w,h))
	m.uv.append(Vector2(0,h))
	m.face(a,b,c,d,tone)


func _plank(a: Vector3,b: Vector3,h: float,tone: Color) -> void:
	_panel(a,b,b+UP*h,a+UP*h,tone)


func _spar(a: Vector3,b: Vector3,n: Vector3,size := 0.13,tint := TIMBER) -> void:
	var right := (b-a).cross(n).normalized()*size*0.5
	_panel(a-right,b-right,b+right,a+right,tint)


func _post(p: Vector3,r: float,h: float,color := OAK) -> void:
	m.box(p,r,r,h,color)


func _lantern(p: Vector3,wall: bool = true) -> void:
	m.box(p,0.27,0.26,0.09,IRON)
	m.box(p+UP*0.09,0.21,0.21,0.33,FIRE)
	m.spire(p+UP*0.42,0.23,0.18,IRON)
	if wall:
		m.box(p+UP*0.60,0.05,0.05,0.18,IRON)
	lamps.append(p+UP*0.15)


func _glass(p: Vector3,s: Vector3,n: Vector3,lit: bool,shutters: bool,stone: bool) -> void:
	var edge := s*0.47
	m.band(p-edge,p+edge,1.22,CHAR)
	var glass := p+n*0.018+UP*0.09
	m.band(glass-s*0.37,glass+s*0.37,1.02,FIRE if lit else GLASS)
	_spar(glass+n*0.016,glass+UP+n*0.016,n,0.067,CHAR)
	m.band(glass-s*0.37+n*0.02+UP*0.65,glass+s*0.37+n*0.02+UP*0.65,0.057,CHAR)
	if stone:
		m.triangle(p-edge+UP*1.21,p+edge+UP*1.21,p+UP*1.59,CHAR)
		m.triangle(glass-s*0.36+UP,glass+s*0.36+UP,glass+UP*1.32,FIRE if lit else GLASS)
	if shutters:
		for j: int in [-1,1]:
			var a := p+edge*j
			var b := a+s*0.4*j+n*0.14
			_plank(a,b,1.2,OAK)
			m.band(a+UP*0.92+n*0.017,b+UP*0.92+n*0.017,0.075,IRON)
			m.band(a+UP*0.18+n*0.017,b+UP*0.18+n*0.017,0.075,IRON)
	var sill := p+n*0.08-UP*0.11
	_plank(sill-s*0.58,sill+s*0.58,0.13,ASHLAR if stone else TIMBER)
	m.face(sill-s*0.58+UP*0.13,sill+s*0.58+UP*0.13,sill+s*0.58+UP*0.13-n*0.27,sill-s*0.58+UP*0.13-n*0.27,OAK)


func _portal(door: Atlas.Door,grand: bool,lit: bool) -> void:
	var n := Vector3(door.normal.x,0,door.normal.y)
	var s := n.cross(UP)
	var at := _at(door.at,0.06)+n*0.13
	if door.kind=="Fenster":
		_glass(at+UP*0.98,s,n,true,true,false)
		return
	if door.kind=="Balkon":
		at += UP*2.85
		var ledge := at+n*0.84
		m.rail(ledge-s*1.74,ledge+s*1.74,1.95,0.19,OAK)
		m.rail(ledge-s*1.74+UP+n*0.94,ledge+s*1.74+UP+n*0.94,0.16,0.12,TIMBER)
		for j in range(-4,5):
			_post(ledge+s*j*0.42+n*0.94,0.13,1.0,TIMBER)
	var frame := ASHLAR if grand else TIMBER
	m.band(at-s*0.92,at+s*0.92,2.38,CHAR)
	for i in range(7):
		var a := at+s*(i-3.5)*0.209+n*0.015
		_plank(a,a+s*0.198,2.16,OAK.darkened((i*3%5)*0.06))
	for j: int in [-1,1]:
		var post := at+s*0.85*j
		m.rail(post-s*0.11,post+s*0.11,0.4,2.42,frame)
		var bar := at+n*0.055+UP*(1.16+j*0.68)
		m.band(bar-s*0.73,bar+s*0.31,0.091,IRON)
	m.rail(at-s+UP*2.26,at+s+UP*2.26,0.48,0.21,frame)
	m.rail(at-s+n*0.25,at+s+n*0.25,0.70,0.11,ASHLAR)
	m.box(at+n*0.11+UP*1.10+s*0.48,0.12,0.12,0.15,BRASS)
	if grand:
		for i in range(9):
			var a := at+UP*2.43
			var l := s*cos(i*PI/9)+UP*sin(i*PI/9)*0.73
			var r := s*cos((i+1)*PI/9)+UP*sin((i+1)*PI/9)*0.73
			m.triangle(a,a+l*0.93,a+r*0.93,CHAR)
			m.face(a+l*0.91,a+r*0.91,a+r*1.14,a+l*1.14,ASHLAR.lightened(i%2*0.15))
	else:
		var head := at+UP*2.78
		var lip := head+n*1.15-UP*0.37
		_panel(lip-s*1.27,lip+s*1.27,head+s*1.27,head-s*1.27,Color("52433733"))
		m.rail(lip-s*1.29-UP*0.10,lip+s*1.29-UP*0.10,0.16,0.12,TIMBER)
		for j: int in [-1,1]:
			var a := at+s*j+UP*1.78
			_spar(a,lip+s*j,s,0.15)
	if lit:
		var hook := at+s*1.18+UP*2.12
		m.rail(hook,hook+n*0.6,0.11,0.1,IRON)
		_lantern(hook+n*0.48-UP*0.72)


func _roof(h: Atlas.Building,eaves: PackedVector3Array,tint: Color,slate: Color,num: int,stone: bool) -> void:
	var span := eaves[0].distance_to(eaves[1])
	var pitch := clampf(span*(0.30+0.041*(num%5)),2.55,7.6)
	var left := eaves[0].lerp(eaves[1],0.5)+UP*pitch
	var right := eaves[3].lerp(eaves[2],0.5)+UP*(pitch+0.04*(num%6))
	for end in range(2):
		var p := eaves[0 if end==0 else 2]
		var q := eaves[1 if end==0 else 3]
		var peak := left if end==0 else right
		var n := Vector3(p.x+q.x-2*h.centre.x,0,p.z+q.z-2*h.centre.y).normalized()
		var s := p.direction_to(q)
		m.triangle(p,q,peak,tint.darkened(0.08))
		_spar(p+n*0.05,peak+n*0.05,n,0.29)
		_spar(q+n*0.05,peak+n*0.05,n,0.29)
		_spar(p+n*0.04,q+n*0.04,n,0.25)
		var mid := p.lerp(q,0.5)+n*0.057
		if num in [21,110,158,173,174]:
			continue
		for i in range(-2,3):
			var a := mid+s*(i*span*0.145)
			_spar(a,a+UP*pitch*(1.0-absf(i)*0.29),n,0.16)
		_spar(p.lerp(peak,0.46)+n*0.062,q.lerp(peak,0.46)+n*0.062,n,0.16)
		if pitch>3.1 and num not in [21,110,158,174]:
			_glass(mid+UP*0.39+n*0.06,s,n,num%4==end,false,stone)
		if h.district=="handel" and end==0:
			var lever := peak-UP*0.86
			m.rail(lever,lever+n*3.0,0.26,0.24,TIMBER)
			_spar(lever-UP*1.85,lever+n*2.39,s,0.19)
			_spar(lever+n*2.85,lever+n*2.85-UP*3.6,s,0.055,CHAR)
			m.box(lever+n*2.85-UP*4.22,0.81,0.88,0.65,OAK)
	for i in range(2):
		var a := eaves[0 if i==0 else 1]
		var b := eaves[3 if i==0 else 2]
		var run := a.direction_to(b)
		var over := Vector3(a.x-left.x,0,a.z-left.z).normalized()*0.39
		var lip := over-UP*0.25
		_panel(a+lip-run*0.21,b+lip+run*0.21,right+run*0.21,left-run*0.21,slate.darkened(0.075*i))
		m.rail(a+lip-UP*0.12,b+lip-UP*0.12,0.21,0.16,CHAR)
		for j in range(1,4):
			if (num+j+i)%3==0 or a.distance_to(b)<9.0:
				continue
			var p := a.lerp(b,0.242*j).lerp(left.lerp(right,0.242*j),0.18)
			var n := over.normalized()
			m.triangle(p-run*0.77,p+run*0.77,p+UP*1.56,TIMBER)
			m.band(p-run*0.33+n*0.035,p+run*0.33+n*0.035,0.64,FIRE if num%5==j else GLASS)
			for k: int in [-1,1]:
				var side := run*k*0.84
				_panel(p+side+n*0.11,p+side-n*1.95,p+UP*1.59-n*1.95,p+UP*1.59+n*0.11,slate.darkened(0.31))
	m.rail(left-run_axis(left,right),right+run_axis(left,right),0.27,0.17,slate.darkened(0.22))
	var stack := left.lerp(right,0.19+0.084*(num%7))+UP*0.74
	m.box(stack-UP*2.4,0.8,0.97,2.56,ASHLAR.darkened(0.2))
	m.box(stack,0.95,1.12,0.19,CHAR)
	m.box(stack+UP*0.18,0.74,0.84,0.23,ASHLAR)
	if num%3==1 or h.district=="handwerk":
		hearths.append(stack+UP*0.39)


func run_axis(a: Vector3,b: Vector3) -> Vector3:
	return a.direction_to(b)*0.29


func _house(h: Atlas.Building) -> void:
	_use(h.centre)
	var begin := m.vertices.size()
	for key in Atlas.cells(h.shape,42):
		if not nearby.has(key):
			nearby[key] = []
		nearby[key].append(h)
	var num := h.id.right(3).to_int()
	var church := num in [21,110,174]
	var stone := h.district in ["burg","amt"] or church
	var poor := h.district=="arm"
	var posh := h.district=="reich"
	var tint: Color = [Color("ceb589"),Color("c9b392"),Color("bb8d6a"),Color("e1caaa"),Color("bfaa87")][num%5]
	if poor:
		tint = tint.darkened(0.2).lerp(Color("877459"),0.36)
	if posh:
		tint = tint.lightened(0.1)
	tint.a = 0.4
	if stone:
		tint = ASHLAR.lightened(0.17 if church else 0.055*(num%3))
	var slate: Color = [Color("864733"),Color("934a34"),Color("633d32"),Color("4a5058")][num%4]
	if stone or posh:
		slate = Color("3b475a").lightened(0.026*(num%3))
	if poor:
		slate = Color("69513a") if num%3!=0 else Color("484039")
	slate.a = 0.2
	var base := _at(h.centre)
	var top := base.y+h.floors*2.87+0.16*(num%4)+(1.9 if church else 0.0)
	var eaves := PackedVector3Array()
	for point in h.shape:
		var v := h.centre.lerp(point,1.0 if stone else 1.064)
		eaves.append(Vector3(v.x,top,v.y))
	for i in range(4):
		var a := _at(h.shape[i-1],-0.31)
		var b := _at(h.shape[i],-0.31)
		var n := Vector3(b.x-a.x,0,b.z-a.z).cross(UP).normalized()
		if n.dot(a-base)<0:
			n *= -1
		var fl := top-h.floors*2.87
		var start := Vector3(a.x,fl,a.z)
		var end := Vector3(b.x,fl,b.z)
		var wall := start.direction_to(end)
		var width := start.distance_to(end)
		var slots := maxi(2,floori(width/(3.1 if stone else 2.52)))
		var socle_a := start+UP*0.66
		var socle_b := end+UP*0.66
		m.face(a-UP*0.45,b-UP*0.45,socle_b,socle_a,ASHLAR.darkened(0.27))
		for storey in range(h.floors):
			var u := start+UP*(2.87*storey)
			var v := end+UP*(2.87*storey)
			var jettied := storey>0 and not stone
			if jettied:
				u = eaves[i-1]-UP*(h.floors-storey)*2.87
				v = eaves[i]-UP*(h.floors-storey)*2.87
			if storey==1 and jettied:
				m.face(u,v,end+UP*2.87,start+UP*2.87,CHAR)
			var low := 0.65 if storey==0 else 0.0
			_plank(u+UP*low,v+UP*low,2.87-low,tint.darkened(0.06*posmod(i+num,3)))
			_plank(u+n*0.022+UP*2.64,v+n*0.022+UP*2.64,0.23,ASHLAR.darkened(0.3) if stone else TIMBER)
			for j in range(slots):
				var mid := u.lerp(v,(j+0.5)/slots)
				var edge := u.lerp(v,float(j)/slots)+n*0.042
				if not stone:
					_spar(edge,edge+UP*2.7,n,0.18)
					if storey>0:
						m.rail(edge-n*0.52-UP*0.11,edge+n*0.19-UP*0.11,0.18,0.21,TIMBER)
						_spar(edge+UP*0.04,edge+UP*0.88+wall*0.88,n,0.13)
						_spar(edge+UP*0.04,edge+UP*0.88-wall*0.88,n,0.13)
				if storey==0 and absf((j+0.5)/slots-0.5)*width<1.6:
					continue
				_glass(mid+n*0.081+UP*(0.94 if not stone else 0.79),wall,n,
					posmod(7*j+num+storey*3+i,5)<2,not stone and (j+num+i)%3==0,stone)
			if not stone:
				_plank(u+n*0.035+UP*0.84,v+n*0.035+UP*0.84,0.105,TIMBER)
				_spar(v+n*0.03,v+n*0.03+UP*2.8,n,0.19)
				_spar(u+n*0.05+UP*1.52,u+n*0.05+wall*1.02+UP*2.69,n,0.18)
				_spar(v+n*0.05+UP*1.52,v+n*0.05-wall*1.02+UP*2.69,n,0.18)
			else:
				_plank(u+n*0.07,u+wall*0.44+n*0.07,2.86,ASHLAR.lightened(0.23))
		if h.floors==1 and not stone:
			m.face(eaves[i-1],eaves[i],v_at(end,top),v_at(start,top),TIMBER)
	_roof(h,eaves,tint,slate,num,stone)
	if church or num in [158,172,173,176,179]:
		var front := h.doors[0].at
		var point := h.centre.lerp(front,0.56 if num in [110,158,173] else 0.1)
		var belfry := Vector3(point.x,base.y,point.y)
		_belfry(belfry,top-base.y+8.87,church,num)
	if church or num in [158,173]:
		_front(h,top,num,slate)
	for door in h.doors:
		_portal(door,stone or posh,door.kind=="Haustür" or num%2==1)
	_features(h)
	m.slice.resize(m.vertices.size())
	for i in range(begin,m.vertices.size()):
		m.slice[i] = Vector2(num,base.y+1.06)
	var cap := PackedVector3Array()
	for point in h.shape:
		cap.append(Vector3(point.x,base.y+1.056,point.y))
	var first := m.vertices.size()
	_panel(cap[0],cap[1],cap[2],cap[3],Color("5d4637f5"))
	for i in range(4):
		var a := cap[i-1]
		var b := cap[i]
		m.rail(a-UP*0.29,b-UP*0.29,0.43,0.47,ASHLAR)
		if i<2:
			var j := (i+2)%4
			var start := a.lerp(b,0.4)
			var end := cap[j].lerp(cap[j-1],0.4)
			m.rail(start,end,0.22,0.15,TIMBER)
	for i in range(first,m.vertices.size()):
		m.slice.append(Vector2(-num,base.y+1.06))


func _features(_h: Atlas.Building) -> void:
	pass


func v_at(p: Vector3,h: float) -> Vector3:
	return Vector3(p.x,h,p.z)


func _belfry(p: Vector3,h: float,church: bool,num: int) -> void:
	m.box(p,4.7,4.7,h,ASHLAR)
	m.box(p+UP*h,5.1,5.1,0.47,ASHLAR.lightened(0.2))
	for j in range(4):
		var n := Vector3.RIGHT.rotated(UP,j*PI/2)
		var s := n.cross(UP)
		for k: int in [-1,1]:
			var u := p+n*2.37+s*k*0.71+UP*(h-2.67)
			m.band(u-s*0.44,u+s*0.44,2.02,CHAR)
			m.triangle(u-s*0.44+UP*2,u+s*0.44+UP*2,u+UP*2.56,CHAR)
		if not church:
			var a := p+UP*h+s*2.2+n*2.3
			m.spire(a,0.76,3.55,SLATE)
	var height := 7.5 if church else 5.5
	var top := p+UP*(h+height+0.45)
	m.spire(p+UP*(h+0.45),3.72,height,SLATE.darkened(0.25))
	_post(top,0.16,2.36,BRASS)
	if church:
		m.rail(top+UP*1.67-Vector3.RIGHT*0.72,top+UP*1.67+Vector3.RIGHT*0.72,0.14,0.17,BRASS)
	else:
		m.triangle(top+UP*2.35,top+UP*0.78,top+Vector3(3.55,1.73,0.42),MADDER if num!=158 else WOAD)


# Steinmetzarbeiten an Kirche, Rathaus und Herrschaftssitz.
func _rose(p: Vector3,s: Vector3,n: Vector3,r: float,dial: bool) -> void:
	var rim := ASHLAR.lightened(0.36)
	for j in range(24):
		var a := s.rotated(n,TAU*j/24)
		var b := s.rotated(n,TAU*(j+1)/24)
		var glass: Color = [Color("335676"),Color("7d2f3e"),Color("28818d")][(j/2)%3]
		m.triangle(p,p+a*r,p+b*r,CHAR if dial else glass)
		_spar(p+n*0.04+a*r,p+n*0.04+b*r,n,0.28,rim)
		_spar(p+n*0.075+a*r*0.87,p+n*0.075+b*r*0.87,n,0.085,BRASS)
		if j%2==0:
			_spar(p+n*0.08+a*r*(0.68 if dial else 0.1),p+n*0.08+a*r*0.90,n,0.105,LINEN)
			if not dial:
				m.triangle(p+a*r*0.41+n*0.065,p+b*r*0.79+n*0.065,p+b.rotated(n,PI/12)*r*0.41+n*0.065,FIRE)
	if dial:
		for arm: Vector3 in [UP*0.79-s*0.26,s*0.41+UP*0.36]:
			_spar(p+n*0.15,p+n*0.15+arm*r,n,0.14,BRASS)


func _front(h: Atlas.Building,top: float,num: int,slate: Color) -> void:
	var door := h.doors[0]
	var n := Vector3(door.normal.x,0,door.normal.y)
	var s := n.cross(UP)
	var p := _at(door.at)+n*0.34
	var roof := v_at(p,top)
	var stone := ASHLAR.lightened(0.20)
	var church := num in [21,110,174]
	var palace := num==173
	var high := top-p.y
	var edge := 0.0
	for corner in h.shape:
		edge = maxf(edge,absf((corner-door.at).dot(Vector2(s.x,s.z))))
	var span := minf(edge-0.7,7.4)
	if span<3.2:
		return
	# Gebautes Spitzbogenportal mit Gewände und Schlussstein.
	for k: int in [-1,1]:
		var j := s*k
		m.rail(p+j*1.14-n*0.38,p+j*1.14+n*0.22,0.47,2.4,stone)
		m.rail(p+j*1.14-n*0.38+UP*2.35,p+j*1.14+n*0.33+UP*2.35,0.73,0.22,LINEN)
		_spar(p+j*1.23+UP*2.5+n*0.18,p+UP*3.69+n*0.18,n,0.37,stone)
		_spar(p+j*1.4+UP*2.55+n*0.2,p+UP*3.91+n*0.2,n,0.11,LINEN)
		var a := p+j*span-n*0.17
		m.rail(a-n*0.34,a+n*0.15,0.78,high+0.38,stone)
		for y: float in [0.0,2.67,high-0.23]:
			m.rail(a-n*0.39+UP*y,a+n*0.26+UP*y,1.04,0.28,LINEN.darkened(0.21))
		if palace:
			var corner := roof+j*(edge-0.5)-n*0.43
			m.box(corner-UP*2.5,2.37,2.37,5.1,stone)
			for y: float in [-2.5,2.4]:
				m.box(corner+UP*y,2.74,2.74,0.38,ASHLAR)
			m.band(corner+n*1.65-j*0.14,corner+n*1.65+j*0.14,1.21,CHAR)
			m.spire(corner+UP*2.76,2.26,5.4,slate)
			_post(corner+UP*8,0.1,1.15,BRASS)
		else:
			m.spire(a+UP*(high+0.32),0.78,2.61,stone)
		if church and high>6.0:
			for z in range(2):
				var u := p+j*(span*0.68+0.91*z-0.48)+UP*2
				var head := u+UP*(high-2.67)
				_plank(u-s*0.48,u+s*0.48,high-2.63,CHAR)
				_plank(u-s*0.31+n*0.04,u+s*0.31+n*0.04,high-2.71,Color("3e6377"))
				m.triangle(head-s*0.38,head+s*0.38,head+UP*0.71,CHAR)
				for y in range(3):
					_spar(u+UP*(1.1*y+0.56)-s*0.35+n*0.08,u+UP*(1.1*y+0.56)+s*0.35+n*0.08,n,0.1,BRASS)
		else:
			var u := roof+j*span*0.66+n*0.54-UP*0.51
			var hem := u-UP*minf(6.6,high-2.2)
			var cloth := Color("812933e6") if palace else Color("24516ce6")
			m.rail(u-s*1.23,u+s*1.23,0.16,0.13,BRASS)
			m.face(u-s,u+s,hem+s+n*0.13,hem-s+n*0.13,cloth)
			m.triangle(hem-s+n*0.13,hem+s+n*0.13,hem-UP*0.99+n*0.13,cloth)
			var mark := u.lerp(hem,0.51)+n*0.21
			m.face(mark-s*0.73,mark+UP*1.06,mark+s*0.73,mark-UP*1.06,BRASS)
			for x: int in [-1,1]:
				_spar(u+s*x*0.85+n*0.02,hem+s*x*0.85+n*0.15,n,0.071,BRASS)
	if palace:
		for i in range(-5,6):
			var block := roof+s*i*edge/6
			m.rail(block-n*0.46,block+n*0.14,edge/10,0.92,stone)
		m.rail(roof-s*edge-n*0.12-UP*0.41,roof+s*edge-n*0.12-UP*0.41,0.82,0.46,stone)
	if church or num==158:
		_rose(roof+UP*1.88+n*0.26,s,n,1.7 if church else 1.53,not church)
