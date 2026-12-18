extends SceneTree
## Extra captures for the live fitting room. All movement uses the runtime joint solver.
const Game := preload("res://scenes/k02/showcase.gd")
var game: Game
var out: String
var seen := {}
var periods: Array[float] = []


func _initialize() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in range(4):
		await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	var digest := hash(pic.get_data())
	var colors := {}
	for y in range(6,pic.get_height(),12):
		for x in range(6,pic.get_width(),12):
			colors[pic.get_pixel(x,y).to_rgba32()] = true
	if seen.has(digest) or pic.get_size() != Game.Fitting.SIZE or colors.size()<60:
		push_error("Aufnahme prüfen " + name)
	seen[digest] = name
	if pic.save_png(out.path_join("K02-"+name+".png")) != OK:
		push_error("Datei " + name)


func _cycle(f: Game.Fitting) -> void:
	var actor := f.sample
	var duration := TAU/2.85
	if f.motion:
		duration = actor._cycle()*actor.rig.scale.z*16.0/f.SPEED[f.motion]
	periods.append(duration)
	var sheet := Image.create_empty(6*288,4*396,false,Image.FORMAT_RGBA8)
	var unique := {}
	for i in range(24):
		f.advance(duration/24.0)
		await RenderingServer.frame_post_draw
		var part := root.get_texture().get_image().get_region(Rect2i(96,96,288,396))
		part.convert(sheet.get_format())
		unique[hash(part.get_data())] = true
		sheet.blit_rect(part,Rect2i(0,0,288,396),Vector2i(i%6,floori(i/6.0))*Vector2i(288,396))
	if unique.size()<20 or sheet.save_png(out.path_join("K02-Zyklus%d.png"%f.motion))!=OK:
		push_error("Bewegung " + f.MOTIONS[f.motion])


func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	game = preload("res://scenes/k02.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game._show()
	game._key(KEY_K)
	var fitting := game.dressing
	var lineup := Image.create_empty(5*276,390,false,Image.FORMAT_RGBA8)
	for i in range(5):
		if i > 0:
			fitting.key(KEY_TAB)
			fitting.key(KEY_SPACE)
		for j in range(22+i):
			fitting.advance(1.0/60)
		await _shot("Anprobe%d" % i)
		var image := root.get_texture().get_image()
		image.convert(lineup.get_format())
		lineup.blit_rect(image,Rect2i(102,95,276,390),Vector2i(i*276,0))
		await _cycle(fitting)
	if lineup.save_png(out.path_join("K02-Figuren.png")) != OK:
		push_error("Figurenübersicht")
	var timing := FileAccess.open(out.path_join("K02-Zeiten.json"),FileAccess.WRITE)
	timing.store_string(JSON.stringify(periods))
	timing.close()
	fitting.key(KEY_SPACE)
	fitting.key(KEY_UP)
	fitting.key(KEY_RIGHT)
	fitting.key(KEY_RIGHT)
	fitting.angle = 2.54
	for j in range(30):
		fitting.advance(1.0/60)
	await _shot("Ranzen")
	fitting.key(KEY_TAB)
	fitting.key(KEY_TAB)
	game._key(KEY_ENTER)
	game.preview = true
	game.zoom = 0.39
	game.day.t.foot = Vector2(245,369)
	game.refresh()
	await _shot("Wald")
	game.day.t.room = Game.Map.STORE
	game.day.t.foot = Vector2(135,99)
	game.day.t.face = 0
	game.day.iron = Game.Day.Iron.LOAN
	game.zoom = 0.58
	game.refresh()
	await _shot("Transport")
	game.day.iron = Game.Day.Iron.STOCK
	game.refresh()
	await _shot("Lagerprobe")
	print("VISUAL ANPROBE OK ",seen.size()," ZYKLEN ",periods.size())
	quit()
