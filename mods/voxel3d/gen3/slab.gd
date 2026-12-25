extends Node3D

## One map on the stage: its meshes in its own picture, and its trees. It stands
## at its own corner, and is moved whole when the player walks into the next map.

const Builder: GDScript = preload("builder.gd")
const Copies: GDScript = preload("copies.gd")
const Relief: GDScript = preload("relief.gd")
const Shore: GDScript = preload("shore.gd")

const CELL: float = 16.0
const REDRAW_USEC: int = 3000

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
		Copies.spread(self, plant, [plant["solid"], _blades], [plant["flat"], _blades])
	for thing: Dictionary in builder.models.placed.values():
		var crown: RefCounted = thing["crown"]
		Copies.spread(self, thing, [crown.solid, stage.crown_material(crown.skin)], [crown.flat, stage.foliage_material(crown.cutout), Copies.FAR_SHADE])


func _show(meshes: Array[ArrayMesh], material: Material, shadows: bool) -> void:
	for mesh: ArrayMesh in meshes:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = material
		if not shadows:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func set_walker(walker: Variant) -> void:
	_blades.set_shader_parameter("walker", walker)


## How high the ground is at a place in cells of this map.
func height_at(cells: Vector2) -> float:
	var cell := Vector2i(cells.floor())
	var at: int = plan.index(cell)
	if at < 0 or at >= plan.ids.size():
		return 0.0
	return Relief.height_in(relief.corners(at), cells.x - cell.x, cells.y - cell.y)


## The pictures of the metatiles that moved, from the map's art as it is now, and
## those still to do from the last time.
func redraw(changed: PackedInt32Array, art: Gen3WorldArt) -> void:
	var drawn: Dictionary = {}
	for id: int in changed:
		drawn[id] = true
	if _sheet.redraw(drawn, plan.tiles, art, REDRAW_USEC):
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
