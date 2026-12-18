extends "res://tests/markttag.gd"

const Land := Map.Land
const Landscape := preload("res://scenes/landscape.gd")
var out: String
var seen := {}
var sheet: Image


func _shot(label: String, overview := false) -> void:
	if not overview:
		game.refresh()
	for i in range(4):
		await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	var digest := hash(pic.get_data())
	check(pic.get_size()==Vector2i(992,672) and not seen.has(digest),"Bild "+label)
	check(pic.save_png(out.path_join("Welt-"+label+".png"))==OK,"Ausgabe "+label)
	pic.resize(372,252,Image.INTERPOLATE_LANCZOS)
	pic.convert(Image.FORMAT_RGBA8)
	sheet.blit_rect(pic,Rect2i(0,0,372,252),Vector2i(seen.size()%3*372,seen.size()/3*252))
	seen[digest] = label


func _start_at(x: float,z: float) -> void:
	var t := game.day.t
	t.foot = Vector2(x,z)*16
	t.room = t.map.land.district(t.foot)
	t.elevated = false
	check(t.map.clear(t.room,t.foot),"Standort "+str(t.foot/16))
	game.refresh()


func _march(x: float,z: float) -> void:
	game.refresh()
	var foot := game.day.t.foot
	var goal := Vector2(x,z)*16
	var n := ceili(foot.distance_to(goal)/95)
	var surface := game.place
	for i in range(n):
		var p := foot.lerp(goal,float(i+1)/n)
		_walk(p.x,p.y)
		check(game.place==surface and not game.menu and game.day.t.map.outside(game.day.t.room),"durchgehender Weg")


func _journey() -> void:
	var t := game.day.t
	game.zoom = 1.37
	_march(14.625,Land.GATE)
	_march(-42,Land.GATE)
	game.extra_turn = 1
	await _shot("Westtor")
	_march(Land.WEST,Land.GATE)
	check(not t.elevated,"unter dem Westtor")
	await _shot("Durchgang")
	_march(-58,Land.GATE)
	check(t.room=="street.land","Westausgang")
	game.preview = true
	game.extra_turn = 0
	_march(-58,37)
	_march(-67,37)
	await _shot("Wald")
	_march(-58,37)
	_march(-58,Land.GATE)
	_march(76,Land.GATE)
	game.extra_turn = -2
	await _shot("Osttor")
	_march(92,Land.GATE)
	check(t.room=="street.land" and not t.elevated,"Ostausgang")
	game.extra_turn = 0
	_march(100,Land.GATE)
	await _shot("Landstrasse")
	_march(114,19.5)
	await _shot("Muehle")
	_march(106,21)
	_march(104.5,26)
	_march(104.5,35)
	await _shot("Felder")
	_start_at(Land.STAIR,-32)
	game.preview = false
	_march(Land.STAIR,-36)
	await _shot("Treppe")
	_march(Land.STAIR,Land.NORTH)
	check(t.elevated and t.near().is_empty(),"auf der Mauer")
	_march(22,Land.NORTH)
	game.extra_turn = 3
	await _shot("Wehrgang")
	_march(Land.STAIR,Land.NORTH)
	_march(Land.STAIR,-33)
	check(not t.elevated and Land.height(t.foot,false)==0,"Abstieg")
	game.preview = true
	game.extra_turn = 0
	_start_at(15,23.5)
	await _shot("Markt")
	game.day.advance(19*60+15-game.day.minute(),true)
	_start_at(-15,23.5)
	await _shot("Abend")


func _panorama() -> void:
	# A test camera looks over the whole scene. Disable local occlusion for this image only.
	game.day.advance(1440-game.day.minute()+11*60,true)
	game.refresh()
	var landscape := game.get("landscape") as Landscape
	for node in landscape.distant:
		node.visible = true
	for house in game.place.neighbours:
		house.visible = true
	for node in landscape.foundations.values():
		node.visible = false
	game.place.roof_group.visible = true
	game.place.cutaway.visible = false
	for mesh in game.place.obstructions:
		mesh.material_override = game.place.material
	var center := Vector3(27,0,16)
	game.view.position = center+Vector3(0,226,123)
	game.view.far = 400
	game.view.size = 165
	game.view.look_at(center)
	await _shot("Panorama",true)


func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	sheet = Image.create_empty(1116,1008,false,Image.FORMAT_RGBA8)
	game = (load("res://scenes/markttag.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game._show()
	await _journey()
	await _panorama()
	check(sheet.save_png(out.path_join("Welt.png"))==OK,"Übersicht")
	for player in game.channels:
		player.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(300)
	await process_frame
	print("VISUAL Welt ",errors," / ",count," Bilder ",seen.size())
	quit(1 if errors else 0)
