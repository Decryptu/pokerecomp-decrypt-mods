extends RefCounted

## What stands on a map: the drawings that touch, gathered into one thing each,
## and stood up as a building, as a wall and its furniture, or as a cutout.

const Plan: GDScript = preload("plan.gd")
const Relief: GDScript = preload("relief.gd")
const Folds: GDScript = preload("folds.gd")
const Cutout: GDScript = preload("cutout.gd")
const Eaves: GDScript = preload("eaves.gd")
const Bulk: GDScript = preload("bulk.gd")
const Drawing: GDScript = preload("drawing.gd")

const SIDE: int = 16
const CELL: float = 16.0
const TOUCH_LEAST: int = 2
const ROWS_A_TURN: int = 8
const BUILDING_LEAST := Vector2i(3, 3)
const TALL_MOST: int = 3
const CUT_LEAST: int = 12
const ROOF_RISE: float = 0.57
const ROOF_RISE_MOST: float = 26.0
const WALL_DEPTH: float = 10.0
const WALL_ROWS_MOST: int = 3
const HUNG_LEAST: int = 112
const FURNITURE_FRONT: float = 9.0
const RAIL_HIGH: float = 9.0
const STEP_HIGH: float = 5.0
const BUSH_MOST: int = 2
const WING_LEAST: int = 2
const THICKET_FRONT: float = 3.0
const THICKET_RISE: float = 0.2

var solid: RefCounted = null
var models: RefCounted = null
## The cells over other ground that a thing reaches into.
var claimed: Dictionary = {}
var groups: Array[Dictionary] = []

var _plan: RefCounted = null
var _relief: RefCounted = null
var _sheet: RefCounted = null
var _joins: Dictionary = {}
var _wall_rows: int = 2


func _init(plan: RefCounted, relief: RefCounted, sheet: RefCounted, into: RefCounted, shapes: RefCounted) -> void:
	_plan = plan
	_relief = relief
	_sheet = sheet
	solid = into
	models = shapes


## What gathers the things, a few rows of cells to a turn.
func steps() -> Array[Callable]:
	var out: Array[Callable] = []
	var seen: Dictionary = {}
	for row: int in range(0, _plan.size.y, ROWS_A_TURN):
		out.append(_find.bind(row * _plan.size.x, mini(row + ROWS_A_TURN, _plan.size.y) * _plan.size.x, seen))
	if not _plan.outside:
		out.append(_measure_walls)
	return out


func _find(from: int, to: int, seen: Dictionary) -> void:
	for at: int in range(from, to):
		if _plan.kinds[at] == Plan.THING and not seen.has(at) and _is_part(at):
			var group: Dictionary = _gather(at, seen)
			if _plan.outside:
				groups.append_array(Bulk.parts(_plan, group["cells"]))
			else:
				groups.append(group)


## `{cells: {index: true}, box: Rect2i}`, the box in map cells.
func _gather(from: int, seen: Dictionary) -> Dictionary:
	var cells: Dictionary = {from: true}
	var queue: Array[int] = [from]
	var box := Rect2i(_plan.place(from), Vector2i.ONE)
	seen[from] = true
	while not queue.is_empty():
		var at: int = queue.pop_back()
		for next: int in _plan.beside(at):
			if seen.has(next) or not _is_part(next) or not _touch(at, next):
				continue
			seen[next] = true
			cells[next] = true
			box = box.merge(Rect2i(_plan.place(next), Vector2i.ONE))
			if _plan.kinds[next] == Plan.HUNG:
				claimed[next] = true
			queue.append(next)
	return {"cells": cells, "box": box}


func _is_part(at: int) -> bool:
	if _plan.kinds[at] != Plan.THING and _plan.kinds[at] != Plan.HUNG:
		return false
	return not _plan.pins.fences.has(_plan.ids[at]) and not (_plan.outside and _is_cut(at))


## Whether a cell is on the edge of what the plan holds, where a drawing goes on
## unseen.
func _is_cut(at: int) -> bool:
	var place: Vector2i = _plan.place(at) + Vector2i.ONE * Plan.RIM
	return place.x == 0 or place.y == 0 or place.x == _plan.size.x - 1 or place.y == _plan.size.y - 1


## Whether two cells' drawings meet across the edge between them.
func _touch(at: int, next: int) -> bool:
	if _plan.pins.alone.has(_plan.ids[at]) or _plan.pins.alone.has(_plan.ids[next]) or _is_low(at) != _is_low(next):
		return false
	var first: int = mini(at, next)
	var last: int = maxi(at, next)
	var stacked: bool = last - first > 1
	if stacked and not _plan.outside and _plan.kinds[first] == Plan.THING and _plan.kinds[last] == Plan.HUNG:
		return false
	var key := Vector3i(_plan.ids[first], _plan.ids[last], 1 if stacked else 0)
	if not _joins.has(key):
		_joins[key] = _meets(_plan.tiles.look(key.x).mask, _plan.tiles.look(key.y).mask, stacked)
	return _joins[key]


static func _meets(one: PackedByteArray, other: PackedByteArray, stacked: bool) -> bool:
	var met: int = 0
	for along: int in SIDE:
		var from: int = (SIDE - 1) * SIDE + along if stacked else along * SIDE + SIDE - 1
		var to: int = along if stacked else along * SIDE
		met += 1 if one[from] == 1 and other[to] == 1 else 0
	return met >= TOUCH_LEAST


func emit(group: Dictionary) -> void:
	if not _plan.outside:
		_indoors(group)
	elif (group["cells"] as Dictionary).keys().all(_is_low):
		for at: int in group["cells"]:
			_lay(at, STEP_HIGH)
	elif _is_building(group):
		_building(group)
	elif _is_leafy(group):
		_thicket(group)
	else:
		_props(group)


func _is_building(group: Dictionary) -> bool:
	var size: Vector2i = (group["box"] as Rect2i).size
	if size.x >= BUILDING_LEAST.x and size.y >= BUILDING_LEAST.y and not _is_leafy(group):
		return (group["cells"] as Dictionary).size() * 2 >= size.x * size.y
	return (group["cells"] as Dictionary).keys().any(
		func(at: int) -> bool: return _plan.is_door(at)
	)


func _is_leafy(group: Dictionary) -> bool:
	var leaves: int = 0
	var cover: int = 0
	for at: int in group["cells"]:
		var look: RefCounted = _plan.tiles.look(_plan.ids[at])
		leaves += look.leaves
		cover += look.cover
	return leaves * 2 > cover


## The unbroken columns of a thing, each as its cells from the foot up.
func _columns(group: Dictionary) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var cells: Dictionary = group["cells"]
	for at: int in cells:
		if cells.has(at + _plan.size.x):
			continue
		var column := PackedInt32Array()
		var next: int = at
		while cells.has(next):
			column.append(next)
			next -= _plan.size.x
		out.append(column)
	return out


func _run(column: PackedInt32Array, cells: Dictionary) -> RefCounted:
	var run : RefCounted = Folds.Run.new()
	run.foot = _plan.place(column[0])
	run.height = Relief.height_in(_relief.corners(column[0]), 0.5, 1.0)
	for at: int in column:
		run.arts.append(_square(at))
		run.masks.append(null if _is_inner(at, cells) else _mask(at))
	return run


## A door that opens, and what is over it, have a square of their own to open in.
func _square(at: int) -> Vector2i:
	var id: int = _plan.ids[at]
	var opens: bool = _plan.behaviors[at] == Plan.DOOR or _plan.behavior_under(at) == Plan.DOOR
	return _sheet.slot([_plan.place(at)] if opens else id, func() -> PackedInt32Array: return _plan.tiles.look(id).full)


## A cell with the thing on every side is all thing, whatever its colours say.
func _is_inner(at: int, cells: Dictionary) -> bool:
	return cells.has(at - 1) and cells.has(at + 1) and cells.has(at - _plan.size.x)


func _mask(at: int) -> Variant:
	var look: RefCounted = _plan.tiles.look(_plan.ids[at])
	return null if look.cover == SIDE * SIDE else look.mask


func _building(group: Dictionary) -> void:
	var cells: Dictionary = group["cells"]
	var columns: Array[PackedInt32Array] = _columns(group)
	var eaves: Dictionary = _eaves(columns)
	var runs: Dictionary = {}
	var rise: float = minf(ROOF_RISE, ROOF_RISE_MOST / maxf(_deepest(columns) - (eaves.values().max() as float), 1.0))
	for column: PackedInt32Array in columns:
		var run: RefCounted = _run(column, cells)
		run.front = clampf(eaves[run.foot.y], minf(CELL, Folds.total(run)), Folds.total(run))
		run.rise = rise
		run.back = sqrt(1.0 - rise * rise)
		run.depth = CELL
		runs[run.foot] = run
	for spot: Vector2i in runs:
		Folds.emit(solid, runs[spot])
		_close(runs[spot], runs)


## `{foot row: pixels to the eave}`: a wing that stands out has its own, and a
## porch too narrow to tell takes the house's.
func _eaves(columns: Array[PackedInt32Array]) -> Dictionary:
	var rows: Dictionary = {}
	for column: PackedInt32Array in columns:
		var row: int = _plan.place(column[0]).y
		if not rows.has(row):
			rows[row] = [] as Array[PackedInt32Array]
		rows[row].append(column)
	var lowest: int = rows.keys().max()
	var whole: float = Eaves.height(_plan, columns)
	var out: Dictionary = {}
	for row: int in rows:
		out[row] = Eaves.height(_plan, rows[row]) if (rows[row] as Array).size() >= WING_LEAST else whole - (lowest - row) * CELL
	return out


static func _deepest(columns: Array[PackedInt32Array]) -> float:
	var most: int = 0
	for column: PackedInt32Array in columns:
		most = maxi(most, column.size())
	return most * CELL


## The flanks a run shows beside a lower or a farther one.
func _close(run: RefCounted, runs: Dictionary) -> void:
	var span: Vector2i = _edges(run)
	Folds.cap(solid, run, span.x, span.y)
	if not _is_alike(run, runs.get(run.foot + Vector2i.LEFT)):
		Folds.flank(solid, run, span.x, -1.0)
	if not _is_alike(run, runs.get(run.foot + Vector2i.RIGHT)):
		Folds.flank(solid, run, span.y, 1.0)


static func _is_alike(run: RefCounted, other: Variant) -> bool:
	return other != null and other.front == run.front and other.arts.size() == run.arts.size() and other.height == run.height


## The first and one past the last column of a run's foot that holds any of it.
static func _edges(run: RefCounted) -> Vector2i:
	if run.masks[0] == null:
		return Vector2i(0, SIDE)
	var first: int = SIDE
	var last: int = 0
	for at: int in SIDE * SIDE:
		if run.masks[0][at] == 1:
			first = mini(first, at % SIDE)
			last = maxi(last, at % SIDE + 1)
	return Vector2i(mini(first, last), last)


## What hangs from the room's back wall is as deep as the wall is high there, and
## the rest of a column that reaches it stands before it.
func _indoors(group: Dictionary) -> void:
	var cells: Dictionary = group["cells"]
	if _is_small(group):
		_props(group)
		return
	var runs: Dictionary = {}
	for column: PackedInt32Array in _columns(group):
		var wall: int = _wall_rows if _is_wall(column) else 0
		if wall > 0:
			var back: RefCounted = _run(column.slice(maxi(column.size() - wall, 0)), cells)
			back.front = Folds.total(back)
			back.depth = WALL_DEPTH
			runs[back.foot] = back
		if column.size() > wall:
			var before: RefCounted = _furniture(column.slice(0, column.size() - wall), cells)
			runs[before.foot] = before
	for spot: Vector2i in runs:
		Folds.emit(solid, runs[spot])
		_close(runs[spot], runs)


func _is_small(group: Dictionary) -> bool:
	var size: Vector2i = (group["box"] as Rect2i).size
	return size.x == 1 and size.y <= TALL_MOST and not _is_cut_off(group)


## Whether a thing goes on past the side of the room, as a shelf half shown does.
func _is_cut_off(group: Dictionary) -> bool:
	var box: Rect2i = group["box"]
	var side: int = 0 if box.position.x == 0 else SIDE - 1
	if side > 0 and box.end.x != _plan.size.x - 2 * Plan.RIM:
		return false
	var drawn: int = 0
	for at: int in group["cells"]:
		drawn += range(SIDE).filter(func(y: int) -> bool: return _plan.tiles.look(_plan.ids[at]).mask[y * SIDE + side] == 1).size()
	return drawn >= (group["cells"] as Dictionary).size() * CUT_LEAST


## As low as a table, but for what is drawn over whoever walks behind it and is
## more than the table's far edge.
func _furniture(column: PackedInt32Array, cells: Dictionary) -> RefCounted:
	var run: RefCounted = _run(column, cells)
	var hung: int = 0
	for at: int in column:
		hung += 1 if _plan.kinds[at] == Plan.HUNG and _plan.tiles.look(_plan.ids[at]).cover >= HUNG_LEAST else 0
	run.front = minf(Folds.total(run), FURNITURE_FRONT + hung * CELL)
	run.back = 1.0
	run.rise = 0.0
	run.depth = WALL_DEPTH
	return run


func _is_wall(column: PackedInt32Array) -> bool:
	var over: int = column[-1] - _plan.size.x
	return over < 0 or _plan.place(column[-1]).y <= 0 or _plan.is_void(over)


## The commonest height of what reaches the back of a room.
func _measure_walls() -> void:
	var counts: Dictionary = {}
	for group: Dictionary in groups:
		for column: PackedInt32Array in _columns(group):
			if _is_wall(column):
				counts[column.size()] = int(counts.get(column.size(), 0)) + 1
	for high: int in range(WALL_ROWS_MOST, 0, -1):
		if int(counts.get(high, 0)) > int(counts.get(_wall_rows, 0)):
			_wall_rows = high


## Leaves with no trunk to pin: a bush by itself is a crown, and more than that
## lies as it is drawn, a little off the ground.
func _thicket(group: Dictionary) -> void:
	var cells: Dictionary = group["cells"]
	for column: PackedInt32Array in _columns(group):
		if (group["box"] as Rect2i).size.x == 1 and column.size() <= BUSH_MOST:
			_dome(column)
			continue
		var run: RefCounted = _run(column, cells)
		run.front = THICKET_FRONT
		run.rise = THICKET_RISE
		run.back = 1.0
		Folds.emit(solid, run)


## A round thing of one column, turned from its drawing.
func _dome(column: PackedInt32Array) -> void:
	var looks: Array = []
	for at: int in column:
		looks.push_front([_plan.tiles.look(_plan.ids[at])])
	var shape: RefCounted = models.crown(Drawing.new(looks))
	var place: Vector2i = _plan.place(column[0])
	var down: float = maxf(shape.root + 1 - (column.size() - 1) * CELL - shape.radius(), 0.0)
	var height: float = Relief.height_in(_relief.corners(column[0]), 0.5, down / CELL)
	models.stand(shape, Vector3((place.x + 0.5) * CELL, height, place.y * CELL + down), Rect2i(place, Vector2i.ONE))


## Every drawing on its own foot, a fence's posts each on theirs.
func _props(group: Dictionary) -> void:
	var size: Vector2i = (group["box"] as Rect2i).size * SIDE
	for column: PackedInt32Array in _columns(group):
		if _is_stack(column):
			_prop(column, size)
		else:
			for at: int in column:
				_prop(PackedInt32Array([at]), Vector2i(size.x, SIDE))


func _prop(column: PackedInt32Array, size: Vector2i) -> void:
	if column.size() == 1 and _plan.tiles.is_round(_plan.ids[column[0]]):
		_dome(column)
	elif _is_rail(column[0]):
		_lay(column[0], RAIL_HIGH)
	else:
		_cut_out(column, size)


func _is_stack(column: PackedInt32Array) -> bool:
	if column.size() > TALL_MOST or Array(column).any(_is_rail):
		return false
	for row: int in range(1, column.size()):
		if _plan.ids[column[row]] == _plan.ids[column[row - 1]]:
			return false
	return true


## What is drawn over whoever walks behind it is upright, however thin.
func _is_rail(at: int) -> bool:
	return _plan.outside and _plan.kinds[at] == Plan.THING and Cutout.is_rail(_plan.tiles.look(_plan.ids[at]).mask)


func _is_low(at: int) -> bool:
	return _plan.pins.low.has(_plan.ids[at])


func _lay(at: int, high: float) -> void:
	var place: Vector2i = _plan.place(at)
	var from := Vector3(place.x * CELL, Relief.height_in(_relief.corners(at), 0.5, 0.5), (place.y + 1) * CELL)
	Cutout.lay(solid, _plan.tiles.look(_plan.ids[at]).mask, _square(at), from, high)


func _cut_out(column: PackedInt32Array, size: Vector2i) -> void:
	var foot: PackedByteArray = _plan.tiles.look(_plan.ids[column[0]]).mask
	var low: float = SIDE - Cutout.rows(foot).y
	var place: Vector2i = _plan.place(column[0])
	var height: float = Relief.height_in(_relief.corners(column[0]), 0.5, 1.0 - low / CELL)
	var from := Vector3(place.x * CELL, height, (place.y + 1) * CELL - low)
	for row: int in column.size():
		Cutout.emit(solid, _plan.tiles.look(_plan.ids[column[row]]).mask, _square(column[row]), from,
			row * CELL - low, Cutout.thickness(size))
