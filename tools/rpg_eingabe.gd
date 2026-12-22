extends SceneTree
## Kandidat am tatsächlichen Einstieg. Eigene Profile über validate.isolated.
const Scene := preload("res://scenes/frei.gd")
var s: Scene
var out: String
var failed := 0
var checks := 0


func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	go.call_deferred()


func expect(ok: bool,reason: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("FEHLER ",reason)


func press(k: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = k
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await physics_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await physics_frame


func click(point: Vector2,button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await physics_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await physics_frame


func shot(label: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	expect(not pic.is_empty() and pic.save_png(out.path_join(label+".png"))==OK,label)


func choose(id: String) -> bool:
	var n := 0
	while n<s.book.rows.size():
		if s.book.choices and s.book.choices[0].id==id:
			await press(KEY_ENTER)
			return true
		await press(KEY_DOWN)
		n += 1
	expect(false,"Auswahl "+id)
	return false


func go() -> void:
	change_scene_to_file("res://scenes/abend.tscn")
	await scene_changed
	s = current_scene as Scene
	if not s or not s.game or not s.book.visible:
		quit(1)
		return
	if "--gebaut" in OS.get_cmdline_user_args():
		expect(s.street.get("ready_meshes")==true and not s.shapes.is_empty(),"Exportierte Sektoren geladen")
	if "--fortsetzen" in OS.get_cmdline_user_args():
		await restart()
		return
	await shot("titel")
	expect(s.book.boot and s.walker.minute==420,"Frisches Profil pausiert")
	if not await choose("sys.new"):
		quit(1)
		return
	expect(not s.book.visible and s.walker.room=="b001.stube","Beginn")
	await press(KEY_I)
	await press(KEY_2)
	expect(s.book.tab==1 and s.book.rows.size()==10,"Zehn Plätze")
	await shot("koerper")
	await click(Vector2(160,338),MOUSE_BUTTON_RIGHT)
	expect(s.book.selected.get("item")=="extra.shoes" and s.book.action==0,"Rechtsklick auf Schuhe")
	await press(KEY_H)
	await press(KEY_ESCAPE)
	expect(s.book.action==0 and not s.book.help,"Hilfe erhält Auswahl")
	await press(KEY_ENTER)
	expect(not s.game.rpg.wearing("extra.shoes"),"Schuhe aus")
	await click(Vector2(94,121))
	await shot("rucksack")
	await click(Vector2(561,347))
	expect(s.game.rpg.wearing("extra.shoes"),"Schuhe per Maus anziehen")
	await press(KEY_4)
	await shot("koennen")
	await press(KEY_5)
	await press(KEY_ENTER)
	await press(KEY_ENTER)
	expect(s.game.rpg.state.aspiration=="home","Vorhaben")
	await press(KEY_6)
	await press(KEY_ENTER)
	await press(KEY_ENTER)
	for letter: String in "Am Kai":
		s.book.key(KEY_NONE,letter.unicode_at(0))
	await press(KEY_ENTER)
	expect(s.game.rpg.state.notes.has("Am Kai"),"Notiz")
	await shot("chronik")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	expect(s.book.mode=="menu" and not s.book.boot,"Pause")
	if await choose("sys.settings"):
		await shot("einstellungen")
		await choose("sys.scale")
		await choose("sys.bind/0")
		await press(KEY_B)
		expect(s.book.input_key(KEY_B)==KEY_I,"Taste umbelegt")
		await press(KEY_ESCAPE)
		await press(KEY_ESCAPE)
		await press(KEY_B)
		expect(s.book.visible,"Neue Taste")
		await press(KEY_ESCAPE)
	await press(KEY_M)
	await press(KEY_2)
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	expect(s.board.pin=="B-001","Filter und Markierung")
	await press(KEY_ESCAPE)
	await press(KEY_P)
	if await choose("sys.save"):
		await shot("ablage")
		await choose("sys.write/0")
	expect(not s.book.visible,"Speichern")
	s.game.rpg.state.notes.clear()
	await press(KEY_O)
	if await choose("sys.load/0"):
		expect(s.book.waiting,"Vor dem Laden bestätigen")
		await shot("warnung")
		await _guard()
		await press(KEY_ESCAPE)
		expect(s.game.rpg.state.notes.is_empty(),"Abbruch behält Zustand")
		await press(KEY_ENTER)
		await _guard()
		await press(KEY_ENTER)
	expect(s.game.rpg.state.notes.has("Am Kai"),"Nach Laden gleiche Notiz")
	var wardrobe := s.cast.wardrobe
	var start := Time.get_ticks_msec()
	while not wardrobe.waiting.is_empty() and Time.get_ticks_msec()-start<18000:
		await process_frame
	expect(wardrobe.outfits.size()==420 and wardrobe.waiting.is_empty(),"420 individuelle Ausstattungen")
	var complete := 0
	for outfit in wardrobe.outfits.values():
		if outfit.head and outfit.leg.size()==3 and outfit.arm.size()==2 and not outfit.top.is_empty():
			complete += 1
	expect(complete==420,"Alle Köpfe, Arme, Beine und Röcke vorhanden")
	expect(s.cast.pool.size()+s.cast.on_stage.size()==79,"79 Darsteller nach der Erstansicht")
	print("RPG Bedienung · Fehler ",failed," / ",checks)
	quit(1 if failed>0 else 0)


func _guard() -> void:
	var deadline := Time.get_ticks_msec()+305
	while Time.get_ticks_msec()<deadline:
		await process_frame


func restart() -> void:
	expect(s.book.choices[0].id=="sys.load/0","Fortsetzen angeboten")
	expect(s.book.input_key(KEY_B)==KEY_I,"Belegung nach Prozesswechsel")
	if not await choose("sys.load/0"):
		quit(1)
		return
	expect(s.game.rpg.state.notes.has("Am Kai"),"Notiz nach Prozesswechsel")
	await shot("fortgesetzt")
	for i in 3:
		root.size = [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(3840,2160)][i]
		for frame in 6:
			await RenderingServer.frame_post_draw
		var point := root.get_final_transform()
		await click(point*Vector2(303,630))
		expect(s.book.visible,"Maus öffnet Tasche "+str(root.size))
		if not s.book.visible:
			quit(1)
			return
		s.book.size_index = i
		s.book.queue_redraw()
		await click(point*Vector2(226,122))
		expect(s.book.tab==1,"Maus wechselt zu Körper")
		await shot("schrift-"+str(i))
		await click(point*Vector2(832,623))
		expect(not s.book.visible,"Maus schließt Buch")
		await click(point*Vector2(535,635))
		expect(s.board.help,"Maus öffnet Hilfe")
		await click(point*Vector2(873,87))
		expect(not s.board.help,"Maus schließt Hilfe")
		print("Fenster ",root.size," Schrift ",i)
	s.game.elapse(1441-s.walker.minute)
	for frame in 3:
		await physics_frame
	expect(s.book.preview(4).contains("Tag 2"),"Sicherung am Folgetag")
	print("RPG Neustart · Fehler ",failed," / ",checks)
	quit(1 if failed>0 else 0)
