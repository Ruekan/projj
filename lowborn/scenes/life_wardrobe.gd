extends RefCounted
## Bestehende K02-Teile kombinieren. Die Bewohner tragen keine Verweise auf Szenenknoten.
const Actor := preload("res://scenes/k02/actor.gd")
const Life := preload("res://game/city_life.gd")
const Look := Actor.Look
const Slot := Look.Slot
const Tailor := Actor.Tailor
const WOOL := ["b9a17c","8e9990","945444","c39555","627287","576950","ad7763","786078","877357","576e6d"]

class Outfit:
	var look := Look.new()
	var dye := -1
	var scale: Vector3
	var rhythm := 0.0
	var head: Mesh
	var top: Array
	var leg: Array
	var arm: Array

var outfits: Dictionary[String,Outfit] = {}
var heads := {}
var coats := {}
var boots := {}
var sleeves := {}
var pattern: Actor
var spread_work := false
var waiting: Array[Outfit] = []


func _cut(person: Life.Book.Person,rng: RandomNumberGenerator) -> Outfit:
	var o := Outfit.new()
	var guard := person.id.begins_with("npc.wache.") or person.id.begins_with("npc.guard.")
	var trade := person.role.to_lower()
	var apron := "schmied" in trade or "zuschnitt" in trade or "werkzeug" in trade or "backen" in trade
	var porter := "tragen" in trade or "träger" in trade or "verladen" in trade
	var cape := rng.randi_range(0,19)
	var gear := rng.randi_range(0,5)
	var parts := o.look.parts
	parts[Slot.BUILD] = rng.randi_range(0,2)
	parts[Slot.SKIN] = rng.randi_range(0,2)
	parts[Slot.HAIR] = rng.randi_range(0,3)
	parts[Slot.COLOR] = rng.randi_range(0,3)
	parts[Slot.TUNIC] = 4 if guard else rng.randi_range(0,3)
	parts[Slot.LEGS] = rng.randi_range(0,2)
	parts[Slot.SHOES] = rng.randi_range(0,2)
	parts[Slot.CLOAK] = 1 if guard else (0 if cape<15 or apron else (1 if cape<18 else cape-16))
	parts[Slot.SCARF] = 2 if guard else (0 if rng.randf()<0.52 else rng.randi_range(1,3))
	parts[Slot.GEAR] = (gear%2 if guard else (3 if apron else (2 if porter else mini(gear/3,1))))
	if not guard:
		o.dye = rng.randi_range(0,WOOL.size()-1)
	match person.id:
		Life.LENZ:
			parts.assign([2,0,1,3,2,1,0,1,2,1])
			o.dye = -1
		Life.RIKA:
			parts.assign([0,1,2,0,1,2,1,0,2,2])
			o.dye = -1
		"npc.smith.hanno":
			o.look = Look.new(3)
			o.dye = -1
		Life.VEIT:
			parts.assign([2,0,1,3,4,2,2,1,2,0])
	o.scale = o.look.build_scale()*Vector3(rng.randf_range(0.94,1.05),rng.randf_range(0.92,1.065),1.0)
	o.rhythm = rng.randf_range(0,37)
	return o


func _collect(nodes: Array[Node3D]) -> Array[Mesh]:
	var result: Array[Mesh] = []
	for n in nodes:
		for item: MeshInstance3D in n.get_children():
			result.append(item.mesh)
		n.free()
	return result


func _sew(o: Outfit) -> void:
	var p := o.look.parts
	var maker := Tailor.new(o.look)
	if o.dye>=0:
		maker.cloth = Color(WOOL[o.dye])
		maker.trim = maker.cloth.darkened(0.28)
	var h := Vector4i(p[1],p[2],p[3],p[7] if o.look.hooded() else 0)
	if not heads.has(h):
		var head := Node3D.new()
		maker.head(head)
		heads[h] = _collect([head])[0]
	o.head = heads[h]
	var b := Vector2i(p[5],p[6])
	if not boots.has(b):
		var leg: Array[Node3D] = [Node3D.new(),Node3D.new(),Node3D.new()]
		maker.leg(leg[0],leg[1],leg[2])
		boots[b] = _collect(leg)
	o.leg = boots[b]
	var a := Vector3i(p[4],p[1],o.dye)
	if not sleeves.has(a):
		var arm: Array[Node3D] = [Node3D.new(),Node3D.new()]
		maker.arm(arm[0],arm[1])
		sleeves[a] = _collect(arm)
	o.arm = sleeves[a]
	var c := [o.dye,p[1],p[4],p[6],p[7],p[8],p[9]]
	if not coats.has(c):
		var torso := Node3D.new()
		maker.torso(torso)
		coats[c] = _collect([torso])
	o.top = coats[c]


func prepare(owner: Node,sim: Life) -> void:
	pattern = Actor.new()
	pattern.visible = false
	owner.add_child(pattern)
	pattern.dress(Look.new(1))
	var used := {}
	for id: String in sim.book.people:
		var rng := RandomNumberGenerator.new()
		rng.seed = (id+"~Leinen").hash()
		var o := _cut(sim.book.people[id],rng)
		while used.has(str(o.look.parts)) and id not in Life.Book.FIRST:
			o = _cut(sim.book.people[id],rng)
		used[str(o.look.parts)] = true
		if spread_work:
			waiting.append(o)
		else:
			_sew(o)
		outfits[id] = o


func _rig(actor: Actor,model: Actor) -> void:
	# Geometrie und Material teilen, Gelenke und Gang bleiben pro Figur getrennt.
	actor.rig = model.rig.duplicate(0) as Node3D
	actor.add_child(actor.rig)
	actor.chest = actor.rig.get_child(model.chest.get_index()) as Node3D
	actor.head = actor.chest.get_child(model.head.get_index()) as Node3D
	actor.cargo = actor.chest.get_child(model.cargo.get_index()) as MeshInstance3D
	actor.thighs.clear()
	actor.shins.clear()
	actor.feet.clear()
	actor.arms.clear()
	actor.forearms.clear()
	# Beide Knochen der Zweigelenklösung liegen im selben Koordinatensystem.
	for i in range(model.thighs.size()):
		actor.thighs.append(actor.rig.get_child(model.thighs[i].get_index()) as Node3D)
		actor.shins.append(actor.rig.get_child(model.shins[i].get_index()) as Node3D)
		actor.feet.append(actor.rig.get_child(model.feet[i].get_index()) as Node3D)
		actor.arms.append(actor.chest.get_child(model.arms[i].get_index()) as Node3D)
		actor.forearms.append(actor.chest.get_child(model.forearms[i].get_index()) as Node3D)


func _wear(joint: Node3D,mesh: Mesh) -> void:
	(joint.get_child(0) as MeshInstance3D).mesh = mesh


func fit(actor: Actor,id: String) -> void:
	if not actor.rig:
		_rig(actor,pattern)
	var o := outfits[id]
	if not o.head:
		_sew(o)
	actor.appearance.parts.assign(o.look.parts)
	actor.rig.scale = o.scale
	actor.clock = o.rhythm
	_wear(actor.head,o.head)
	var slot := 0
	for part in actor.chest.get_children():
		if part is MeshInstance3D and part!=actor.cargo:
			part.visible = slot<o.top.size()
			if part.visible:
				part.mesh = o.top[slot]
			slot += 1
	for i in range(2):
		_wear(actor.thighs[i],o.leg[0])
		_wear(actor.shins[i],o.leg[1])
		_wear(actor.feet[i],o.leg[2])
		_wear(actor.arms[i],o.arm[0])
		_wear(actor.forearms[i],o.arm[1])
