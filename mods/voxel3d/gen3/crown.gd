extends RefCounted

## A round thing turned from its own drawing: a tree's crown on its trunk, a bush
## or a boulder. The drawing is seen from in front and above, so it is laid back
## over the shape from there, and every face of it shows what was drawn.

const Quads: GDScript = preload("../shape/quads.gd")

const VOXEL: int = 2
const TRUNK_HIGH: float = 8.0
const TRUNK_SHARE: float = 0.11
const RAGGED: float = 0.12
const RAGGED_FULL: float = 6.0
## How far a pixel up, and a pixel nearer, moves a face on the drawing.
const SLANT := Vector2(0.8, 0.6)
const BARK_ROW: int = 2
const RIM_ROUNDS: int = 24
const SIDES: Array[Vector3i] = [
	Vector3i.UP, Vector3i.DOWN, Vector3i.BACK, Vector3i.FORWARD, Vector3i.RIGHT, Vector3i.LEFT,
]

var solid: ArrayMesh = null
## Two crossed cards of the drawing, for where no one tells the difference.
var flat: ArrayMesh = null
var skin: ImageTexture = null
var cutout: ImageTexture = null
## The drawing's row it stands on.
var root: int = 0

var _drawing: RefCounted = null
var _span := Vector2i.ZERO
var _words := PackedInt32Array()
var _mask := PackedByteArray()
var _first: int = 0
var _last: int = 0
var _trunk: float = 0.0
var _radii := PackedFloat32Array()
var _reach: int = 0
var _cells: Dictionary = {}


## [param last] is the crown's lowest row and [param foot] the trunk's, or both
## -1 for a thing with no trunk.
func _init(drawing: RefCounted, last: int, foot: int) -> void:
	_drawing = drawing
	_span = drawing.span
	_words = drawing.words
	_mask = drawing.mask
	@warning_ignore("integer_division")
	_first = maxi(_mask.find(1), 0) / _span.x
	@warning_ignore("integer_division")
	_last = last if last >= 0 else maxi(_mask.rfind(1), 0) / _span.x
	root = foot if foot >= 0 else _last
	_trunk = TRUNK_HIGH if foot >= 0 else 0.0
	_measure()
	_carve()
	solid = _shell()
	flat = _cards()
	skin = _skin()
	cutout = _cutout()


func _measure() -> void:
	for row: int in range(_first, _last + 1):
		var from: int = _mask.find(1, row * _span.x)
		var to: int = _mask.rfind(1, (row + 1) * _span.x - 1)
		_radii.append(maxf(to + 1 - from, 0.0) * 0.5 if from >= 0 and to >= row * _span.x else 0.0)
	for radius: float in _radii:
		_reach = maxi(_reach, ceili(radius / VOXEL))


func radius() -> float:
	return float(_reach * VOXEL)


func _high() -> int:
	return _radii.size()


func _carve() -> void:
	@warning_ignore("integer_division")
	for layer: int in _high() / VOXEL:
		var radius: float = minf(_radii[_high() - 1 - layer * VOXEL] / VOXEL, _rounded(layer))
		for z: int in range(-_reach, _reach):
			for x: int in range(-_reach, _reach):
				if Vector2(x + 0.5, z + 0.5).length() <= radius * (1.0 - _notch(x, layer, z, radius)):
					_cells[Vector3i(x, layer, z)] = true


## The most a layer may reach for the top to be round.
func _rounded(layer: int) -> float:
	var under: float = (_high() / float(VOXEL) - layer - 0.5) / _reach
	return _reach * sqrt(1.0 - pow(maxf(1.0 - under, 0.0), 2.0))


static func _notch(x: int, layer: int, z: int, radius: float) -> float:
	var value: float = sin(x * 12.9898 + layer * 78.233 + z * 37.719) * 43758.5453
	return (value - floorf(value)) * RAGGED * minf(radius / RAGGED_FULL, 1.0)


func _shell() -> ArrayMesh:
	var into: RefCounted = Quads.new()
	for side: Vector3i in SIDES:
		var planes: Dictionary = {}
		var axes: Array[Vector3i] = _axes(side)
		for cell: Vector3i in _cells:
			if _cells.has(cell + side):
				continue
			var plane: int = _dot(cell, side)
			if not planes.has(plane):
				planes[plane] = {}
			planes[plane][Vector2i(_dot(cell, axes[0]), _dot(cell, axes[1]))] = true
		for plane: int in planes:
			for piece: Rect2i in _merged(planes[plane]):
				_face(into, side, axes, plane, piece)
	if _trunk > 0.0:
		_stem(into)
	return into.mesh()


static func _axes(side: Vector3i) -> Array[Vector3i]:
	if side.y != 0:
		return [Vector3i(side.y, 0, 0), Vector3i.FORWARD]
	return [Vector3i(side.z, 0, -side.x), Vector3i.UP]


static func _dot(one: Vector3i, other: Vector3i) -> int:
	return one.x * other.x + one.y * other.y + one.z * other.z


static func _merged(open: Dictionary) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	var order: Array = open.keys()
	order.sort_custom(func(one: Vector2i, other: Vector2i) -> bool:
		return one.y < other.y or one.y == other.y and one.x < other.x)
	for cell: Vector2i in order:
		if not open.has(cell):
			continue
		var piece := Rect2i(cell, Vector2i.ONE)
		while open.has(Vector2i(piece.end.x, cell.y)):
			piece.size.x += 1
		while _is_row(open, piece):
			piece.size.y += 1
		for y: int in range(piece.position.y, piece.end.y):
			for x: int in range(piece.position.x, piece.end.x):
				open.erase(Vector2i(x, y))
		out.append(piece)
	return out


static func _is_row(open: Dictionary, piece: Rect2i) -> bool:
	return range(piece.position.x, piece.end.x).all(
		func(x: int) -> bool: return open.has(Vector2i(x, piece.end.y))
	)


func _face(into: RefCounted, side: Vector3i, axes: Array[Vector3i], plane: int, piece: Rect2i) -> void:
	var cell: Vector3i = axes[0] * piece.position.x + axes[1] * piece.position.y + side * plane
	var from: Vector3 = Vector3(cell) + Vector3.ONE * 0.5 + (Vector3(side) - Vector3(axes[0]) - Vector3(axes[1])) * 0.5
	var right: Vector3 = Vector3(axes[0]) * piece.size.x
	var up: Vector3 = Vector3(axes[1]) * piece.size.y
	var corners: Array[Vector3] = [from, from + right, from + right + up, from + up]
	for corner: Vector3 in corners:
		var at: Vector3 = corner * VOXEL
		into.vertices.append(at + Vector3(0.0, _trunk, 0.0))
		into.normals.append(Vector3(side))
		into.uvs.append(_seen(at, Vector3(side)))
		into.colors.append(Color.WHITE)
		into.uv2s.append(Vector2(clampf(at.y / _high(), 0.0, 1.0), 0.0))


## Where on the drawing a place on the crown is seen, each side from its own front.
func _seen(at: Vector3, side: Vector3) -> Vector2:
	var front: Vector3 = Vector3.BACK if side.y != 0.0 else side
	var across: float = at.dot(Vector3.UP.cross(front)) + _span.x * 0.5
	var row: float = (_first + _last + 1) * 0.5 - (at.y - _high() * 0.5) * SLANT.x + at.dot(front) * SLANT.y
	return Vector2(across / _span.x, clampf(row, 0.0, _span.y) / (_span.y + BARK_ROW))


func _stem(into: RefCounted) -> void:
	var half: float = maxf(_reach * VOXEL * 2.0 * TRUNK_SHARE, 1.5)
	var bark := Rect2(0.0, (_span.y + 0.5) / (_span.y + BARK_ROW), 1.0, 0.5 / (_span.y + BARK_ROW))
	var tall := Vector3(0.0, _trunk + VOXEL, 0.0)
	for side: Vector3 in [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]:
		var right: Vector3 = Vector3.UP.cross(side) * half
		into.quad(side * half - right, side * half + right, side * half + right + tall, side * half - right + tall,
			side, bark, Color.WHITE)
		into.rise(Quads.FACE, _trunk + VOXEL, 1.0, 0.0)


func _cards() -> ArrayMesh:
	var into: RefCounted = Quads.new()
	var tall: float = _trunk + _high()
	var rows := Vector2(_first, root + 1) / _span.y
	for right: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		var half: Vector3 = right * _span.x * 0.5
		var up := Vector3(0.0, tall, 0.0)
		into.quad(-half, half, half + up, -half + up, Vector3.UP, Rect2(0.0, rows.x, 1.0, rows.y - rows.x), Color.WHITE)
		into.rise(Quads.FACE, 0.0, tall, 0.0)
	return into.mesh()


## The drawing with its outline and what is round it painted over by the leaves
## nearest to it, and a strip of bark under it.
func _skin() -> ImageTexture:
	var held: PackedByteArray = _inner()
	var words: PackedInt32Array = _words.duplicate()
	for sweep: int in RIM_ROUNDS:
		var grown: PackedByteArray = held.duplicate()
		for at: int in words.size():
			if held[at] == 1:
				continue
			for next: int in _drawing.beside(at):
				if held[next] == 1:
					words[at] = words[next]
					grown[at] = 1
					break
		held = grown
	@warning_ignore("integer_division")
	var bark: int = _words[clampi(root - 2, 0, _span.y - 1) * _span.x + _span.x / 2]
	words.resize((_span.y + BARK_ROW) * _span.x)
	for at: int in range(_span.x * _span.y, words.size()):
		words[at] = bark
	return _picture(words, _span.y + BARK_ROW)


## The crown's own pixels, less the line it is drawn in.
func _inner() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(_mask.size())
	for at: int in range(_first * _span.x, (_last + 1) * _span.x):
		if _mask[at] == 1:
			out[at] = 1
			for next: int in _drawing.beside(at):
				if _mask[next] == 0:
					out[at] = 0
	return out if out.has(1) else _mask


func _cutout() -> ImageTexture:
	var words: PackedInt32Array = _words.duplicate()
	for at: int in words.size():
		if _mask[at] == 0:
			words[at] = 0
	return _picture(words, _span.y)


func _picture(words: PackedInt32Array, high: int) -> ImageTexture:
	return ImageTexture.create_from_image(
		Image.create_from_data(_span.x, high, false, Image.FORMAT_RGBA8, words.to_byte_array())
	)
