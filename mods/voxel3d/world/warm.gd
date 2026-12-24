extends RefCounted

## A speck of every material a stage can wear, drawn while the first map opens.
## A shader is compiled the first time something wearing it is drawn, in a crowd
## or alone, and that is a tenth of a second wherever the walk happens to be.

const FRAMES: int = 3
const AHEAD: float = 8.0
const SPECK: float = 0.01

const Quads: GDScript = preload("../shape/quads.gd")

var _root: Node3D = null
var _shown: int = 0


func _init(camera: Camera3D, alone: Array) -> void:
	_root = Node3D.new()
	_root.position = Vector3(0.0, 0.0, -AHEAD)
	var speck: ArrayMesh = _speck()
	for material: Material in alone:
		var one := MeshInstance3D.new()
		one.mesh = speck
		one.material_override = material
		_root.add_child(one)
	camera.add_child(_root)


## Warms [param materials] worn by a mesh drawn many times over.
func add_crowd(materials: Array) -> void:
	if _root == null:
		return
	var many: MultiMesh = _crowd(_speck())
	for material: Material in materials:
		var crowd := MultiMeshInstance3D.new()
		crowd.multimesh = many
		crowd.material_override = material
		_root.add_child(crowd)


## Counts a frame, and takes the specks away once every pass has drawn them.
func advance() -> void:
	if _root == null:
		return
	_shown += 1
	if _shown > FRAMES:
		_root.queue_free()
		_root = null


static func _speck() -> ArrayMesh:
	var quads: RefCounted = Quads.new()
	quads.quad(
		Vector3.ZERO, Vector3(SPECK, 0.0, 0.0), Vector3(SPECK, SPECK, 0.0),
		Vector3(0.0, SPECK, 0.0), Vector3(0.0, 0.0, 1.0), Rect2(), Color.WHITE
	)
	quads.rise(Quads.FACE, 0.0, 1.0, 0.0)
	return quads.mesh()


static func _crowd(speck: ArrayMesh) -> MultiMesh:
	var out := MultiMesh.new()
	out.transform_format = MultiMesh.TRANSFORM_3D
	out.use_custom_data = true
	out.use_colors = true
	out.mesh = speck
	out.instance_count = 1
	# A new copy has no size at all, and nothing is compiled for it.
	out.set_instance_transform(0, Transform3D.IDENTITY)
	out.set_instance_color(0, Color.WHITE)
	return out
