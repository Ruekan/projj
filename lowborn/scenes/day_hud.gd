extends Node2D

const Day := preload("res://game/day.gd")
const Quarter := preload("res://scenes/quarter.gd")
const Face := preload("res://data/lettering.gd")
const Map := Day.Map
const DARK := Color("111425f5")
const EDGE := Color("85664c")
const LIGHT := Color("ffe9bd")
const GOLD := Color("ffca68")
const ICE := Color("97d9ce")
const RED := Color("ff896b")
var state: Day
var world: Quarter
var menu := ""
var choices := {}
var selection := 0
var labels: Dictionary[String, Texture2D] = {}


func _text(x: int, y: int, message: String, color: Color = LIGHT) -> void:
	if message.is_empty():
		return
	var line := message.replace("ß", "ss").to_upper().replace("Ü","UE").replace("Ä","AE").replace("Ö","OE")
	if not labels.has(line):
		if labels.size() > 350:
			labels.clear()
		var img := Image.create_empty(line.length() * 4, 5, false, Image.FORMAT_RGBA8)
		Face.write(img, 0, 0, line, Color.WHITE)
		labels[line] = ImageTexture.create_from_image(img)
	draw_texture(labels[line], Vector2(x, y), color)


func _box(x: int, y: int, w: int, h: int) -> void:
	draw_rect(Rect2(x, y, w, h), DARK)
	draw_rect(Rect2(x, y, w, h), EDGE, false, 1)
	draw_rect(Rect2(x + 2, y + 2, 1, h - 4), Color("bd874b"))


func _icon(index: int, x: int, y: int) -> void:
	draw_texture(world.tex("status_%02d" % index), Vector2(x, y))


func row(point: Vector2) -> int:
	var i := floori((point.y - 63) / 14)
	return i if point.x > 20 and point.x < 228 and i >= 0 and i < choices.size() else -1


func _menu() -> void:
	draw_rect(Rect2(0, 0, 248, 168), Color("100f1c97"))
	if choices.is_empty():
		_box(10, 21, 228, 140)
		_text(21, 29, "LOWBORN   /   Markttag      Pause", GOLD)
		_text(21, 42, "WASD / Pfeile    Gehen     E / Klick  Benutzen")
		_text(21, 52, "Strg  Schleichen     Shift  Rennen     B  Essen")
		_text(21, 62, "Leer  Zeit x12     H / Esc  Pause und zurück")
		_text(21, 76, "Brot %d    Eisen %s" % [state.loaves, _iron()], ICE)
		_text(21, 86, "Schlüssel " + ("Lager" if state.key else "keiner") + ("    Aushilfe bis 18.00" if state.shift() else "    Ohne Schicht"), ICE)
		_text(21, 99, "Satt %d   Wasser %d   Kraft %d   Leben %d" % [state.food, state.water, state.energy, state.health])
		_text(21, 112, "Markt 08-18 Uhr. Tagelohn am Brett beim Brunnen.")
		_text(21, 122, "Brot im Westen. Freies Stroh im Osten.")
		_text(21, 132, "Schmiede nördlich. Rückgabekasten am Eingang.")
		_text(21, 146, "Zeuge - " + (state.watch.witnessed if state.watch.witnessed else "keine Tat erkannt"), GOLD)
		return
	var h := 38 + 14 * choices.size()
	_box(18, 46, 212, h)
	_text(26, 53, menu, GOLD)
	var i := 0
	for key: String in choices:
		var y := 63 + i * 14
		if selection == i:
			draw_rect(Rect2(23, y, 202, 13), Color("344459"))
		_text(28, y + 4, str(i + 1), GOLD)
		_text(39, y + 4, choices[key], RED if key in ["steal", "keep", "confirm"] else LIGHT)
		i += 1
	_text(26, 46 + h - 10, "W/S Wahl   E OK   Esc zurück", ICE)


func _iron() -> String:
	var text: String = ["-", "Eigentum", "Anvertraut", "Gestohlen", "-"][state.iron]
	return text + " im Stroh" if state.stashed else text


func update_display() -> void:
	queue_redraw()


func _draw() -> void:
	var t := state.t
	_box(3, 3, 242, 16)
	_text(10, 9, "T%d  %02d:%02d" % [state.number(), state.minute() / 60, state.minute() % 60], GOLD)
	_text(56, 9, "%d K" % state.copper)
	var values := [state.food, state.water, state.energy, state.health]
	for i in range(4):
		var x := 81 + i * 40
		_icon(i + 1, x, 3)
		draw_rect(Rect2(x + 16, 9, 21, 4), Color("433543"))
		draw_rect(Rect2(x + 16, 9, ceili(values[i] * 0.21), 4), RED if values[i] < 25 else [GOLD, ICE, Color("b2d080"), Color("e57d73")][i])
	if menu:
		_menu()
		return
	var zone: String = Map.NAMES[t.room]
	if state.trespass:
		zone += " / unerlaubt"
	elif state.shift():
		zone += " / Aushilfe"
	elif state.key:
		zone += " / Leihschlüssel"
	_box(4, 21, zone.length() * 4 + 16, 13)
	_text(11, 25, zone, RED if state.trespass else LIGHT)
	if state.watch.in_sight or state.watch.noise > 0:
		_box(196, 21, 48, 18)
		if state.watch.in_sight:
			_icon(16, 201, 22)
			draw_rect(Rect2(201, 36, minf(16, state.watch.exposure * 26), 2), RED)
		if state.watch.noise > 0:
			_icon(17, 222, 22)
			draw_rect(Rect2(222, 36, minf(16, state.watch.noise * 0.12), 2), GOLD)
	var status := ""
	if state.loaded():
		status = _iron() + "  "
	if state.fast:
		status += "x12"
	elif state.sneak:
		status += "Leise"
	elif state.running:
		status += "Sprint"
	if status:
		_box(4, 121, status.length() * 4 + 12, 12)
		_text(10, 125, status, RED if state.iron == Day.Iron.STOLEN else GOLD)
	if state.timeout > 0:
		_box(4, 135, 240, 13)
		_text(11, 139, state.notice, RED if state.notice_failed else ICE)
	var target := t.near()
	_box(4, 150, 240, 15)
	if target:
		_text(11, 155, "E  " + state.label(target), GOLD)
	else:
		_text(11, 155, "Strg leise   Shift rennen", ICE)
	_text(167, 155, "B %d   H Hilfe" % state.loaves)
