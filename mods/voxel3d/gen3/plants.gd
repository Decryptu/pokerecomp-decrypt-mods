extends RefCounted

## The tall grass and the flowers of a map: a body for each drawing of them, and
## a place for each cell it is drawn in.

const Plan: GDScript = preload("plan.gd")
const Puff: GDScript = preload("puff.gd")
const Relief: GDScript = preload("relief.gd")
const Tiles: GDScript = preload("tiles.gd")

const CELL: float = 16.0
const SIDE: int = Tiles.SIDE
const AREA: int = SIDE * SIDE
const TUFT_ROWS: int = 2
const TUFT_STRETCH: float = 1.35
const TUFT_ROOT: float = 0.55
const LONG_STRETCH: float = 1.9
## Long grass, and its south edge.
const LONG_GRASS: Array[int] = [0x03, 0x09]
const BLOOM_STRETCH: float = 0.9
const BLOOM_THICK: int = 3
const BLOOM_LEAST: int = 6

## `{key: {solid, flat, places, phases, shaded}}`; tufts are too many to throw shadows,
## and are `shaded` in their mesh.
var placed: Dictionary = {}

var _plan: RefCounted = null
var _relief: RefCounted = null
var _sheet: RefCounted = null


func _init(plan: RefCounted, relief: RefCounted, sheet: RefCounted) -> void:
	_plan = plan
	_relief = relief
	_sheet = sheet


func stand(at: int) -> void:
	var id: int = _plan.ids[at]
	match _plan.kinds[at]:
		Plan.GRASS:
			_plant(at, [id, _plan.behaviors[at] in LONG_GRASS], _tuft)
		Plan.BLOOM:
			_plant(at, [id], _bloom)


func _plant(at: int, key: Array, shape: Callable) -> void:
	if not placed.has(key):
		var made: RefCounted = shape.callv(key)
		placed[key] = {
			"solid": made.solid, "flat": made.flat,
			"places": [] as Array[Transform3D], "phases": PackedFloat32Array(), "shaded": _plan.kinds[at] == Plan.GRASS,
		}
	var place: Vector2i = _plan.place(at)
	var height: float = Relief.height_in(_relief.corners(at), 0.5, 0.5)
	placed[key]["places"].append(Transform3D(Basis.IDENTITY, Vector3(place.x * CELL, height, place.y * CELL)))
	placed[key]["phases"].append(fposmod(place.x * 0.37 + place.y * 0.61, 1.0))


## The tufts of a grass metatile, in rows from the cell's back to its front.
func _tuft(id: int, long: bool) -> RefCounted:
	var stretch: float = LONG_STRETCH if long else TUFT_STRETCH
	var out: RefCounted = Puff.new(_square(id), stretch)
	var blades: PackedByteArray = _plan.tiles.blade_mask(id)
	@warning_ignore("integer_division")
	var deep: int = SIDE / TUFT_ROWS
	for row: int in TUFT_ROWS:
		var held: PackedByteArray = blades.duplicate()
		for at: int in AREA:
			@warning_ignore("integer_division")
			held[at] = held[at] if at / SIDE / deep == row else 0
		out.add(held, _foot(held))
	out.rise(deep * stretch, TUFT_ROOT)
	return out


## The flowers of a metatile, each on its own foot and thickest in its middle.
func _bloom(id: int) -> RefCounted:
	var out: RefCounted = Puff.new(_square(id), BLOOM_STRETCH)
	for found: PackedInt32Array in _parts(_plan.tiles.look(id).thing):
		var body: PackedByteArray = _swollen(found)
		out.add(body, _foot(body), BLOOM_THICK)
	out.rise(SIDE * BLOOM_STRETCH, 1.0)
	return out


## A square of its own, which keeps the first picture of a drawing that moves: a
## body has one outline, and the wind moves it.
func _square(id: int) -> Vector2i:
	return _sheet.slot(["still", id], func() -> PackedInt32Array: return _plan.tiles.look(id).full)


## The row a drawing ends above.
@warning_ignore("integer_division")
static func _foot(levels: PackedByteArray) -> int:
	var last: int = AREA - 1
	while last > 0 and levels[last] == 0:
		last -= 1
	return last / SIDE + 1


## The groups of pixels of a mask that touch, corners too.
static func _parts(mask: PackedByteArray) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var seen: Dictionary = {}
	for from: int in AREA:
		if mask[from] == 0 or seen.has(from):
			continue
		var found := PackedInt32Array([from])
		seen[from] = true
		var head: int = 0
		while head < found.size():
			for next: int in _round(found[head]):
				if mask[next] == 1 and not seen.has(next):
					seen[next] = true
					found.append(next)
			head += 1
		if found.size() >= BLOOM_LEAST:
			out.append(found)
	return out


static func _round(at: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	@warning_ignore("integer_division")
	var cell := Vector2i(at % SIDE, at / SIDE)
	for y: int in range(maxi(cell.y - 1, 0), mini(cell.y + 2, SIDE)):
		for x: int in range(maxi(cell.x - 1, 0), mini(cell.x + 2, SIDE)):
			out.append(y * SIDE + x)
	return out


## How thick each pixel of a part is: as far as it is from the part's rim.
static func _swollen(part: PackedInt32Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(AREA)
	for at: int in part:
		out[at] = BLOOM_THICK
	for level: int in range(1, BLOOM_THICK):
		var under: PackedByteArray = out.duplicate()
		for at: int in part:
			if out[at] == BLOOM_THICK and _is_rim(under, at, level):
				out[at] = level
	return out


## Whether a pixel is by one thinner than [param level].
static func _is_rim(levels: PackedByteArray, at: int, level: int) -> bool:
	var x: int = at % SIDE
	if x == 0 or x == SIDE - 1 or at < SIDE or at >= AREA - SIDE:
		return true
	return mini(mini(levels[at - 1], levels[at + 1]), mini(levels[at - SIDE], levels[at + SIDE])) < level
