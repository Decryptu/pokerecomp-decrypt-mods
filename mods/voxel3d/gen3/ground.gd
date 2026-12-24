extends RefCounted

## The surface people walk on, cell by cell: flat ground, cliffs, ledges, water
## with its banks, and the grass that stands in it.

const Tiles: GDScript = preload("tiles.gd")
const Sheet: GDScript = preload("sheet.gd")
const Plan: GDScript = preload("plan.gd")
const Relief: GDScript = preload("relief.gd")
const Ledges: GDScript = preload("ledges.gd")
const Quads: GDScript = preload("../shape/quads.gd")
const Rects: GDScript = preload("rects.gd")

const CELL: float = 16.0
const WATER_DROP: float = 3.0
const BANK_SHADE := Color(0.72, 0.68, 0.7)
const LEDGE_LIFT: float = 6.0
## A lip's back is lit as the ground it rises from.
const LEDGE_LEVEL: float = 0.8
const BLADE_ROWS: int = 2
const BLADE_STRETCH: float = 1.35
const LONG_STRETCH: float = 1.9
const LONG_GRASS: int = 0x03
const BLADE_LEAN: float = 2.0

var land : RefCounted = Quads.new()
var water : RefCounted = Quads.new()
var blades : RefCounted = Quads.new()

var _plan: RefCounted = null
var _relief: RefCounted = null
var _sheet: RefCounted = null
var _tiles: RefCounted = null
var _claimed: Dictionary = {}
var _clumps: Dictionary = {}
var _shores: Dictionary = {}


func _init(plan: RefCounted, relief: RefCounted, sheet: RefCounted, claimed: Dictionary) -> void:
	_plan = plan
	_relief = relief
	_sheet = sheet
	_tiles = plan.tiles
	_claimed = claimed


func cell(at: int) -> void:
	var place: Vector2i = _plan.place(at)
	var four: Vector4 = _relief.corners(at)
	match _plan.kinds[at]:
		Plan.WATER:
			_water(at, place, four)
		Plan.LEDGE:
			_ledge(at, place, four)
		Plan.GRASS:
			_patch(place, four, _whole(at))
			_grass(at, place, four)
		Plan.TREE:
			_patch(place, four, _square(_plan.grounds[at]))
		Plan.THING:
			_patch(place, four, _cleared(at))
		Plan.HUNG:
			_patch(place, four, _cleared(at) if _claimed.has(at) else _whole(at))
		Plan.SLOPE:
			_patch(place, four, _whole(at))
			if _plan.behaviors[at] == Plan.FALLS and _plan.is_wet(at + _plan.size.x):
				_foot(at, place, four)
		_:
			_patch(place, four, _whole(at))


func _whole(at: int) -> Vector2i:
	return _square(_plan.ids[at])


func _square(id: int) -> Vector2i:
	return _sheet.slot(id, func() -> PackedInt32Array: return _tiles.look(id).full)


func _cleared(at: int) -> Vector2i:
	var id: int = _plan.ids[at]
	var ground: int = _plan.grounds[at]
	return _sheet.slot(Vector2i(id, ground), func() -> PackedInt32Array: return _tiles.cleared(_tiles.look(id), ground))


func _patch(place: Vector2i, four: Vector4, art: Vector2i) -> void:
	if Relief.is_flat(four):
		_flat(land, place, four.x, art, Rect2(0.0, 0.0, CELL, CELL))
		return
	_bent(place, Relief.bends_east(four), Relief.bends_south(four), art,
		func(east: Vector3, south: Vector3) -> float: return Relief.height_in(four, east.x, south.x))


## A level piece of a cell, [param part] in its own pixels.
static func _flat(into: RefCounted, place: Vector2i, height: float, art: Vector2i, part: Rect2) -> void:
	var from: Vector2 = Vector2(place) * CELL + part.position
	var to: Vector2 = from + part.size
	into.quad(
		Vector3(from.x, height, to.y), Vector3(to.x, height, to.y),
		Vector3(to.x, height, from.y), Vector3(from.x, height, from.y),
		Vector3.UP, Sheet.cut(art, part), Color.WHITE
	)


func _bent(place: Vector2i, east: Array[Vector3], south: Array[Vector3], art: Vector2i, height: Callable, level: float = 1.0) -> void:
	var from: Vector2 = Vector2(place) * CELL
	for down: int in south.size() - 1:
		for across: int in east.size() - 1:
			var one: Vector3 = east[across]
			var other: Vector3 = east[across + 1]
			var top: Vector3 = south[down]
			var foot: Vector3 = south[down + 1]
			var a := Vector3(from.x + one.x * CELL, height.call(one, foot), from.y + foot.x * CELL)
			var b := Vector3(from.x + other.x * CELL, height.call(other, foot), from.y + foot.x * CELL)
			var c := Vector3(from.x + other.x * CELL, height.call(other, top), from.y + top.x * CELL)
			var d := Vector3(from.x + one.x * CELL, height.call(one, top), from.y + top.x * CELL)
			var part := Rect2(one.z, top.z, other.z - one.z, foot.z - top.z)
			var normal: Vector3 = (b - a + c - d).cross(d - a + c - b).normalized()
			land.quad(a, b, c, d, Vector3.UP if normal.y >= level else normal,
				Sheet.cut(art, Rect2(part.position * CELL, part.size * CELL)), Color.WHITE)


## A lip across the ground, down to the side it is jumped to.
func _ledge(at: int, place: Vector2i, four: Vector4) -> void:
	if not Relief.is_flat(four):
		_patch(place, four, _whole(at))
		return
	var fall: Vector2i = _plan.falls[at]
	var hollow: bool = Ledges.is_hollow(_plan, at)
	_bent(place, Ledges.bends(_plan, at, 1), Ledges.bends(_plan, at, _plan.size.x), _whole(at),
		func(east: Vector3, south: Vector3) -> float: return four.x + Ledges.height(fall, hollow, east, south) * LEDGE_LIFT, LEDGE_LEVEL)
	if fall.x == 0 or fall.y == 0:
		_ledge_end(at, place, four.x, fall, -1)
		_ledge_end(at, place, four.x, fall, 1)


## The end of a lip against rock, closed.
func _ledge_end(at: int, place: Vector2i, height: float, fall: Vector2i, way: int) -> void:
	var along := Vector2i(way, 0) if fall.x == 0 else Vector2i(0, way)
	if not _plan.is_rock(at + along.x + along.y * _plan.size.x):
		return
	var middle: Vector2 = Vector2(place) * CELL + Vector2.ONE * CELL * 0.5
	var edge: Vector2 = middle + Vector2(along) * CELL * 0.5
	var corners: Array[Vector3] = []
	var art: Array[Vector2] = []
	for bend: Vector3 in Ledges.bends(_plan, at, 1 if fall.y == 0 else _plan.size.x):
		var spot: Vector2 = edge + Vector2(fall.abs()) * (bend.x - 0.5) * CELL
		corners.append(Vector3(spot.x, height + bend.y * LEDGE_LIFT, spot.y))
		art.append(Vector2(_whole(at)) + (Vector2(fall.abs()) * bend.z + Vector2(along.max(Vector2i.ZERO)) * 0.99) * CELL)
	var normal := Vector3(along.x, 0.0, along.y)
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) < 0.0:
		corners.reverse()
		art.reverse()
	land.tri(corners, normal, art, BANK_SHADE)


func _water(at: int, place: Vector2i, four: Vector4) -> void:
	var art: Vector2i = _whole(at)
	if not Relief.is_flat(four):
		_patch(place, four, art)
		return
	_flat(water, place, four.x - WATER_DROP, art, Rect2(0.0, 0.0, CELL, CELL))
	for part: Rect2i in _shore(_plan.ids[at]):
		_flat(land, place, four.x, art, part)
		_drop(place, four.x, art, part)
	_banks(at, place, four.x)


## The ground drawn in a water metatile, as pieces.
func _shore(id: int) -> Array:
	if not _shores.has(id):
		_shores[id] = Rects.of(_tiles.dry_mask(id))
	return _shores[id]


## The sides a piece of shore shows over the water.
func _drop(place: Vector2i, height: float, art: Vector2i, part: Rect2) -> void:
	var from: Vector2 = Vector2(place) * CELL + part.position
	var to: Vector2 = from + part.size
	var foot := Vector3(0.0, WATER_DROP, 0.0)
	var row := Rect2(part.position.x, part.end.y - 1.0, part.size.x, 1.0)
	_side(Vector3(from.x, height, to.y), Vector3(to.x, height, to.y), foot, Vector3.BACK, Sheet.cut(art, row))


func _side(left: Vector3, right: Vector3, foot: Vector3, normal: Vector3, uv: Rect2) -> void:
	land.quad(left - foot, right - foot, right, left, normal, uv, BANK_SHADE)


## The land's edge down to the water beside it, in the colours it ends in.
func _banks(at: int, place: Vector2i, height: float) -> void:
	var corner: Vector2 = Vector2(place) * CELL
	var foot := Vector3(0.0, WATER_DROP, 0.0)
	var north := Vector3(corner.x, height, corner.y)
	var east := Vector3(CELL, 0.0, 0.0)
	var south := Vector3(0.0, 0.0, CELL)
	if _is_bank(at - _plan.size.x):
		_side(north, north + east, foot, Vector3.BACK, Sheet.cut(_bank_art(at - _plan.size.x), Rect2(0.0, 15.0, CELL, 1.0)))
	if _is_bank(at - 1):
		_side(north + south, north, foot, Vector3.RIGHT, Sheet.cut(_bank_art(at - 1), Rect2(15.0, 0.0, 1.0, CELL)))
	if _is_bank(at + 1):
		_side(north + east, north + east + south, foot, Vector3.LEFT, Sheet.cut(_bank_art(at + 1), Rect2(0.0, 0.0, 1.0, CELL)))


## A waterfall's foot, down to the water it falls into.
func _foot(at: int, place: Vector2i, four: Vector4) -> void:
	var from := Vector3(place.x * CELL, four.z, (place.y + 1) * CELL)
	var to := Vector3((place.x + 1) * CELL, four.w, (place.y + 1) * CELL)
	var down := Vector3(0.0, WATER_DROP, 0.0)
	land.quad(from - down, to - down, to, from, Vector3.BACK, Sheet.cut(_whole(at), Rect2(0.0, 15.0, CELL, 1.0)), Color.WHITE)


func _is_bank(at: int) -> bool:
	return at >= 0 and at < _plan.kinds.size() and _plan.kinds[at] != Plan.WATER and _plan.kinds[at] != Plan.SLOPE


func _bank_art(at: int) -> Vector2i:
	return _cleared(at) if _plan.kinds[at] in [Plan.THING, Plan.TREE, Plan.GRASS] else _whole(at)


func _grass(at: int, place: Vector2i, four: Vector4) -> void:
	var id: int = _plan.ids[at]
	if not _clumps.has(id):
		_clumps[id] = _clump(id, _whole(at), LONG_STRETCH if _plan.behaviors[at] == LONG_GRASS else BLADE_STRETCH)
	var middle: float = Relief.height_in(four, 0.5, 0.5)
	blades.stamp(_clumps[id], Vector3(place.x * CELL, middle, place.y * CELL), fposmod(place.x * 0.37 + place.y * 0.61, 1.0))


## The blades of one metatile, stood up in rows from the cell's own corner.
func _clump(id: int, art: Vector2i, stretch: float) -> RefCounted:
	var out : RefCounted = Quads.new()
	var deep: int = Tiles.SIDE / BLADE_ROWS
	for row: int in BLADE_ROWS:
		var foot: int = (row + 1) * deep
		for part: Rect2i in Rects.of(_tiles.blade_mask(id), Rect2i(0, row * deep, Tiles.SIDE, deep)):
			_blade(out, part, foot, art, stretch)
	return out


static func _blade(out: RefCounted, part: Rect2i, foot: int, art: Vector2i, stretch: float) -> void:
	var low: float = (foot - part.end.y) * stretch
	var tall: float = (foot - part.position.y) * stretch
	var lean := Vector3(0.0, 0.0, -BLADE_LEAN / CELL)
	var left := Vector3(part.position.x, 0.0, foot - 1.0)
	var right := Vector3(part.end.x, 0.0, foot - 1.0)
	out.quad(
		left + (Vector3.UP + lean) * low, right + (Vector3.UP + lean) * low,
		right + (Vector3.UP + lean) * tall, left + (Vector3.UP + lean) * tall,
		Vector3.UP, Sheet.cut(art, part), Color.WHITE
	)
	out.rise(Quads.FACE, 0.0, CELL * 0.5 * stretch, 0.0)
