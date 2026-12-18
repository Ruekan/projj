extends Node2D
## Standalone fitting room with its own camera. Nothing here ticks the live Day.
const Actor := preload("res://scenes/k02/actor.gd")
const Look := Actor.Look
const Craft := preload("res://scenes/k02/craft.gd")
const SIZE := Vector2i(992,672)
const MOTIONS := ["Stand", "Gehen", "Rennen", "Schleichen", "Tragen"]
const SPEED := [0.0,66.0,102.0,34.0,66.0*0.68]
const GOLD := Color("f1c57b")
const CREAM := Color("fff1d2")
const MINT := Color("99dfcb")
const DIM := Color("bdb7b4")
const RULE := Color("55464a")
const INK := Color("16141e")
const ROW := 36
const FIRST := 146
const BACK := Rect2(504,593,161,49)
const APPLY := Rect2(678,593,263,49)
const NEXT := Rect2(117,544,246,43)
const MODEL := Rect2(16,87,448,454)
var draft := Look.new()
var sample := Actor.new()
var stage := SubViewport.new()
var selected := 0
var preset_index := 1
var motion := 0
var angle := -0.46
var dragging := false
var hover := -1
var font := ThemeDB.fallback_font


func _ready() -> void:
	stage.size = Vector2i(480,452)
	stage.transparent_bg = true
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	add_child(stage)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.09
	camera.position = Vector3(0,3.8,8.0)
	camera.look_at_from_position(camera.position,Vector3(0,1.02,0))
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c5c6e4")
	env.ambient_light_energy = 0.63
	camera.environment = env
	stage.add_child(camera)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48,-34,0)
	key.light_color = Color("ffe2bf")
	key.light_energy = 0.75
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 13.0
	stage.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-24,135,0)
	rim.light_color = Color("a4cbee")
	rim.light_energy = 0.53
	stage.add_child(rim)
	var base := Node3D.new()
	stage.add_child(base)
	var g := Craft.new()
	g.drum(Vector3.DOWN*0.14,1.13,0.07,Color("2a1e2b"),32,1.13)
	g.drum(Vector3.DOWN*0.07,1.13,0.028,Color("ba874b"),32,1.105)
	g.drum(Vector3.DOWN*0.042,1.105,0.042,Color("443239"),32,1.07)
	g.drum(Vector3.ZERO,0.997,0.003,Color("bd9457"),32)
	g.drum(Vector3.UP*0.003,0.983,0.002,Color("3a3038"),32)
	for i in range(32):
		var r := Basis(Vector3.UP,TAU*i/32)
		var long := i%4 == 0
		g.box(r*Vector3(0,0.006,0.924),0.065 if long else 0.02,0.004,
				0.065 if long else 0.032,Color("b89567"),r*Basis(Vector3.UP,PI/4))
	g.flush(base)
	stage.add_child(sample)
	sample.position.y = 0.007
	close()


func open(look: Look) -> void:
	draft.parts.assign(look.parts)
	preset_index = maxi(0,Look.SETS.find(draft.parts))
	selected = 0
	hover = -1
	motion = 0
	angle = -0.46
	sample.dress(draft)
	sample.reset_motion(Vector2(sin(angle),cos(angle)))
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	visible = true
	queue_redraw()


func close() -> void:
	dragging = false
	visible = false
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED


func advance(dt: float) -> void:
	var direction := Vector2(sin(angle),cos(angle))
	var velocity: float = SPEED[motion]
	sample.advance(dt,Vector2.DOWN*velocity*dt/16.0,direction,motion==3,motion==2,motion==4)


func cycle(delta: int) -> void:
	if selected == 0:
		preset_index = posmod(preset_index+delta,Look.SETS.size())
		draft.parts.assign(Look.SETS[preset_index])
	else:
		draft.step(selected-1,delta)
	sample.dress(draft)
	sample.set_load(motion==4)
	queue_redraw()


func key(code: Key) -> void:
	match code:
		KEY_TAB:
			selected = 0
			cycle(1)
		KEY_UP, KEY_W:
			selected = posmod(selected-1,Look.FIELDS.size()+1)
		KEY_DOWN, KEY_S:
			selected = posmod(selected+1,Look.FIELDS.size()+1)
		KEY_LEFT, KEY_A:
			cycle(-1)
		KEY_RIGHT, KEY_D:
			cycle(1)
		KEY_Q, KEY_R:
			angle += PI/4 if code==KEY_Q else -PI/4
		KEY_SPACE:
			motion = (motion+1)%MOTIONS.size()
			sample.set_load(motion==4)
	queue_redraw()


func _row_at(p: Vector2) -> int:
	if Rect2(500,FIRST,444,(Look.FIELDS.size()+1)*ROW).has_point(p):
		return floori((p.y-FIRST)/ROW)
	return -1


func mouse(event: InputEventMouse) -> Key:
	var p := event.position
	if event is InputEventMouseMotion:
		hover = _row_at(p)
		if dragging:
			angle += event.relative.x*0.014
		queue_redraw()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			dragging = MODEL.has_point(p) and event.pressed and p.x>95 and p.x<385
		if not event.pressed:
			return KEY_NONE
		if event.button_index == MOUSE_BUTTON_RIGHT:
			return KEY_ESCAPE
		var row := _row_at(p)
		if event.button_index == MOUSE_BUTTON_LEFT:
			if BACK.has_point(p):
				return KEY_ESCAPE
			if APPLY.has_point(p):
				return KEY_ENTER
			if NEXT.has_point(p):
				return KEY_SPACE
			if row >= 0:
				selected = row
				cycle(-1 if p.x<732 else 1)
			elif Rect2(23,265,76,80).has_point(p):
				return KEY_Q
			elif Rect2(381,265,76,80).has_point(p):
				return KEY_R
		elif row >= 0 and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			selected = row
			cycle(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
	return KEY_NONE


func _label(x: float,y: float,span: float,value: String,size: int,color: Color,center: bool=false) -> void:
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,span,size,color)


func _diamond(p: Vector2,r: float,c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),c)


func _arrow(x: float,y: float,signum: int,c: Color) -> void:
	var p := Vector2(x,y)
	draw_polyline(PackedVector2Array([p+Vector2(-3*signum,-5),p+Vector2(3*signum,0),p+Vector2(-3*signum,5)]),c,2,true)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,SIZE),INK)
	for i in range(96,0,-1):
		draw_circle(Vector2(239,291),i*3.35,Color("272034").lerp(INK,i/96.0))
	for radius: int in [180,185,211]:
		draw_arc(Vector2(240,302),radius,0,TAU,128,Color("493b41"),1,true)
	for j in range(32):
		_diamond(Vector2(240,302)+Vector2.RIGHT.rotated(TAU*j/32)*185,4 if j%4==0 else 1.7,Color("87694d"))
	draw_rect(Rect2(478,0,514,672),Color("201d27"))
	draw_line(Vector2(478,16),Vector2(478,656),RULE)
	draw_rect(Rect2(10,10,972,652),Color("705540"),false,1)
	for p: Vector2 in [Vector2(10,10),Vector2(982,10),Vector2(982,662),Vector2(10,662)]:
		_diamond(p,5,GOLD)
	_label(0,52,478,"L O W B O R N",17,GOLD,true)
	_label(0,88,478,draft.preset(),27,CREAM,true)
	draw_texture(stage.get_texture(),Vector2(0,66))
	for s: int in [-1,1]:
		var x := 240+s*181
		draw_circle(Vector2(x,304),21,Color("1a1621"))
		draw_circle(Vector2(x,304),21,Color("896441"),false,1,true)
		_arrow(x,304,s,GOLD)
	_label(0,524,478,"Q / R   Drehen    ·    oder mit der Maus ziehen",14,DIM,true)
	draw_rect(NEXT,Color("30353d"))
	draw_rect(NEXT,Color("53887f"),false,1)
	_label(NEXT.position.x,571,NEXT.size.x,"Leertaste   ·   "+MOTIONS[motion],17,MINT,true)
	_label(0,632,478,"Vorschau   /   Spielzeit pausiert",15,DIM,true)
	_label(506,54,404,"K L E I D E R K A M M E R",16,GOLD)
	_label(505,98,440,"Figur anpassen",32,CREAM)
	_label(506,126,444,"↑ ↓   Auswahl       ← →   Wechseln       Tab   Vorlage",15,DIM)
	for row in range(Look.FIELDS.size()+1):
		var y := FIRST+row*ROW
		var active := selected==row
		if active or row==hover:
			draw_rect(Rect2(500,y,445,ROW),Color("33413f") if active else Color("332e38"))
		draw_line(Vector2(501,y+ROW),Vector2(945,y+ROW),RULE)
		if active:
			_diamond(Vector2(504,y+18),4,MINT)
		var field: String = "Vorlage" if row==0 else Look.FIELDS[row-1]
		var value := draft.preset() if row==0 else draft.label(row-1)
		_label(518,y+24,163,field,16,MINT if active else DIM)
		_label(707,y+24,201,value,17,GOLD if row==0 else CREAM,true)
		_arrow(690,y+18,-1,MINT if active else GOLD)
		_arrow(925,y+18,1,MINT if active else GOLD)
	var hint := "Kapuze verdeckt die Frisur teilweise." if draft.hooded() else "Kleidung und Ausrüstung sind rein optisch."
	_label(505,571,441,hint,15,DIM)
	draw_rect(BACK,RULE,false,1)
	draw_rect(APPLY,GOLD)
	_label(BACK.position.x,624,BACK.size.x,"Esc   Zurück",16,CREAM,true)
	_label(APPLY.position.x,624,APPLY.size.x,"Enter   Übernehmen",18,INK,true)
