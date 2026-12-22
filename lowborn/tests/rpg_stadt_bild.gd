extends SceneTree
## G12/G14. Tatsächliche Szene. Optional -- --bilder=<Ordner> für eigene Bilder.
const Free := preload("res://scenes/frei.gd")
const View := preload("res://scenes/stadttag.gd")
const Town := View.City
var scene: Free
var view: View
var g: Free.Game
var count := 0
var failures := 0
var places := 0
var folder := ""


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--bilder="):
			folder = a.trim_prefix("--bilder=")
	call_deferred("_test")


func check(ok: bool,reason: String) -> void:
	count += 1
	if not ok:
		failures += 1
		if failures<=24:
			print("FEHLER R14 ",reason)


func _at(p: Vector2) -> void:
	g.w.room = ""
	g.w.entry = ""
	g.w.local = Vector2.ZERO
	g.w.pos = p
	g.area.current_room = "-"
	scene.cast.advance(0.01,g.w,false)
	scene.refresh()


func _tone(p: Vector2,origin: Vector2,key: int) -> void:
	_at(p)
	places += 1
	var initial := g.context(false)
	var options := g.actions(initial)
	var muted := view.emissions()
	check(muted.has(key),"Quelle %d bei %s"%[key,str(p)])
	if not muted.has(key):
		return
	var actual: Vector3 = muted[key]
	check(Vector2(actual.x,actual.z).distance_to(origin)<0.001,"Ursprung "+str(places))
	var offset := actual-view.listener.position
	var side := 0.0
	for i: int in [0,4]:
		scene.yaw = i
		scene.refresh()
		view.show_day(true)
		var source := view.sources[key]
		check(source.stream!=null and source.position.distance_to(actual)<0.001,"Ton "+str(places))
		var right := view.listener.basis.x
		if i==0:
			side = offset.dot(right)
		else:
			check(absf(side+offset.dot(right))<0.02,"Gegenrichtung "+str(places))
		var caption := view.heard
		view.show_day(false)
		check(not source.playing and view.heard==caption and not caption.is_empty(),"Stumm mit Hinweis "+str(places))
		check(g.actions(g.context(false))==options,"Handlungen "+str(places))
	check(muted==view.emissions(),"Akustik unverändert "+str(places))


func _sample() -> void:
	for id: String in ["33","16","47","12","81"]:
		var well := g.w.map.wells[id]
		for side: int in [-1,1]:
			_tone(well+Vector2.RIGHT*side*1.86,well,18)
	for house: String in ["B-021","B-110","B-158","B-174","B-188"]:
		var entry := g.w.map.doors[house+".front"]
		for side: int in [-1,1]:
			_tone(entry.landing+entry.normal.orthogonal()*0.43*side,entry.at,30 if house=="B-188" else 29)
	var stands := 0
	for piece: View.Layout.Piece in g.area.layout.pieces:
		if piece.kind!="stand" or stands>=5:
			continue
		stands += 1
		for side: int in [-1,1]:
			_tone(piece.center+piece.out*(piece.half.y+0.59)+piece.side*0.29*side,piece.center,7)
	check(places==30,"30 Hörorte vor Ort")
	for id: int in [10,11,12]:
		check(not view.sources.has(id),"Keine Schritte "+str(id))
	var outside := view.gain(18)
	g.w.room = "b001.stube"
	g.w.entry = "B-001.front"
	g.w.local = Vector2(4,4)
	view.show_day(true)
	check(view.gain(18)<=outside-12 and view.sources[13].stream!=null,"Dämpfung und Tür")
	view.show_day(false)


func _image(label: String) -> void:
	if folder.is_empty() or DisplayServer.get_name()=="headless":
		return
	# Nach dem Ortswechsel auch das HUD wie im normalen Spiel aktualisieren.
	scene.board.message = ""
	scene.remaining = 0.0
	scene._facts()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image!=null and image.save_png(folder.path_join(label+".png"))==OK,"Bild "+label)


func _test() -> void:
	scene = (load("res://scenes/frei.tscn") as PackedScene).instantiate() as Free
	root.add_child(scene)
	scene.set_physics_process(false)
	g = scene.game
	for child: Node in scene.get_children():
		if child is View:
			view = child as View
	if not view or not g:
		print("FEHLER R14 Stadtansicht im freien Leben fehlt")
		quit(1)
		return
	g.elapse(480-g.w.minute)
	var layout := g.area.layout
	print("R14 Stadtmöbel · Feuerstellen ",layout.counts.get("herd",0)," · Pferde ",layout.counts.get("pferd",0))
	check(layout.counts.has("herd") and layout.counts.has("pferd"),"Geprüfte Randflächen")
	for door: View.Atlas.Door in g.w.map.doors.values():
		check(not layout.blocked(door.landing),"Landung "+door.id)
	for piece: View.Layout.Piece in layout.pieces:
		if piece.kind in ["herd","pferd"]:
			check(layout.blocked(piece.center),"Stellfläche "+piece.kind)
			_at(piece.center+piece.out*(piece.half.y+0.62))
			check(view.emissions().has(17 if piece.kind=="herd" else 31),"Hörbare Randnutzung "+piece.kind)
	_sample()
	scene.yaw = 7
	scene.zoom = 17
	var p := g.w.map.doors["B-001.front"].landing
	_at(p)
	check(not view.cloud.visible and view.props.mesh!=null,"P05 bei Tageslicht")
	var sun := scene.sun.light_energy
	await _image("P05-Tag")
	g.elapse(855-g.w.minute)
	_at(p)
	check(view.cloud.visible and view.shower.visible and scene.sun.light_energy<sun,"P05 bei Regen")
	check(not view.emissions().has(17),"Keine offene Glut im Regen")
	await _image("P05-Regen")
	g.elapse(1170-g.w.minute)
	_at(p)
	check(not view.cloud.visible and not view.shower.visible and scene.sun.light_energy<sun,"P05 am Abend")
	await _image("P05-Licht")
	print("R14 Stadt · Tonorte ",places," · Fehler ",failures," / ",count)
	scene.queue_free()
	quit(1 if failures else 0)
