extends SceneTree

const World := preload("res://scenes/a03.gd")
var world: World
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("A03 Fehler bei ", label, " ", world.player.position)


func _walk(action: StringName, frames: int) -> void:
	Input.action_press(action)
	for i: int in range(frames):
		await physics_frame
	Input.action_release(action)
	await physics_frame


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	world._unhandled_key_input(event)


func _run() -> void:
	var scene: String = ProjectSettings.get_setting("application/run/main_scene")
	world = (load(scene) as PackedScene).instantiate() as World
	root.add_child(world)
	await physics_frame
	await physics_frame
	_check(world.npcs.size() == 3 and world.objects.y_sort_enabled and
		world.player.get_parent() == world.well.get_parent(), "NPCs und Sortierung")
	_check(world.hint.visible and world.light.phase > 0.25, "Start und Zeit")
	_key(KEY_T)
	_check(world.light.color.is_equal_approx(World.Lighting.NIGHT), "Nacht")
	_key(KEY_T)
	_check(world.light.color.is_equal_approx(World.Lighting.DAY), "Tag")
	_key(KEY_T)
	_check(world.light.color.is_equal_approx(World.Lighting.DUSK), "Abend")
	await _walk("ui_up", 48)
	_check(absf(world.player.position.y - 122) < 1 and world.facing == 3, "Hauswand")
	_key(KEY_E)
	_check(world.inside and world.camera.position == Vector2(724, 84), "Eintritt")
	await _walk("ui_up", 90)
	_check(absf(world.player.position.y - 75) < 1, "Esse")
	_key(KEY_E)
	_check(world.inside and not world.hint.visible, "Kein Fernzugriff")
	await _walk("ui_down", 90)
	_check(absf(world.player.position.y - 144) < 1, "Ausgang")
	_key(KEY_E)
	_check(not world.inside and world.player.position == World.START, "Rückkehr")
	await _walk("ui_down", 90)
	_check(absf(world.player.position.y - 197.25) < 1 and world.well.self_modulate.a < 1,
		"Brunnen hinten")
	_key(KEY_E)
	_check(not world.inside, "Entfernung")
	await _walk("ui_left", 42)
	_check(world.camera.position.x < 165 and world.facing == 4, "Kamera links")
	await _walk("ui_down", 35)
	await _walk("ui_right", 47)
	_check(absf(world.player.position.x - 201) < 3 and world.player.position.y > 223
		and world.well.self_modulate.a == 1 and world.facing == 2, "Brunnen vorne")
	await _walk("ui_down", 65)
	_check(world.camera.position.y == 188 and absf(world.player.position.y - 266) < 1, "Südrand")
	await _walk("ui_right", 240)
	_check(world.camera.position.x == 276 and absf(world.player.position.x - 396) < 1, "Ostrand")
	world._place(false, Vector2(80, 190))
	await _walk("ui_up", 60)
	_check(absf(world.player.position.y - 169) < 1, "Marktstand")
	_key(KEY_R)
	_check(world.player.position == World.START and world.hint.visible, "Rücksetzen")
	world.free()
	print("A03 Fehler ", failures)
	quit(0 if failures == 0 else 1)
