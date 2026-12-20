extends SceneTree
const Game := preload("res://scenes/stadtleben.gd")
const Life := Game.Life
var scene: Game
var out: String
var errors := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool,reason: String) -> void:
	if not ok:
		errors += 1
		if errors<=8:
			printerr("Straße ",reason)


func photo(label: String) -> void:
	scene.refresh()
	for i in range(5):
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png(out.path_join(label+".png"))==OK,label)


func market(key: String) -> void:
	scene.walker.pos = scene.plan.points[key]+Vector2(0,3.8)
	scene.walker.facing = Vector2.UP
	scene.hero.reset_motion(Vector2.UP)
	scene.yaw = 4
	scene.zoom = 20
	scene.refresh()
	scene.cast.advance(1.0/60,scene.walker,false)
	var points := PackedVector2Array()
	var styles := {}
	var count := 0
	var gap := 99.0
	for id in scene.cast.on_stage:
		var r := scene.life.residents[id]
		if r.trail or r.at!=key:
			continue
		var actor := scene.cast.on_stage[id]
		var point := Vector2(actor.position.x,actor.position.z)
		styles[str(actor.appearance.parts)] = true
		for other in points:
			var d := point.distance_to(other)
			count += int(d<0.85)
			gap = minf(gap,d)
		points.append(point)
	print(key," ",points.size()," Paare <0,85 m ",count," Minimum ",snappedf(gap,0.001)," Varianten ",styles.size())
	check(count==0 and styles.size()==points.size(),"Abstand und Vielfalt "+key)
	if key in ["33","43"]:
		check(points.size()==(22 if key=="33" else 21) and gap>=1.15,"Marktbesetzung "+key)
	print("Viertel ",scene.plan.district(scene.plan.points[key]))
	await photo(key)


func run() -> void:
	out = OS.get_cmdline_user_args()[0]
	scene = (load("res://scenes/stadtleben.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	scene.set_physics_process(false)
	scene.life.jump(3*1440+1054-scene.walker.minute)
	scene._bind(scene.life,Life.VEIT)
	var silhouettes := {}
	for id in scene.cast.wardrobe.outfits:
		var cut := scene.cast.wardrobe.outfits[id]
		silhouettes[str(cut.look.parts)] = true
		check(cut.head and cut.leg.size()==3 and cut.arm.size()==2 and cut.top.size() in [1,2],"Figur "+id)
	check(silhouettes.size()==420,"Figurenkombinationen")
	for district: String in ["33","26","65","12","56","63","32","71","43"]:
		await market(district)
	for frame in range(150):
		scene.walker.advance(1.0/60)
		scene.cast.advance(1.0/60,scene.walker,false)
		if frame in [48,149]:
			await photo("gehen"+str(frame))
	scene.life.jump(180)
	scene.zoom = 35
	scene.yaw = 7
	scene.cast.advance(1.0/60,scene.walker,false)
	await photo("Abend")
	scene.queue_free()
	await process_frame
	print("Straßen Fehler ",errors)
	quit(1 if errors else 0)
