extends RefCounted

## Builds one map a slice at a time: its plan, its relief, what stands on it and
## its ground, then the meshes of it all.

const Tiles: GDScript = preload("tiles.gd")
const Sheet: GDScript = preload("sheet.gd")
const Plan: GDScript = preload("plan.gd")
const Relief: GDScript = preload("relief.gd")
const Ground: GDScript = preload("ground.gd")
const Things: GDScript = preload("things.gd")
const Models: GDScript = preload("models.gd")
const Trees: GDScript = preload("trees.gd")
const Plants: GDScript = preload("plants.gd")
const Fences: GDScript = preload("fences.gd")
const Quads: GDScript = preload("../shape/quads.gd")

const CHUNK_ROWS: int = 16
const CELLS_A_TURN: int = 8

var sheet: RefCounted = null
var relief: RefCounted = null
var plan: RefCounted = null
var models: RefCounted = null
## Meshes ready to show, once [method step] is done.
var land: Array[ArrayMesh] = []
var water: Array[ArrayMesh] = []
## `{solid, flat, places, shaded}` of each drawing of the tall grass and the flowers.
var plants: Array[Dictionary] = []

var _data: GameData = null
var _grid: Gen3MapGrid = null
var _tiles: RefCounted = null
var _outside: bool = true
var _things: RefCounted = null
var _plants: RefCounted = null
var _fences: RefCounted = null
var _grounds: Array[RefCounted] = []
var _solid : RefCounted = Quads.new()
var _steps: Array[Callable] = []


func _init(data: GameData, art: Gen3WorldArt, outside: bool) -> void:
	_data = data
	_grid = art.grid
	_outside = outside
	_tiles = Tiles.new(art)
	sheet = Sheet.new()
	_steps = [_read, _lift, _sort, _queue]


## Works for [param budget] microseconds and answers whether the map is whole.
func step(budget: int) -> bool:
	return work(_steps, budget)


## Takes what is first in [param steps] until [param budget] is spent, and answers
## whether none is left.
static func work(steps: Array[Callable], budget: int) -> bool:
	var end: int = Time.get_ticks_usec() + budget
	while not steps.is_empty() and Time.get_ticks_usec() < end:
		(steps.pop_front() as Callable).call()
	return steps.is_empty()


func _read() -> void:
	plan = Plan.new(_data, _grid, _tiles, _outside)
	_steps.assign(plan.steps() + _steps)


func _lift() -> void:
	relief = Relief.new(plan)
	_steps.assign(relief.steps() + _steps)


func _sort() -> void:
	models = Models.new()
	_things = Things.new(plan, relief, sheet, _solid, models)
	_plants = Plants.new(plan, relief, sheet)
	_fences = Fences.new(_solid, plan, relief, sheet)
	_steps.assign(_things.steps() + _steps)


func _queue() -> void:
	for group: Dictionary in _things.groups:
		if not _is_outer(group["box"]):
			_steps.append(_things.emit.bind(group))
	for row: int in _grid.layout_height:
		for from: int in range(0, _grid.layout_width, CELLS_A_TURN):
			_steps.append(_cells.bind(row, from))
	_steps.append(_finish)


## What stands wholly in the rim round the map is the next map's to build.
func _is_outer(box: Rect2i) -> bool:
	return not box.intersects(Rect2i(0, 0, _grid.layout_width, _grid.layout_height))


@warning_ignore("integer_division")
func _cells(row: int, from: int) -> void:
	if row / CHUNK_ROWS >= _grounds.size():
		_grounds.append(Ground.new(plan, relief, sheet, _things.claimed))
	for column: int in range(from, mini(from + CELLS_A_TURN, _grid.layout_width)):
		var at: int = plan.index(Vector2i(column, row))
		_grounds[-1].cell(at)
		Trees.stand(models, plan, relief, at)
		_plants.stand(at)
		_fences.stand(at)


func _finish() -> void:
	var scale: Transform2D = sheet.finish()
	_add(land, _solid, scale)
	for ground: RefCounted in _grounds:
		_add(land, ground.land, scale)
		_add(water, ground.water, scale)
	for plant: Dictionary in _plants.placed.values():
		plants.append(plant.merged({"solid": _mesh(plant["solid"], scale), "flat": _mesh(plant["flat"], scale)}, true))


static func _mesh(quads: RefCounted, scale: Transform2D) -> ArrayMesh:
	quads.uvs = scale * (quads.uvs as PackedVector2Array)
	return quads.mesh()


static func _add(to: Array[ArrayMesh], quads: RefCounted, scale: Transform2D) -> void:
	var mesh: ArrayMesh = _mesh(quads, scale)
	if mesh != null:
		to.append(mesh)
