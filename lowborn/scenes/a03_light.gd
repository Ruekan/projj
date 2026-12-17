extends CanvasModulate

const DAY := Color("fff7ec")
const DUSK := Color("ce9fa5")
const NIGHT := Color("526398")
const ROOM := Color("9b8188")
const PERIOD := 72.0

var phase := 0.25
var elapsed := 0.0
var lamps: Array[PointLight2D] = []
var gradient := GradientTexture2D.new()


func _init() -> void:
	gradient.width = 128
	gradient.height = 128
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(0.5, 0.5)
	gradient.fill_to = Vector2(1.0, 0.5)
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color.TRANSPARENT])
	gradient.gradient.offsets = PackedFloat32Array([0.0, 0.16, 1.0])


func lamp(at: Vector2, radius: float, strength: float, tint := Color("ffae61")) -> void:
	var light := PointLight2D.new()
	light.texture = gradient
	light.color = tint
	light.position = at
	light.texture_scale = radius / 64.0
	light.set_meta("strength", strength)
	add_child(light)
	lamps.append(light)


func advance(delta: float, inside: bool) -> void:
	elapsed += delta
	phase = fposmod(phase + delta / PERIOD, 1.0)
	var dark := 0.5 - cos(phase * TAU) * 0.5
	color = DAY.lerp(DUSK, dark * 2.0) if dark < 0.5 else DUSK.lerp(NIGHT, dark * 2.0 - 1.0)
	if inside:
		color = ROOM
	for light: PointLight2D in lamps:
		var indoor := light.position.x >= 600.0
		light.visible = indoor == inside
		var strength: float = light.get_meta("strength")
		var flicker := 1.0 + 0.055 * sin(elapsed * 9.0 + light.position.x) + 0.03 * sin(elapsed * 17.0)
		var intensity := 0.08 + 0.50 * dark
		if indoor:
			intensity = 1.0 - 0.72 * dark if light.color.b > light.color.r else 1.0
		light.energy = strength * intensity * flicker
