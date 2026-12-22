extends SceneTree
## Zwei frische Starts. Wegwahl per Raster, alle Schritte und Entscheidungen
## mit Tastaturereignissen im geladenen Spiel. Kein Versetzen der Figur.
const GameScene = preload("res://scenes/frei.gd")
var s: GameScene
var out: String
var grid := AStarGrid2D.new()
const STEP := 0.55
var last := Vector2.ZERO
var marched := 0.0
var tests := 0
var rear := 0
var failed := 0


func _initialize() -> void:
	go.call_deferred()


func initplay() -> void:
	out = OS.get_cmdline_user_args()[0]
	change_scene_to_file("res://scenes/frei.tscn")
	await scene_changed
	s = current_scene as GameScene
	await physics_frame
	await physics_frame
	print("START ",s.walker.current()," ",s.walker.room," minute ",s.walker.minute," yaw ",s.yaw)


func setkey(k: Key,pressed: bool) -> void:
	var input := InputEventKey.new()
	input.keycode = k
	input.pressed = pressed
	Input.parse_input_event(input)
	Input.flush_buffered_events()


func press(k: Key) -> void:
	setkey(k,true)
	await physics_frame
	setkey(k,false)
	await physics_frame


func snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png(out.path_join(label+".png"))==OK,"Bild "+label)


func note(label: String) -> void:
	var c := s.game.context()
	var choices: PackedStringArray = []
	for a: Dictionary in s.game.actions(c):
		choices.append(a.id+(" X" if a.get("disabled","") else ""))
	print(label," ",s.walker.minute," ",s.walker.current()," ",s.walker.room," ",c.house," ",c.door," ",s.board.menu," ",s.board.hint," ",s.board.message," ",s.board.wallet," ",choices)


func gridprep() -> void:
	grid.region = Rect2i(22,231,658,477)
	grid.cell_size = Vector2.ONE*STEP
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in range(grid.region.position.y,grid.region.end.y):
		for x in range(grid.region.position.x,grid.region.end.x):
			var cell := Vector2i(x,y)
			var p := Vector2(cell)*STEP
			var solid := not s.walker.clear(p) or not s.walker.clear(p+Vector2(0.13,0.13)) or not s.walker.clear(p-Vector2(0.13,0.13))
			if solid: grid.set_point_solid(cell)
	print("Begehbare Wege geprüft")


func nearest(p: Vector2) -> Vector2i:
	var cell := Vector2i((p/STEP).round())
	if not grid.is_point_solid(cell): return cell
	var best := cell
	var dist := INF
	for a in range(-4,5):
		for b in range(-4,5):
			var c := cell+Vector2i(a,b)
			var d: float = p.distance_squared_to(Vector2(c)*STEP)
			if not grid.is_point_solid(c) and d<dist:
				dist = d
				best = c
	return best


func moveinput(dir: Vector2) -> void:
	var keys := [KEY_W,KEY_A,KEY_S,KEY_D]
	for i in range(4):
		var v := Vector2.UP.rotated(-i*PI/2).round()
		if (last.dot(v)>0.1)!=(dir.dot(v)>0.1):
			setkey(keys[i],dir.dot(v)>0.1)
	last = dir


func steer(goal: Vector2,epsilon := 0.115) -> bool:
	var idle := 0
	for i in range(290):
		var here := s.walker.current()
		var v := goal-here
		if v.length()<epsilon:
			return true
		var axis := v.rotated(s.yaw*PI/4).normalized()
		moveinput(Vector2(roundf(axis.x),roundf(axis.y)))
		await physics_frame
		var dist := s.walker.current().distance_to(here)
		marched += dist
		if Engine.get_physics_frames()%17==0: facecheck()
		if dist<0.003: idle += 1
		else: idle = 0
		if idle>=9: break
	print("STUCK ",s.walker.current()," goal ",goal," yaw ",s.yaw)
	moveinput(Vector2.ZERO)
	return false


func arrive(key: String) -> bool:
	var goal := s.plan.doors[key+".front"].landing
	var path := grid.get_point_path(nearest(s.walker.pos),nearest(goal))
	if not path:
		print("NO PATH ",key)
		return false
	setkey(KEY_SHIFT,true)
	for p in path:
		if not await steer(p,0.157): return false
	if not await steer(goal,0.17): return false
	moveinput(Vector2.ZERO)
	setkey(KEY_SHIFT,false)
	for i in range(10): await physics_frame
	note(key)
	print("DISTANZ ",marched)
	return s.game.context().door==key+".front"


func interior(to: String) -> bool:
	for k in s.walker.book.rooms[s.walker.room].passages:
		var link := s.walker.book.passages[k]
		if s.walker.book.other(link,s.walker.room)==to:
			var goal := s.walker.book.point(link,s.walker.room)
			if not await steer(goal,0.35): return false
			moveinput(Vector2.ZERO)
			for i in range(8): await physics_frame
			note("innen")
			await press(KEY_E)
			note("wechsel")
			return s.walker.room==to
	return false


func take(id: String,shot := "") -> bool:
	if not s.board.menu: await press(KEY_SPACE)
	if shot: await snap(shot)
	for i in range(s.board.options.size()):
		var act: Dictionary = s.board.options[i]
		if act.id==id and not act.get("disabled",""):
			while s.board.cursor<i: await press(KEY_DOWN)
			while s.board.cursor>i: await press(KEY_UP)
			await press(KEY_ENTER)
			while s.waiting>0: await physics_frame
			note(id)
			return true
	print("KEINE AUSWAHL ",id)
	await press(KEY_ESCAPE)
	return false


func expect(ok: bool,detail: String) -> void:
	if not ok:
		failed += 1
		if failed<10:
			print("FEHLER ",detail)


func facecheck() -> void:
	var c := s.game.context(false)
	var posts := s.game.watch.posts(c)
	var eyes := GameScene.Game.Wache.Senses._origins(c,posts)
	var result := GameScene.Game.Wache.Senses.observe(c,posts,s.game.watch.data,0.0,false)
	for id: String in eyes:
		var eye: Dictionary = eyes[id]
		if not s.cast.on_stage.has(id) or eye.distance<1.6 or eye.distance>8 or eye.sleep:
			continue
		var forward := s.cast.on_stage[id].transform.basis.z
		var face := Vector2(forward.x,forward.z).normalized()
		tests += 1
		var body := s.cast.on_stage[id].position
		expect(eye.pos.distance_to(Vector2(body.x,body.z))<0.01,"Abweichender Standort "+id)
		expect(face.dot(eye.face)>0.999,"Abweichende Blickrichtung "+id)
		if face.dot(eye.pos.direction_to(c.pos))< -0.5:
			rear += 1
			expect(not result.witnesses.get(id,{}).get("seen",false),"Sicht im Rücken "+id)


func evidence() -> void:
	var d := s.game.day.data
	print("ZUSTAND ",s.walker.minute," ",d.cash," K, Hunger ",d.hunger," Tuch ",d.items["cloth.01"].holder," vermisst ",d.cloth_loss," Akten ",s.game.watch.data.files.size()," Nachrichten ",s.game.watch.data.mail.size()," Warnung ",s.game.watch.data.warning)
	for entry: Dictionary in s.game.watch.data.files.values():
		print("Fall ",entry.id," ",entry.owner," ",entry.items," ",entry.fee," K, Zeugen ",entry.witnesses.size()," zugestellt ",entry.informed," entschieden ",entry.get("decision","-"))


func pause_to(t: int) -> void:
	var tries := 0
	while s.walker.minute<t and tries<50:
		tries += 1
		await press(KEY_N)
		while s.waiting>0: await physics_frame
		if s.game.day.data.jail: break


func work() -> bool:
	if not await interior(""): return false
	if not await arrive("B-005"): return false
	expect("Lastenzettel" in s.board.hint,"Auftrag am Eingang sichtbar")
	await snap("arbeit")
	await press(KEY_R)
	await press(KEY_R)
	await snap("arbeit-seite")
	await press(KEY_Q)
	await press(KEY_Q)
	if not await take("a.work","annehmen"): return false
	expect(s.board.pin=="B-002" and s.walker.loaded,"Last und Richtung")
	await press(KEY_P)
	await press(KEY_O)
	expect(s.board.pin=="B-002" and s.walker.loaded and "geladen" in s.board.message,"Auftrag nach Ladung")
	if not await arrive("B-002"): return false
	if not await take("a.deliver","abgeben"): return false
	expect(s.game.day.data.cash==3 and not s.walker.loaded,"Lohn und Entlastung")
	expect(s.board.pin.is_empty(),"Wegweiser nach Entlohnung")
	await press(KEY_P)
	note("gespeichert")
	if not await arrive("B-039"): return false
	await pause_to(480)
	await snap("warteende")
	expect(not s.board.message.contains("Die Zeit vergeht"),"Zwischenzeit entfernt")
	if not await take("a.bread","brotkauf"): return false
	if not await take("a.eat"): return false
	if not await arrive("B-003"): return false
	await snap("obdach")
	await press(KEY_SPACE)
	await snap("vorbett")
	expect(s.game.day.data.cash==1 and s.game.day.data.hunger<10,"Brot und Restgeld")
	for choice: Dictionary in s.board.options:
		expect(choice.id not in ["a.sleep","a.rest"],"Schlaf im Freien")
	await press(KEY_ESCAPE)
	await press(KEY_E)
	if s.walker.room!="b003.stube": return false
	for i in range(260): await physics_frame
	if not await interior("b003.werk"): return false
	await snap("saal")
	var resting := 0
	for id: String in s.cast.on_stage:
		var resident := s.cast.on_stage[id]
		if s.game.area.asleep(id):
			resting += 1
			expect(resident.rig.rotation.x< -1.5,"Schlafhaltung "+id)
			expect(s.game.context(false).coords[id]==s.game.area.book.mats["b003.werk"][id],"Schlafort "+id)
	expect(resting>0,"Belegter Schlafsaal")
	print("Liegende Bewohner ",resting)
	if not await take("a.sleep","schlafen"): return false
	expect(s.game.watch.data.files.is_empty() and not s.game.day.data.jail,"Im Obdach straffrei")
	expect(not s.board.message.contains("Die Zeit vergeht"),"Schlafende")
	await snap("nachbett")
	for id: String in s.cast.on_stage:
		if not s.game.area.asleep(id):
			expect(s.cast.on_stage[id].rig.position.is_zero_approx(),"Wieder auf den Beinen "+id)
	await press(KEY_O)
	note("geladen")
	expect(s.game.day.data.cash==3 and s.game.context().door=="B-002.front","Ladestand an der Ausgabe")
	if not await arrive("B-001"): return false
	await press(KEY_E)
	if s.walker.room=="b001.stube":
		if await interior("b001.boden"):
			return await take("a.sleep","eigenesbett")
	return false


func pocket() -> bool:
	var lenz := GameScene.Game.Life.LENZ
	var action := "a.pocket/cash/"+lenz
	# P38 beginnt mit 2 K, P39a zahlt Lenz die 4 K des Krämerhaushalts aus.
	var purse := 4 if s.game.day.data.has("rpg") else 2
	if purse==4:
		expect(s.game.day.data.purses[lenz]==4 and s.game.day.data.supply.finance.events[lenz][0][-1]==4,"Lenz · vier Kupfer mit Gegenbuchung")
	var before := s.walker.minute
	if s.game.context().target!=lenz or not "m" in s.board.guidance:
		return false
	if not await take(action,"tasche-wahl"): return false
	expect(s.board.menu=="Handeln" and "Taschendiebstahl" in s.board.decision and ("%d Kupfer"%purse) in s.board.detail,"Griff mit Ziel und Beute")
	expect(s.game.day.data.cash==0 and s.walker.minute==before+1,"Vor Bestätigung keine Beute")
	await snap("tasche-griff")
	await press(KEY_H)
	expect(s.board.help and s.board.topic==1,"Passende Hilfe im Griff")
	await snap("tasche-hilfe")
	await press(KEY_ESCAPE)
	expect(s.board.menu=="Handeln" and not s.game.day.data.job.is_empty(),"Hilfe schließt nur sich selbst")
	await press(KEY_ESCAPE)
	expect("Unruhe bleibt" in s.board.message,"Hinweis auf verbleibende Unruhe")
	expect(s.game.day.data.job.is_empty() and s.game.day.data.cash==0 and s.game.day.data.alert.get(lenz,0)>0,"Esc bricht Versuch ab")
	await press(KEY_O)
	if not await take(action): return false
	await press(KEY_F)
	expect(s.game.day.data.cash==purse and s.game.day.data.purses[lenz]==0 and s.game.day.data.job.is_empty() and "Eingesteckt" in s.board.message,"F steckt genau einmal ein und meldet das Ergebnis")
	await press(KEY_F)
	expect(s.game.day.data.cash==purse and s.game.day.data.purses[lenz]==0,"Keine zweite Buchung")
	await snap("tasche-erfolg")
	await press(KEY_O)
	return s.game.day.data.cash==0 and s.walker.minute==before


func theft() -> bool:
	if not await interior(""): return false
	if not await arrive("B-051"): return false
	await pause_to(480)
	note("Laden 8")
	await press(KEY_E)
	note("innen")
	if s.walker.room!="b051.laden": return false
	# Zwischen der Tür und Lenz gibt es zwei Grenzen. Erst erscheint das Ziel,
	# dann wird der Griff möglich. Beide mit echten Schritten überschreiten.
	var lenz := GameScene.Game.Life.LENZ
	var c := s.game.context()
	expect(c.people.has(lenz) and c.people[lenz]>3.8 and not c.target,"Noch außerhalb der Zielwahl")
	if not await steer(Vector2(4,5.25)): return false
	moveinput(Vector2.ZERO)
	for i in range(10): await physics_frame
	c = s.game.context()
	print("Zielabstand ",c.distance)
	expect(c.target==lenz and c.distance>1.65 and c.distance<=3.8,"Sichtbar, aber zu weit zum Greifen")
	await press(KEY_SPACE)
	var distant := s.board.options.any(func(a: Dictionary) -> bool: return a.id=="guide.range" and "1,65" in a.disabled)
	expect(distant and "1,65" in s.board.guidance,"Abstandsgrund am Weg zur Auslage")
	if distant:
		while s.board.options[s.board.cursor].id!="guide.range": await press(KEY_DOWN)
		await press(KEY_ENTER)
		expect(s.board.menu=="Handeln" and not s.game.day.data.job,"Außer Reichweite kein Griff")
		await press(KEY_H)
		expect(s.board.topic==1 and s.board.help,"Hilfe zum gesperrten Griff")
		await press(KEY_ESCAPE)
	await snap("tasche-abstand")
	await press(KEY_ESCAPE)
	var table := s.walker.book.bounds[s.walker.room].get_center()+Vector2(1.35,0)
	if not await steer(table,0.13): return false
	moveinput(Vector2.ZERO)
	for i in range(10): await physics_frame
	note("am Fach")
	await snap("lenz")
	await press(KEY_P)
	expect(await pocket(),"Taschendiebstahl abbrechen und bestätigen")
	if not await take("a.search/cloth.01","tuch"): return false
	expect("Fach" in s.board.decision and s.board.menu=="Handeln","Fach öffnet die zweite Wahl")
	await press(KEY_ESCAPE)
	note("Abbruch")
	expect(s.game.day.data.items["cloth.01"].holder=="B-051" and s.game.day.data.job.is_empty(),"Abbruch lässt Tuch im Laden")
	evidence()
	await press(KEY_O)
	note("Vergleich neu geladen")
	if not await take("a.search/cloth.01"): return false
	if not await take("a.confirm","diebstahl"): return false
	evidence()
	if not await interior(""): return false
	if s.game.area.away.has(GameScene.Game.Life.LENZ):
		expect(not s.game.context().allowed,"Laden ohne Lenz geschlossen")
	if not await arrive("B-017"): return false
	await pause_to(965)
	note("Ankauf")
	evidence()
	await snap("fenna")
	if await take("a.offer/npc.fence.fenna/cloth.01","fennaangebot"):
		expect("Verkauf" in s.board.decision and "5 Kupfer" in s.board.detail,"Preis vor der Übergabe")
		await snap("verkauf-preis")
		await take("a.confirm")
	evidence()
	if not await arrive("B-001"): return false
	await press(KEY_E)
	if s.walker.room=="b001.stube" and await interior("b001.boden"):
		await pause_to(1220)
		if not await take("a.sleep"): return false
		await press(KEY_I)
		await snap("morgen")
		await press(KEY_ESCAPE)
		await press(KEY_P)
		await press(KEY_O)
		note("Wieder da")
		evidence()
		var data := s.game.day.data
		expect(s.walker.minute>1440 and data.cash==5 and data.items["cloth.01"].holder==GameScene.Game.Alltag.FENNA and data.cloth_loss>=0 and "geladen" in s.board.message,"Geld und Verlustkontrolle am nächsten Morgen")
		expect(s.game.day.exhausted(),"Hunger und Durst nach der Nacht")
		if not await interior("b001.stube"): return false
		if not await take("a.drink"): return false
		if not await interior(""): return false
		if not await arrive("B-002"): return false
		if not await take("a.soup","ausgabe"): return false
		expect(not s.game.day.exhausted() and data.cash==5,"Versorgt ohne Ausgaben")
		if not await arrive("B-005"): return false
		await pause_to(1800)
		if not await take("a.work"): return false
		if not await arrive("B-002"): return false
		if not await take("a.deliver"): return false
		evidence()
		await snap("folgetag")
		return data.cash==8 and not s.walker.loaded and s.board.pin.is_empty()
	return false


func go() -> void:
	await initplay()
	gridprep()
	var legal := await work()
	expect(legal,"Arbeit, Brot, Obdach, Laden und Rückweg")
	if legal:
		await initplay()
		expect(await theft(),"Diebstahl, Verkauf und Folgetag")
	expect(tests>0 and rear>0,"Blickrichtungen unterwegs erfasst")
	print("Blicke ",tests," davon im Rücken ",rear," Weg ",snappedf(marched,0.01)," m")
	print("Fußprobe Fehler ",failed)
	quit(1 if failed else 0)
