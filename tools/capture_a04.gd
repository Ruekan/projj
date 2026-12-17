extends SceneTree

const Gallery := preload("res://scenes/a04.gd")


func _initialize() -> void:
	_run.call_deferred()


func _press(gallery: Gallery, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	gallery._unhandled_key_input(event)


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var gallery := (load("res://scenes/a04.tscn") as PackedScene).instantiate() as Gallery
	root.add_child(gallery)
	gallery.set_process(false)
	_press(gallery, KEY_LEFT)
	assert(gallery.item == 24)
	_press(gallery, KEY_DOWN)
	assert(gallery.group == 1 and gallery.item == 0)
	_press(gallery, KEY_END)
	_press(gallery, KEY_SPACE)
	assert(gallery.audio.playing)
	_press(gallery, KEY_UP)
	assert(not gallery.audio.playing)
	_press(gallery, KEY_UP)
	_press(gallery, KEY_D)
	_press(gallery, KEY_F)
	assert(gallery.paused and gallery.direction == 1 and gallery.index == 1)
	_press(gallery, KEY_HOME)
	_press(gallery, KEY_H)
	var sheet := Image.create_empty(744, 504, false, Image.FORMAT_RGBA8)
	var examples := [[0, 0], [1, 4], [3, 0], [2, 2], [4, 0], [5, 1], [5, 8], [5, 5], [6, 0]]
	for i: int in range(examples.size()):
		gallery.select(examples[i][0], examples[i][1])
		if i == 8:
			_press(gallery, KEY_H)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.resize(248, 168, Image.INTERPOLATE_NEAREST)
		shot.convert(Image.FORMAT_RGBA8)
		var proof := gallery.display.texture.get_image()
		proof.convert(Image.FORMAT_RGBA8)
		if shot.get_data() != proof.get_data():
			push_error("A04 Renderabweichung " + str(i))
			quit(1)
			return
		sheet.blit_rect(shot, Rect2i(0, 0, 248, 168), Vector2i(i % 3, i / 3) * Gallery.SIZE)
	sheet.resize(1488, 1008, Image.INTERPOLATE_NEAREST)
	if sheet.save_png(out.path_join("A04.png")) != OK:
		quit(1)
		return
	print("VISUAL A04 OK")
	quit(0)
