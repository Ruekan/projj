extends Node3D
## Reine Statisterie des Rundgangs. Kein Tagesplan, Besitz oder Speicherzustand.
const Actor := preload("res://scenes/k02/actor.gd")
const Atlas := preload("res://rules/city_atlas.gd")
const Walk := preload("res://game/city_walk.gd")
const Layout := preload("res://rules/tour_frontages.gd")
const Smoke := preload("res://scenes/tour_smoke.gdshader")
const LIMIT := 22
const LOOPS := [2,3,4,5,6,7,9]
var enabled := false
var layers: Dictionary[int,AudioStreamPlayer] = {}
var pool: Array[Actor] = []
var roles: Dictionary[int,Actor] = {}
var smoke: Array[MeshInstance3D] = []
var hearths: PackedVector3Array
var focus := Vector2(-100,-100)
var elapsed := 0.0
var fire: ShaderMaterial
var layout: Layout


func _extras() -> int:
	return LIMIT


func setup(front: Layout,vents: PackedVector3Array) -> void:
	layout = front
	hearths = vents
	fire = ShaderMaterial.new()
	fire.shader = Smoke
	var plume := QuadMesh.new()
	plume.size = Vector2(4,5)
	for i in range(13):
		var stack := MeshInstance3D.new()
		stack.visible = false
		stack.mesh = plume
		stack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stack.material_override = fire
		add_child(stack)
		smoke.append(stack)
	for i in range(_extras()):
		var actor := Actor.new()
		var look := Actor.Look.new([0,2,0,3,1,0,4][i%7])
		if i%7!=6:
			look.parts[0] = (i*7+1)%3
			look.parts[1] = (i*5)%3
			look.parts[2] = (i*5+2)%4
			look.parts[3] = (i*3+1)%4
			look.parts[4] = i%4
			look.parts[7] = [0,1,0,0,2][i%5]
			look.parts[8] = [0,0,2,3][i%4]
		actor.visible = false
		add_child(actor)
		actor.dress(look)
		pool.append(actor)
	for k: int in LOOPS:
		var channel := AudioStreamPlayer.new()
		channel.volume_db = -62.0
		add_child(channel)
		layers[k] = channel


func _mix(dt: float,w: Walk,dark: bool) -> void:
	var district := w.map.district(w.pos)
	var bed := 3 if dark else 2
	var accent := 0
	if w.room:
		bed = 0
		if w.room.begins_with("b054."):
			accent = 5
		elif w.room=="b078.werk":
			accent = 6
	elif w.layer!=Atlas.GROUND:
		accent = 9
	elif district=="Vorland":
		bed = 4
	elif not dark:
		if district=="Schmiedegasse":
			accent = 6
		elif district=="Kornmarkt" or w.pos.distance_to(w.map.points["33"])<18:
			accent = 7
	for k in layers:
		var channel := layers[k]
		var audible := enabled and k in [bed,accent]
		if audible and not channel.playing:
			if not channel.stream:
				channel.stream = load("res://audio/audio_%02d.ogg" % k)
			channel.play()
		if channel.playing:
			var target := (-26.0 if k==bed else -30.0) if audible else -62.0
			channel.volume_db = move_toward(channel.volume_db,target,dt*(25 if enabled else 130))
			if not audible and channel.volume_db<=-61.9:
				channel.stop()


func _chimneys(pos: Vector2) -> void:
	if focus.distance_squared_to(pos)<64:
		return
	focus = pos
	var count := 0
	for p in hearths:
		if Vector2(p.x,p.z).distance_squared_to(pos)<1650 and count<smoke.size():
			smoke[count].visible = true
			smoke[count].position = p+Vector3.UP*2.35
			count += 1
	for j in range(count,smoke.size()):
		smoke[j].visible = false


func _figure(used: Dictionary,tag: int,where: Vector2,dir: Vector2,w: Walk,dt: float,bridge: bool = false) -> void:
	if where.distance_squared_to(w.pos)>1130 or used.has(tag) or not w.clear(where):
		return
	if w.layer==Atlas.GROUND:
		var offset := where-w.pos
		if offset.length_squared()<3.24:
			var move := dir.orthogonal()
			if offset.dot(move)<0:
				move *= -1
			var dodge := where+move*(1.0-smoothstep(0.0,1.8,offset.length()))*1.14
			if w.clear(dodge):
				where = dodge
	var actor: Actor
	var delta := Vector2.ZERO
	if roles.has(tag):
		actor = roles[tag]
		delta = where-Vector2(actor.position.x,actor.position.z)
	else:
		if pool.is_empty():
			return
		actor = pool.pop_back()
		roles[tag] = actor
		actor.reset_motion(dir)
	actor.position = Vector3(where.x,w.map.height(where)+(0.31 if bridge else 0.13),where.y)
	actor.visible = w.layer!=Atlas.GROUND or w.pos.distance_squared_to(where)>0.86
	actor.advance(dt,delta,dir,false,false,false)
	used[tag] = true


func advance(dt: float,w: Walk,paused: bool) -> void:
	var dark := w.minute%1440>=1120 or w.minute%1440<410
	_mix(dt,w,dark)
	visible = w.room.is_empty()
	if paused or not visible:
		return
	elapsed += dt
	_chimneys(w.pos)
	var used := {}
	var cell := Atlas.cell(w.pos)
	if not dark:
		for item: Layout.Piece in layout.buckets.get(cell,[]):
			if item.kind not in ["stand","laden","esse","wagen"]:
				continue
			var spot := item.center+item.out*(item.half.y+0.58)
			_figure(used,item.get_instance_id(),spot,-item.out,w,dt)
			if item.kind=="stand":
				_figure(used,-item.get_instance_id(),spot+item.side*1.1+item.out*0.52,-item.out,w,dt)
	# Die Figur bleibt ihrer Strecke zugeordnet, auch wenn sie eine Sektorgrenze quert.
	for way: Atlas.Road in layout.plan.roads.values():
		if way.kind not in ["Achse","Gasse","Brücke"]:
			continue
		var a := way.line[0]
		var b := way.line[-1]
		if Atlas.nearest(w.pos,a,b).distance_squared_to(w.pos)>1140:
			continue
		var axis := a.direction_to(b)
		var total := a.distance_to(b)
		var seed_id := int(way.a)*100+int(way.b)
		var count := 2 if way.kind=="Gasse" else 4
		for i in range(count):
			if dark and (i>0 or seed_id%3==0):
				continue
			var tag := seed_id*10+i+1
			var cycle := fposmod(elapsed*(0.99+0.12*(tag%5))+seed_id*4.85+2*total*i/count,total*2)
			var forward := cycle<total
			var at := a+axis*(cycle if forward else total*2-cycle)
			at += axis.orthogonal()*(0.63 if forward else -0.63)
			_figure(used,tag,at,axis if forward else -axis,w,dt,way.kind=="Brücke")
	for tag: int in roles.keys():
		if not used.has(tag):
			roles[tag].visible = false
			pool.append(roles[tag])
			roles.erase(tag)
