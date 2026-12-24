extends RefCounted

## Geometry written four corners at a time. Every face is two triangles over the
## same corners, so one index run serves every mesh and is only ever read longer.

const FACE: int = 4

static var _run := PackedInt32Array()

var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var uvs := PackedVector2Array()
var colors := PackedColorArray()
var uv2s := PackedVector2Array()


## A face wound a, c, b and a, d, c, its art's foot along a and b.
func quad(
	a: Vector3, b: Vector3, c: Vector3, d: Vector3,
	normal: Vector3, uv: Rect2, shade: Color
) -> void:
	vertices.push_back(a)
	vertices.push_back(b)
	vertices.push_back(c)
	vertices.push_back(d)
	normals.push_back(normal)
	normals.push_back(normal)
	normals.push_back(normal)
	normals.push_back(normal)
	var from: Vector2 = uv.position
	var to: Vector2 = uv.end
	uvs.push_back(Vector2(from.x, to.y))
	uvs.push_back(to)
	uvs.push_back(Vector2(to.x, from.y))
	uvs.push_back(from)
	colors.push_back(shade)
	colors.push_back(shade)
	colors.push_back(shade)
	colors.push_back(shade)


## A lone triangle, its last corner standing twice so the run still fits it.
func tri(corners: Array[Vector3], normal: Vector3, art: Array[Vector2], shade: Color) -> void:
	for corner: int in [0, 1, 2, 2]:
		vertices.push_back(corners[corner])
		normals.push_back(normal)
		uvs.push_back(art[corner])
		colors.push_back(shade)


## How far up its own clump each corner of the last [param count] stands, and
## the clump's phase beside it.
func rise(count: int, foot: float, span: float, phase: float) -> void:
	for at: int in range(vertices.size() - count, vertices.size()):
		uv2s.push_back(Vector2(clampf((vertices[at].y - foot) / span, 0.0, 1.0), phase))


func stamp(drawn: RefCounted, at: Vector3, phase: float) -> void:
	vertices.append_array(Transform3D(Basis.IDENTITY, at) * (drawn.vertices as PackedVector3Array))
	normals.append_array(drawn.normals)
	uvs.append_array(drawn.uvs)
	colors.append_array(drawn.colors)
	if not (drawn.uv2s as PackedVector2Array).is_empty():
		uv2s.append_array(
			Transform2D(0.0, Vector2(0.0, phase)) * (drawn.uv2s as PackedVector2Array)
		)


## The faces written since [param from], stood from [param at] instead of the
## world's corner.
func cut(from: int, at: Vector3, phase: float) -> RefCounted:
	var out: RefCounted = (get_script() as GDScript).new()
	out.vertices = Transform3D(Basis.IDENTITY, -at) * vertices.slice(from)
	out.normals = normals.slice(from)
	out.uvs = uvs.slice(from)
	out.colors = colors.slice(from)
	if not uv2s.is_empty():
		out.uv2s = Transform2D(0.0, Vector2(0.0, -phase)) * uv2s.slice(from)
	return out


## The faces so far as one mesh, or none where nothing was written.
func mesh() -> ArrayMesh:
	if vertices.is_empty():
		return null
	var made := ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	if not uv2s.is_empty():
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = indices(vertices.size())
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


@warning_ignore("integer_division")
static func indices(count: int) -> PackedInt32Array:
	for corner: int in range(_run.size() / 6 * FACE, count, FACE):
		_run.append_array(PackedInt32Array([
			corner, corner + 2, corner + 1, corner, corner + 3, corner + 2,
		]))
	return _run.slice(0, count / FACE * 6)
