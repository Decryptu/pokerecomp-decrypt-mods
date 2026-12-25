extends RefCounted

## One map read cell by cell: what each cell is, and the plain ground nearest to
## it. A rim of the cells around the map is read too, so its edges know what
## they meet.

const Pins: GDScript = preload("pins.gd")
const Tiles: GDScript = preload("tiles.gd")
const Marks: GDScript = preload("marks.gd")
const Isles: GDScript = preload("isles.gd")
const Ledges: GDScript = preload("ledges.gd")

const RIM: int = 3
const OFFSET := Vector2i.ONE * Gen3MapGrid.MAP_OFFSET

enum {GROUND, WATER, GRASS, LEDGE, FACE, EDGE, SLOPE, TREE, THING, HUNG, VOID, BLOOM}

const FALLS: int = 0x13
const PEAK: int = 0x0C
const SHALLOW: int = 0x17
const RAMP_MOST: int = 4
## Ground, short grass, caves, floors, rock tops, shallows and sand.
const PLAIN: Array[int] = [0x00, 0x07, 0x08, 0x0B, PEAK, SHALLOW, 0x21]
const SIDE_LEAST: float = 1.5
const DOOR: int = 0x69
## The behaviors whose numbers the two regions do not share: tall grass, doors,
## and the ground that climbs.
const REGIONS: Dictionary = {
	true: {"grass": [0x02, 0xD1], "door": [0x60, DOOR], "slope": [FALLS, 0x2A], "bridge": []},
	false: {"grass": [0x02, 0x03, 0x09, 0x22, 0x24, 0x2A], "door": [0x60, DOOR, 0x8D], "slope": [FALLS, 0xD0, 0xD1], "bridge": [0x70, 0x71, 0x72, 0x73]},
}
const GROUNDS_MOST: int = 6
const LAWN: int = 1
const WATERS_MOST: int = 1
const GROUND_LEAST: int = 5
const THING_LEAST: int = 24
const IDS_A_TURN: int = 8
const ROWS_A_TURN: int = 8
const BOULDER := Vector2i(2, 2)

var size := Vector2i.ZERO
var ids := PackedInt32Array()
var kinds := PackedByteArray()
var elevations := PackedInt32Array()
var walls := PackedByteArray()
var behaviors := PackedInt32Array()
## The metatile of the plain ground nearest to each cell.
var grounds := PackedInt32Array()
## `{index: tree}` where each one's trunk stands, as [code]marks.gd[/code] has it,
## and the rocks in the water with them.
var trees: Dictionary = {}
## `{index: which way it falls}` of each ledge.
var falls: Dictionary = {}
var outside: bool = true
var pins: RefCounted = null
var marks: RefCounted = null
var tiles: RefCounted = null

var _data: GameData = null
var _plains: Array[int] = []
var _region: Dictionary = {}
var _boulders: Dictionary = {}
## Held no longer than it sorts, for it holds the plan.
var _isles: RefCounted = null


## [param plains] are the grounds, for a map too small to tell them by.
func _init(data: GameData, grid: Gen3MapGrid, pixels: RefCounted, open_air: bool, plains: Array[int] = []) -> void:
	_data = data
	_plains = plains
	_region = REGIONS[Gen3FieldInput.ENGINES[data.id] == &"firered"]
	tiles = pixels
	outside = open_air
	pins = Pins.new(grid)
	size = Vector2i(grid.layout_width, grid.layout_height) + Vector2i.ONE * RIM * 2
	_read(grid)


## What is left to do before the plan is whole, in turns short enough for a frame.
func steps() -> Array[Callable]:
	var out: Array[Callable] = [_tell_waters, _tell_grounds]
	var used: Array = _used()
	for from: int in range(0, used.size(), IDS_A_TURN):
		out.append(_look_at.bind(used.slice(from, from + IDS_A_TURN)))
	out.append(_mark)
	out.append_array(_by_rows(_sort))
	out.append_array([_find_trees, _turn_sides, _find_ramps, _drop_strips, _bare_treetops] as Array[Callable])
	out.append(func() -> void: Ledges.find(self))
	_isles = Isles.new(self, _boulders)
	out.append_array(_isles.steps())
	out.append(func() -> void: _isles = null)
	out.append_array([_land_rims, _find_grounds] as Array[Callable])
	out.append_array(_by_rows(_find_unders))
	return out


## [param turn] for some rows of cells at a time.
func _by_rows(turn: Callable) -> Array[Callable]:
	var out: Array[Callable] = []
	for from: int in range(0, ids.size(), size.x * ROWS_A_TURN):
		out.append(turn.bind(range(from, mini(from + size.x * ROWS_A_TURN, ids.size()))))
	return out


func _tell_waters() -> void:
	tiles.set_waters(_plain_waters(), pins.dry)


func _tell_grounds() -> void:
	tiles.set_ground(_plain_grounds() if _plains.is_empty() else _plains)
	tiles.set_whole(pins.whole)


func _used() -> Array:
	var held: Dictionary = {}
	for id: int in ids:
		held[id] = true
	return held.keys()


func _look_at(some: Array) -> void:
	for id: int in some:
		tiles.look(id)


func _mark() -> void:
	marks = Marks.new(tiles, pins)


func _sort(cells: Array) -> void:
	for at: int in cells:
		kinds[at] = _kind(at)


func _read(grid: Gen3MapGrid) -> void:
	for array: Variant in [ids, kinds, elevations, walls, behaviors, grounds]:
		array.resize(size.x * size.y)
	for at: int in ids.size():
		var cell: Vector2i = place(at) + OFFSET
		ids[at] = grid.metatile_id_at(cell.x, cell.y)
		elevations[at] = grid.elevation_at(cell.x, cell.y)
		walls[at] = 1 if grid.collision_at(cell.x, cell.y) != 0 else 0
		behaviors[at] = grid.behavior_of(ids[at])


func place(at: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(at % size.x, at / size.x) - Vector2i.ONE * RIM


func index(cell: Vector2i) -> int:
	return (cell.y + RIM) * size.x + cell.x + RIM


func beside(at: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	if at >= size.x:
		out.append(at - size.x)
	if at + size.x < ids.size():
		out.append(at + size.x)
	if at % size.x > 0:
		out.append(at - 1)
	if at % size.x < size.x - 1:
		out.append(at + 1)
	return out


func behavior_under(at: int) -> int:
	return behaviors[at + size.x] if at + size.x < behaviors.size() else 0


func is_wet(at: int) -> bool:
	return kinds[at] == WATER


## The ground whose height a cliff could change.
func is_level(at: int) -> bool:
	return kinds[at] < LEDGE or kinds[at] > SLOPE


func is_seed(at: int) -> bool:
	return is_level(at) and (walls[at] == 0 or is_wet(at))


func is_face(at: int) -> bool:
	return kinds[at] == FACE


func is_door(at: int) -> bool:
	return behaviors[at] in _region["door"]


func is_climbed(at: int) -> bool:
	return kinds[at] == FACE or kinds[at] == SLOPE


func crosses_ledge(at: int, step: int) -> bool:
	var fall: Vector2i = falls.get(at, Vector2i.ZERO)
	return fall.x != 0 and fall.y == 0 if step == 1 else fall.x == 0 and fall.y != 0


func is_rock(at: int) -> bool:
	return kinds[at] == FACE or kinds[at] == EDGE


func is_void(at: int) -> bool:
	return kinds[at] == VOID


func is_edge(at: int) -> bool:
	return kinds[at] == EDGE


## The metatiles most of the open water is made of.
func _plain_waters() -> Array[int]:
	return _ranked(func(at: int) -> bool: return walls[at] == 0 and behaviors[at] != FALLS and _data.world_surfable(behaviors[at])).slice(0, WATERS_MOST)


## The metatiles most of the walked ground is made of.
func _plain_grounds() -> Array[int]:
	var walked: Callable = func(at: int) -> bool:
		var id: int = ids[at]
		return walls[at] == 0 and behaviors[at] in PLAIN and not tiles.is_hung(id) and not tiles.is_striped(id) and pins.kind_of(id) < 0
	var out: Array[int] = _ranked(walked).slice(0, GROUNDS_MOST)
	if out.is_empty():
		out.append(ids[0])
	if not out.has(LAWN) and pins.trees.any(_grows_on_lawn):
		out.append(LAWN)
	return out


## Whether a tree drawn on grass is on the map, though no one walks on any there.
func _grows_on_lawn(tree: Dictionary) -> bool:
	return not tree.has("on") and (tree["art"] as Array).any(func(row: Array) -> bool: return row.any(ids.has))


## The metatiles of the cells [param counts] holds for, the most used first; one
## used only here and there comes with none but itself.
func _ranked(counts: Callable) -> Array[int]:
	var held: Dictionary = {}
	for at: int in ids.size():
		if counts.call(at):
			held[ids[at]] = int(held.get(ids[at], 0)) + 1
	var out: Array[int] = []
	out.assign(held.keys())
	out.sort_custom(func(one: int, other: int) -> bool:
		return held[one] > held[other] or held[one] == held[other] and one < other)
	var common: Array[int] = out.filter(func(id: int) -> bool: return held[id] >= GROUND_LEAST)
	return out.slice(0, 1) if common.is_empty() else common


func _kind(at: int) -> int:
	var pinned: int = pins.kind_of(ids[at])
	if pinned < 0 and walls[at] == 1 and not _is_ledge(at):
		pinned = marks.kind_of(ids[at])
	return pinned if pinned >= 0 else _plain_kind(at)


func _is_ledge(at: int) -> bool:
	return Ledges.FALLS.has(behaviors[at])


## What a cell is when it is neither rock nor a tree.
func _plain_kind(at: int) -> int:
	if _is_ledge(at):
		return LEDGE
	var behavior: int = behaviors[at]
	if behavior in _region["slope"]:
		return SLOPE
	if not pins.dry and (behavior == SHALLOW or _data.world_surfable(behavior)):
		return WATER
	if behavior in _region["grass"]:
		return GRASS
	return _drawn_kind(at)


func _drawn_kind(at: int) -> int:
	var shown: RefCounted = tiles.look(ids[at])
	if shown.blank:
		return VOID
	if walls[at] == 1 or is_door(at):
		return THING if shown.cover >= THING_LEAST else GROUND
	var hangs: bool = shown.hung > 0 and shown.cover > 0 and not pins.low.has(ids[at])
	return HUNG if hangs and behaviors[at] not in _region["bridge"] else GROUND


## A slim tree is two cells of a column, and the next one down begins on its foot.
## Leaves no tree reaches are a thing like any other.
func _find_trees() -> void:
	var covered: Dictionary = {}
	for at: int in range(size.x, ids.size()):
		if kinds[at] != TREE:
			continue
		var tree: Dictionary = marks.slim_on(ids[at])
		if tree.is_empty():
			tree = marks.broad_on(ids[at])
		elif kinds[at - size.x] != TREE or marks.slim_on(ids[at - size.x]).is_empty():
			continue
		if not tree.is_empty():
			trees[at] = tree
			_cover(at, tree["cells"], covered)
	for at: int in ids.size():
		if kinds[at] == TREE and not covered.has(at):
			kinds[at] = THING


func _cover(foot: int, cells: Vector2i, covered: Dictionary) -> void:
	for up: int in cells.y:
		for across: int in cells.x:
			covered[foot - up * size.x + across] = true


## Rock one cell deep and no more is a ledge's end or a row of stones, and two
## cells by two are a boulder.
func _drop_strips() -> void:
	for found: PackedInt32Array in gathered(is_rock):
		if box_of(found).size.y == 1:
			_flatten(found)
	for found: PackedInt32Array in gathered(is_rock, joins):
		if box_of(found).size == BOULDER:
			_flatten(found)
			for at: int in found:
				_boulders[at] = true


func _flatten(found: PackedInt32Array) -> void:
	for at: int in found:
		kinds[at] = _plain_kind(at)


## Whether what is drawn in a cell goes on into the one beside it.
func joins(at: int, next: int) -> bool:
	return tiles.is_joined(ids[mini(at, next)], ids[maxi(at, next)], absi(next - at) == 1)


func box_of(cells: PackedInt32Array) -> Rect2i:
	var out := Rect2i(place(cells[0]), Vector2i.ONE)
	for at: int in cells:
		out = out.merge(Rect2i(place(at), Vector2i.ONE))
	return out


## The way up a cliff is walked between two of its faces, or is stairs between
## any rock.
func _find_ramps() -> void:
	for at: int in ids.size():
		var walked: bool = kinds[at] == GROUND and walls[at] == 0 and behaviors[at] != PEAK
		if walked and not tiles.is_ground(ids[at]) and _climbs(at):
			kinds[at] = SLOPE


func _climbs(at: int) -> bool:
	var sides: Array[int] = [_past_like(at, -1), _past_like(at, 1)]
	if sides.has(-1) or not sides.all(is_rock):
		return false
	return sides.all(is_face) or tiles.is_striped(ids[at])


## The first cell to a side that is not walked as this one is, or -1.
func _past_like(from: int, step: int) -> int:
	for next: int in range(1, RAMP_MOST + 1):
		var at: int = from + step * next
		if at < 0 or at >= ids.size() or absi(at % size.x - from % size.x) != next:
			return -1
		if walls[at] == 1 or kinds[at] != GROUND and kinds[at] != SLOPE:
			return at
	return -1


## The side of a cliff in shadow is as dark as its face, and runs up and down the
## map where a face runs across it.
func _turn_sides() -> void:
	var across: Dictionary = _runs(1)
	var down: Dictionary = _runs(size.x)
	for at: int in ids.size():
		if is_face(at) and down[ids[at]] > across[ids[at]] * SIDE_LEAST:
			kinds[at] = EDGE


## `{id: summed}`: how long the rows, or the columns, of cliff face are that each
## metatile is in.
func _runs(step: int) -> Dictionary:
	var out: Dictionary = {}
	var ends: int = size.x if step == 1 else size.y
	@warning_ignore("integer_division")
	for line: int in ids.size() / ends:
		var from: int = line * (size.x if step == 1 else 1)
		var first: int = 0
		for along: int in ends + 1:
			if along < ends and is_climbed(from + along * step):
				continue
			for past: int in range(first, along):
				var id: int = ids[from + past * step]
				out[id] = int(out.get(id, 0)) + along - first
			first = along + 1
	return out


## A tree's top is drawn over the cell behind it.
func _bare_treetops() -> void:
	for at: int in range(size.x, ids.size()):
		var behind: int = at - size.x
		if kinds[at] == TREE and kinds[behind] != TREE and tiles.look(ids[behind]).hung > 0:
			tiles.bare(ids[behind])
	for at: int in ids.size():
		if tiles.is_bare(ids[at]):
			kinds[at] = _kind(at)


## The cells [param is_one] holds for, in the groups that touch, or that touch and
## [param are_tied] holds for.
func gathered(is_one: Callable, are_tied: Callable = Callable()) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var seen: Dictionary = {}
	for from: int in ids.size():
		if seen.has(from) or not is_one.call(from):
			continue
		var found := PackedInt32Array([from])
		seen[from] = true
		var head: int = 0
		while head < found.size():
			for next: int in beside(found[head]):
				if not seen.has(next) and is_one.call(next) and (are_tied.is_null() or are_tied.call(found[head], next)):
					seen[next] = true
					found.append(next)
			head += 1
		out.append(found)
	return out


## What is drawn over people is the top of a thing they pass behind, or else it is
## no more than the rim of the ground they walk on.
func _land_rims() -> void:
	for found: PackedInt32Array in gathered(func(at: int) -> bool: return kinds[at] == HUNG):
		if not Array(found).any(_is_top):
			for at: int in found:
				kinds[at] = GROUND


## Whether a cell shows the top of what stands south of it, or is under what goes
## from one thing to another.
func _is_top(at: int) -> bool:
	var south: int = at + size.x
	if south < ids.size() and (kinds[south] == THING or kinds[south] == TREE):
		return true
	return kinds[at - 1] == THING and kinds[_past_hung(at)] == THING


func _past_hung(from: int) -> int:
	var at: int = from
	while at < ids.size() - 1 and kinds[at] == HUNG:
		at += 1
	return at


func _find_grounds() -> void:
	grounds.fill(-1)
	var queue := PackedInt32Array()
	for at: int in ids.size():
		if kinds[at] == GROUND and tiles.is_ground(ids[at]):
			grounds[at] = ids[at]
			queue.append(at)
	_spread_grounds(queue)


func _find_unders(cells: Array) -> void:
	for at: int in cells:
		var under: int = _under(at) if kinds[at] in [TREE, THING, BLOOM] else -1
		if under >= 0:
			grounds[at] = under
		elif grounds[at] < 0:
			grounds[at] = tiles.first_ground()


## The metatile that lies under what stands in a cell: a pier's is water.
func _under(at: int) -> int:
	return ids[at - 1] if is_wet(at - 1) and is_wet((at + 1) % ids.size()) else tiles.ground_under(ids[at])


func _spread_grounds(queue: PackedInt32Array) -> void:
	var head: int = 0
	while head < queue.size():
		var at: int = queue[head]
		head += 1
		for next: int in beside(at):
			if grounds[next] < 0:
				grounds[next] = grounds[at]
				queue.append(next)
