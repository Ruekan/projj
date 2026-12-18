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
	for i in range(3):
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
	print("VISUAL K02 OK ",seen.size())
	quit()
