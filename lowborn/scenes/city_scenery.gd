extends RefCounted
## Metergeometrie des Rohbaus. Kein Zugriff auf Spielerzustand oder Spielstände.
const Atlas := preload("res://rules/city_atlas.gd")
const Batch := preload("res://scenes/city_mesh.gd")
const BEAM := Color("583d35")
const SLATE := Color("3c506c")
const STONE := Color("948982")
const LAMP := Color(0.98,0.79,0.44,0.7)
var map: Atlas
var batches: Dictionary[Vector2i,Batch] = {}
var m: Batch


func _at(p: Vector2,offset := 0.0) -> Vector3:
	return Vector3(p.x,map.height(p)+offset,p.y)


func _use(p: Vector2) -> void:
	var id := Atlas.cell(p)
	if not batches.has(id):
		batches[id] = Batch.new()
	m = batches[id]


func _ground() -> void:
	for x in range(-16,608,4):
		var a := _at(Vector2(x,-24))
		var b := _at(Vector2(x+4,-24))
		for z in range(-24,496,4):
			var p := Vector2(x+2,z+2)
			_use(p)
			var c := _at(p+Vector2(2,2))
			var d := _at(p+Vector2(-2,2))
			var t := Color("a39e70").lerp(Color("879461"),float(posmod(x*211+z*13,57))/240.0)
			if absf(p.y-map.river_z(p.x))<11:
				t = Color("ac9c7d")
			m.face(a,b,c,d,t)
			a = d
			b = c
	for i in range(1,map.river.size()):
		var start := map.river[i-1]
		var finish := map.river[i]
		var a := Vector3(start.x,1.81,start.y)
		var b := Vector3(finish.x,1.81,finish.y)
		if i==1:
			a.x -= 60
		if i==map.river.size()-1:
			b.x += 50
		_use(start.lerp(finish,0.5))
		for j in range(-5,5):
			var s := Vector3.BACK*1.5*j
			var color := Color("437a86").lightened(0.03*absf(j))
			m.face(a+s,b+s,b+s+Vector3.BACK*1.5,a+s+Vector3.BACK*1.5,color)
		for j in range(16):
			var p := a.lerp(b,float(j)/16)+Vector3.BACK*(posmod(j*23,13)-6)+Vector3.UP*0.015
			m.face(p,p+Vector3.RIGHT*2,p+Vector3(2,0,0.085),p+Vector3.BACK*0.085,Color("98bfbb"))


func _path(a: Vector2,b: Vector2,width: float,lift: float,color: Color) -> void:
	color.a = 0.1
	var steps := maxi(1,ceili(a.distance_to(b)/3))
	var side := a.direction_to(b).orthogonal()*width*0.5
	var left := _at(a-side,lift)
	var right := _at(a+side,lift)
	for i in range(1,steps+1):
		var pos := a.lerp(b,float(i)/steps)
		var u := _at(pos-side,lift)
		var v := _at(pos+side,lift)
		m.face(left,right,v,u,color.darkened(0.012*(i%3)))
		left = u
		right = v


func _way(r: Atlas.Road) -> void:
	var a := r.line[0]
	var b := r.line[-1]
	_use(a.lerp(b,0.5))
	if r.kind=="Brücke":
		var side := a.direction_to(b).orthogonal()
		for i in range(20):
			var p := a.lerp(b,i/20.0)
			var q := a.lerp(b,(i+1)/20.0)
			var u := _at(p,0.02)
			var v := _at(q,0.02)
			m.rail(u,v,5.6,0.27,Color("af9373").darkened((i%3)*0.035))
			for signum: float in [-1,1]:
				var w := Vector3(side.x,0,side.y)*2.65*signum
				m.rail(u+w,v+w,0.26,1.00,STONE)
				if i%4==0:
					m.box(u+w-Vector3.UP*1.5,0.62,0.62,2.9,Color("736967"))
		return
	var main := r.kind=="Achse"
	var lane := r.kind=="Gasse"
	var width := 6.0 if main else (3.8 if lane else 1.6)
	var tint := Color("d3bd96") if main else Color("bba889")
	if not main and not lane:
		tint = Color("b3a17b")
	for i in range(1,r.line.size()):
		var x := r.line[i-1]
		var y := r.line[i]
		_path(x,y,width,0.115 if main else (0.084 if lane else 0.04),tint)
		if main:
			for side: float in [-1.0,1.0]:
				var s := x.direction_to(y).orthogonal()*side*2.7
				_path(x+s,y+s,0.18,0.15,Color("978470"))


func _house(h: Atlas.Building) -> void:
	_use(h.centre)
	var colour := map.colours[h.district]
	var num := h.id.right(3).to_int()
	var masonry := h.district in ["burg","amt"]
	var tint := (Color("b1aca4") if masonry else Color("efd1a0")).lerp(colour,0.24)
	var roof := SLATE if masonry or num%3==0 else Color("a24c33").lerp(colour,0.32)
	roof.a = 0.2
	var base := _at(h.centre)
	var eave := base.y+h.floors*2.85
	var cornice := PackedVector3Array()
	var p := h.shape
	for v in p:
		var outer := h.centre.lerp(v,1.058)
		cornice.append(Vector3(outer.x,eave,outer.y))
	for i in range(4):
		var a := _at(p[i-1],-0.18)
		var b := _at(p[i],-0.18)
		var delta := Vector3(b.x-a.x,0,b.z-a.z)
		var normal := delta.cross(Vector3.UP).normalized()
		if normal.dot(a-base)<0:
			normal *= -1
		var ta := Vector3(a.x,eave,a.z)
		var tb := Vector3(b.x,eave,b.z)
		var shade := 0.13+0.12*normal.x-0.06*normal.z
		m.face(a,b,tb,ta,tint.darkened(shade))
		m.band(a+normal*0.045,b+normal*0.045,0.92,STONE.darkened(shade))
		m.band(ta+normal*0.04,tb+normal*0.04,-0.25,BEAM)
		m.face(a+Vector3.UP*0.36,b+Vector3.UP*0.36,b+normal*0.78+Vector3.UP*0.32,
			a+normal*0.78+Vector3.UP*0.32,Color("847759"))
		var slots := maxi(2,floori(delta.length()/3.1))
		for floor_index in range(h.floors):
			var u := ta-Vector3.UP*(2.85*(floor_index+1))
			if floor_index>0:
				m.band(u+normal*0.05,u+delta+normal*0.05,0.165,STONE if masonry else BEAM)
			var side := delta.normalized()
			for j in range(slots):
				var mid := u+delta*((j+0.5)/slots)+normal*0.075
				if floor_index<h.floors-1 or absf((j+0.5)/slots-0.5)*delta.length()>1.5:
					var window := mid+Vector3.UP*0.92
					m.band(window-side*0.49,window+side*0.49,1.21,Color("392f31"))
					window += normal*0.03+Vector3.UP*0.12
					m.band(window-side*0.33,window+side*0.33,0.93,LAMP if (num+j)%4==0 else Color("536779"))
				if not masonry:
					var beam := u+delta*(float(j)/slots)+normal*0.04
					m.band(beam,beam+side*0.145,2.85,BEAM)
	var ridge := Vector3.UP*(2.1+0.3*(num%5))
	var u := cornice[0].lerp(cornice[1],0.5)+ridge
	var v := cornice[3].lerp(cornice[2],0.5)+ridge
	m.triangle(cornice[0],cornice[1],u,tint)
	m.triangle(cornice[2],cornice[3],v,tint.darkened(0.15))
	m.face(cornice[0],u,v,cornice[3],roof.darkened(0.17))
	m.face(u,cornice[1],cornice[2],v,roof.lightened(0.09))
	m.rail(u,v,0.24,0.16,roof.darkened(0.32))
	m.box(v.lerp(u,0.7)-Vector3.UP*1.5,0.74,0.86,2.35,STONE)
	if h.id in ["B-158","B-173","B-110","B-176"]:
		_tower(base,2.8,h.floors*3.0+6.0)
	for door in h.doors:
		var out := Vector3(door.normal.x,0,door.normal.y)
		var across := out.cross(Vector3.UP)
		var at := _at(door.at,0.11)+out*0.14
		if door.kind in ["Fenster","Balkon"]:
			at.y += 1.1 if door.kind=="Fenster" else 3.0
		var size := 1.1 if door.kind=="Fenster" else 2.15
		m.band(at-across*0.85,at+across*0.85,size+0.15,BEAM.darkened(0.5))
		at += out*0.035
		m.band(at-across*0.67,at+across*0.67,size,Color("805030"))
		m.rail(at-across+Vector3.UP*size,at+across+Vector3.UP*size,0.68,0.17,roof)
		m.box(at+out*0.10+Vector3.UP*0.95+across*0.5,0.12,0.12,0.15,LAMP)
		if door.kind=="Balkon":
			m.rail(at-across*1.7,at+across*1.7,2.0,0.23,BEAM)


func _tower(base: Vector3,r: float,h: float) -> void:
	m.box(base-Vector3.UP*1.25,2*r,2*r,h+1.25,STONE)
	var top := base+Vector3.UP*h
	m.box(top-Vector3.UP*0.47,r*2.22,r*2.22,0.55,STONE.lightened(0.18))
	m.spire(top,1.68*r,r*1.95,SLATE)
	var staff := top+Vector3.UP*r*1.92
	m.box(staff,0.1,0.1,1.94,BEAM)
	m.triangle(staff+Vector3.UP*1.91,staff+Vector3.UP*0.95,staff+Vector3(2.2,1.4,0.2),Color("ae342c"))


func _wall(s: Atlas.Barrier) -> void:
	_use(s.a.lerp(s.b,0.5))
	var steps := ceili(s.a.distance_to(s.b)/1.8)
	for i in range(steps):
		var p := s.a.lerp(s.b,float(i)/steps)
		var q := s.a.lerp(s.b,float(i+1)/steps)
		var a := _at(p,Atlas.DECK)
		var b := _at(q,Atlas.DECK)
		var gate := false
		for g: Atlas.Gate in map.gates.values():
			if s.court==g.edge.is_empty():
				continue
			if g.at.distance_to(p.lerp(q,0.5))<3.45:
				gate = true
		var height := 0.66 if gate else 5.85
		m.rail(a-Vector3.UP*height,b-Vector3.UP*height,2.85,height,STONE.darkened(0.035*(i%3)))
		var edge := (b-a).cross(Vector3.UP).normalized()*-1.22
		m.rail(a+edge,b+edge,0.38,0.63,STONE)
		m.rail(a+edge,a.lerp(b,0.49)+edge,0.38,1.21,STONE.lightened(0.1))


func _well(p: Vector2) -> void:
	_use(p)
	var base := _at(p,0.18)
	for i in range(12):
		var d := Vector3.RIGHT.rotated(Vector3.UP,i*PI/6)
		var e := d.rotated(Vector3.UP,PI/6)
		m.rail(base+d,base+e,0.34,0.8,STONE.lightened(0.09*(i%2)))
		m.triangle(base+Vector3.UP*0.58,base+Vector3.UP*0.58+d,base+Vector3.UP*0.58+e,Color("378491"))
	for side: int in [-1,1]:
		m.box(base+Vector3.RIGHT*side,0.20,0.23,2.6,BEAM)
	m.box(base+Vector3.UP*2.45,3,1.76,0.24,SLATE)


func build(plan: Atlas) -> void:
	map = plan
	_ground()
	for r: Atlas.Road in map.roads.values():
		_way(r)
	for h: Atlas.Building in map.houses.values():
		_house(h)
	for s in map.barriers:
		_wall(s)
	for g: Atlas.Gate in map.gates.values():
		_use(g.at)
		for signum: int in [-1,1]:
			_tower(_at(g.at+g.along*signum*4.2-g.inside*2.65),1.46,7.2)
		if g.edge.is_empty():
			var a := _at(g.base,0.09)
			var b := _at(g.top,Atlas.DECK)
			var side := (b-a).cross(Vector3.UP).normalized()
			for i in range(28):
				var u := a.lerp(b,i/28.0)
				var v := a.lerp(b,(i+1)/28.0)
				m.rail(u-Vector3.UP*0.33,v-Vector3.UP*0.50,2.1,0.48,STONE.darkened(i%2*0.12))
				if i%4==3:
					m.box(Vector3(u.x,u.y-5,u.z),0.52,0.52,4.55,BEAM)
			for signum: int in [-1,1]:
				var offset := side*signum+Vector3.UP*0.84
				m.rail(a+offset,b+offset,0.14,0.15,BEAM)
				for i in range(7):
					m.box(a.lerp(b,i/7.0)+side*signum,0.14,0.14,0.92,BEAM)
	for key in plan.wells:
		_well(plan.wells[key])
	for key: String in Atlas.GATES:
		var g := map.gates[key]
		_use(g.at)
		_path(g.at-g.inside*12,map.points[Atlas.GATES[key]],4.95,0.11,Color("d3bd96"))
