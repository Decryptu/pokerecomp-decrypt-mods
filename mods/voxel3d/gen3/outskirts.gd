extends Node3D

## The border laid out past the edge of the maps: a mesh for each cell of it and
## a copy wherever no map stands.

const Builder: GDScript = preload("builder.gd")
const Tiles: GDScript = preload("tiles.gd")
const Sheet: GDScript = preload("sheet.gd")
const Plan: GDScript = preload("plan.gd")
const Relief: GDScript = preload("relief.gd")
const Ground: GDScript = preload("ground.gd")
const Models: GDScript = preload("models.gd")
const Trees: GDScript = preload("trees.gd")
const Copies: GDScript = preload("copies.gd")

const CELL: float = 16.0
const REACH: int = 20

var _span := Vector2i.ZERO
var _edge := Rect2i()
var _free: Dictionary = {}
var _stage: RefCounted = null
var _plan: RefCounted = null
var _relief: RefCounted = null
var _sheet: RefCounted = Sheet.new()
var _models: RefCounted = Models.new()
var _grounds: Dictionary = {}
var _steps: Array[Callable] = []


## [param holes] are the maps standing, in cells of this one.
func _init(data: GameData, grid: Gen3MapGrid, plains: Array[int], holes: Array[Rect2i], stage: RefCounted) -> void:
	_span = grid.border_size()
	_edge = Rect2i(0, 0, grid.layout_width, grid.layout_height).grow(REACH)
	_stage = stage
	var art: Gen3WorldArt = Gen3WorldArt.of(grid.border_grid(_span))
	_plan = Plan.new(data, art.grid, Tiles.new(art), true, plains)
	_relief = Relief.new(_plan)
	_steps.assign([_find_free.bind(holes)] + _plan.steps() + _relief.steps())
	for y: int in _span.y:
		for x: int in _span.x:
			_steps.append(_stand_cell.bind(Vector2i(x, y)))
	_steps.append(_lay)


## Works for [param budget] microseconds and answers whether the border is whole.
func step(budget: int) -> bool:
	return Builder.work(_steps, budget)


func _stand_cell(cell: Vector2i) -> void:
	var ground: RefCounted = Ground.new(_plan, _relief, _sheet, {})
	ground.cell(_plan.index(cell))
	_grounds[cell] = ground
	Trees.stand(_models, _plan, _relief, _plan.index(cell))


func _find_free(holes: Array[Rect2i]) -> void:
	for y: int in range(_edge.position.y, _edge.end.y):
		for x: int in range(_edge.position.x, _edge.end.x):
			_free[Vector2i(x, y)] = true
	for hole: Rect2i in holes:
		var inside: Rect2i = hole.intersection(_edge)
		for y: int in range(inside.position.y, inside.end.y):
			for x: int in range(inside.position.x, inside.end.x):
				_free.erase(Vector2i(x, y))


func _lay() -> void:
	var scale_to: Transform2D = _sheet.finish()
	var made: Dictionary = _stage.surfaces()
	var land: StandardMaterial3D = made["land"].duplicate()
	land.albedo_texture = _sheet.texture
	var water: ShaderMaterial = made["water"].duplicate()
	water.set_shader_parameter("atlas", _sheet.texture)
	for cell: Vector2i in _grounds:
		var spots: Array[Transform3D] = _spots(cell, Rect2i(cell, Vector2i.ONE))
		for pair: Array in [[_grounds[cell].land, land], [_grounds[cell].water, water]]:
			pair[0].uvs = scale_to * (pair[0].uvs as PackedVector2Array)
			var mesh: ArrayMesh = pair[0].mesh()
			if mesh != null:
				Copies.spread(self, {"places": spots, "shaded": true}, [mesh, pair[1]])
	for thing: Dictionary in _models.placed.values():
		_steps.append(_plant.bind(thing))


## Wherever a piece of the border fits whole, from the block it is drawn in.
func _spots(cell: Vector2i, piece: Rect2i) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var off: Vector2i = cell - _edge.position
	var from: Vector2i = _edge.position + Vector2i(posmod(off.x, _span.x), posmod(off.y, _span.y))
	for y: int in range(from.y, _edge.end.y, _span.y):
		for x: int in range(from.x, _edge.end.x, _span.x):
			var by: Vector2i = Vector2i(x, y) - cell
			if _is_free(piece, by):
				out.append(Transform3D(Basis.IDENTITY, Vector3(by.x, 0.0, by.y) * CELL))
	return out


func _is_free(piece: Rect2i, by: Vector2i) -> bool:
	return range(piece.size.x).all(func(x: int) -> bool: return _free.has(piece.position + by + Vector2i(x, 0)))


func _plant(thing: Dictionary) -> void:
	var spots: Array[Transform3D] = []
	for at: int in (thing["places"] as Array).size():
		var piece: Rect2i = thing["cells"][at]
		for spot: Transform3D in _spots(piece.position, piece):
			spots.append(spot * (thing["places"][at] as Transform3D))
	var crown: RefCounted = thing["crown"]
	Copies.spread(self, {"places": spots, "shaded": true},
		[crown.solid, _stage.crown_material(crown.skin)], [crown.flat, _stage.foliage_material(crown.cutout), Copies.FAR_SHADE])
