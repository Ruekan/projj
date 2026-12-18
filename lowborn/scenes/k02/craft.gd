extends RefCounted
## Assemble geometry into vertex-coloured batches. Units in metres, +Z south.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var chunks := 0
var triangles := 0
var material := StandardMaterial3D.new()
var glow := StandardMaterial3D.new()
var rng := RandomNumberGenerator.new()


func _init() -> void:
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.91
	glow.vertex_color_use_as_albedo = true
	glow.vertex_color_is_srgb = true
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func shade(c: Color, amount: float = 0.1) -> Color:
	var v := rng.randf_range(1 - amount, 1 + amount)
	return Color(c.r * v, c.g * v, c.b * v)


func flush(parent: Node3D, light: bool = false) -> MeshInstance3D:
	if vertices.is_empty():
		return null
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = glow if light else material
	if light:
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	chunks += 1
	triangles += indices.size() / 3
	vertices.clear()
	normals.clear()
	colors.clear()
	indices.clear()
	return item


func tri(a: Vector3, b: Vector3, c: Vector3, ink: Color) -> void:
	var n := (b - a).cross(c - a).normalized()
	var i := vertices.size()
	vertices.append_array([a, b, c])
	normals.append_array([n, n, n])
	colors.append_array([ink, ink, ink])
	indices.append_array([i, i + 2, i + 1])


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ink: Color, base: float = 1.0) -> void:
	var i := vertices.size()
	var dark := Color(ink.r * base, ink.g * base, ink.b * base)
	vertices.append_array([a, b, c, d])
	normals.append_array([n, n, n, n])
	colors.append_array([dark, dark, ink, ink])
	indices.append_array([i, i + 2, i + 1, i, i + 3, i + 2])


func box(p: Vector3, w: float, h: float, d: float, ink: Color, rot: Basis = Basis.IDENTITY) -> void:
	var a := rot.x * w * 0.5
	var b := rot.y * h * 0.5
	var c := rot.z * d * 0.5
	var lo := p - b
	var hi := p + b
	quad(lo-a+c, lo+a+c, hi+a+c, hi-a+c, rot.z, ink, 0.83)
	quad(lo+a-c, lo-a-c, hi-a-c, hi+a-c, -rot.z, ink, 0.83)
	quad(lo+a+c, lo+a-c, hi+a-c, hi+a+c, rot.x, ink, 0.83)
	quad(lo-a-c, lo-a+c, hi-a+c, hi-a-c, -rot.x, ink, 0.83)
	quad(hi-a+c, hi+a+c, hi+a-c, hi-a-c, rot.y, ink)
	quad(lo-a-c, lo+a-c, lo+a+c, lo-a+c, -rot.y, ink)


func beam(a: Vector3, b: Vector3, width: float, ink: Color, depth: float = -1) -> void:
	var along := a.direction_to(b)
	var normal := X if absf(along.dot(Z)) > 0.99 else Z
	var side := along.cross(normal).normalized()
	box((a+b)*0.5, width, a.distance_to(b), width if depth < 0 else depth, ink,
		Basis(side, along, side.cross(along)))


func drum(p: Vector3, radius: float, h: float, ink: Color, sides: int = 10, top: float = -1.0) -> void:
	var r := radius if top < 0 else top
	var a := p + Y * h
	for i in range(sides):
		var angle := TAU * i / sides
		var b := Vector3(cos(angle), 0, sin(angle))
		var c := Vector3(cos(angle + TAU / sides), 0, sin(angle + TAU / sides))
		var n := ((b + c).normalized() + Y * ((radius-r)/h)).normalized()
		quad(p+c*radius, p+b*radius, a+b*r, a+c*r, n, ink, 0.78)
		if r > 0:
			tri(a, a+c*r, a+b*r, ink)


func foliage(p: Vector3, r: float, h: float, ink: Color, steps: int = 7) -> void:
	var offset := rng.randf_range(0, TAU)
	var ring: Array[Vector3] = []
	var crown: Array[Vector3] = []
	for i in range(steps):
		var a := offset + TAU * i / steps
		var v := Vector3(cos(a), 0, sin(a)) * r * rng.randf_range(0.82, 1.12)
		ring.append(p + v - Y * h * 0.22)
		crown.append(p + v * 0.72 + Y * h * rng.randf_range(0.38, 0.68))
	for i in range(steps):
		var j := (i+1) % steps
		tri(ring[i], ring[j], p - Y * h, ink.darkened(0.28))
		tri(ring[j], ring[i], crown[i], shade(ink))
		tri(crown[i], crown[j], ring[j], shade(ink))
		tri(crown[j], crown[i], p + Y*h, shade(ink))
