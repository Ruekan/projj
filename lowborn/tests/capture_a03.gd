extends SceneTree

const World := preload("res://scenes/a03.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var world: World = (load("res://scenes/a03.tscn") as PackedScene).instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	var shots := {
		"Tag": [World.START, 0.0], "Abend": [World.START, 0.25],
		"Nacht": [World.START, 0.5], "Schmiede": [Vector2(740, 123), 0.25],
		"Hinter": [Vector2(201, 196), 0.0], "Vor": [Vector2(201, 224), 0.0],
		"Markt": [Vector2(257, 215), 0.19]
	}
	var images: Dictionary[String, Image] = {}
	for label: String in shots:
		world.light.phase = shots[label][1]
		world._place(label == "Schmiede", shots[label][0])
		for i: int in range(2):
			await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.resize(248, 168, Image.INTERPOLATE_NEAREST)
		images[label] = shot
		var preview := shot.duplicate() as Image
		preview.resize(744, 504, Image.INTERPOLATE_NEAREST)
		if preview.save_png(out.path_join("A03-" + label + ".png")) != OK:
			quit(1)
			return
		if label == "Hinter" or label == "Vor":
			world.player.visible = false
			await RenderingServer.frame_post_draw
			var empty := root.get_texture().get_image()
			empty.resize(248, 168, Image.INTERPOLATE_NEAREST)
			world.player.visible = true
			var count := 0
			for y: int in range(95, 128):
				for x: int in range(112, 136):
					if empty.get_pixel(x, y) != shot.get_pixel(x, y):
						count += 1
			if count < 100:
				push_error("A03 Figur verdeckt " + label)
				quit(1)
				return
	var noon := _brightness(images["Tag"])
	var evening := _brightness(images["Abend"])
	var midnight := _brightness(images["Nacht"])
	if noon - evening < 0.015 or evening - midnight < 0.015 or midnight < 0.07:
		push_error("A03 Lichtwechsel %f / %f / %f" % [noon, evening, midnight])
		quit(1)
		return
	var comparison := Image.create_empty(496, 336, false, images["Tag"].get_format())
	for i: int in range(4):
		var key: String = ["Tag", "Abend", "Nacht", "Schmiede"][i]
		comparison.blit_rect(images[key], Rect2i(0, 0, 248, 168), Vector2i(i % 2, i >> 1) * Vector2i(248, 168))
	comparison.resize(1488, 1008, Image.INTERPOLATE_NEAREST)
	if comparison.save_png(out.path_join("A03.png")) != OK:
		quit(1)
		return
	print("VISUAL A03 OK")
	quit(0)


func _brightness(shot: Image) -> float:
	var total := 0.0
	for y: int in range(shot.get_height()):
		for x: int in range(shot.get_width()):
			total += shot.get_pixel(x, y).get_luminance()
	return total / (shot.get_width() * shot.get_height())
