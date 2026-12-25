extends Node3D

## One map on the stage: its meshes in its own picture, and its trees. It stands
## at its own corner, and is moved whole when the player walks into the next map.

const Builder: GDScript = preload("builder.gd")
const Relief: GDScript = preload("relief.gd")
const Shore: GDScript = preload("shore.gd")

const CELL: float = 16.0
const GROVE: float = CELL * 20.0
const SOLID_REACH: float = CELL * 38.0
const PLANT_REACH: float = CELL * 24.0

var plan: RefCounted = null
var relief: RefCounted = null
## The cells it was built from.
var blocks := PackedInt32Array()

var _sheet: RefCounted = null
var _land: StandardMaterial3D = null
var _water: ShaderMaterial = null
var _blades: ShaderMaterial = null
var _doors: Dictionary = {}


func _init(builder: RefCounted, cells: PackedInt32Array, stage: RefCounted) -> void:
	plan = builder.plan
	relief = builder.relief
	blocks = cells
	_sheet = builder.sheet
	var made: Dictionary = stage.surfaces()
	_land = made["land"].duplicate()
	_water = made["water"].duplicate()
	_blades = made["blades"].duplicate()
	_land.albedo_texture = _sheet.texture
	_water.set_shader_parameter("atlas", _sheet.texture)
	_blades.set_shader_parameter("atlas", _sheet.texture)
	Shore.lap(_water, plan)
	_show(builder.land, _land, true)
	_show(builder.water, _water, false)
	for plant: Dictionary in builder.plants:
		_spread(plant, plant["solid"], _blades, plant["flat"], _blades, PLANT_REACH)
	for thing: Dictionary in builder.models.placed.values():
		var crown: RefCounted = thing["crown"]
		_spread(thing, crown.solid, stage.crown_material(crown.skin), crown.flat, stage.foliage_material(crown.cutout), SOLID_REACH)


func _show(meshes: Array[ArrayMesh], material: Material, shadows: bool) -> void:
	for mesh: ArrayMesh in meshes:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = material
		if not shadows:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## A model's copies by the stretch of map they are in, so what is far away can
## wear its flat form and what is out of view costs nothing.
func _spread(thing: Dictionary, solid: Mesh, near_wears: Material, flat: Mesh, far_wears: Material, reach: float) -> void:
	var groves: Dictionary = {}
	for at: int in (thing["places"] as Array).size():
		var spot: Vector3 = (thing["places"][at] as Transform3D).origin
		var grove := Vector2i(floori(spot.x / GROVE), floori(spot.z / GROVE))
		if not groves.has(grove):
			groves[grove] = []
		groves[grove].append(at)
	for grove: Vector2i in groves:
		var middle := Vector3((grove.x + 0.5) * GROVE, 0.0, (grove.y + 0.5) * GROVE)
		var near: GeometryInstance3D = _copies(solid, thing, groves[grove], middle)
		near.material_override = near_wears
		near.visibility_range_end = reach
		var far: GeometryInstance3D = _copies(flat, thing, groves[grove], middle)
		far.material_override = far_wears
		far.visibility_range_begin = reach


func _copies(mesh: Mesh, thing: Dictionary, chosen: Array, middle: Vector3) -> GeometryInstance3D:
	var node := MultiMeshInstance3D.new()
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.use_custom_data = true
	copies.use_colors = true
	copies.mesh = mesh
	copies.instance_count = chosen.size()
	for at: int in chosen.size():
		copies.set_instance_color(at, Color.WHITE)
		copies.set_instance_transform(at, (thing["places"][chosen[at]] as Transform3D).translated(-middle))
		copies.set_instance_custom_data(at, Color(thing["phases"][chosen[at]], 0.0, 0.0, 0.0))
	node.multimesh = copies
	if thing.get("shaded", false):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = middle
	add_child(node)
	return node


func set_walker(walker: Variant) -> void:
	_blades.set_shader_parameter("walker", walker)


## How high the ground is at a place in cells of this map.
func height_at(cells: Vector2) -> float:
	var cell := Vector2i(cells.floor())
	var at: int = plan.index(cell)
	if at < 0 or at >= plan.ids.size():
		return 0.0
	return Relief.height_in(relief.corners(at), cells.x - cell.x, cells.y - cell.y)


## The pictures of the metatiles that moved, from the map's art as it is now.
func redraw(changed: PackedInt32Array, art: Gen3WorldArt) -> void:
	var drawn: Dictionary = {}
	for id: int in changed:
		drawn[id] = true
	if _sheet.redraw(drawn, plan.tiles, art):
		_sheet.refresh()


## Each door as far open as [param art] draws it, and shut again after.
func swing(art: Gen3WorldArt) -> void:
	var open: Dictionary = {}
	for cell: Vector2i in art.doors():
		var shown: Image = art.door(cell)
		if shown != null and _sheet.has(door_key(cell)):
			open[cell] = true
			_sheet.paint(door_key(cell), shown)
	for cell: Vector2i in _doors:
		if not open.has(cell):
			_sheet.write(door_key(cell), plan.tiles.look(plan.ids[plan.index(cell)]).full)
	if not open.is_empty() or not _doors.is_empty():
		_sheet.refresh()
	_doors = open


static func door_key(cell: Vector2i) -> Array:
	return [cell]
