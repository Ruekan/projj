extends RefCounted
## Möbel und Wandsaum folgen den Raummaßen. Schlafmatten haben feste Plätze.
const Record := preload("res://rules/viertel.gd")
const RoomView := preload("res://scenes/city_room.gd")
const Meshes := RoomView.Batch
const WOOD := Color("75452d")
const DARK := Color("482d29")
const FLAX := Color("dec594")
const IRON := Color("38414a")
const GOLD := Color("c48c41")


static func decorate(m: Meshes,w: RoomView.Walk) -> void:
	var r := w.book.rooms[w.room]
	var h := w.map.houses[w.book.houses[w.room]]
	var t := w.map.colours[h.district]
	var width := r.size.x/16.0
	var depth := r.size.y/16.0
	var base := Vector3.UP*w.level()
	var stone := r.level<0 or h.district in ["amt","burg"]
	var oak := IRON if stone else DARK
	var seed := w.room.hash()
	var top := base+Vector3(width-0.8,0,depth-0.8)
	for i in range(4):
		var spot: Vector3 = [base,base+Vector3.RIGHT*width,top+Vector3(0.8,0,0.8),base+Vector3.BACK*depth][i]
		var along := Vector3.RIGHT.rotated(Vector3.UP,-i*PI/2)
		var normal := along.cross(Vector3.UP)
		var length := width if i%2==0 else depth
		for j in range(3):
			var bar := spot+along*(0.39+j*0.43)
			m.rail(bar,bar+along*0.405,0.33,2.1,oak.lightened(0.068*j))
			m.rail(bar+Vector3.UP*2.08,bar+along*0.45+Vector3.UP*2.08,0.43,0.20,WOOD)
		for j in range(1,5):
			var plank := spot+along*0.26+Vector3.UP*(0.42*j)+normal*0.14
			m.rail(plank,plank+along*1.17,0.28,0.075,oak)
			var fabric := t.darkened(0.15) if (seed+i+j)%3 else FLAX
			m.rail(plank+along*0.22+Vector3.UP*0.08,plank+along*0.88+Vector3.UP*0.08,0.16,0.23,fabric)
		if i%2==seed%2:
			var nail := spot+along*(length-0.87)+Vector3.UP*0.48
			m.rail(nail-along*0.47,nail+along*0.47,0.14,1.93,t.darkened(0.17))
			m.rail(nail-along*0.57+Vector3.UP*1.92,nail+along*0.57+Vector3.UP*1.92,0.22,0.14,GOLD)
			for j in range(3):
				var start := nail+normal*0.095+Vector3.UP*(0.25+j*0.51)
				m.rail(start-along*0.4,start+along*0.4,0.05,0.068,FLAX)
	var slots: Dictionary = (w.book as Record).mats.get(w.room,{})
	for person: String in slots:
		var spot: Vector2 = slots[person]
		var mat := base+Vector3(spot.x,0.10,spot.y)
		var side := signf(spot.x-width/2)
		var wool: Color = [t.darkened(0.18),Color("8b5443"),Color("467169"),Color("836340")][posmod(person.hash(),4)]
		m.box(mat,2.14,0.72,0.085,Color("be9560"))
		m.box(mat+Vector3(0,0.09,0),2.02,0.70,0.018,FLAX)
		m.box(mat+Vector3(-0.25*side,0.114,0),1.41,0.72,0.035,wool)
		m.box(mat+Vector3(0.74*side,0.11,0),0.43,0.60,0.11,FLAX)
		for edge: float in [0.32,0.20,-0.83]:
			m.box(mat+Vector3(edge*side,0.15,0),0.035,0.71,0.01,FLAX)
	var centre := w.book.bounds[w.room].get_center()
	var p := base+Vector3(centre.x,0.88,centre.y)
	var item := w.book.furnishing[w.room]
	if w.room=="b002.stube":
		for side: int in [-1,1]:
			m.box(base+Vector3(centre.x,0.085,centre.y+0.69*side),1.85,0.12,0.03,FLAX)
		m.box(p+Vector3(0,0.12,-0.05),0.60,0.48,0.07,FLAX)
		m.box(p+Vector3(0.18,0.20,0.02),0.12,0.12,0.05,Color("9b3836"))
		return
	if item in ["Regal","Schrank"]:
		m.box(p-Vector3.UP*0.16,1.34,0.82,1.64,DARK)
		for j in range(3):
			var shelf := p+Vector3(0,j*0.48,0.42)
			m.box(shelf,1.38,0.12,0.07,WOOD)
			for i in range(-2,3):
				m.box(shelf+Vector3(i*0.23,0.07,0.025),0.19,0.09,0.24+absf(i)*0.069,t if i%2 else FLAX)
		return
	if item in ["Bett","Strohsack"]:
		m.box(p+Vector3(0.25,0.02,0),0.84,0.86,0.08,t)
		for i: int in [-1,1]:
			m.box(p+Vector3(0.42,0.11,0.2*i),0.08,0.29,0.02,FLAX)
	elif item in ["Herd","Krug"]:
		m.box(p,0.79,0.71,0.14,IRON)
		m.box(p+Vector3.UP*0.14,0.55,0.52,0.24,Color("904e35"))
		m.box(p+Vector3.UP*0.38,0.61,0.6,0.08,GOLD)
		m.box(p+Vector3.UP*0.46,0.50,0.5,0.01,Color("673821"))
	elif item in ["Fach","Truhe","Ballen","Fässer","Schrank"]:
		m.box(p+Vector3(0,0.0,0.44),0.21,0.07,0.26,GOLD)
		m.box(p+Vector3(0,0.09,0.49),0.058,0.04,0.12,DARK)
	else:
		return
	var wick := p+Vector3(-0.49,0.17,-0.26)
	m.box(wick,0.10,0.10,0.31,FLAX)
	m.spire(wick+Vector3.UP*0.31,0.062,0.16,RoomView.LIGHT)
