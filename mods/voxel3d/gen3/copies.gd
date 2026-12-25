extends RefCounted

## The copies of a model, by the stretch of map they are in: what is far away can
## wear its flat form there, and what is out of view costs nothing.

const CELL: float = 16.0
## How far the camera stands behind the player, in cells.
const BEHIND: int = 10
const EVERYWHERE: float = CELL * 4096.0
## How dark a crown looks from afar, that its flat form does not.
const FAR_SHADE := Color(0.8, 0.82, 0.84)
const GROVE: float = CELL * 20.0


## How far off a model keeps its solid form: [param cells] past the player, or
## wherever it stands for none.
static func reach_of(cells: int) -> float:
	return (cells + BEHIND) * CELL if cells > 0 else EVERYWHERE


## Has the copies on [param root] change form [param reach] from the camera.
static func set_reach(root: Node3D, reach: float) -> void:
	for node: Node in root.get_children():
		var copies := node as MultiMeshInstance3D
		if copies != null and copies.visibility_range_end > 0.0:
			copies.visibility_range_end = reach
		elif copies != null and copies.visibility_range_begin > 0.0:
			copies.visibility_range_begin = reach


## Stands [param thing] on [param root] wherever its `places` are: as its
## [param near] mesh and material, and past the reach as its [param far], which
## may name the shade it takes there.
static func spread(root: Node3D, thing: Dictionary, near: Array, far: Array = []) -> void:
	var places: Array = thing["places"]
	var groves: Dictionary = {}
	for at: int in places.size():
		var spot: Vector3 = (places[at] as Transform3D).origin
		var grove := Vector2i(floori(spot.x / GROVE), floori(spot.z / GROVE))
		if not groves.has(grove):
			groves[grove] = []
		groves[grove].append(at)
	for grove: Vector2i in groves:
		var middle := Vector3((grove.x + 0.5) * GROVE, 0.0, (grove.y + 0.5) * GROVE)
		var solid: GeometryInstance3D = _stand(root, near, thing, groves[grove], middle)
		if far.is_empty():
			continue
		solid.visibility_range_end = EVERYWHERE
		_stand(root, far, thing, groves[grove], middle).visibility_range_begin = EVERYWHERE


static func _stand(root: Node3D, wears: Array, thing: Dictionary, chosen: Array, middle: Vector3) -> GeometryInstance3D:
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.use_custom_data = true
	copies.use_colors = true
	copies.mesh = wears[0]
	copies.instance_count = chosen.size()
	for at: int in chosen.size():
		var place: Transform3D = thing["places"][chosen[at]]
		copies.set_instance_color(at, wears[2] if wears.size() > 2 else Color.WHITE)
		copies.set_instance_transform(at, place.translated(-middle))
		copies.set_instance_custom_data(at, Color(phase_at(place.origin), 0.0, 0.0, 0.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = copies
	node.material_override = wears[1]
	node.position = middle
	if thing.get("shaded", false):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return node


## Where in the wind's sway a copy starts, by where it stands.
static func phase_at(at: Vector3) -> float:
	return fposmod(at.x * 0.0171 + at.z * 0.0293, 1.0)
