extends SceneTree
## Festes Straßenbild aus dem echten Grundriss in der isolierten Exportkopie.
const Street := preload("res://scenes/viertelbild.gd")
const Atlas := Street.Atlas
const Layout := preload("res://rules/tour_frontages.gd")


func _initialize() -> void:
	if not "--exportkopie" in OS.get_cmdline_user_args():
		quit(1)
		return
	var plan := load(Atlas.FILE) as Atlas
	if not plan.prepare() or ResourceLoader.exists(Street.SHELL):
		quit(1)
		return
	var started := Time.get_ticks_msec()
	var layout := Layout.new(plan)
	var street := Street.new(layout)
	street.build(plan)
	var shapes: Dictionary[Vector2i,ArrayMesh] = {}
	for id: Vector2i in street.batches:
		shapes[id] = street.batches[id].mesh()
	var built := Time.get_ticks_msec()-started
	var archive := Resource.new()
	archive.set_meta("catalog",plan.source.catalog)
	archive.set_meta("tiles",shapes)
	archive.set_meta("mask",street.ground_mask.get_data())
	archive.set_meta("lamps",street.lamps)
	archive.set_meta("hearths",street.hearths)
	if ResourceSaver.save(archive,Street.SHELL,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	var other := Street.new(layout)
	var restored: Dictionary[Vector2i,ArrayMesh] = {}
	started = Time.get_ticks_msec()
	if not other.restore_static(plan,restored):
		quit(1)
		return
	var elapsed := Time.get_ticks_msec()-started
	if other.nearby!=street.nearby or other.lamps!=street.lamps or other.hearths!=street.hearths or other.ground_mask.get_data()!=street.ground_mask.get_data() or restored.size()!=shapes.size():
		quit(1)
		return
	for id: Vector2i in shapes:
		if not restored.has(id) or restored[id].surface_get_arrays(0)!=shapes[id].surface_get_arrays(0):
			push_error("Sektor weicht ab "+str(id))
			quit(1)
			return
	print("Stadtbild geprüft · ",shapes.size()," Sektoren · Aufbau ",built," ms · Lesen ",elapsed," ms")
	quit(0)
