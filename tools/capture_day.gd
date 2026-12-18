extends SceneTree

const Game := preload("res://scenes/day.gd")
const Map := Game.Map


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var game: Game = (load("res://scenes/day.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var d := game.day
	var views := {
		"Markt":[Map.MARKET, Map.START], "Fassade":[Map.MARKET, Vector2(240, 280)],
		"Gasse":[Map.LANE, Vector2(240, 76)], "Laden":[Map.SHOP, Vector2(103, 99)],
		"Hof":[Map.YARD, Vector2(104, 80)], "Werkstatt":[Map.WORK, Vector2(203, 117)],
		"Lager":[Map.STORE, Vector2(98, 80)], "Eisen":[Map.STORE, Vector2(141, 72)],
		"Hilfe":[Map.STORE, Vector2(141, 72)], "Nacht":[Map.MARKET, Map.START]
	}
	var images := {}
	for label: String in views:
		game._show()
		d.t.room = views[label][0]
		d.t.foot = views[label][1]
		if label != "Markt":
			d.timeout = 0
		if label == "Laden" or label == "Eisen":
			game._use()
		if label == "Werkstatt":
			d.iron = Game.Day.Iron.LOAN
		else:
			d.iron = Game.Day.Iron.STOCK
		if label == "Hilfe":
			game._show("Pause")
		if label == "Nacht":
			d.advance(840)
		game.refresh()
		for i in range(2):
			await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.resize(248, 168, Image.INTERPOLATE_NEAREST)
		var digest := hash(shot.get_data())
		if images.has(digest) or shot.get_pixel(10, 10) == shot.get_pixel(122, 85):
			push_error("Standbild prüfen " + label)
			quit(1)
			return
		images[digest] = true
		shot.resize(744, 504, Image.INTERPOLATE_NEAREST)
		if shot.save_png(out.path_join("P02-" + label + ".png")) != OK:
			quit(1)
			return
	print("VISUAL P02 OK ", images.size())
	quit()
