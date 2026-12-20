extends RefCounted
## Ein gemeinsames farbiges Dreiecksnetz je Ausschnitt. Flächen sind beidseitig.
var slice := PackedVector2Array()
var uv := PackedVector2Array()
var vertices := PackedVector3Array()
var colours := PackedColorArray()
var indices := PackedInt32Array()


func triangle(a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	var i := vertices.size()
	vertices.append(a)
	vertices.append(b)
	vertices.append(c)
	for n in range(3):
		colours.append(tint)
		indices.append(i+n)


func face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
	var i := vertices.size()
	vertices.append(a)
	vertices.append(b)
	vertices.append(c)
	vertices.append(d)
	for n in range(4):
		colours.append(tint)
	indices.append(i)
	indices.append(i+1)
	indices.append(i+2)
	indices.append(i)
	indices.append(i+2)
	indices.append(i+3)


func band(a: Vector3,b: Vector3,h: float,tint: Color) -> void:
	face(a,b,b+Vector3.UP*h,a+Vector3.UP*h,tint)


func rail(a: Vector3,b: Vector3,width: float,h: float,tint: Color) -> void:
	var side := (b-a).cross(Vector3.UP).normalized()*width*0.5
	var top := Vector3.UP*h
	band(a-side,b-side,h,tint.darkened(0.23))
	band(a+side,b+side,h,tint.darkened(0.08))
	band(a-side,a+side,h,tint.darkened(0.32))
	band(b-side,b+side,h,tint.darkened(0.16))
	face(a-side+top,a+side+top,b+side+top,b-side+top,tint.lightened(0.08))


func box(p: Vector3,w: float,d: float,h: float,tint: Color) -> void:
	rail(p-Vector3.RIGHT*w*0.5,p+Vector3.RIGHT*w*0.5,d,h,tint)


func spire(p: Vector3,r: float,h: float,tint: Color) -> void:
	var tip := p+Vector3.UP*h
	for i in range(8):
		var u := Vector3.RIGHT.rotated(Vector3.UP,i*PI/4)*r
		var v := u.rotated(Vector3.UP,PI/4)
		triangle(p+u,p+v,tip,tint.darkened(0.18+u.x/r*0.18))


func mesh() -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_COLOR] = colours
	data[Mesh.ARRAY_INDEX] = indices
	if not uv.is_empty():
		uv.resize(vertices.size())
		data[Mesh.ARRAY_TEX_UV] = uv
	if not slice.is_empty():
		slice.resize(vertices.size())
		data[Mesh.ARRAY_TEX_UV2] = slice
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return result
