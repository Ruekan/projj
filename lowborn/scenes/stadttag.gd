extends Node3D
## Hauszeichen, Arbeitsplätze und Wetter im selben Außenraum wie die Bewohner.
## Ein gemeinsames Netz für die Nahgruppe, keine statischen Zweitfiguren.
const City := preload("res://game/stadttag.gd")
const Atlas := City.Area.Atlas
const Layout := City.Area.Layout
const Batch := preload("res://scenes/city_mesh.gd")
const Crowd := preload("res://scenes/stadtvolk.gd")
const UP := Vector3.UP
const OAK := Color("75452c80")
const WOOD := Color("472f2580")
const ASH := Color("796a594d")
const LINEN := Color("e2d4afe6")
const RED := Color("af4838e6")
const INDIGO := Color("3b6171e6")
const MOSS := Color("738048e6")
const HONEY := Color("d49848")
const COAL := Color("392f2a")
const EMBER := Color("ec7436b3")
const TONES := {"arm":LINEN,"markt":HONEY,"handel":INDIGO,"handwerk":RED,"amt":Color("558796"),
	"burger":MOSS,"reich":Color("754053"),"burg":Color("4c608b")}
const SOUNDS := {5:"Stimmen",6:"Werkstatt",7:"Marktrufe",8:"Vogelruf",9:"Wind",13:"Tür",
	16:"Hammer",17:"Feuer",18:"Wasser",29:"Glocke",30:"Stalltor",31:"Schnauben"}

# Die vordersten Tropfen ziehen vor den Dächern vorbei. Diese Schicht ist
# beim ersten Bild nach einem Zeitsprung schon vollständig gefüllt.
class Shower extends Node2D:
	var drift := 0.0
	var angle := 0.18

	func _process(delta: float) -> void:
		if visible:
			drift = fposmod(drift+delta,300.0)
			queue_redraw()

	func _draw() -> void:
		var extent := get_viewport_rect().size
		draw_rect(Rect2(Vector2.ZERO,extent),Color(0.055,0.158,0.266,0.235))
		var scale_px := clampf(extent.y/720.0,0.85,2.1)
		var drops := clampi(roundi(extent.x*extent.y/3650.0),100,530)
		for i in range(drops):
			var z := fposmod(i*0.618034,1.0)
			var fall := drift*(378.0+241.0*z)*scale_px
			var y := fposmod(i*127.594+fall,extent.y+30.0)-15.0
			var x := fposmod(i*205.78+fall*angle+sin(i*0.871)*55.0,extent.x)
			var at := Vector2(x,y)
			var streak := Vector2(angle,1)*(5.0+9.0*z)*scale_px
			draw_line(at,at+streak,Color(0.73,0.83,0.93,0.19+z*0.26),scale_px)


var city: City
var m: Batch
var props := MeshInstance3D.new()
var cloud := Node3D.new()
var drops: Array[MeshInstance3D] = []
var shower := Shower.new()
var listener := AudioListener3D.new()
var sources: Dictionary[int,AudioStreamPlayer3D] = {}
var crowd: Crowd
var center := Vector2.INF
var previous := ""
var room := ""
var last_sound := -1
var heard := ""
var ready_for_view := false


func _ready() -> void:
	add_child(props)
	add_child(cloud)
	shower.z_index = -5
	shower.visible = false
	add_child(shower)
	add_child(listener)
	listener.make_current()
	props.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	# Die Tropfen teilen die Straßenoberfläche. Vier gegeneinander versetzte
	# Schichten vermeiden das Kompilieren eines zusätzlichen Partikelsystems
	# beim ersten Schauer nach einem Zeitsprung.
	var surface := get_parent().get("exterior") as ShaderMaterial
	for j in 4:
		var layer := MeshInstance3D.new()
		var rain := Batch.new()
		for i in 275:
			var k := j*275+i
			var x := fposmod(k*17.455,50.0)-25.0
			var z := fposmod(k*27.098,50.0)-25.0
			var y := fposmod(k*9.728,20.0)
			var p := Vector3(x,y,z)
			var line := Vector3(-0.027,0.22+0.021*j,-0.009)
			var side := Vector3(0.012,0.0,0.012).rotated(UP,k*2.39)
			rain.triangle(p,p+line-side,p+line+side,Color("abbec7"))
			p -= UP*20.0
			rain.triangle(p,p+line-side,p+line+side,Color("abbec7"))
		layer.mesh = rain.mesh()
		layer.material_override = surface
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drops.append(layer)
		cloud.add_child(layer)
	for number: int in SOUNDS:
		var source := AudioStreamPlayer3D.new()
		source.max_distance = 23.0
		source.unit_size = 3.8
		source.max_db = -12.0
		sources[number] = source
		add_child(source)
	ready_for_view = true


func _process(dt: float) -> void:
	if cloud.visible:
		for i in drops.size():
			var layer := drops[i]
			layer.position.y = fposmod(layer.position.y-dt*(11.2+1.4*i),20.0)
			layer.position.x = -layer.position.y*0.1


func bind(sim: City) -> void:
	city = sim
	center = Vector2.INF
	previous = ""
	room = city.w.room
	last_sound = -1
	crowd = get_parent().get("activity") as Crowd
	props.material_override = get_parent().get("exterior") as ShaderMaterial
	for source: AudioStreamPlayer3D in sources.values():
		source.stop()


func _p(point: Vector2,offset := 0.0) -> Vector3:
	return Vector3(point.x,city.w.map.height(point)+offset,point.y)


func _shaft(a: Vector3,b: Vector3,r: float,c: Color) -> void:
	var along := a.direction_to(b)
	var normal := along.cross(UP)
	if normal.length_squared()<0.01:
		normal = Vector3.RIGHT
	var left := normal.normalized()*r
	var right := along.cross(left)
	m.face(a-left,a+left,b+left,b-left,c)
	m.face(a-right,a+right,b+right,b-right,c.darkened(0.18))


func _board(h: Atlas.Building) -> void:
	var d := city.w.map.doors[h.id+".front"]
	var n := Vector3(d.normal.x,0,d.normal.y)
	var s := n.cross(UP)
	var p := _p(d.at,1.46)+s*1.17+n*0.18
	var hue: Color = TONES[h.district]
	var state := city.phase(h.id,city.w.minute)
	m.rail(p-s*0.37,p+s*0.37,0.16,0.81,WOOD)
	m.band(p+n*0.09-s*0.30+UP*0.07,p+n*0.09+s*0.30+UP*0.07,0.67,hue)
	var paper := p+n*0.11+UP*0.16
	if state!=City.NORMAL:
		var ink := RED if state==City.MISSED else COAL
		m.band(paper-s*0.22,paper+s*0.22,0.52,LINEN)
		for j in range(3):
			var pen := paper+UP*(0.39-j*0.09)+n*0.012
			m.band(pen-s*0.16,pen+s*(0.13 if j<2 else 0.04),0.026,ink)
		var wax := paper+s*0.08+n*0.024+UP*0.045
		m.rail(wax-s*0.065,wax+s*0.065,0.036,0.12,RED)
		if state==City.DONE:
			_shaft(paper-s*0.18+n*0.05,paper+s*0.16+n*0.05+UP*0.48,0.037,MOSS)
		elif state==City.LATE:
			_shaft(wax,wax-UP*0.42,0.04,INDIGO)
	else:
		m.rail(paper-s*0.18,paper+s*0.18,0.06,0.12,HONEY)
		m.rail(paper-s*0.07,paper+s*0.07,0.06,0.33,HONEY)
	if h.id=="B-001":
		_home(n,s,state==City.DONE)
	if h.district=="amt" or h.district=="burg":
		var pole := p+UP*1.46
		_shaft(pole-n*0.23,pole+n*1.26,0.055,OAK)
		m.band(pole+n*0.41,pole+n*1.20,-0.73,hue)
		m.triangle(pole+n*0.41-UP*0.73,pole+n*1.20-UP*0.73,pole+n*0.81-UP*1.12,hue)
		m.band(pole+n*0.54-UP*0.32,pole+n*1.05-UP*0.32,-0.12,LINEN)


func _home(n: Vector3,s: Vector3,helped: bool) -> void:
	var d := city.w.map.doors["B-001.front"]
	var yard := city.w.map.doors["B-001.back"]
	var inside := Vector3(yard.normal.x,0,yard.normal.y)
	var base := _p(yard.at,0.08)+inside*0.37
	# Hofmarkierung auf der Mauerseite, flache Spuren außerhalb des Laufwegs.
	for side: int in [-1,1]:
		var post := base+s*side*1.12
		m.box(post,0.21,0.21,1.1,OAK)
		m.box(post+UP*1.02,0.27,0.27,0.17,HONEY)
	var pile := _p(d.at,0.09)+n*0.4-s*2.52
	for i in range(4):
		var at := pile+UP*i*0.14
		m.rail(at-s*(0.91-0.09*i),at+s*(0.91-0.09*i),0.53,0.123,OAK.darkened(0.12*(i%2)))
	for i in range(17):
		var chip := pile+s*(1.12+0.07*i)+n*(0.36+0.3*cos(i*4.4))
		chip.y = city.w.map.height(Vector2(chip.x,chip.z))+0.084
		m.rail(chip,chip+s*0.09+n*0.09*cos(i),0.062,0.038,ASH if i%2 else WOOD)
	var rope := base+UP*2.95 if helped else pile+UP*2.77-s*0.12+n*0.11
	_shaft(rope-s*1.69,rope-UP*0.25,0.031,WOOD)
	_shaft(rope-UP*0.25,rope+s*1.69,0.031,WOOD)
	for i in range(-2,3):
		var at := rope+s*i*0.57+UP*(absf(i)*0.084-0.24)
		var end := at-UP*(0.88 if i%2 else 0.64)+n*0.12
		m.face(at-s*0.244,at+s*0.244,end+s*0.27,end-s*0.27,INDIGO if i==0 else LINEN)
		m.rail(at-s*0.18,at-s*0.12,0.091,0.11,OAK)


func _animal(p: Vector3,s: Vector3,n: Vector3,tag: int) -> void:
	var coat := Color("7b5040") if tag%2 else Color("af865f")
	var pale := Color("caab84")
	for along: int in [-1,1]:
		for side: int in [-1,1]:
			var shoulder := p+s*along*0.47+n*side*0.19
			var knee := shoulder+UP*0.49+s*along*0.062
			m.rail(shoulder-s*0.083,shoulder+s*0.11,0.14,0.145,COAL)
			_shaft(shoulder+UP*0.08,knee,0.073,coat.darkened(0.26))
			_shaft(knee,shoulder+UP*1.01,0.113,coat)
	m.rail(p-s*0.61+UP*0.79,p+s*0.53+UP*0.79,0.58,0.59,coat)
	m.rail(p-s*0.37+UP*1.21,p+s*0.31+UP*1.21,0.64,0.20,INDIGO)
	m.rail(p-s*0.11+UP*0.87,p+s*0.04+UP*0.87,0.68,0.58,WOOD)
	var neck := p+s*0.46+UP*1.12
	var head := p+s*0.72+UP*1.61
	m.rail(neck-s*0.15,head,0.39,0.33,coat)
	_shaft(neck-s*0.06+UP*0.27,head-s*0.16+UP*0.32,0.11,COAL)
	m.rail(head-s*0.12,head+s*0.22,0.34,0.32,coat)
	m.rail(head+s*0.11-UP*0.06,head+s*0.47-UP*0.25,0.26,0.27,pale)
	for side: int in [-1,1]:
		var ear := head+n*0.11*side
		m.spire(ear+UP*0.28,0.081,0.24,coat)
		m.box(head+s*0.13+UP*0.16+n*0.18*side,0.068,0.044,0.054,COAL)
		_shaft(head+s*0.30-UP*0.11+n*0.144*side,neck+n*0.21*side,0.021,WOOD)
	_shaft(p-s*0.61+UP*1.31,p-s*0.83+UP*0.46,0.095,COAL)


func _bread() -> int:
	# Die Verkaufsregel verbraucht zuerst Brot vom Vortag. Erst wenn beide
	# Lose leer sind, wird die Plane geschlossen.
	if not city.daily:
		return 0
	var store: Dictionary = city.daily.supply.stock
	return int(store.old)+int(store.fresh)


func _market(item: Layout.Piece,p: Vector3,s: Vector3,n: Vector3) -> void:
	var t := city.w.minute%City.DAY
	var open := t>=480 and t<1080
	var stock := mini(6,ceili(float(_bread())/38.0))
	var front := p+n*item.half.y*0.52+UP*1.21
	if not open or stock==0:
		# Geschlossene Plane über dem vorhandenen Sortiment.
		m.rail(front-s*1.71,front+s*1.71,1.16,0.063,INDIGO)
		m.band(front+n*0.58-s*1.71,front+n*0.58+s*1.71,-0.87,INDIGO)
	else:
		for i in range(stock):
			var loaf := front+s*(i-2.5)*0.43
			m.rail(loaf-s*0.16,loaf+s*0.16,0.24,0.124,HONEY)
			m.rail(loaf-s*0.08+UP*0.121,loaf+s*0.08+UP*0.121,0.076,0.03,LINEN)
	if city.event().begins_with("Wochenmarkt") or city.event().begins_with("Lindenfest"):
		var sky := p+UP*3.23+n*0.19
		_shaft(sky-s*1.9,sky+s*1.9,0.029,OAK)
		for i in range(-3,4):
			var q := sky+s*i*0.51
			m.triangle(q-s*0.24,q+s*0.24,q-UP*0.53,RED if i%2 else LINEN)

func _build() -> void:
	m = Batch.new()
	var pos := city.w.pos
	var cell := Atlas.cell(pos)
	for h: Atlas.Building in city.w.map.tile(cell).houses:
		if h.centre.distance_squared_to(pos)<1800:
			_board(h)
	for item: Layout.Piece in city.area.layout.buckets.get(cell,[]):
		if item.center.distance_squared_to(pos)>1460:
			continue
		var p := _p(item.center,0.108)
		var s := Vector3(item.side.x,0,item.side.y)
		var n := Vector3(item.out.x,0,item.out.y)
		match item.kind:
			"pferd":
				_animal(p,s,n,item.tag)
			"herd":
				for i in range(10):
					var q := p+n.rotated(UP,i*TAU/10)*0.43
					m.box(q,0.256,0.26,0.19,ASH)
					var wood := n.rotated(UP,i*TAU/10)
					_shaft(p+wood*0.36+UP*0.12,p-wood*0.11+UP*0.46,0.044,COAL)
					if not city.rain():
						m.spire(p+wood*0.195+UP*0.16,0.134,0.32+0.19*sin(i*3.1),EMBER)
				_shaft(p-s*0.41,p+UP*1.25,0.05,WOOD)
				_shaft(p+s*0.41,p+UP*1.25,0.05,WOOD)
				_shaft(p+UP*0.83,p+UP*1.25,0.018,COAL)
				m.box(p+UP*0.57,0.49,0.42,0.28,COAL)
			"stand":
				_market(item,p,s,n)
			"wagen":
				if city.data.road:
					for side: int in [-1,1]:
						var sack := p+s*0.84*side+UP*0.86
						m.rail(sack-s*0.31,sack+s*0.31,0.57,0.83,LINEN)
						m.spire(sack+UP*0.82,0.37,0.18,HONEY)
	props.mesh = null if m.vertices.is_empty() else m.mesh()
	center = pos


# Der 3D-Hörer steht bei der Figur. Sein Rechtsvektor dreht mit der Kamera.
# Die zweite Ortsangabe der Innenräume (lokaler Grundriss) ist kein Stadtpunkt.
func _snort() -> AudioStreamWAV:
	# Lokal synthetisierter kurzer Luftstoß, ohne Fremdaufnahme oder Schrittsample.
	var wave := AudioStreamWAV.new()
	var bytes := PackedByteArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = 188
	var noise := 0.0
	var rate := 22050
	wave.mix_rate = rate
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var count := int(rate*0.77)
	bytes.resize(count*2)
	for i in range(count):
		var t := float(i)/rate
		var strength := sin(PI*float(i)/count)*(0.65+0.29*sin(119.0*t))
		noise = 0.91*noise+0.09*rng.randf_range(-1,1)
		var pulse := 0.13*sin(TAU*(118.0*t-35.0*t*t))
		bytes.encode_s16(2*i,clampi(int((noise+pulse)*strength*27000),-32767,32767))
	wave.data = bytes
	return wave


func _listen(point: Vector3,enabled: bool) -> void:
	# Die pauschalen Sortiments- und Werkstattklänge der alten Tour sollen
	# nicht zusätzlich zu den einzelnen Quellen in der Nähe erklingen.
	if crowd:
		for channel: int in [6,7]:
			if crowd.layers.has(channel):
				crowd.layers[channel].volume_db = -80.0
	listener.position = point
	var camera := get_viewport().get_camera_3d()
	if camera:
		listener.rotation.y = camera.rotation.y
	var candidates := emissions()
	var crossed := room!=city.w.room
	if crossed:
		candidates[13] = point
	var hear := ""
	var nearest := 24.0
	for number: int in sources:
		var source := sources[number]
		if not enabled or (not candidates.has(number) and number!=13):
			source.stop()
		if not candidates.has(number):
			continue
		var origin: Vector3 = candidates[number]
		var distance := point.distance_to(origin)
		if distance<nearest:
			hear = SOUNDS[number]
			nearest = distance
		if not enabled:
			continue
		source.position = origin
		source.volume_db = gain(number)
		if source.playing:
			continue
		if number==13 or last_sound!=city.w.minute or crossed:
			if number==31 and not source.stream:
				source.stream = _snort()
			elif not source.stream:
				source.stream = load("res://audio/audio_%02d.ogg"%number) as AudioStream
			source.play()
	if enabled:
		last_sound = city.w.minute
	else:
		last_sound = -1
	heard = hear
	room = city.w.room


func gain(number: int) -> float:
	var db := -19.0 if number in [5,6,7,9] else -15.0
	if city.w.room and number!=13:
		db -= 13.0
	return db


func _offer(result: Dictionary,number: int,spot: Vector2) -> void:
	var dist := city.w.pos.distance_squared_to(spot)
	if dist>21.0*21.0:
		return
	if result.has(number):
		var old: Vector3 = result[number]
		if city.w.pos.distance_squared_to(Vector2(old.x,old.z))<=dist:
			return
	result[number] = _p(spot,1.10)


func emissions() -> Dictionary:
	var result := {}
	var w := city.w
	var t := w.minute%City.DAY
	var day := t>=390 and t<1130
	for well: Vector2 in w.map.wells.values():
		_offer(result,18,well)
	for item: Layout.Piece in city.area.layout.buckets.get(Atlas.cell(w.pos),[]):
		match item.kind:
			"stand":
				if t>=480 and t<1080 and _bread()>0:
					_offer(result,7,item.center)
			"baum","garten":
				if day and not city.rain() and item.tag%3==0:
					_offer(result,8,item.center)
			"herd":
				if not city.rain():
					_offer(result,17,item.center)
			"pferd":
				if t%6==0 and day:
					_offer(result,31,item.center)
			"banner":
				_offer(result,9,item.center)
	if city.hammer():
		_offer(result,16,w.map.doors["B-078.front"].at)
	if w.room.is_empty():
		for who: String in city.area.positions:
			if not city.life.residents.has(who):
				continue
			var r := city.life.residents[who]
			if r.trail or r.action()=="Schlaf" or not day:
				continue
			var position2: Vector2 = city.area.positions[who]
			_offer(result,5,position2)
	if day and t%15==0:
		_offer(result,30,w.map.doors["B-188.front"].at)
	if t%60==0 and day:
		for id: String in ["B-021","B-110","B-158","B-174"]:
			_offer(result,29,w.map.doors[id+".front"].at)
	if t>=480 and t<1020:
		for id: String in ["B-074","B-079","B-082","B-086","B-225","B-229"]:
			var keeper: String = city.names[id][0]
			var actor := city.life.residents.get(keeper) as City.Life.Resident
			if actor and not city.area.away.has(keeper) and actor.at==id and actor.mode==City.Life.Mode.STAY and actor.action()!="Schlaf":
				_offer(result,6,w.map.doors[id+".front"].at)
	return result


func _work() -> void:
	if not crowd or not city.w.room:
		return
	for who: String in crowd.on_stage:
		var r := city.life.residents[who]
		if r.trail or r.loaded or r.at!=r.person.work or r.mode!=City.Life.Mode.STAY:
			continue
		if r.action() in ["Schlaf","Frühstück","Mittag","Essen","Abendessen","Freizeit","Mahlzeit","Ruhe"]:
			continue
		var actor := crowd.on_stage[who]
		if actor.arms.size()<2:
			continue
		var strike := who=="npc.smith.hanno"
		if strike and not city.hammer():
			continue
		var phase := actor.clock*(5.2 if strike else 2.45)+float(who.hash()%23)
		var reach := 0.5+0.5*sin(phase)
		actor.arms[1].rotation.x = -0.54-reach*(1.33 if strike else 0.48)
		actor.forearms[1].rotation.x = -0.45-0.7*(1.0-reach)
		actor.forearms[0].rotation.x = -0.94+0.14*cos(phase)
		actor.chest.rotation.x = 0.12-0.11*reach


func show_day(enabled: bool) -> void:
	if not city or not ready_for_view or not city.area.layout:
		return
	var w := city.w
	var inside := not w.room.is_empty()
	var point := _p(w.pos,1.48)
	_listen(point,enabled)
	_work()
	props.visible = not inside
	var rain := city.rain() and not inside
	shower.visible = rain
	if rain:
		shower.angle = 0.21*cos(listener.rotation.y)-0.07*sin(listener.rotation.y)
	cloud.visible = rain
	if inside:
		return
	if rain:
		cloud.position = point-UP*2
		var sun := get_parent().get("sun") as DirectionalLight3D
		if sun:
			var t := w.minute%City.DAY
			var night := 1.0-smoothstep(310,450,t)+smoothstep(1080,1170,t)
			sun.light_energy = (0.79-night*0.42)*0.58
	var signature := "%d:%d:%s:%s"%[
		w.minute,city.data.choices.size(),str(city.data.road),str(_bread())]
	if signature!=previous or center.distance_squared_to(w.pos)>36.0:
		previous = signature
		_build()
