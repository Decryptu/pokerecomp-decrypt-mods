extends RefCounted

## A small thing as its own outline, cut out thick: a sign, a fence, a lamp.

const Sheet: GDScript = preload("sheet.gd")
const Rects: GDScript = preload("rects.gd")

const SIDE: int = 16
const CELL: float = 16.0
const FLANK_SHADE := Color(0.8, 0.78, 0.84)
const THICK_LEAST: float = 2.0
const THICK_MOST: float = 7.0
const THICK_SHARE: float = 0.3
const RAIL_MOST: int = 8
const LAID := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)


static func thickness(size: Vector2i) -> float:
	return clampf(mini(size.x, size.y) * THICK_SHARE, THICK_LEAST, THICK_MOST)


## The rows a mask spans, first and one past the last.
static func rows(mask: PackedByteArray) -> Vector2i:
	var first: int = mask.find(1)
	var last: int = mask.rfind(1)
	@warning_ignore("integer_division")
	return Vector2i(first / SIDE, last / SIDE + 1) if first >= 0 else Vector2i.ZERO


## Whether a drawing runs through its cell from north to south as a thin line: a
## fence or a low wall, seen from above.
static func is_rail(mask: PackedByteArray) -> bool:
	var first: int = SIDE
	var last: int = -1
	var through: bool = false
	for x: int in SIDE:
		var drawn: int = range(SIDE).reduce(func(sum: int, y: int) -> int: return sum + mask[y * SIDE + x], 0)
		if drawn > 0:
			first = mini(first, x)
			last = x
		through = through or drawn == SIDE
	return through and last - first < RAIL_MOST


## One cell of a cutout, [param from] its drawing's south-west corner and
## [param up] how far its lowest row is over the foot.
static func emit(
	into: RefCounted, mask: PackedByteArray, art: Vector2i, from: Vector3, up: float, thick: float
) -> void:
	_emit(into, mask, art, Transform3D(Basis.IDENTITY, from + Vector3.UP * up), thick)


## One cell of what is drawn from above, laid along the ground [param high].
static func lay(into: RefCounted, mask: PackedByteArray, art: Vector2i, from: Vector3, high: float) -> void:
	_emit(into, mask, art, Transform3D(LAID, from + Vector3.UP * high), high)


static func _emit(into: RefCounted, mask: PackedByteArray, art: Vector2i, stands: Transform3D, thick: float) -> void:
	for part: Rect2i in Rects.of(mask):
		var low := Vector3(part.position.x, SIDE - part.end.y, 0.0)
		_box(into, stands.translated_local(low), Vector3(part.size.x, part.size.y, thick), art, part, mask)


static func _box(
	into: RefCounted, stands: Transform3D, size: Vector3, art: Vector2i, part: Rect2i, mask: PackedByteArray
) -> void:
	var right: Vector3 = stands.basis.x * size.x
	var up: Vector3 = stands.basis.y * size.y
	var deep: Vector3 = -stands.basis.z * size.z
	var a: Vector3 = stands.origin
	var b: Vector3 = a + right
	into.quad(a, b, b + up, a + up, stands.basis.z, Sheet.cut(art, part), Color.WHITE)
	if _open(mask, Rect2i(part.position.x, part.position.y - 1, part.size.x, 1)):
		into.quad(a + up, b + up, b + up + deep, a + up + deep, stands.basis.y,
			Sheet.cut(art, Rect2(part.position, Vector2(part.size.x, 1.0))), Color.WHITE)
	if stands.basis.y != Vector3.UP and _open(mask, Rect2i(part.position.x, part.end.y, part.size.x, 1)):
		into.quad(a + deep, b + deep, b, a, -stands.basis.y,
			Sheet.cut(art, Rect2(part.position.x, part.end.y - 1.0, part.size.x, 1.0)), Color.WHITE)
	if _open(mask, Rect2i(part.position.x - 1, part.position.y, 1, part.size.y)):
		into.quad(a + deep, a, a + up, a + up + deep, -stands.basis.x,
			Sheet.cut(art, Rect2(part.position, Vector2(1.0, part.size.y))), FLANK_SHADE)
	if _open(mask, Rect2i(part.end.x, part.position.y, 1, part.size.y)):
		into.quad(b, b + deep, b + up + deep, b + up, stands.basis.x,
			Sheet.cut(art, Rect2(part.end.x - 1.0, part.position.y, 1.0, part.size.y)), FLANK_SHADE)


## Whether any pixel of a strip beside a piece is clear.
static func _open(mask: PackedByteArray, strip: Rect2i) -> bool:
	if strip.position.x < 0 or strip.position.y < 0 or strip.end.x > SIDE or strip.end.y > SIDE:
		return true
	for y: int in range(strip.position.y, strip.end.y):
		for x: int in range(strip.position.x, strip.end.x):
			if mask[y * SIDE + x] == 0:
				return true
	return false
