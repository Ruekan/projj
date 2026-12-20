extends "res://scenes/tour_houses.gd"
## Straßenquerschnitte, Verkaufsstände, Flussufer und Hausrat.
const HEARTH := Color("fb8134b3")
const SOIL := Color("8d745900")
const HERB := Color("728042d9")



func _wall(s: Atlas.Barrier) -> void:
	_use(s.a.lerp(s.b,0.5))
	var first := m.colours.size()
	super._wall(s)
	for i in range(first,m.colours.size()):
		var stone := m.colours[i].lerp(ASHLAR,0.62)
		stone.a = 0.3
		m.colours[i] = stone
	var count := ceili(s.a.distance_to(s.b)/7.0)
	for i in range(count):
		var mid := s.a.lerp(s.b,(i+0.5)/count)
		var gap := false
		for g: Atlas.Gate in map.gates.values():
			if mid.distance_squared_to(g.at)<103.0:
				gap = true
		if gap:
			continue
		var p := _at(mid,-0.42)
		m.box(p,3.01,3.01,4.87,ASHLAR.darkened(0.14))
		m.box(p+UP*4.74,3.07,3.07,0.27,ASHLAR)


func _tower(base: Vector3,r: float,h: float) -> void:
	m.box(base-UP*0.95,2*r+0.18,2*r+0.18,1.52,ASHLAR)
	var start := m.vertices.size()
	# Tortürme mit Scharten und vorkragendem Wehrgeschoss.
	m.box(base-UP*0.93,2*r,2*r,h+0.93,ASHLAR)
	m.box(base+UP*(h-0.8),r*2.35,r*2.35,1.52,ASHLAR.lightened(0.12))
	m.box(base+UP*(h-0.89),r*2.44,r*2.44,0.26,ASHLAR.darkened(0.18))
	for i in range(4):
		var n := Vector3.RIGHT.rotated(UP,i*PI/2)
		var s := n.cross(UP)
		for y: float in [1.71,4.33]:
			var slit := base+n*(r+0.035)+UP*y
			m.band(slit-s*0.13,slit+s*0.13,1.28,CHAR)
		for j in range(-1,2):
			var slit := base+n*(r*1.18+0.03)+UP*(h-0.51)+s*j*0.91
			m.band(slit-s*0.21,slit+s*0.21,0.78,CHAR)
	m.spire(base+UP*(h+0.72),r*1.98,5.25,SLATE)
	var staff := base+UP*(h+5.88)
	_post(staff,0.12,2.1,BRASS)
	m.triangle(staff+UP*2.1,staff+UP*0.91,staff+Vector3(2.74,1.46,0.38),MADDER)
	m.slice.resize(m.vertices.size())
	for i in range(start,m.vertices.size()):
		m.slice[i] = Vector2(base.x+1000,-1000-base.z)


func _weeds(p: Vector3,tag: int) -> void:
	for i in range(13):
		var v := Vector3.RIGHT.rotated(UP,2.4*i+tag)
		var sprout := p+v*(0.13*(i%4))-UP*0.09
		var edge := v.cross(UP)*0.061
		var hue := HERB.darkened(0.08*(i%5))
		m.triangle(sprout-edge,sprout+edge,sprout+v*0.17+UP*(0.24+0.076*(i%5)),hue)


func _forge(p: Vector3,s: Vector3,n: Vector3,w: float,d: float) -> void:
	var a := p+n*(d*0.47)+s*w*0.18
	_post(a-UP*0.13,0.56,0.73,TIMBER)
	for i in range(3):
		var width := 0.43 if i!=1 else 0.22
		m.rail(a-s*width+UP*(0.6+i*0.14),a+s*width+UP*(0.6+i*0.14),0.38,0.15,IRON)
	for j: int in [-1,1]:
		var stem := a+n*j*0.19-s*0.42
		m.triangle(stem+UP*0.87,stem+UP*1.05,stem+UP*1.02-s*0.49,IRON)
	var back := a-s*w*0.45
	m.rail(back-s*0.22,back+s*0.22,0.37,0.62,ASHLAR.darkened(0.34))
	for i in range(3):
		var point := back+s*0.18*(i-1)+n*0.18
		_spar(point+UP*0.2,point+UP*1.22+s*0.1*(i-1),n,0.064,CHAR)
		m.box(point+UP*1.12+s*0.1*(i-1),0.19,0.11,0.12,IRON)
	m.rail(p-s*w*0.3+n*0.54+UP*0.73,p+s*w*0.3+n*0.54+UP*0.73,0.05,0.19,HEARTH)


func _ground() -> void:
	super._ground()
	for batch: Batch in batches.values():
		for i in range(batch.colours.size()):
			var c := batch.colours[i]
			if c.b>c.r:
				c = Color("396365cc")
			else:
				c = SOIL
			batch.colours[i] = c


var ground_mask := Image.create(1280,1088,false,Image.FORMAT_RGB8)


# Halbmeter-Raster. Alle Wege liegen auf derselben Oberfläche, auch an Kreuzungen.
func _mark(a: Vector2,b: Vector2,r: float,channel: int) -> void:
	var origin := Vector2(24,28)
	var u := (a+origin)*2.0
	var v := (b+origin)*2.0
	var width := r*2.0
	var lo := Vector2i((u.min(v)-Vector2.ONE*(width+1)).floor().max(Vector2.ZERO))
	var hi := Vector2i((u.max(v)+Vector2.ONE*(width+2)).ceil().min(Vector2(1280,1088)))
	for y in range(lo.y,hi.y):
		for x in range(lo.x,hi.x):
			var p := Vector2(x,y)
			var near := u if u==v else Atlas.nearest(p,u,v)
			var delta := p.distance_squared_to(near)
			if delta>(width+1)*(width+1):
				continue
			var edge := 1.0-smoothstep(0.0 if channel==2 else width-1.42,width+0.76,sqrt(delta))
			var c := ground_mask.get_pixel(x,y)
			c[channel] = maxf(c[channel],edge)
			ground_mask.set_pixel(x,y,c)


func _path(a: Vector2,b: Vector2,width: float,_lift: float,_color: Color) -> void:
	_mark(a,b,width*0.52,0 if width>3.0 else 1)


func _way(r: Atlas.Road) -> void:
	if r.kind=="Brücke":
		var a := r.line[0]
		var b := r.line[-1]
		_use(a.lerp(b,0.5))
		var side := a.direction_to(b).orthogonal()
		var s := Vector3(side.x,0,side.y)
		for j in range(32):
			var p := a.lerp(b,j/32.0)
			var q := a.lerp(b,(j+1)/32.0)
			var u := _at(p,0.24)
			var v := _at(q,0.24)
			m.face(u-s*2.8,u+s*2.8,v+s*2.8,v-s*2.8,ASHLAR)
			for k: int in [-1,1]:
				var w := s*2.64*k
				m.rail(u+w-UP*0.67,v+w-UP*0.67,0.38,1.36,ASHLAR.darkened(0.13))
				m.rail(u+w+UP*0.68,v+w+UP*0.68,0.44,0.135,ASHLAR)
				if j%8==4:
					_post(u+w-UP*1.72,0.76,2.77,ASHLAR)
					_post(u+w+UP*1.03,0.84,0.17,ASHLAR.lightened(0.18))
					_post(u+w+UP*1.2,0.16,1.26,TIMBER)
					_lantern(u+w+UP*2.46,false)
		return
	if r.kind=="Achse":
		_mark(r.line[0],r.line[-1],3.08,0)
		return
	super._way(r)


func _barrel(p: Vector3,r: float) -> void:
	for i in range(9):
		var a := Vector3.RIGHT.rotated(UP,TAU*i/9.0)
		var b := a.rotated(UP,TAU/9.0)
		var top := p+UP*r*2.5
		var m1 := p.lerp(top,0.5)+a*r
		var m2 := p.lerp(top,0.5)+b*r
		var t := OAK.darkened((i*3%5)*0.072)
		m.face(p+a*r*0.83,p+b*r*0.83,m2,m1,t)
		m.face(m1,m2,top+b*r*0.84,top+a*r*0.84,t)
		m.triangle(top,top+a*r*0.84,top+b*r*0.84,OAK)
		for y: float in [0.44,1.87]:
			m.band(p+a*r*0.935+UP*y*r,p+b*r*0.935+UP*y*r,0.058,IRON)


func _crate(p: Vector3,s: Vector3,n: Vector3,w: float) -> void:
	var a := p-s*w*0.49
	var b := p+s*w*0.49
	m.rail(a,b,w*0.91,w*0.83,OAK)
	for k: int in [-1,1]:
		var f := n*k*w*0.47
		_spar(a+f,b+f+UP*w*0.76,n,0.12,TIMBER)
		m.band(a+f,b+f,0.09,TIMBER)
		m.band(a+f+UP*w*0.74,b+f+UP*w*0.74,0.09,TIMBER)


func _rack(p: Vector3,s: Vector3,n: Vector3,w: float,d: float,tag: int,forge: bool) -> void:
	var a := p-n*d*0.53+UP*(3.46 if forge else 2.98)
	var b := p+n*d*0.57+UP*2.23
	var cloth: Color = [MADDER,WOAD,Color("ac7b37"),MOSS,Color("854b36")][posmod(tag,5)]
	for j: int in [-1,1]:
		for t: int in [-1,1]:
			var post := p+s*j*w*0.46+n*t*d*0.43
			_post(post-UP*0.19,0.13,2.52 if t==1 else a.y-p.y+0.14,TIMBER)
			_spar(post+UP*1.63,post-s*j*0.52+UP*2.22,n,0.11)
		_spar(a+s*w*0.46*j,b+s*w*0.46*j,s,0.16)
	var half := s*w*0.54
	m.rail(b-half,b+half,0.12,0.14,TIMBER)
	if forge:
		_panel(b-half+UP*0.12,b+half+UP*0.12,a+half,a-half,Color("473b3533"))
		return
	var count := 9 if w>3 else 5
	for j in range(count):
		var tint := cloth if j%2==0 else LINEN.darkened(0.10)
		var l := half*(2.0*j/count-1)
		var r := half*(2.0*(j+1)/count-1)
		var mid := a.lerp(b,0.56)-UP*0.098
		m.face(a+l,a+r,mid+r,mid+l,tint)
		m.face(mid+l,mid+r,b+r,b+l,tint.darkened(0.07))
		m.band(b+l+n*0.098,b+r+n*0.098,-0.23,tint.darkened(0.16))
		m.triangle(b+l-UP*0.23+n*0.098,b+r-UP*0.23+n*0.098,b+(l+r)*0.5-UP*0.32+n*0.098,tint)
	var q := p+n*d*0.26
	m.rail(q-s*w*0.44-UP*0.14,q+s*w*0.44-UP*0.14,0.83,0.97,TIMBER)
	m.rail(q-s*w*0.48+UP*0.80,q+s*w*0.48+UP*0.80,0.99,0.11,OAK)
	for i in range(3):
		var tray := q+s*w*(i-1)*0.285+UP*0.92
		m.rail(tray-s*w*0.13,tray+s*w*0.13,0.71,0.085,CHAR)
		var fruit: Color = [Color("ad4130"),Color("e0a742"),Color("81a04e"),Color("c2894d"),Color("756077")][posmod(tag+i,5)]
		for j in range(8):
			var at := tray+s*w*((j%4)-1.5)*0.053+n*(0.14 if j>3 else -0.14)
			m.box(at+UP*0.08,w*0.049,0.22,0.13+0.067*cos(j*2.5),fruit.lightened(0.05*(j%3)))
	_lantern(b-s*w*0.41-UP*0.74+n*0.17)


func _canopy(p: Vector3,r: float,tag: int,tint: Color) -> void:
	var top := p+UP*r*1.12
	var bottom := p-UP*r*0.68
	for i in range(7):
		var u := Vector3.RIGHT.rotated(UP,(i+tag)*TAU/7)*r
		var v := u.rotated(UP,TAU/7)
		var a := p+u+UP*r*0.16*sin(tag+i*3)
		var b := p+v+UP*r*0.16*sin(tag+(i+1)%7*3)
		var tone := tint.lightened(0.042*((i+tag)%3))
		m.triangle(a,b,top,tone)
		m.triangle(a,b,bottom,tone.darkened(0.22))


func _tree(p: Vector3,tag: int) -> void:
	var height := 3.15+0.33*(tag%8)
	var tint: Color = [Color("505932d9"),Color("6b733ad9"),Color("717534d9"),Color("465735d9")][tag%4]
	_post(p-UP*0.34,0.37,height+0.4,TIMBER)
	for i in range(7):
		var axis := Vector3.RIGHT.rotated(UP,tag+TAU*i/7)
		var branch := axis*(1.15+0.12*(i%3))
		var top := p+UP*(height+0.6*sin(i*3.6))
		_spar(p+UP*height*0.41,top+branch,axis.cross(UP),0.18)
		_canopy(top+branch,1.17+0.21*(i%3),i,tint.darkened(0.044*(i%4)))
		_canopy(top+branch*1.51+UP*0.72,0.78,i+3,tint.lightened(0.08))
		for k in range(3):
			var tip := branch.rotated(UP,(k-1)*0.36)*1.78
			_canopy(top+tip+UP*(0.32*cos(tag+i*3+k)),0.53+0.13*(i%3),i+k,tint.lightened(0.046*k))
	_canopy(p+UP*(height+1.15),1.85,tag,tint.lightened(0.06))


func _wing(p: Vector3,s: Vector3,n: Vector3,w: float,d: float,tag: int,closed: bool) -> void:
	var high := 4.2 if closed else 3.65
	var eave := 2.63 if closed else 2.27
	var back := p-n*d*0.5
	var front := p+n*d*0.5
	var width := s*w*0.5
	for j: int in [-1,1]:
		var a := back+width*j
		var b := front+width*j
		m.face(a-UP*0.22,b-UP*0.22,b+UP*eave,a+UP*high,Color("a5866166") if closed else OAK.darkened(0.24))
		for k in range(4):
			var t := k*0.32
			_post(a.lerp(b,t)-UP*0.15,0.16,lerpf(high,eave,t)+0.15,TIMBER)
		_spar(a+UP*0.3,b+UP*eave,s,0.17)
		_post(b-UP*0.32,0.23,eave+0.32,TIMBER)
	var a := front+n*0.51+UP*(eave-0.09)
	var b := back-n*0.28+UP*high
	var edge := width+s*0.23
	_panel(a-edge,a+edge,b+edge,b-edge,Color("5a453533"))
	m.rail(a-edge-UP*0.13,a+edge-UP*0.13,0.16,0.14,CHAR)
	if closed:
		_plank(front-width-UP*0.23,front+width-UP*0.23,eave+0.33,Color("b89c7866"))
		_glass(front+UP*0.86+n*0.07,s,n,tag%2==0,true,false)
		_plank(front-width+n*0.05,front+width+n*0.05,0.53,ASHLAR)
	else:
		_crate(front-n*0.57-s*w*0.23,s,n,0.86)
		_barrel(front-n*0.38+s*w*0.20,0.37)


func _banner(p: Vector3,n: Vector3,tag: int) -> void:
	var s := n.cross(UP)
	_post(p-UP*0.24,0.19,5.51)
	var head := p+UP*4.86
	m.rail(head-s,head+s,0.095,0.1,BRASS)
	m.spire(head+UP*0.33,0.16,0.54,BRASS)
	head += n*0.16
	var hem := head-UP*2.76
	var tint := MADDER if tag%3!=0 else WOAD
	tint.a = 0.90
	m.face(head-s*0.76,head+s*0.76,hem+s*0.76,hem-s*0.76,tint)
	m.triangle(hem-s*0.76,hem+s*0.76,hem-UP*0.73,tint)
	var center := head-UP*1.45+n*0.038
	m.face(center-s*0.48,center+UP*0.72,center+s*0.48,center-UP*0.72,BRASS)
	m.band(center-s*0.15+n*0.01-UP*0.23,center+s*0.15+n*0.01,0.33,tint)


func _carriage(p: Vector3,s: Vector3,n: Vector3) -> void:
	m.rail(p-s*1.35+UP*0.53,p+s*1.28+UP*0.53,1.22,0.28,TIMBER)
	for j: int in [-1,1]:
		var rail := p+n*j*0.55
		for i in range(3):
			m.rail(rail-s*1.36+UP*(0.82+i*0.21),rail+s*1.28+UP*(0.82+i*0.21),0.12,0.17,OAK)
		var hub := rail+n*j*0.25+UP*0.63
		for i in range(12):
			var a := hub+s*cos(TAU*i/12)*0.59+UP*sin(TAU*i/12)*0.59
			var b := hub+s*cos(TAU*(i+1)/12)*0.59+UP*sin(TAU*(i+1)/12)*0.59
			_spar(a,b,n,0.11,CHAR)
			_spar(a,hub,n,0.057,TIMBER)
		m.box(hub,0.29,0.29,0.28,IRON)
	_barrel(p+UP*0.83,0.39)


func _prop(item: Layout.Piece) -> void:
	_use(item.center)
	var p := _at(item.center,0.043)
	var n := Vector3(item.out.x,0,item.out.y)
	var s := Vector3(item.side.x,0,item.side.y)
	var w := item.half.x*2
	var d := item.half.y*2
	var tag := absi(item.tag)
	match item.kind:
		"anbau","schauer":
			_wing(p,s,n,w,d,tag,item.kind=="anbau")
		"licht":
			_post(p-UP*0.16,0.165,2.87)
			m.rail(p+UP*2.60-n*0.26,p+UP*2.60+n*0.84,0.12,0.14,TIMBER)
			_spar(p+UP*1.93,p+UP*2.62+n*0.54,s,0.11)
			_lantern(p+n*0.74+UP*1.84)
			_weeds(p,tag)
		"baum":
			_tree(p,tag)
			for i in range(6):
				var root := Vector3.RIGHT.rotated(UP,tag+i*TAU/6)
				_spar(p+UP*0.63,p+root*0.62-UP*0.07,root.cross(UP),0.21,TIMBER)
				_weeds(p+root*0.49,i)
				if tag%3==1:
					_canopy(p+root*0.46+UP*0.24,0.48,i,HERB.darkened(0.1*i))
		"holz":
			for j in range(5):
				m.rail(p-s+UP*(0.06+j*0.19),p+s+UP*(0.06+j*0.19),1.03-0.05*(j%2),0.16,OAK.darkened(0.09*(j%3)))
			for j: int in [-1,1]:
				_post(p+s*j*0.77+n*0.55,0.12,1.25,TIMBER)
		"stapel":
			_crate(p-s*w*0.22,s,n,minf(w*0.43,1.11))
			_barrel(p+s*w*0.25,0.32+0.025*(tag%4))
			if tag%3==0:
				_crate(p-s*w*0.22+UP*0.85,s,n,0.81)
		"wagen":
			_carriage(p,s,n)
		"garten":
			m.rail(p-s*w*0.5-UP*0.16,p+s*w*0.5-UP*0.16,d,0.63,ASHLAR)
			for i in range(5):
				_canopy(p+s*(i-2)*0.45+UP*0.68,0.5,i,HERB.darkened(0.05*(i%4)))
				if tag%2:
					m.box(p+s*(i-2)*0.45+UP*1.22,0.16,0.13,0.14,MADDER)
		"banner":
			_banner(p,n,tag)
		"stand","laden":
			_rack(p,s,n,w,d,tag,false)
		"esse":
			_forge(p,s,n,w,d)
			_rack(p,s,n,w,d,tag,true)
			m.rail(p-s*w*0.34,p+s*w*0.34,1.05,1.04,ASHLAR.darkened(0.36))
			m.rail(p-s*w*0.28+UP*1.04,p+s*w*0.28+UP*1.04,0.77,0.14,IRON)
			for i in range(10):
				m.spire(p+UP*1.18+s*(i-5)*w*0.038,0.13,0.24+sin(i*3.2)*0.13,HEARTH)
			lamps.append(p+UP*1.42)


func _wash(h: Atlas.Building) -> void:
	var door := h.doors[0]
	var n := Vector3(door.normal.x,0,door.normal.y)
	var s := n.cross(UP)
	var p := _at(door.at,3.8)+n*0.6
	for j: int in [-1,1]:
		m.rail(p+s*2.78*j-n*0.64,p+s*2.78*j+n*2.72,0.1,0.12,OAK)
	for i in range(9):
		var x := i-4
		var at := p+s*x*0.62+n*2.54
		at.y -= 0.62-x*x*0.031
		m.rail(at-s*0.327-UP*0.031*x,at+s*0.327+UP*0.031*x,0.032,0.031,CHAR)
		if i%3==0:
			continue
		var c: Color = [LINEN,WOAD,Color("a37950"),Color("dcc6a6")][(i+h.id.right(3).to_int())%4]
		c.a = 0.90
		var end := at-UP*(0.7+i%3*0.22)+n*0.19
		m.face(at-s*0.25,at+s*0.25,end+s*0.29,end-s*0.29,c)


func _well(p: Vector2) -> void:
	_use(p)
	var base := _at(p,0.12)
	for i in range(14):
		var d := Vector3.RIGHT.rotated(UP,i*TAU/14)
		var e := d.rotated(UP,TAU/14)
		m.rail(base+d,base+e,0.36,0.79,ASHLAR)
		m.rail(base+UP*0.78+d,base+UP*0.78+e,0.46,0.18,ASHLAR.lightened(i%2*0.12))
		m.triangle(base+UP*0.55,base+UP*0.55+d,base+UP*0.55+e,Color("28434e"))
	var left := Vector3.RIGHT
	var top := base+UP*3.23
	for j: int in [-1,1]:
		var post := base+left*j
		_post(post,0.2,2.44)
		_spar(post+UP*1.6,post-left*j*0.67+UP*2.35,Vector3.BACK)
		var eave := base+Vector3.BACK*j*1.21+UP*2.34
		var span := left*1.63
		_panel(eave-span,eave+span,top+span,top-span,Color("414a5533"))
		m.rail(eave-span-UP*0.12,eave+span-UP*0.12,0.16,0.14,TIMBER)
		var end := left*j*1.57
		m.triangle(base+end+Vector3.BACK*1.2+UP*2.34,base+end-Vector3.BACK*1.2+UP*2.34,top+end,OAK)
	m.rail(top-left*1.7,top+left*1.7,0.2,0.16,CHAR)
	m.rail(base+UP*1.91-left*1.42,base+UP*1.91+left*1.42,0.16,0.17,TIMBER)
	_post(base+UP*1.06,0.045,0.94,BRASS)
	_barrel(base+UP*0.88,0.19)
	_lantern(base+left*1.18+Vector3.BACK*0.99+UP*1.5)


func _vine(at: Vector3,n: Vector3,s: Vector3,tag: int) -> void:
	var p := at+n*0.13
	for i in range(3):
		var x := p+s*(i-1)*0.66
		_post(x,0.091,3.95+0.29*i,OAK)
	for i in range(7):
		m.rail(p-s*0.85+UP*(0.6*i+0.23),p+s*0.85+UP*(0.6*i+0.25),0.071,0.07,TIMBER)
	for i in range(16):
		var root := p+n*0.11+UP*(i*0.27)+s*sin(tag+i*0.45)*0.65
		_canopy(root,0.35+0.12*sin(i*1.23),tag+i,HERB.darkened(0.066*(i%4)))
		if i%3==0:
			_canopy(root+s*0.27+n*0.26,0.105,i,MADDER)


func _sign(h: Atlas.Building) -> void:
	var door := h.doors[0]
	var n := Vector3(door.normal.x,0,door.normal.y)
	var s := n.cross(UP)
	var at := _at(door.at)+UP*4.44+s*1.13
	var peg := at+n*2.7
	m.rail(at,peg,0.13,0.13,IRON)
	_spar(at+n*0.3-UP*0.67,at+n*1.6,s,0.11,IRON)
	var sign_at := peg-n*0.87-UP*1.05
	var colour := WOAD if h.district=="handel" else MADDER
	for j: int in [-1,1]:
		_post(sign_at+n*j*0.47+UP*0.35,0.045,0.72,IRON)
		var pin := sign_at+s*0.095*j
		m.face(pin-n*0.65-UP*0.52,pin+n*0.65-UP*0.52,pin+n*0.65+UP*0.52,pin-n*0.65+UP*0.52,colour)
		for y: float in [-0.52,0.52]:
			_spar(pin-n*0.69+UP*y,pin+n*0.69+UP*y,s,0.102,BRASS)
		pin += s*j*0.021
		if h.district=="handwerk":
			_spar(pin-UP*0.36-n*0.18,pin+UP*0.21+n*0.17,s,0.135,LINEN)
			_spar(pin+n*0.41+UP*0.09,pin-n*0.11+UP*0.39,s,0.23,LINEN)
		else:
			m.face(pin+n*0.43,pin+UP*0.21,pin-n*0.29,pin-UP*0.21,LINEN)
			m.triangle(pin-n*0.17,pin-n*0.45+UP*0.19,pin-n*0.45-UP*0.21,BRASS)
	m.rail(sign_at-n*0.66-UP*0.5,sign_at+n*0.66-UP*0.5,0.17,1.0,CHAR)


func _under_bridge(p: Vector2) -> bool:
	for bridge in map.bridges:
		if Atlas.nearest(p,bridge.line[0],bridge.line[-1]).distance_squared_to(p)<19.36:
			return true
	return false


func _banks() -> void:
	for i in range(1,map.river.size()):
		var a := map.river[i-1]
		var b := map.river[i]
		for k in range(55):
			var p := a.lerp(b,k/55.0)
			if i>=2 and i<=9 and p.distance_to(a)>6.8 and p.distance_to(a)<23.6:
				continue
			_use(p)
			for j: int in [-1,1]:
				var foot := p+Vector2.DOWN*j*(6.68+sin(i+5.6*k)*0.73)
				if map.height(foot)>2.57 or _under_bridge(foot):
					continue
				var at := Vector3(foot.x,1.84,foot.y)
				var tint := ASHLAR.darkened(0.33+0.066*(k%4))
				_canopy(at-UP*0.14,0.58+sin(k*3.48)*0.19,k,tint)
				if (k+i)%5<3:
					_weeds(at+Vector3.BACK*j*0.41,k)
					for l in range(5):
						var reed := at+Vector3(0.17*l,0,0.42*j)
						var tip := reed+UP*(0.36+0.43*absf(sin(l+4.3*k)))
						_spar(reed,tip,Vector3.BACK,0.041,MOSS)
						_post(tip,0.056,0.14,TIMBER)

func _features(h: Atlas.Building) -> void:
	var num := h.id.right(3).to_int()
	if h.district=="arm" and h.floors>1 and num!=21:
		_wash(h)
	if num in [78,54,74] or (h.district=="handwerk" and num%3==0):
		_sign(h)
	if h.district=="reich" or num%5==1 and h.district in ["arm","burger"]:
		var door := h.doors[0]
		var n := Vector3(door.normal.x,0,door.normal.y)
		var side := n.cross(UP)
		for j: int in [-1,1]:
			var at := door.at+Vector2(side.x,side.z)*j*4.85
			if not Geometry2D.is_point_in_polygon(at-door.normal*0.1,h.shape):
				continue
			_vine(_at(at),n,side,num+j)


func _dock() -> void:
	for k in range(1,9):
		var p := map.river[k]
		_use(p)
		var along := p.direction_to(map.river[k+1])
		var s := Vector3(along.x,0,along.y)
		var n := s.cross(UP)
		for j: int in [-1,1]:
			var at := Vector3(p.x,1.56,p.y)+s*15.0+n*j*6.66
			m.rail(at-s*7,at+s*7,2.27,0.62,TIMBER)
			for q in range(29):
				var u := at+s*(q-14)*0.48+UP*0.61
				m.rail(u-n*1.14,u+n*1.14,0.451,0.12,OAK.darkened(0.05*(q%3)))
				if q%5==1:
					_post(u-n*j-UP*1.31,0.25,1.93,CHAR)
			var boat := at-n*j*2.85+UP*0.19
			m.rail(boat-s*3.51,boat+s*3.51,1.8,0.2,OAK)
			for l: int in [-1,1]:
				var mid := boat+n*l*0.9
				m.rail(mid-s*3.53,mid+s*3.53,0.16,0.63,TIMBER)
				m.rail(mid-s*3.53,boat-s*4.5,0.16,0.74,TIMBER)
				m.rail(mid+s*3.53,boat+s*4.5,0.16,0.74,TIMBER)
				_crate(boat+s*l*1.43+UP*0.24,s,n,1.02)
			_barrel(boat+UP*0.22,0.37)


func build(atlas: Atlas) -> void:
	super.build(atlas)
	for item in layout.pieces:
		_prop(item)
		_mark(item.center-item.side*item.half.x*0.82,item.center+item.side*item.half.x*0.82,item.half.y+1.05,2)
	for h: Atlas.Building in map.houses.values():
		for j in range(4):
			_mark(h.shape[j-1],h.shape[j],2.42,2)
			_use(h.centre)
			for k in range(3):
				var at := h.shape[j-1].lerp(h.shape[j],k*0.07)
				_weeds(_at(h.centre.lerp(at,1.023)),k+3*j)
	_banks()
	_dock()
