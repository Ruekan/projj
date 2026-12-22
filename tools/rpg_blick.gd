extends SceneTree
## R14. Vier Kamerarichtungen je Viertel, beide Zoomgrenzen, Tag und Nacht.
const Scene := preload("res://scenes/frei.gd")
var dest: String
var failed := 0
var count := 0


func _initialize() -> void:
	dest = OS.get_cmdline_user_args()[0]
	go.call_deferred()


func go() -> void:
	change_scene_to_file("res://scenes/frei.tscn")
	await scene_changed
	var s := current_scene as Scene
	if not s or not s.game:
		quit(1)
		return
	s.set_physics_process(false)
	s.board.visible = false
	for time: int in [620,1250]:
		s.game.elapse(time-s.walker.minute)
		for zoom: int in [12,38]:
			for turn: int in [0,2,4,6]:
				var sheet := Image.create(4*397,2*269,false,Image.FORMAT_RGBA8)
				for area in 8:
					s.visit(area)
					s.yaw = turn
					s.zoom = zoom
					s.refresh()
					for frame in range(9):
						s.cast.advance(1.0/60,s.walker,false)
						await RenderingServer.frame_post_draw
					var pic := root.get_texture().get_image()
					if pic.is_empty() or s.game.life.residents.size()!=420 or s.cast.on_stage.size()>79 or s.walker.minute!=time:
						failed += 1
						continue
					pic.resize(397,269,Image.INTERPOLATE_LANCZOS)
					pic.convert(Image.FORMAT_RGBA8)
					sheet.blit_rect(pic,Rect2i(0,0,397,269),Vector2i((area%4)*397,(area/4)*269))
					count += 1
				if sheet.save_png(dest.path_join("blick-%d-%d-%d.png"%[time,zoom,turn]))!=OK:
					failed += 1
	print(count," Ansichten · Fehler ",failed)
	quit(1 if failed>0 or count!=128 else 0)
