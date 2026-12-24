extends RefCounted

## Where on a map a battle is seen: ground open enough for both sides, and the
## camera that has them stand just where the hardware draws them.

const Plan: GDScript = preload("plan.gd")
const Relief: GDScript = preload("relief.gd")

const CELL: float = 16.0
const SCREEN := Vector2(240.0, 160.0)
## The camera from between the two sides, solved so that the ground under the
## player's, 24 to the south, is drawn at (72, 112) and the foe's at (176, 72).
const EYE := Vector3(52.38, 25.91, 78.47)
const LOOK := Vector3(-4.63, 1.56, 0.0)
const FRAME_HEIGHT: float = 43.8
const GAP_CELLS: int = 3
const APRON: int = 1
const FRONT: int = 3
const SEARCH: int = 7
## The cells of room round both sides, and what must hold of the place.
const WANTED: Array[Array] = [
	[APRON, &"_is_bare", &"_is_seen", &"_is_uncut"],
	[0, &"_is_bare", &"_is_seen", &"_is_uncut"],
	[APRON, &"_is_seen", &"_is_uncut"],
	[APRON, &"_is_seen"],
	[0, &"_is_seen"],
	[0],
]
const SAMPLES: int = 5
const CUT_CELLS: int = 3
const HEAD: float = 14.0
const STANDING: float = 36.0
## How far the eye breathes about the middle of the two sides: their feet stay
## within a pixel of the ground they are drawn on.
const DRIFT: float = 0.006
const DRIFT_PERIOD: float = 19.0

var _middle := Vector3.ZERO
var _near: float = 1.0
var _shake := Vector2.ZERO
var _drift: float = 0.0


func _init() -> void:
	var arm: Vector3 = EYE - LOOK
	var pitch: float = atan2(arm.y, Vector2(arm.x, arm.z).length())
	var half: float = atan(FRAME_HEIGHT * 0.5 / arm.length())
	_near = EYE.y / sin(pitch + half) * cos(half)


## What is nearer the camera than the ground at the foot of the picture is left
## out, so a tree beside the battle never hides it.
func near() -> float:
	return _near


func advance(delta: float) -> void:
	_drift = fposmod(_drift + delta, DRIFT_PERIOD)


func shake(pixels: Vector2) -> void:
	_shake = pixels


## Settles on open ground by [param from], a cell of [param slab]'s map.
func settle(slab: Node3D, from: Vector2i) -> void:
	var at: Vector2i = _find(slab, from)
	var foot: Vector2 = Vector2(at) + Vector2.ONE * 0.5
	_middle = Vector3(foot.x * CELL, slab.height_at(foot), (foot.y - GAP_CELLS * 0.5) * CELL)


func eye() -> Vector3:
	return _middle + EYE.rotated(Vector3.UP, DRIFT * sin(TAU * _drift / DRIFT_PERIOD)) + _aside()


func target() -> Vector3:
	return _middle + LOOK + _aside()


## [param stretch] is how many of the hardware's screens the view is high.
func fov(stretch: float) -> float:
	return rad_to_deg(2.0 * atan(FRAME_HEIGHT * stretch * 0.5 / (EYE - LOOK).length()))


func ground_at(camera: Camera3D, point: Vector2) -> Vector3:
	var from: Vector3 = camera.project_ray_origin(point)
	var way: Vector3 = camera.project_ray_normal(point)
	return from + way * ((_middle.y - from.y) / minf(way.y, -0.01))


func _aside() -> Vector3:
	var forward: Vector3 = (LOOK - EYE).normalized()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	return (right * _shake.x - right.cross(forward) * _shake.y) * FRAME_HEIGHT / SCREEN.y


## The nearest cell with all of the first of WANTED, or of the next.
func _find(slab: Node3D, from: Vector2i) -> Vector2i:
	var spots: Array[Vector2i] = _around(from)
	for wanted: Array in WANTED:
		for at: Vector2i in spots:
			if _fits(slab, from, at, wanted[0]) and _passes(slab, at, wanted.slice(1)):
				return at
	return from


func _passes(slab: Node3D, at: Vector2i, wanted: Array) -> bool:
	return wanted.all(func(test: StringName) -> bool: return call(test, slab, at))


static func _around(from: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y: int in range(-SEARCH, SEARCH + 1):
		for x: int in range(-SEARCH, SEARCH + 1):
			out.append(from + Vector2i(x, y))
	out.sort_custom(func(one: Vector2i, other: Vector2i) -> bool:
		return (one - from).length_squared() < (other - from).length_squared())
	return out


## Whether both sides and [param apron] cells round them are level, open, and
## land or water as the ground at [param from] is.
func _fits(slab: Node3D, from: Vector2i, at: Vector2i, apron: int) -> bool:
	var plan: RefCounted = slab.plan
	var wet: bool = _is_inside(plan, from) and plan.is_wet(plan.index(from))
	var level: float = slab.height_at(Vector2(at) + Vector2.ONE * 0.5)
	for y: int in range(-GAP_CELLS - apron, apron + 1):
		for x: int in range(-apron, apron + 1):
			var cell: Vector2i = at + Vector2i(x, y)
			if not _is_inside(plan, cell) or not _is_open(slab, plan.index(cell), wet, level):
				return false
	return true


## Whether no tall grass is round the two sides or between them and the camera.
func _is_bare(slab: Node3D, at: Vector2i) -> bool:
	var plan: RefCounted = slab.plan
	for y: int in range(-GAP_CELLS - APRON, FRONT + 1):
		for x: int in range(-APRON, FRONT + 1):
			var cell: Vector2i = at + Vector2i(x, y)
			if _is_inside(plan, cell) and plan.kinds[plan.index(cell)] == Plan.GRASS:
				return false
	return true


static func _is_inside(plan: RefCounted, cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, plan.size - Vector2i.ONE * 2 * Plan.RIM).has_point(cell)


static func _is_open(slab: Node3D, at: int, wet: bool, level: float) -> bool:
	var plan: RefCounted = slab.plan
	if plan.is_wet(at) != wet or not plan.is_level(at) or _is_tall(plan, at):
		return false
	var four: Vector4 = slab.relief.corners(at)
	return Relief.is_flat(four) and is_equal_approx(four.x, level)


static func _is_tall(plan: RefCounted, at: int) -> bool:
	return plan.kinds[at] in [Plan.TREE, Plan.THING, Plan.HUNG, Plan.VOID] or plan.trees.has(at)


func _is_seen(slab: Node3D, at: Vector2i) -> bool:
	var foot: Vector2 = Vector2(at) + Vector2.ONE * 0.5
	var middle := Vector3(foot.x, slab.height_at(foot) / CELL, foot.y - GAP_CELLS * 0.5) * CELL
	for side: float in [-GAP_CELLS * 0.5, GAP_CELLS * 0.5]:
		var from: Vector3 = middle + Vector3(0.0, HEAD, side * CELL)
		var way: Vector3 = middle + EYE - from
		var reach: float = maxf(way.length() - _near, 0.0)
		for step: int in range(1, SAMPLES + 1):
			var spot: Vector3 = from + way.normalized() * reach * step / SAMPLES
			if spot.y <= _top_at(slab, Vector2(spot.x, spot.z) / CELL):
				return false
	return true


## Whether nothing tall is where the picture begins, which would show it cut open.
func _is_uncut(slab: Node3D, at: Vector2i) -> bool:
	var forward: Vector3 = (LOOK - EYE).normalized()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	var eye_from: Vector3 = EYE + Vector3(at.x + 0.5, 0.0, at.y + 0.5 - GAP_CELLS * 0.5) * CELL
	for ahead: float in [_near - CELL * 0.5, _near + CELL * 0.5]:
		for aside: int in range(-CUT_CELLS, CUT_CELLS + 1):
			var spot: Vector3 = (eye_from + forward * ahead + right * aside * CELL) / CELL
			var cell := Vector2i(floori(spot.x), floori(spot.z))
			if _is_inside(slab.plan, cell) and _is_tall(slab.plan, slab.plan.index(cell)):
				return false
	return true


static func _top_at(slab: Node3D, cells: Vector2) -> float:
	var cell := Vector2i(cells.floor())
	if not _is_inside(slab.plan, cell):
		return -INF
	return slab.height_at(cells) + (STANDING if _is_tall(slab.plan, slab.plan.index(cell)) else 0.0)
