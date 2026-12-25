extends RefCounted

## The map the player is on and the maps that touch it, standing on a stage and
## built a slice at a time, and the border round them all.

const Builder: GDScript = preload("builder.gd")
const Slab: GDScript = preload("slab.gd")
const Outskirts: GDScript = preload("outskirts.gd")
const Copies: GDScript = preload("copies.gd")

const CELL: float = 16.0
const WHOLE_USEC: int = 60000000
const KEPT: int = 12
## How far from the player, in cells, a map is built before the screen lights up.
const SIGHT: int = 12
## And how near a way out the map behind it is built.
const AHEAD: int = 8
const VOID := Color.BLACK
const SKY := [Color(0.72, 0.86, 0.95), Color(0.33, 0.56, 0.86)]

## What is built already, for the view of the world and that of a battle to share:
## `{[game, map]: {blocks, builder}}`, the last used last.
static var _built: Dictionary = {}

var here := PokeWorldAPI.NO_MAP
## Where each map standing lies from the one the player is on, in cells.
var shifts: Dictionary = {}

var _stage: RefCounted = null
var _world: Gen3WorldAPI = null
var _art: Gen3WorldArt = null
var _slabs: Dictionary = {}
var _round: Node3D = null
## The border being laid, for the place of `_round` once whole.
var _laying: Node3D = null
var _ringed: Array[Rect2i] = []
var _ringed_from := PokeWorldAPI.NO_MAP
var _laid_from := PokeWorldAPI.NO_MAP
var _seen_revision: int = -1
var _reach: float = Copies.EVERYWHERE
## `{map, blocks, builder}` of the one being built, and `ahead` if it is not to stand yet.
var _work: Dictionary = {}
var _looked_from := Vector2i.MIN
## The maps begun ahead since the player came to this one, each begun once.
var _foreseen: Dictionary = {}


func _init(stage: RefCounted) -> void:
	_stage = stage


## Stands the map [param world] is on. One that is walked into stands already; for
## any other the screen is dark, and what is seen of its neighbours is built too.
func stand(world: Gen3WorldAPI, art: Gen3WorldArt) -> void:
	_world = world
	_art = art
	var walked_into: bool = shifts.has(world.map_id())
	here = world.map_id()
	_foreseen.clear()
	_arrange()
	if not _slabs.has(here) or _slabs[here].blocks != world.grid().blocks:
		_begin(here, art, world.outside())
		_go_on(WHOLE_USEC)
	if walked_into:
		return
	var next: Vector2i = _nearest()
	while next != PokeWorldAPI.NO_MAP and _cells_to(next) <= SIGHT:
		_begin_beside(next)
		_go_on(WHOLE_USEC)
		next = _nearest()


## Keeps what stands within [param cells] of the player solid, or all of it.
func set_distance(cells: int) -> void:
	_reach = Copies.reach_of(cells)
	for root: Node3D in _slabs.values() + ([_round] if _round != null else []):
		Copies.set_reach(root, _reach)


func slab() -> Node3D:
	return _slabs.get(here)


## Builds for [param budget] microseconds.
func advance(budget: int) -> void:
	if _laying != null:
		if _laying.step(budget):
			_wear(_laying)
		return
	if _work.is_empty():
		_find_work()
	_go_on(budget)


## How high the ground is at a place in cells of the player's map.
func height_at(cells: Vector2) -> float:
	for map: Vector2i in shifts:
		if not _slabs.has(map):
			continue
		var size: Vector2i = _slabs[map].plan.size - Vector2i.ONE * 2 * _slabs[map].plan.RIM
		if Rect2(Vector2(shifts[map]), Vector2(size)).has_point(cells):
			return _slabs[map].height_at(cells - Vector2(shifts[map]))
	return 0.0


func _arrange() -> void:
	shifts = {here: Vector2i.ZERO}
	for row: Dictionary in _world.neighbours():
		shifts[row["map"]] = row["shift"]
	var outside: bool = _world.outside()
	_stage.set_background(SKY[0] if outside else VOID, outside, PackedColorArray(SKY) if outside else PackedColorArray())
	for map: Vector2i in _slabs.keys():
		if not shifts.has(map) and _slabs.size() > KEPT:
			_drop(map)
	_place()


func _place() -> void:
	if _round != null:
		_round.visible = shifts.has(_ringed_from)
		_round.position = _at_shift(shifts.get(_ringed_from, Vector2i.ZERO))
	for map: Vector2i in _slabs:
		_slabs[map].visible = shifts.has(map)
		if shifts.has(map):
			_slabs[map].position = _at_shift(shifts[map])


static func _at_shift(shift: Vector2i) -> Vector3:
	return Vector3(shift.x, 0.0, shift.y) * CELL


func _begin(map: Vector2i, art: Gen3WorldArt, outside: bool) -> void:
	if _work.get("map") == map and _work["blocks"] == art.grid.blocks:
		_work.erase("ahead")
		return
	var known: Dictionary = _built.get([_world.data.id, map], {})
	if not known.is_empty() and known["blocks"] == art.grid.blocks:
		_work = known.merged({"map": map})
		return
	_work = {
		"map": map, "blocks": art.grid.blocks.duplicate(),
		"builder": Builder.new(_world.data, art, outside),
	}


func _go_on(budget: int) -> void:
	if _work.is_empty() or not _work["builder"].step(budget):
		return
	var map: Vector2i = _work["map"]
	_looked_from = Vector2i.MIN
	_keep(map)
	if _work.has("ahead"):
		_work = {}
		return
	_drop(map)
	_slabs[map] = Slab.new(_work["builder"], _work["blocks"], _stage)
	Copies.set_reach(_slabs[map], _reach)
	_stage.add_layer(_slabs[map])
	_work = {}
	_place()


func _keep(map: Vector2i) -> void:
	var key: Array = [_world.data.id, map]
	_built.erase(key)
	_built[key] = {"blocks": _work["blocks"], "builder": _work["builder"]}
	for old: Array in _built.keys():
		if _built.size() > KEPT and not (old[0] == key[0] and shifts.has(old[1])):
			_built.erase(old)


func _drop(map: Vector2i) -> void:
	if _slabs.has(map):
		_slabs[map].queue_free()
		_slabs.erase(map)


## The next thing to build: the player's map where a script changed it, then the
## border, which is quick, then the maps round it.
func _find_work() -> void:
	if _world.block_revision != _seen_revision:
		_seen_revision = _world.block_revision
		if _slabs[here].blocks != _world.grid().blocks:
			_begin(here, _art, _world.outside())
			return
	if _ring():
		return
	var next: Vector2i = _nearest()
	if next != PokeWorldAPI.NO_MAP:
		_begin_beside(next)
	elif _looked_from != _world.player_cell:
		_looked_from = _world.player_cell
		_look_ahead()


func _begin_beside(map: Vector2i, outside: bool = _world.outside()) -> void:
	_begin(map, Gen3WorldArt.of(Gen3MapGrid.open(_world.data, map.x, map.y)), outside)


## Begins what is behind the nearest way out, to stand there as the player comes through.
func _look_ahead() -> void:
	var out := PokeWorldAPI.NO_MAP
	var least: int = AHEAD
	for row: Dictionary in _world.data.world_map_events(here.x, here.y).get("warps", []):
		var map := Vector2i(int(row["group"]), int(row["number"]))
		var away: Vector2i = (Vector2i(int(row["x"]), int(row["y"])) - _world.player_cell).abs()
		var known: bool = _foreseen.has(map) or _built.has([_world.data.id, map]) or _world.data.world_map_header(map.x, map.y).is_empty()
		if maxi(away.x, away.y) <= least and not known:
			least = maxi(away.x, away.y)
			out = map
	if out != PokeWorldAPI.NO_MAP:
		var kind: int = int(_world.data.world_map_header(out.x, out.y)["map_type"])
		_begin_beside(out, kind in Gen3FieldInput.OUTDOOR_SURFACE_MAP_TYPES)
		_work["ahead"] = true
		_foreseen[out] = true


## The map round this one nearest to the player that does not stand yet.
func _nearest() -> Vector2i:
	var out := PokeWorldAPI.NO_MAP
	for map: Vector2i in shifts:
		if not _slabs.has(map) and (out == PokeWorldAPI.NO_MAP or _cells_to(map) < _cells_to(out)):
			out = map
	return out


func _cells_to(map: Vector2i) -> int:
	var area: Rect2i = _area_of(map)
	var gap: Vector2i = (area.position - _world.player_cell).max(_world.player_cell - area.end + Vector2i.ONE).maxi(0)
	return maxi(gap.x, gap.y)


func _area_of(map: Vector2i) -> Rect2i:
	var header: Dictionary = _world.data.world_map_header(map.x, map.y)
	return Rect2i(shifts[map], Vector2i(int(header["width"]), int(header["height"])))


## Lays the border round the maps standing, and answers whether it had to.
func _ring() -> bool:
	var holes: Array[Rect2i] = []
	if _world.outside():
		for map: Vector2i in shifts:
			holes.append(_area_of(map))
	if holes == _ringed:
		return false
	_ringed = holes
	if holes.is_empty():
		_wear(null)
	else:
		_laying = Outskirts.new(_world.data, _world.grid(), slab().plan.tiles.ground_ids(), holes, _stage)
		_laid_from = here
	return true


## Puts [param border] round the maps in place of the one there.
func _wear(border: Node3D) -> void:
	if _round != null:
		_round.queue_free()
	_round = border
	_laying = null
	_ringed_from = _laid_from
	if border != null:
		Copies.set_reach(border, _reach)
		_stage.add_layer(border)
		_place()
