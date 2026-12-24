extends Node3D

## The border laid out past the edge of the maps: a mesh for each cell of it and
## a copy wherever no map stands.

const Tiles: GDScript = preload("tiles.gd")
const Sheet: GDScript = preload("sheet.gd")
const Plan: GDScript = preload("plan.gd")
const Relief: GDScript = preload("relief.gd")
const Ground: GDScript = preload("ground.gd")
const Models: GDScript = preload("models.gd")
const Trees: GDScript = preload("trees.gd")

const CELL: float = 16.0
const REACH: int = 20

var _span := Vector2i.ZERO
var _free: Dictionary = {}


## [param holes] are the maps standing, in cells of this one.
func _init(data: GameData, grid: Gen3MapGrid, plains: Array[int], holes: Array[Rect2i], stage: RefCounted) -> void:
	_span = grid.border_size()
	_find_free(Rect2i(0, 0, grid.layout_width, grid.layout_height).grow(REACH), holes)
	var art: Gen3WorldArt = Gen3WorldArt.of(grid.border_grid(_span))
	var plan: RefCounted = Plan.new(data, art.grid, Tiles.new(art), true, plains)
	plan.finish()
	var sheet: RefCounted = Sheet.new()
	var relief: RefCounted = Relief.new(plan)
	var models: RefCounted = Models.new()
	var grounds: Dictionary = {}
	for y: int in _span.y:
		for x: int in _span.x:
			var ground: RefCounted = Ground.new(plan, relief, sheet, {})
			ground.cell(plan.index(Vector2i(x, y)))
			grounds[Vector2i(x, y)] = ground
			Trees.stand(models, plan, relief, plan.index(Vector2i(x, y)))
	_lay(grounds, sheet, stage)
	for thing: Dictionary in models.placed.values():
		_plant(thing, stage)


func _find_free(edge: Rect2i, holes: Array[Rect2i]) -> void:
	for y: int in range(edge.position.y, edge.end.y):
		for x: int in range(edge.position.x, edge.end.x):
			var cell := Vector2i(x, y)
			if not holes.any(func(hole: Rect2i) -> bool: return hole.has_point(cell)):
				_free[cell] = true


func _lay(grounds: Dictionary, sheet: RefCounted, stage: RefCounted) -> void:
	var scale_to: Transform2D = sheet.finish()
	var made: Dictionary = stage.surfaces()
	var land: StandardMaterial3D = made["land"].duplicate()
	land.albedo_texture = sheet.texture
	var water: ShaderMaterial = made["water"].duplicate()
	water.set_shader_parameter("atlas", sheet.texture)
	for cell: Vector2i in grounds:
		var spots: Array[Transform3D] = _spots(cell, Rect2i(cell, Vector2i.ONE))
		for pair: Array in [[grounds[cell].land, land], [grounds[cell].water, water]]:
			pair[0].uvs = scale_to * (pair[0].uvs as PackedVector2Array)
			var mesh: ArrayMesh = pair[0].mesh()
			if mesh != null:
				_copy(mesh, spots, pair[1])


## Wherever a piece of the border fits whole, from the block it is drawn in.
func _spots(cell: Vector2i, piece: Rect2i) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for free: Vector2i in _free:
		if posmod(free.x, _span.x) != cell.x or posmod(free.y, _span.y) != cell.y:
			continue
		var by: Vector2i = free - cell
		if range(piece.size.x).all(func(x: int) -> bool: return _free.has(piece.position + by + Vector2i(x, 0))):
			out.append(Transform3D(Basis.IDENTITY, Vector3(by.x, 0.0, by.y) * CELL))
	return out


func _copy(mesh: Mesh, spots: Array[Transform3D], material: Material) -> void:
	if spots.is_empty():
		return
	var node := MultiMeshInstance3D.new()
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.use_custom_data = true
	copies.use_colors = true
	copies.mesh = mesh
	copies.instance_count = spots.size()
	for at: int in spots.size():
		copies.set_instance_transform(at, spots[at])
		copies.set_instance_color(at, Color.WHITE)
		copies.set_instance_custom_data(at, Color(fposmod(spots[at].origin.x * 0.0171 + spots[at].origin.z * 0.0293, 1.0), 0.0, 0.0, 0.0))
	node.multimesh = copies
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _plant(thing: Dictionary, stage: RefCounted) -> void:
	for at: int in (thing["places"] as Array).size():
		var piece: Rect2i = thing["cells"][at]
		var spots: Array[Transform3D] = []
		for spot: Transform3D in _spots(piece.position, piece):
			spots.append(spot * (thing["places"][at] as Transform3D))
		_copy(thing["crown"].solid, spots, stage.crown_material(thing["crown"].skin))
