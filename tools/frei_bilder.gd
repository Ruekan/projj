extends SceneTree
## Originalauflösung und kleine Kontaktbögen, keine automatischen Referenzupdates.
const Scene := preload("res://scenes/frei.gd")
var s: Scene
var dest: String
var failed := 0


func _initialize() -> void:
	dest = OS.get_cmdline_user_args()[0]
	_go.call_deferred()


func _pic(label: String) -> Image:
	for i in range(6):
		await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	if pic.is_empty() or pic.save_png(dest.path_join(label+".png"))!=OK:
		failed += 1
	return pic


func _go() -> void:
	s = Scene.new()
	root.add_child(s)
	if not s.life or not s.game:
		quit(1)
		return
	await _pic("start")
	s._key(KEY_SPACE)
	await _pic("menue")
	s._key(KEY_ESCAPE)
	s._key(KEY_M)
	s.board.over(Vector2(82,287))
	s.board.pin = "B-051"
	await _pic("karte")
	s._key(KEY_ESCAPE)
	s._key(KEY_P)
	s._key(KEY_O)
	if not "geladen" in s.board.message:
		failed += 1
	s._key(KEY_I)
	await _pic("inventar")
	s._key(KEY_ESCAPE)
	s._key(KEY_H)
	await _pic("hilfe")
	var minute := s.walker.minute
	for i in range(s.board.GUIDE.size()):
		s._key((KEY_1+i) as Key)
		if not s.board.help or s.board.topic!=i:
			failed += 1
		await _pic("hilfe-"+str(i+1))
		for group: Array in s.board.GUIDE[i].slice(1):
			for line: String in group:
				if ThemeDB.fallback_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>590:
					printerr("Zu breit ",line)
					failed += 1
	s._key(KEY_DOWN)
	if s.board.topic!=0 or s.walker.minute!=minute:
		failed += 1
	s.board.guide_click(Vector2(111,185))
	if s.board.topic!=1:
		failed += 1
	s._key(KEY_ESCAPE)
	s._key(KEY_SPACE)
	s._key(KEY_H)
	s._key(KEY_ESCAPE)
	if s.board.menu!="Handeln" or s.board.help:
		failed += 1
	s._key(KEY_ESCAPE)
	var home := s.walker.pos
	var local := s.walker.local
	s.walker.entry = "B-003.front"
	s.walker.pos = s.plan.doors[s.walker.entry].landing
	s.walker.room = "b003.werk"
	s.walker.local = Vector2(4,6.25)
	s._refresh_party()
	await _pic("schlafsaal")
	s.walker.entry = "B-001.front"
	s.walker.pos = home
	s.walker.room = "b001.stube"
	s.walker.local = local
	s._refresh_party()
	s._key(KEY_J)
	s.game.elapse(225)
	s.remaining = 0
	s.board.message = ""
	for light: String in ["tag","nacht"]:
		if light=="nacht":
			s.game.elapse(1200-s.walker.minute)
		for zoom: int in [12,38]:
			var sheet := Image.create(4*496,2*336,false,Image.FORMAT_RGBA8)
			for index in range(8):
				s.visit(index)
				s.zoom = zoom
				s.refresh()
				s.board.visible = false
				for f in range(6):
					await physics_frame
				var img := await _pic(light+str(zoom)+"-"+str(index))
				img.resize(496,336,Image.INTERPOLATE_LANCZOS)
				img.convert(Image.FORMAT_RGBA8)
				sheet.blit_rect(img,Rect2i(0,0,496,336),Vector2i(index%4*496,index/4*336))
				if s.cast.on_stage.size()>79 or s.life.residents.size()!=420:
					failed += 1
			sheet.save_png(dest.path_join(light+str(zoom)+".png"))
	if not s.cast.layers[3].playing:
		failed += 1
	s._key(KEY_J)
	# Die kurze Ausblendung abschließen, auch bei beschleunigten Bildfolgen.
	for i in range(35):
		await physics_frame
	for channel in s.cast.layers.values():
		if channel.playing:
			failed += 1
	s.board.visible = true
	s.walker.entry = "B-054.front"
	s.walker.pos = s.plan.doors[s.walker.entry].landing
	s.walker.room = "b054.saal"
	s.walker.local = Vector2(4,4)
	s.zoom = 20
	s.yaw = 7
	s._refresh_party()
	await _pic("schenke")
	s.queue_free()
	await process_frame
	await process_frame
	print("Stadtbilder Fehler ",failed)
	quit(1 if failed else 0)
