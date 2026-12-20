extends "res://scenes/aschenfurt.gd"
## Reiner Rundgang, eigener Einstieg und eigene Prüfstände.
const Activity := preload("res://scenes/tour_activity.gd")
const Layout := preload("res://rules/tour_frontages.gd")
const Street := preload("res://scenes/tour_street.gd")
const TourShader := preload("res://scenes/tour.gdshader")
const TourHud := preload("res://scenes/tour_hud.gd")
const STOPS := ["B-001","33","54","B-078","B-110","B-138","B-158","B-173"]
const NAMES := ["Aschenwinkel","Kornmarkt","Brückenhandel","Schmiedegasse","Lindenhof","Sonnenhang","Ratsberg","Kronfeste"]
const BEARINGS := [7,7,1,3,2,2,1,0]
var street: Street
var panorama := false
var previous_light := Vector2(-500,-500)
var exterior := ShaderMaterial.new()
var activity := Activity.new()


func _scenery() -> Scenery:
	var layout := Layout.new(plan)
	walker.street_blocked = layout.blocked
	walker.minute = 990
	street = Street.new(layout)
	exterior.shader = TourShader
	return street


func _offset() -> Vector3:
	if walker.room:
		return super._offset()
	return Vector3(0,39,54) if not panorama else Vector3(0,27,60)


func _init() -> void:
	storage = CitySave.new("user://aschenfurt/spaziergang")


func _overlay() -> TourHud:
	return TourHud.new()


func _ready() -> void:
	hud.free()
	hud = _overlay()
	zoom = 20
	super._ready()
	if not street:
		return
	var overlay := hud as TourHud
	overlay.names = PackedStringArray(NAMES)
	for index in range(STOPS.size()):
		overlay.destinations.append(destination(index))
	add_child(activity)
	activity.setup(street.layout,street.hearths)
	street.batches.clear()
	exterior.set_shader_parameter("market",plan.points["33"])
	exterior.set_shader_parameter("ground_mask",ImageTexture.create_from_image(street.ground_mask))
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 122
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_bias = 0.31
	sun.shadow_normal_bias = 0.0
	get_window().title = "LOWBORN   ·   Aschenfurt"
	refresh()


func _activate(id: Vector2i) -> void:
	super._activate(id)
	if sectors.has(id):
		var part := sectors[id]
		part.material_override = exterior
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED


func _lights() -> void:
	if previous_light.distance_squared_to(walker.pos)<9.0:
		return
	previous_light = walker.pos
	var nearest := PackedVector3Array()
	var center := hero.position
	for lamp in street.lamps:
		if lamp.distance_squared_to(center)<1156:
			nearest.append(lamp)
	var sorted: Array[Vector3] = []
	for p in nearest:
		sorted.append(p)
	sorted.sort_custom(func(a: Vector3,b: Vector3) -> bool:
		return a.distance_squared_to(center)<b.distance_squared_to(center))
	nearest.clear()
	for i in range(12):
		nearest.append(sorted[i] if i<sorted.size() else Vector3(0,-100,0))
	exterior.set_shader_parameter("lanterns",nearest)


func _occlusion() -> void:
	# Die niedrige Schnittkante bleibt als geschlossene Fläche sichtbar.
	var forward := Vector2(0,1).rotated(-yaw*PI/4)
	var side := forward.orthogonal()
	var cuts := Vector4(-1,-1,-1,-1)
	var j := 0
	if walker.layer!=Atlas.GROUND:
		exterior.set_shader_parameter("cuts",cuts)
		return
	for h: Atlas.Building in street.nearby.get(focus_cell,[]):
		var delta := h.centre-walker.pos
		if delta.dot(forward)<-1 or delta.length_squared()>1600:
			continue
		var rise := clampf(h.shape[0].distance_to(h.shape[1])*0.35,2.55,7.6)
		var distance := (h.floors*2.87+rise)*(2.18 if panorama else 1.39)
		var below := false
		for i in range(4):
			var a := h.shape[i-1]-walker.pos
			var b := h.shape[i]-walker.pos
			for dx: float in [-1.42,0,1.42]:
				var start := side*dx
				if Geometry2D.segment_intersects_segment(start,start+forward*distance,a,b)!=null:
					below = true
					break
			if below:
				break
		if below:
			cuts[j] = h.id.right(3).to_float()
			j += 1
			if j==4:
				break
	exterior.set_shader_parameter("cuts",cuts)


func refresh() -> void:
	super.refresh()
	if not street:
		return
	hud.hint = hud.hint.replace("Rohbau","Außenansicht")
	if walker.room:
		return
	view.position += Vector3.UP*maxf(0,(view.size-12.0)*0.20+maxf(0,view.size-26.0)*0.43)
	exterior.set_shader_parameter("eye_axis",view.basis.z)
	_lights()
	_occlusion()
	var t := walker.minute%1440
	var dark := 1.0-smoothstep(310,450,t)+smoothstep(1080,1170,t)
	var dusk := smoothstep(890,1070,t)*(1.0-dark)+smoothstep(310,410,t)*(1.0-smoothstep(410,500,t))
	exterior.set_shader_parameter("focus",hero.position)
	exterior.set_shader_parameter("night",dark)
	exterior.set_shader_parameter("sunset",dusk)
	sun.rotation_degrees = Vector3(-48.0+15*dusk,-37,0)
	sun.light_energy = 0.79-dark*0.42
	view.environment.ambient_light_energy = 0.62-dark*0.26


func destination(index: int) -> Vector2:
	var key: String = STOPS[index]
	var p := plan.doors[key+".front"].landing if key.begins_with("B-") else plan.points[key]
	if key.begins_with("B-"):
		for link: String in plan.links[key]:
			var r := plan.roads[link]
			if r.a==key:
				p = r.line[0].move_toward(r.line[1],minf(4.0 if index==5 else 6.7,r.line[0].distance_to(r.line[1])))
				break
	if index==2:
		p = plan.points["54"].lerp(plan.points["55"],0.49)
	return p


func visit(index: int) -> void:
	var key: String = STOPS[index]
	var p := destination(index)
	if not walker.clear(p):
		_notice("Ziel belegt.")
		return
	zoom = [18,23,26,20,38,21,37,38][index]
	walker.pos = p
	walker.room = ""
	walker.local = Vector2.ZERO
	walker.entry = ""
	walker.layer = Atlas.GROUND
	yaw = BEARINGS[index]
	walker.facing = plan.doors[key+".front"].normal if key.begins_with("B-") else Vector2.DOWN
	hero.reset_motion(walker.facing,walker.loaded)
	hud.show_plan = false
	hud.help = false
	hud.message = ""
	refresh()


func _physics_process(dt: float) -> void:
	super._physics_process(dt)
	if walker and street:
		activity.advance(dt,walker,hud.show_plan or hud.help)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode>=KEY_1 and event.keycode<=KEY_8:
			visit(event.keycode-KEY_1)
			return
		if event.keycode==KEY_F4:
			hud.visible = not hud.visible
			return
		if event.keycode in [KEY_H,KEY_ESCAPE,KEY_M]:
			hud.visible = true
		if not hud.help and not hud.show_plan:
			if event.keycode==KEY_J:
				activity.enabled = not activity.enabled
				_notice("Umgebung an" if activity.enabled else "Umgebung aus")
				refresh()
				return
			if event.keycode==KEY_Y:
				panorama = not panorama
				refresh()
				return
			if event.keycode==KEY_N:
				var t := walker.minute%1440
				walker.minute = 1170 if t>=990 and t<1170 else (510 if t>=1170 or t<410 else 1050)
				refresh()
				return
	super._unhandled_input(event)
