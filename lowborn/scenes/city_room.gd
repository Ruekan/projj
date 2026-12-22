extends RefCounted
## Lokale, oben offene Räume. Das Mobiliar verwendet die Kollisionsfläche der Raumregel.
const Walk := preload("res://game/city_walk.gd")
const Batch := preload("res://scenes/city_mesh.gd")
const OAK := Color("75513c")
const LIGHT := Color(0.98,0.78,0.5,0.7)
const METAL := Color("505662")
const PLASTER := Color("d9b786")
const RETURN := Color("40897f")


static func prop(m: Batch,p: Vector3,title: String) -> void:
	m.box(p,1.3,0.82,0.68,OAK)
	if title in ["Auslage","Tresen","Ausschank","Zählbrett"]:
		m.box(p+Vector3.UP*0.68,1.44,0.98,0.14,Color("c79a65"))
		for i in range(3):
			var q := p+Vector3((i-1)*0.4,0.82,0)
			match title:
				"Auslage":
					m.box(q,0.32,0.64,0.16,[Color("ba4e34"),Color("e1b866"),Color("568177")][i])
					m.box(q+Vector3.UP*0.16,0.06,0.65,0.02,Color("ffe1a1"))
				"Tresen":
					m.box(q,0.28,0.52,0.18,METAL.lightened(0.18))
					m.box(q+Vector3.UP*0.18,0.23,0.48,0.05,METAL)
				"Ausschank":
					m.box(q,0.2,0.2,0.28,Color("dfa545"))
					m.box(q+Vector3.UP*0.28,0.23,0.23,0.05,Color("fff1c4"))
				_:
					m.box(q,0.32,0.55,0.035,Color("dbc498"))
					m.box(q+Vector3.UP*0.035,0.21,0.03,0.025,OAK)
		return
	if title in ["Bett","Strohsack"]:
		m.box(p+Vector3.UP*0.68,1.35,0.84,0.14,Color("d3b465"))
		m.box(p+Vector3(-0.45,0.82,0),0.38,0.78,0.17,Color("e2daca"))
	elif title in ["Amboss","Kohle","Eisen"]:
		m.box(p+Vector3.UP*0.68,0.56,0.56,0.44,METAL)
		m.box(p+Vector3.UP*1.12,1.15,0.51,0.16,METAL.lightened(0.23))
	elif title in ["Fach","Truhe","Ballen","Fässer"]:
		m.box(p+Vector3.UP*0.68,1.4,0.88,0.13,Color("a37549"))
		for i: int in [-1,1]:
			m.box(p+Vector3(0.43*i,0.0,0),0.1,0.92,0.83,METAL)
	else:
		m.box(p+Vector3.UP*0.68,1.42,0.9,0.1,Color("b67c4c"))
		m.box(p+Vector3(-0.3,0.78,0),0.24,0.27,0.33,Color("487888"))
		m.box(p+Vector3(0.3,0.78,0),0.4,0.3,0.05,Color("ddc48e"))


static func make(w: Walk,decorate := Callable()) -> ArrayMesh:
	var m := Batch.new()
	var id := w.room
	var r := w.book.rooms[id]
	var base := Vector3.UP*w.level()
	var x := r.size.x/16.0
	var z := r.size.y/16.0
	var floor_colour := Color("ae7955") if r.level>=0 else Color("78737c")
	var district := w.map.houses[w.book.houses[id]].district
	var trim := w.map.colours[district]
	m.box(base+Vector3(x*0.5,-0.32,z*0.5),x+0.38,z+0.38,0.29,Color("4c3933"))
	for i in range(roundi(z*3)):
		m.box(base+Vector3(x*0.5,-0.06,(i+0.5)/3.0),x,0.326,0.11,floor_colour.darkened((i*3%7)*0.024))
	if r.zone in ["private","public"] and r.level>=0:
		var rug := base+Vector3(x*0.63,0.065,z*0.56)
		m.box(rug,x*0.29,z*0.35,0.006,trim.darkened(0.35))
		m.box(rug+Vector3.UP*0.008,x*0.26,z*0.32,0.006,Color("d4ae75"))
		m.box(rug+Vector3.UP*0.016,x*0.24,z*0.30,0.006,trim.darkened(0.11))
		for j in [-1,0,1]:
			m.box(rug+Vector3(0,0.023,z*0.098*j),x*0.19,0.058,0.01,Color("deb77b"))
	for i in range(4):
		var a: Vector3 = [Vector3.ZERO,Vector3.RIGHT*x,Vector3(x,0,z),Vector3.BACK*z][i]+base
		var b: Vector3 = [Vector3.RIGHT*x,Vector3(x,0,z),Vector3.BACK*z,Vector3.ZERO][i]+base
		m.rail(a,b,0.20,0.66,PLASTER)
		m.rail(a+Vector3.UP*0.66,b+Vector3.UP*0.66,0.24,0.14,OAK)
		m.box(a,0.32,0.32,1.65,OAK)
		m.box(a+Vector3.UP*1.65,0.30,0.30,0.21,LIGHT)
		m.rail(a.lerp(b,0.07)+Vector3.UP*0.13,a.lerp(b,0.21)+Vector3.UP*0.13,0.23,0.37,trim)
	var centre := w.book.bounds[id].get_center()
	prop(m,base+Vector3(centre.x,0.04,centre.y),w.book.furnishing[id])
	for key in r.passages:
		var pair := w.book.passages[key]
		var at := w.book.point(pair,id)
		var out := Vector3.ZERO
		if at.x<1 or at.x>x-1:
			out.x = signf(at.x-x*0.5)
		else:
			out.z = signf(at.y-z*0.5)
		var across := out.cross(Vector3.UP)
		var door := Vector3(at.x,0,at.y)+base+out*0.75
		var tint := RETURN if pair.entrance else OAK
		if w.latched.get(key,false):
			tint = Color("993f2e")
		for side: int in [-1,1]:
			m.box(door+across*0.8*side,0.22,0.22,2.4,tint)
		m.rail(door-across+Vector3.UP*2.35,door+across+Vector3.UP*2.35,0.28,0.2,tint)
		var destination := w.book.other(pair,id)
		if pair.kind=="stairs":
			var higher := w.book.rooms[destination].level>r.level
			for i in range(5):
				var mid := door-out*(0.15+0.25*i)
				m.rail(mid-across*0.65,mid+across*0.65,0.26,0.12*(5-i if higher else i+1),OAK)
		else:
			var mid := door-out*0.72+Vector3.UP*0.055
			m.rail(mid-across*0.75,mid+across*0.75,1.15,0.015,tint.lightened(0.15))
			if w.latched.get(key,false):
				var bolt := door-out*0.2+Vector3.UP*1.1
				m.rail(bolt-across*0.9,bolt+across*0.9,0.15,0.21,METAL)
	if decorate.is_valid():
		decorate.call(m,w)
	return m.mesh()
