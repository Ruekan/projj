extends SceneTree
## Actual wall time between frames, independent of fixed simulation dt.
const Base := preload("res://scenes/day.gd")
const Game := preload("res://scenes/k02/showcase.gd")
const Map := Game.Map
const FRAMES := 120
const MARKET_VIEW := Vector2(245,369)
var seen := {}
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _measure(game: Base, label: String) -> void:
	for i in range(12):
		await RenderingServer.frame_post_draw
	var samples: Array[int] = []
	var last := Time.get_ticks_usec()
	for i in range(FRAMES):
		game.world.anim += 1.0/30.0
		if game is Game:
			game.hero.advance(1.0/30.0,Vector2.ZERO,Vector2.ZERO,false,false,false)
		game.refresh()
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append(now - last)
		last = now
	samples.sort()
	print("VISUAL K02 ", label, " frames=", FRAMES, " median_us=", samples[FRAMES/2],
		" p95_us=", samples[ceili(0.95 * FRAMES)-1])


func _shot(game: Game, label: String) -> bool:
	game._show()
	game.refresh()
	for j in range(4):
		await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	if shot.get_size() != Game.SIZES[game.style]:
		return false
	if label in ["Brunnen","D-Brunnen","D-Gasse","D-Nacht","D","D-Abend"]:
		# Compare the actual projected torso with and without the player.
		var chest := game.hero.position + Vector3.UP*1.25
		if label == "D-Gasse":
			chest = game.hero.chest.global_position + Vector3.UP*0.37
		var center := Vector2i(game.view.unproject_position(chest))
		game.hero.hide()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var empty := root.get_texture().get_image()
		game.hero.show()
		var visible_pixels := 0
		for y in range(center.y-12,center.y+12):
			for x in range(center.x-9,center.x+9):
				var diff := shot.get_pixel(x,y)-empty.get_pixel(x,y)
				if maxf(absf(diff.r),maxf(absf(diff.g),absf(diff.b)))>0.08:
					visible_pixels += 1
		print("VISUAL K02 ",label," pixels=",visible_pixels)
		if visible_pixels < (80 if label == "Brunnen" else 200):
			return false
	var colors := {}
	for y in range(4,shot.get_height(),12):
		for x in range(4,shot.get_width(),12):
			colors[shot.get_pixel(x,y).to_rgba32()] = true
	shot.resize(992,672,Image.INTERPOLATE_NEAREST)
	var digest := hash(shot.get_data())
	if colors.size() < 60 or seen.has(digest):
		return false
	seen[digest] = label
	return shot.save_png(out.path_join("K02-"+label+".png")) == OK


func _selected(game: Game) -> bool:
	var t := game.day.t
	game._key(KEY_4)
	var views := {
		"D-HUD":[Map.MARKET,Map.START,1.0], "D-Brunnen":[Map.MARKET,Vector2(214,322),1.0],
		"D-Tor":[Map.MARKET,Vector2(243,303),0.62], "D-Laden":[Map.SHOP,Vector2(104,104),0.81],
		"D-Feuer":[Map.WORK,Vector2(174,109),0.68], "D-Lager":[Map.STORE,Vector2(77,139),0.85],
		"D-Hof":[Map.YARD,Vector2(97,86),0.92], "D-Gasse":[Map.LANE,Vector2(226,94),0.62]
	}
	for label: String in views:
		t.room = views[label][0]
		t.foot = views[label][1]
		if not t.map.clear(t.room,t.foot):
			push_error("Ungültiger Standpunkt " + label)
			return false
		game.zoom = views[label][2]
		game.preview = label != "D-HUD"
		game.dusk_test = label in ["D-Tor","D-Hof"]
		game.night_test = label == "D-Gasse"
		if label == "D-Feuer":
			game.day.now = 12*60
			game.day.watch.schedule(game.day.now)
		if label == "D-Lager":
			game.day.now = 15*60
			game.day.watch.schedule(game.day.now)
		var quiet := label == "D-Gasse"
		if quiet:
			game.hero.dress(Game.Look.new(2))
		game.refresh()
		var direction := Vector2(0.9,0.44) if quiet else Vector2.DOWN
		game.hero.reset_motion(direction)
		for j in range(23):
			game.hero.advance(1.0/60,Vector2.RIGHT*0.036 if quiet else Vector2.ZERO,direction,quiet,false,false)
		if not await _shot(game,label):
			push_error("Ansicht " + label)
			return false
	return true


func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	var before: Base = preload("res://scenes/day.tscn").instantiate()
	root.add_child(before)
	before.set_physics_process(false)
	before.day.t.foot = MARKET_VIEW
	before._show()
	before.refresh()
	await _measure(before,"P02")
	before.queue_free()
	await process_frame
	var game: Game = preload("res://scenes/k02.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var t := game.day.t
	for i in range(Game.Setting.NAMES.size()):
		game.style = i
		t.room = Map.MARKET
		t.foot = MARKET_VIEW
		game.world.anim = 0.0
		game.preview = false
		game._show()
		game.refresh()
		var label: String = Game.Setting.TITLES[i]
		print("VISUAL K02 ",label," build_us=",game.build_us," triangles=",game.place.triangles)
		await _measure(game,label)
		game.preview = true
		if not await _shot(game,label):
			push_error("Markt " + label)
			quit(1)
			return
		if i == Game.Setting.SELECTED:
			game.dusk_test = true
			if not await _shot(game,"D-Abend"):
				push_error("Abend")
				quit(1)
				return
			game.dusk_test = false
		game.night_test = true
		if not await _shot(game,label+"-Nacht"):
			push_error("Nacht " + label)
			quit(1)
			return
		game.night_test = false
		t.room = Map.WORK
		t.foot = Vector2(165,125)
		if not await _shot(game,label+"-Werkstatt"):
			push_error("Werkstatt " + label)
			quit(1)
			return
	game.style = 0
	var views := {
		"Gasse":[Map.LANE,Vector2(240,83)], "Laden":[Map.SHOP,Vector2(104,104)],
		"Lager":[Map.STORE,Vector2(77,139)], "Hof":[Map.YARD,Vector2(97,86)],
		"HUD":[Map.MARKET,Map.START],
		"Brunnen":[Map.MARKET,Vector2(214,322)]
	}
	for label: String in views:
		t.room = views[label][0]
		t.foot = views[label][1]
		game.preview = label != "HUD"
		if not await _shot(game,label):
			push_error("Ansicht " + label)
			quit(1)
			return
	if not await _selected(game):
		quit(1)
		return
	print("VISUAL K02 OK ",seen.size())
	quit()
