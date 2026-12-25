extends RefCounted

## A drawing stood up with a body: each pixel as thick as its level says, the
## drawing on its front and back and its rim round its sides. It is cut from a
## map's picture, and is lit as the ground it stands on.

const Sheet: GDScript = preload("sheet.gd")
const Quads: GDScript = preload("../shape/quads.gd")
const Rects: GDScript = preload("rects.gd")

const SIDE: int = 16
const AREA: int = SIDE * SIDE
const SHADE_BACK := Color(0.7, 0.7, 0.74)
const SHADE_FLANK := Color(0.84, 0.83, 0.88)

var solid: RefCounted = Quads.new()
## The front of it alone, for where no one tells the difference.
var flat: RefCounted = Quads.new()

var _art := Vector2i.ZERO
var _stretch: float = 1.0
var _levels := PackedByteArray()
var _foot: int = 0
var _back: float = 0.0


## [param stretch] is how many pixels high one of the drawing's stands.
func _init(art: Vector2i, stretch: float) -> void:
	_art = art
	_stretch = stretch


## Stands the pixels [param levels] gives a thickness to, on the row before
## [param foot] and [param back] pixels behind it.
func add(levels: PackedByteArray, foot: int, back: float = 0.0) -> void:
	_levels = levels
	_foot = foot
	_back = back
	for level: int in range(1, Array(levels).max() + 1):
		var held := PackedByteArray()
		held.resize(AREA)
		for at: int in AREA:
			held[at] = 1 if levels[at] == level else 0
		for part: Rect2i in Rects.of(held):
			_face(solid, part, level, 1.0)
			_face(solid, part, level, -1.0)
			_face(flat, part, 0, 1.0)
	for way: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
		_rims(way)


## Lets the wind move it, [param high] pixels up the most, and darkens it towards
## its foot to [param root], as what stands round it would.
func rise(high: float, root: float) -> void:
	for drawn: RefCounted in [solid, flat]:
		drawn.rise(drawn.vertices.size(), 0.0, high, 0.0)
		for at: int in drawn.colors.size():
			var lit: float = lerpf(root, 1.0, drawn.uv2s[at].x)
			drawn.colors[at] *= Color(lit, lit, lit)


func _up(row: int) -> float:
	return (_foot - row) * _stretch


func _middle() -> float:
	return _foot - 1.0 - _back


func _face(into: RefCounted, part: Rect2i, level: int, way: float) -> void:
	var from := Vector3(part.position.x if way > 0.0 else part.end.x, 0.0, _middle() + level * way)
	var to := Vector3(part.end.x if way > 0.0 else part.position.x, 0.0, from.z)
	var low: Vector3 = Vector3.UP * _up(part.end.y)
	var high: Vector3 = Vector3.UP * _up(part.position.y)
	var art: Rect2 = Sheet.cut(_art, part)
	if way < 0.0:
		art = Rect2(art.end.x, art.position.y, -art.size.x, art.size.y)
	into.quad(from + low, to + low, to + high, from + high, Vector3.UP, art, Color.WHITE if way > 0.0 else SHADE_BACK)


## The sides that look [param way], each as long as it goes on alike.
func _rims(way: Vector2i) -> void:
	var along: Vector2i = Vector2i(absi(way.y), absi(way.x))
	for line: int in SIDE:
		var from: int = 0
		while from < SIDE:
			var step: Vector2i = _step(line, from, way)
			var to: int = from + 1
			while to < SIDE and _step(line, to, way) == step:
				to += 1
			if step.x > step.y:
				_rim(Rect2i(along * from + _across(along) * line, along * (to - from) + _across(along)), way, step)
			from = to


static func _across(along: Vector2i) -> Vector2i:
	return Vector2i(along.y, along.x)


## How thick a pixel is, and how thick what it is seen over.
func _step(line: int, at: int, way: Vector2i) -> Vector2i:
	var cell := Vector2i(at, line) if way.x == 0 else Vector2i(line, at)
	return Vector2i(_level(cell), _level(cell + way))


func _level(cell: Vector2i) -> int:
	return _levels[cell.y * SIDE + cell.x] if Rect2i(0, 0, SIDE, SIDE).has_point(cell) else 0


func _rim(part: Rect2i, way: Vector2i, step: Vector2i) -> void:
	if step.y == 0:
		_flank(part, way, -step.x, step.x)
		return
	_flank(part, way, step.y, step.x)
	_flank(part, way, -step.x, -step.y)


func _flank(part: Rect2i, way: Vector2i, back: float, front: float) -> void:
	var art: Rect2 = Sheet.cut(_art, part)
	var near := Vector3(0.0, 0.0, _middle() + front)
	var far := Vector3(0.0, 0.0, _middle() + back)
	if way.y != 0:
		var top: Vector3 = Vector3.UP * _up(part.position.y)
		var west: Vector3 = Vector3.RIGHT * part.position.x + top
		var east: Vector3 = Vector3.RIGHT * part.end.x + top
		solid.quad(west + near, east + near, east + far, west + far, Vector3.UP, art, Color.WHITE)
		return
	var side: Vector3 = Vector3.RIGHT * (part.end.x if way.x > 0 else part.position.x)
	var first: Vector3 = side + (near if way.x > 0 else far)
	var last: Vector3 = side + (far if way.x > 0 else near)
	var low: Vector3 = Vector3.UP * _up(part.end.y)
	var high: Vector3 = Vector3.UP * _up(part.position.y)
	solid.quad(first + low, last + low, last + high, first + high, Vector3.UP, art, SHADE_FLANK)
