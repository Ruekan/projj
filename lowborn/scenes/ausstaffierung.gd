extends Node3D
## Figuren, Licht und abgelegte Dinge lesen den gemeinsamen Besitzstand.
const Actor := preload("res://scenes/k02/actor.gd")
const Game := preload("res://game/freies_leben.gd")
const Look := Actor.Look
var last := ""
var props: Array[Node3D] = []
var loose := {}
var lamp: Node3D
var candle: Node3D


func _block(parent: Node3D,at: Vector3,dimensions: Vector3,tone: Color,glow := false) -> MeshInstance3D:
	var wood := BoxMesh.new()
	wood.size = dimensions
	var material := StandardMaterial3D.new()
	material.albedo_color = tone
	material.roughness = 0.88
	if glow:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wood.material = material
	var node := MeshInstance3D.new()
	node.mesh = wood
	parent.add_child(node)
	node.position = at
	return node


func _dress(person: Actor,g: Game) -> void:
	var r := g.rpg
	var kit := Look.new(1)
	kit.parts[Look.Slot.SHOES] = 2 if r.wearing(Game.Alltag.SOLES) else 0
	kit.parts[Look.Slot.GEAR] = 2 if r.wearing("extra.pack") else (1 if g.day.equipped("Gürtel") else 0)
	kit.parts[Look.Slot.TUNIC] = 0 if r.wearing("extra.smock") else (3 if r.state.soil>=60 else 1)
	kit.parts[Look.Slot.SCARF] = 3 if r.state.wet>=50 else 1
	kit.parts[Look.Slot.CLOAK] = 3 if r.wearing("extra.hood") else (1 if r.wearing("extra.cloak") else 0)
	kit.parts[Look.Slot.LEGS] = 2 if r.wearing("extra.trousers") else 1
	var sign := str(kit.parts)+g.day.equipped("Kopf")+g.day.equipped("Schmuck")+g.day.equipped("Linke Hand")+g.day.equipped("Rechte Hand")+str(r.state.lit)
	if sign==last:
		return
	last = sign
	for node: Node3D in props:
		if is_instance_valid(node):
			node.free()
	props.clear()
	person.dress(kit)
	if r.wearing("extra.cap"):
		props.append(_block(person.head,Vector3(0,0.27,0.01),Vector3(0.52,0.12,0.48),Color("876f54")))
	if g.day.equipped("Schmuck"):
		props.append(_block(person.forearms[1],Vector3(0,-0.249,0.012),Vector3(0.155,0.045,0.158),Color("d4ae55")))
	if g.day.equipped("Rechte Hand"):
		props.append(_block(person.forearms[1],Vector3(0,-0.25,0),Vector3(0.07,0.06,0.35),Color("918e80")))
	if r.wearing("extra.lamp"):
		lamp = Node3D.new()
		person.forearms[0].add_child(lamp)
		lamp.position = Vector3(0,-0.29,0)
		props.append(lamp)
		var iron := Color("593d2e")
		for height: float in [-0.38,-0.14]:
			_block(lamp,Vector3(0,height,0),Vector3(0.22,0.05,0.22),iron)
		for edge: float in [-0.083,0.083]:
			_block(lamp,Vector3(edge,-0.19,0),Vector3(0.026,0.35,0.035),iron)
		_block(lamp,Vector3(0,-0.25,0),Vector3(0.161,0.23,0.161),Color("ffdc83") if r.state.lit else Color("664731"),r.state.lit)


func _process(_delta: float) -> void:
	if is_instance_valid(lamp):
		lamp.global_basis = Basis.IDENTITY


func refresh(g: Game,person: Actor,room: ShaderMaterial,street: ShaderMaterial) -> void:
	_dress(person,g)
	var w := g.w
	var r := g.rpg
	if w.room:
		room.set_shader_parameter("hand_light",float(r.state.lit))
		var burns := int(r.state.candle.get(w.room,0))>w.minute
		room.set_shader_parameter("table_light",float(burns))
		if burns and not is_instance_valid(candle):
			candle = _block(self,Vector3.ZERO,Vector3(0.1,0.26,0.1),Color("ead2a4"))
			_block(candle,Vector3.UP*0.19,Vector3(0.07,0.14,0.07),Color("ffd061"),true)
		if is_instance_valid(candle):
			var table := w.book.bounds[w.room].get_center()
			candle.position = Vector3(table.x+0.35,w.level()+1.015,table.y)
			candle.visible = burns
	else:
		street.set_shader_parameter("hand_light",float(r.state.lit))
		if is_instance_valid(candle):
			candle.visible = false
	for id: String in loose.keys():
		if not r.state.placed.has(id):
			loose[id].free()
			loose.erase(id)
	var count := 0
	for id: String in r.state.placed:
		var p: Dictionary = r.state.placed[id]
		var at := Vector2(p.x,p.y)
		var show_item: bool = p.room==w.room and p.type in ["Tisch","Regal","Boden"] and at.distance_squared_to(w.current())<900
		if not show_item:
			if loose.has(id):
				loose[id].visible = false
			continue
		var place_y := w.level() if w.room else w.map.height(at)
		if p.type!="Boden":
			at = w.book.bounds[w.room].get_center()+Vector2((count%3-1)*0.28,0.1)
			place_y += 0.84+0.13*(count/3)
			count += 1
		if not loose.has(id):
			var tint := Color("c48c52") if r.bread(id) else (Color("a5a1a0") if id==Game.Alltag.IRON else Color("b08566"))
			var prop := _block(self,Vector3.ZERO,Vector3(0.26,0.12,0.21),tint)
			_block(prop,Vector3.UP*0.065,Vector3(0.047,0.036,0.22),Color("ead6a4"))
			loose[id] = prop
		loose[id].visible = true
		loose[id].position = Vector3(at.x,place_y+0.085,at.y)
