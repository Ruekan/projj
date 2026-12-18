extends SceneTree
## K02.1–2. Exercise input, moving parts, pose continuity and separation from P02.
const Game := preload("res://scenes/k02/showcase.gd")
const Actor := Game.Actor
const Look := Game.Look
const Iron := Game.Day.Iron
var count := 0
var errors := 0
var game: Game


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		errors += 1
		printerr("Figur ", label)


func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tap(code: Key) -> void:
	key(code, true)
	key(code, false)


func click(p: Vector2,button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = p
	event.button_index = button
	event.pressed = true
	game._input(event)
	event.pressed = false
	game._input(event)


func frames(n: int) -> void:
	for i in range(n):
		game._physics_process(1.0/60)


func _controls() -> void:
	var d := game.day
	var f := game.dressing
	var start := d.t.foot
	var now := d.now
	var npc := d.t.npc
	check(game.hero.appearance.parts==Look.SETS[1] and game.smith.appearance.parts==Look.SETS[3],"Getrennte Vorlagen")
	tap(KEY_H)
	tap(KEY_K)
	check(not f.visible and game.menu != "", "Hilfe vor Anprobe")
	tap(KEY_H)
	tap(KEY_1)
	tap(KEY_F4)
	tap(KEY_K)
	check(f.visible and game.hud_layer.visible and not game.hud.visible and root.content_scale_size==f.SIZE, "Anprobe aus A")
	tap(KEY_TAB)
	check(f.draft.hooded() and not game.hero.appearance.hooded(),"Getrennter Entwurf")
	tap(KEY_DOWN)
	var scale_before := f.sample.rig.scale
	tap(KEY_RIGHT)
	check(f.draft.preset()=="Eigene Auswahl" and f.sample.rig.scale!=scale_before,"Statur")
	var angle := f.angle
	tap(KEY_Q)
	check(f.angle!=angle and game.extra_turn==0,"Drehung")
	tap(KEY_R)
	for j in range(4):
		tap(KEY_SPACE)
		frames(20)
		check(f.sample.moving and f.sample.cargo.visible==(j==3), "Vorschau %d" % j)
	check(start==d.t.foot and npc==d.t.npc and d.now==now and d.fraction==0 and d.iron==Iron.STOCK,"Pause")
	check(not game.hero.cargo.visible and d.key.is_empty() and not d.shift(),"Keine Besitzänderung")
	tap(KEY_ESCAPE)
	check(not f.visible and not game.hud_layer.visible and root.content_scale_size==Game.SIZES[0],"Zurück nach A")
	check(game.hero.appearance.parts==Look.SETS[1] and f.stage.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Abbruch")
	tap(KEY_F4)
	tap(KEY_K)
	click(Vector2(925,164))
	click(f.NEXT.get_center())
	check(f.draft.hooded() and f.motion==1,"Maus")
	click(f.APPLY.get_center())
	check(not f.visible and game.hero.appearance.hooded() and game.hud.visible,"Übernehmen")
	tap(KEY_K)
	click(Vector2(829,164),MOUSE_BUTTON_WHEEL_UP)
	check(f.draft.parts==Look.SETS[3] and is_equal_approx(game.zoom,1.0),"Mausrad nur für Auswahl")
	tap(KEY_K)
	tap(KEY_2)
	check(game.hero.appearance.parts==Look.SETS[2] and game.smith.appearance.parts==Look.SETS[3],"Stilwechsel und NPC")
	for mode: Key in [KEY_NONE,KEY_SHIFT,KEY_CTRL]:
		d.t.foot = start
		if mode != KEY_NONE:
			key(mode,true)
		key(KEY_D,true)
		frames(14)
		check(game.hero.moving and game.hero.phase>0 and d.t.foot!=start,"Schritt %s"%mode)
		check((game.hero.sprint>0.95)==(mode==KEY_SHIFT) and (game.hero.crouch>0.95)==(mode==KEY_CTRL),"Gangart %s"%mode)
		key(KEY_D,false)
		if mode != KEY_NONE:
			key(mode,false)
		var phase := game.hero.phase
		frames(15)
		check(game.hero.stride==0 and game.hero.phase==phase,"Stand nach Bewegung")
	d.iron = Iron.LOAN
	game.refresh()
	tap(KEY_K)
	tap(KEY_TAB)
	tap(KEY_TAB)
	tap(KEY_ENTER)
	check(game.hero.cargo.visible and d.iron==Iron.LOAN and d.key.is_empty() and not d.shift(),"Uniform mit Last")
	check(game.hero.appearance.parts==Look.SETS[4] and game.smith.appearance.parts==Look.SETS[3],"Wache")
	d.iron = Iron.DELIVERED
	game.refresh()
	check(not game.hero.cargo.visible and game.hero.lift==0,"Last abgegeben")


func _connected(actor: Actor) -> bool:
	for i in range(2):
		var knee := actor.thighs[i].transform * (Vector3.DOWN*Actor.THIGH)
		var ankle := actor.shins[i].transform * (Vector3.DOWN*Actor.SHIN)
		var elbow := actor.arms[i].transform * (Vector3.DOWN*Actor.ELBOW)
		var foot := actor.feet[i].position
		if not foot.is_finite() or foot.y<Actor.ANKLE-0.0001 or ankle.distance_to(foot)>0.001:
			return false
		if knee.distance_to(actor.shins[i].position)>0.001 or elbow.distance_to(actor.forearms[i].position)>0.001:
			return false
		var hand := actor.forearms[i].transform * (Vector3.DOWN*Actor.HAND)
		if not hand.is_finite():
			return false
		if actor.cargo.visible:
			var grip := actor.cargo.transform * Vector3(-0.397 if i==0 else 0.397,-0.085,0.014)
			if hand.distance_to(grip)>0.001:
				return false
	return true


func _parts() -> void:
	var actor := game.dressing.sample
	var outfit := Look.new()
	for i in range(Look.FIELDS.size()):
		var initial := outfit.parts[i]
		for option in range(Look.OPTIONS[i].size()):
			outfit.step(i,1)
			actor.dress(outfit)
			check(actor.appearance.parts==outfit.parts and actor.rig.scale==outfit.build_scale() and
					actor.head.get_child_count()>0 and outfit.label(i)!="","Teil %d/%d"%[i,option])
		check(outfit.parts[i]==initial,"Umlauf %d"%i)
	for n in range(Look.SETS.size()):
		actor.dress(Look.new(n))
		var rig := actor.rig
		for mode in range(5):
			actor.reset_motion(Vector2.DOWN,mode==4)
			var valid := true
			var foot_up := false
			for i in range(90):
				var travel := Vector2.ZERO if not mode else Vector2.RIGHT*0.063
				actor.advance(1.0/60.0,travel,Vector2.RIGHT,mode==3,mode==2,mode==4)
				valid = valid and _connected(actor)
				foot_up = foot_up or actor.feet[0].position.y>Actor.ANKLE+0.04
			check(valid and actor.rig==rig and foot_up==(mode!=0),"Gelenke %d/%d"%[n,mode])
		actor.reset_motion(Vector2.DOWN)
		var head := actor.head.transform
		actor.advance(0.23,Vector2.ZERO,Vector2.DOWN,false,false,false)
		check(actor.phase==0 and head!=actor.head.transform,"Atmung")


func _run() -> void:
	game = preload("res://scenes/k02.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game._show()
	_controls()
	_parts()
	for player in game.channels:
		player.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(300)
	await process_frame
	print("Figur Prüfungen ", count)
	print("Figur Fehler ", errors)
	quit(1 if errors else 0)
