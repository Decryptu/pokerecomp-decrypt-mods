extends RefCounted

## How high the ground lies. The cells between cliffs are regions, each at one
## height, and a cliff's face says how much higher the region over it is than the
## one at its foot. A cliff is then whatever joins the corners of its regions.

const Plan: GDScript = preload("plan.gd")

const STEP: float = 16.0
const RIM_MOST: int = 2
const FAINT: float = 0.01
const FAINTEST: float = 0.0001
const FACE_MOST: int = 9
const GROUND_ELEVATION: int = 3
const BRIDGE_ELEVATION: int = 15
const SWEEPS: int = 12
const NONE: int = -1

## How a cliff goes from one height to another: how far in, how much of the way,
## and how far along its art. It is steep at its foot, whichever end that is.
const FLAT: Array[Vector3] = [Vector3.ZERO, Vector3.ONE]
const RISE: Array[Vector3] = [Vector3.ZERO, Vector3(0.4, 0.82, 0.7), Vector3.ONE]
const FALL: Array[Vector3] = [Vector3.ZERO, Vector3(0.6, 0.18, 0.3), Vector3.ONE]
const BOTH: Array[Vector3] = [Vector3.ZERO, Vector3(0.4, 0.0, 0.4), Vector3(0.6, 0.0, 0.6), Vector3.ONE]

var _plan: RefCounted = null
var _wide: int = 0
var _high: int = 0
var _regions := PackedInt32Array()
var _sizes := PackedInt32Array()
var _elevations := PackedInt32Array()
var _heights := PackedFloat32Array()
var _corners := PackedFloat32Array()
var _votes: Dictionary = {}


func _init(plan: RefCounted) -> void:
	_plan = plan
	_wide = plan.size.x
	_high = plan.size.y


## What finds the heights, in turns short enough for a frame.
func steps() -> Array[Callable]:
	return [_find_regions, _join_strays, _tally, _lift, _set_corners]


func _tally() -> void:
	_votes = _count_votes()


func _lift() -> void:
	_solve(_votes)
	_votes = {}


## The heights of a cell's corners: north-west, north-east, south-west, south-east.
func corners(at: int) -> Vector4:
	@warning_ignore("integer_division")
	var north: int = at + at / _wide
	return Vector4(_corners[north], _corners[north + 1], _corners[north + _wide + 1], _corners[north + _wide + 2])


static func is_flat(four: Vector4) -> bool:
	return four.x == four.y and four.x == four.z and four.x == four.w


## Where a side of a cell bends between two heights: how far along, how high and
## how far along its art. A side is steep at its foot.
static func bends(from: float, to: float) -> Array[Vector3]:
	if from == to:
		return FLAT
	return RISE if from < to else FALL


## The bends of a cell from west to east, both of its sides that way having them,
## so that it meets whatever is beside it.
static func bends_east(four: Vector4) -> Array[Vector3]:
	return _joined(bends(four.x, four.y), bends(four.z, four.w))


static func bends_south(four: Vector4) -> Array[Vector3]:
	return _joined(bends(four.x, four.z), bends(four.y, four.w))


static func _joined(one: Array[Vector3], other: Array[Vector3]) -> Array[Vector3]:
	if one == other or other == FLAT:
		return one
	return other if one == FLAT else BOTH


## The height at a place within a cell, both from 0 to 1: each side has its own
## bends and the middle is drawn between them.
static func height_in(four: Vector4, across: float, down: float) -> float:
	if is_flat(four):
		return four.x
	var north: float = _between(four.x, four.y, across)
	var south: float = _between(four.z, four.w, across)
	var west: float = _between(four.x, four.z, down)
	var east: float = _between(four.y, four.w, down)
	var level: float = lerpf(lerpf(four.x, four.y, across), lerpf(four.z, four.w, across), down)
	return lerpf(north, south, down) + lerpf(west, east, across) - level


static func _between(from: float, to: float, at: float) -> float:
	return lerpf(from, to, _along(bends(from, to), at)) if from != to else from


static func _along(way: Array[Vector3], at: float) -> float:
	for next: int in range(1, way.size()):
		if at <= way[next].x:
			return remap(at, way[next - 1].x, way[next].x, way[next - 1].y, way[next].y)
	return 1.0


func _find_regions() -> void:
	_regions.resize(_wide * _high)
	_regions.fill(NONE)
	for at: int in _regions.size():
		if _regions[at] == NONE and _plan.is_seed(at):
			_spread(at, _sizes.size())


func _spread(from: int, region: int) -> void:
	var found := PackedInt32Array([from])
	_regions[from] = region
	var height: int = _plan.elevations[from]
	var head: int = 0
	while head < found.size():
		var at: int = found[head]
		head += 1
		for next: int in _plan.beside(at):
			if _regions[next] == NONE and _plan.is_seed(next) and _plan.elevations[next] == height \
					and _plan.is_wet(next) == _plan.is_wet(at):
				_regions[next] = region
				found.append(next)
	_sizes.append(found.size())
	_elevations.append(height)


## What stands on the ground, and the rock no one walks on, lies with the nearest
## ground; rock with none beside it is ground of its own.
func _join_strays() -> void:
	var queue := PackedInt32Array()
	for at: int in _regions.size():
		if _regions[at] != NONE:
			queue.append(at)
	_reach_strays(queue)
	for at: int in _regions.size():
		if _regions[at] == NONE and _plan.is_level(at):
			_regions[at] = _sizes.size()
			_sizes.append(0)
			_elevations.append(NONE)
			_reach_strays(PackedInt32Array([at]))


func _reach_strays(queue: PackedInt32Array) -> void:
	var head: int = 0
	while head < queue.size():
		var at: int = queue[head]
		head += 1
		for next: int in _plan.beside(at):
			if _regions[next] == NONE and _plan.is_level(next):
				_regions[next] = _regions[at]
				queue.append(next)


## `{pair: {height: votes}}`, a pair being two regions and the height how much
## higher the first lies: from every column of rock between them, and from every
## place they touch or a ledge is all there is between them.
func _count_votes() -> Dictionary:
	var out: Dictionary = {}
	for x: int in _wide:
		var y: int = 1
		while y < _high:
			var last: int = y
			while last < _high and _is_rock(last * _wide + x):
				last += 1
			if last > y and last < _high:
				_vote(out, x, y, last)
			y = last + 1
	for at: int in _regions.size():
		for step: int in [1, _wide]:
			_level(out, at, step)
	return out


func _is_rock(at: int) -> bool:
	return _plan.is_climbed(at) or _plan.is_edge(at)


## A column with more to it than a rim and the face under that may rise behind
## what is drawn, so it only counts where nothing else does.
func _vote(out: Dictionary, x: int, first: int, below: int) -> void:
	var faces: int = 0
	var turns: int = 0
	var was: bool = false
	for y: int in range(first, below):
		var climbed: bool = _plan.is_climbed(y * _wide + x)
		faces += int(climbed)
		turns += int(climbed and not was)
		was = climbed
	var plain: bool = turns == 1 and below - first - faces <= RIM_MOST and _plan.is_climbed((below - 1) * _wide + x)
	if faces > 0 and faces <= FACE_MOST:
		_count(out, _regions[(first - 1) * _wide + x], _regions[below * _wide + x], faces * STEP, 1.0 if plain else FAINT)


func _level(out: Dictionary, at: int, step: int) -> void:
	var next: int = at + step
	var jumped: bool = next < _regions.size() and _plan.crosses_ledge(next, step)
	next += step if jumped else 0
	if next >= _regions.size() or step == 1 and next % _wide <= at % _wide:
		return
	if not _meet(at, next):
		if _is_stood_on(at, next):
			_count(out, _regions[at], _regions[next], 0.0, FAINTEST)
	elif jumped:
		_count(out, _regions[at], _regions[next], _drop(at + step) if step > 1 else 0.0, FAINT)
	else:
		_count(out, _regions[at], _regions[next], 0.0, 1.0)


## A ledge that goes on from a cliff's face is as high as the cliff.
func _drop(at: int) -> float:
	var fall: int = _plan.falls.get(at, Vector2i.ZERO).y
	if fall == 0:
		return 0.0
	for side: int in [-1, 1]:
		var end: int = at
		while _plan.falls.get(end, Vector2i.ZERO).y == fall:
			end += side
		if _plan.is_face(end):
			return fall * STEP
	return 0.0


## Whether two grounds are parted only by what stands there, a fence or a house.
func _is_stood_on(at: int, next: int) -> bool:
	return _plan.is_level(at) and _plan.is_level(next) and _plan.is_wet(at) == _plan.is_wet(next) \
		and not (_plan.is_seed(at) and _plan.is_seed(next))


## Whether one could walk from a cell to the other, but for a bridge and the
## water under it.
func _meet(at: int, next: int) -> bool:
	if not _plan.is_seed(at) or not _plan.is_seed(next):
		return false
	return _plan.is_wet(at) == _plan.is_wet(next) or maxi(_plan.elevations[at], _plan.elevations[next]) != BRIDGE_ELEVATION


static func _count(out: Dictionary, over: int, under: int, height: float, weight: float) -> void:
	if over == NONE or under == NONE or over == under:
		return
	var pair := Vector2i(mini(over, under), maxi(over, under))
	if not out.has(pair):
		out[pair] = {}
	var higher: float = height if over < under else -height
	out[pair][higher] = out[pair].get(higher, 0.0) + weight


## Where the votes disagree the pairs more of them stand for are heeded first,
## and a pair that others have settled already is passed over.
func _solve(votes: Dictionary) -> void:
	_heights.resize(_sizes.size())
	_heights.fill(NAN)
	var ties: Array[Array] = []
	for pair: Vector2i in votes:
		ties.append(_agreed(pair, votes[pair]))
	ties.sort_custom(_outweighs)
	var beside: Dictionary = _settled(ties)
	var order: Array = range(_sizes.size())
	order.sort_custom(_before)
	for region: int in order:
		if is_nan(_heights[region]):
			_heights[region] = _guess(region)
			_carry(region, beside)


## `[votes, pair, height]` for the height most columns give a pair.
static func _agreed(pair: Vector2i, counts: Dictionary) -> Array:
	var best: float = 0.0
	var most: float = 0.0
	for height: float in counts:
		var held: float = counts[height]
		if held > most or held == most and absf(height) < absf(best):
			most = held
			best = height
	return [most, pair, best]


static func _outweighs(one: Array, other: Array) -> bool:
	if one[0] != other[0]:
		return one[0] > other[0]
	if absf(one[2]) != absf(other[2]):
		return absf(one[2]) < absf(other[2])
	return one[1] < other[1]


## `{region: [[other, how much higher it lies]]}` for the ties that are kept.
func _settled(ties: Array[Array]) -> Dictionary:
	var out: Dictionary = {}
	var heads := PackedInt32Array(range(_sizes.size()))
	for tie: Array in ties:
		var pair: Vector2i = tie[1]
		var one: int = _head(heads, pair.x)
		var other: int = _head(heads, pair.y)
		if one == other:
			continue
		heads[one] = other
		out.get_or_add(pair.x, []).append([pair.y, -tie[2]])
		out.get_or_add(pair.y, []).append([pair.x, tie[2]])
	return out


static func _head(heads: PackedInt32Array, from: int) -> int:
	var at: int = from
	while heads[at] != at:
		at = heads[at]
	return at


## The widest ground at the usual elevation is the map's own level, and what no
## cliff ties to it follows after, widest first.
func _before(one: int, other: int) -> bool:
	var first: bool = _elevations[one] == GROUND_ELEVATION
	if first != (_elevations[other] == GROUND_ELEVATION):
		return first
	return _sizes[one] > _sizes[other]


## A region nothing ties to the rest lies where others of its elevation do.
func _guess(region: int) -> float:
	var held: float = 0.0
	var summed: float = 0.0
	for other: int in _sizes.size():
		if not is_nan(_heights[other]) and _elevations[other] == _elevations[region]:
			summed += _heights[other] * _sizes[other]
			held += _sizes[other]
	return roundf(summed / held / STEP) * STEP if held > 0.0 else 0.0


func _carry(from: int, beside: Dictionary) -> void:
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var region: int = queue.pop_front()
		for tie: Array in beside.get(region, []):
			if is_nan(_heights[tie[0]]):
				_heights[tie[0]] = _heights[region] + tie[1]
				queue.append(tie[0])


func _set_corners() -> void:
	_corners.resize((_wide + 1) * (_high + 1))
	_corners.fill(NAN)
	var loose := PackedInt32Array()
	for y: int in _high + 1:
		for x: int in _wide + 1:
			var at: int = y * (_wide + 1) + x
			_corners[at] = _corner(x, y)
			if is_nan(_corners[at]):
				loose.append(at)
	_settle(loose)


func _corner(x: int, y: int) -> float:
	var held: int = 0
	var summed: float = 0.0
	for off: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP, -Vector2i.ONE]:
		var cell: Vector2i = Vector2i(x, y) + off
		if cell.x < 0 or cell.y < 0 or cell.x >= _wide or cell.y >= _high:
			continue
		var region: int = _regions[cell.y * _wide + cell.x]
		if region != NONE:
			summed += _heights[region]
			held += 1
	return summed / held if held > 0 else NAN


## The corners inside a cliff more than one cell deep share its height out.
func _settle(loose: PackedInt32Array) -> void:
	for sweep: int in SWEEPS:
		for at: int in loose:
			var held: float = 0.0
			var summed: float = 0.0
			for step: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(_wide + 1, 3), Vector2i(-_wide - 1, 3)]:
				var next: int = at + step.x
				if next >= 0 and next < _corners.size() and not is_nan(_corners[next]):
					summed += _corners[next] * step.y
					held += step.y
			if held > 0.0:
				_corners[at] = summed / held
	for at: int in loose:
		if is_nan(_corners[at]):
			_corners[at] = 0.0
