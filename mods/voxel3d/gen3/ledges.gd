extends RefCounted

## The lips people jump down from: which way each cell of one falls, and the
## shape it has across the ground.

const Plan: GDScript = preload("plan.gd")

const FALLS: Dictionary = {
	0x38: Vector2i(1, 0), 0x39: Vector2i(-1, 0), 0x3A: Vector2i(0, -1), 0x3B: Vector2i(0, 1),
	0x3C: Vector2i(1, -1), 0x3D: Vector2i(-1, -1), 0x3E: Vector2i(1, 1), 0x3F: Vector2i(-1, 1),
}
## How far along, how high and how far along its art a lip goes to its foot.
const BENDS: Array[Vector3] = [
	Vector3(0.0, 0.0, 0.0), Vector3(0.62, 1.0, 0.5), Vector3(1.0, 0.0, 1.0),
]
const WHOLE: Array[Vector3] = [Vector3(0.0, 1.0, 0.0), Vector3.ONE]
## How much of its cell a lip takes to peter out.
const END: float = 0.45


## Tells which way every ledge falls, and makes one of the blocked cell two of
## them turn a corner in.
static func find(plan: RefCounted) -> void:
	for at: int in plan.ids.size():
		if plan.kinds[at] == Plan.LEDGE:
			plan.falls[at] = FALLS[plan.behaviors[at]]
	var corners: Dictionary = {}
	for at: int in plan.falls:
		for next: int in plan.beside(at):
			if plan.walls[next] == 1 and plan.kinds[next] in [Plan.THING, Plan.GROUND]:
				corners[next] = _turn(plan, next)
	for at: int in corners:
		if corners[at] != Vector2i.ZERO:
			plan.kinds[at] = Plan.LEDGE
			plan.falls[at] = corners[at]


## Which way a corner falls between a ledge or a cliff's face beside it and a
## ledge over or under it, or zero where the two do not meet in it.
static func _turn(plan: RefCounted, at: int) -> Vector2i:
	for side: int in [-1, 1]:
		var down: int = 1 if plan.is_face(at + side) else plan.falls.get(at + side, Vector2i.ZERO).y
		for step: int in [-1, 1]:
			var across: int = plan.falls.get(at + step * plan.size.x, Vector2i.ZERO).x
			if across * down != 0 and (across == side) == (down == step):
				return Vector2i(across, down)
	return Vector2i.ZERO


## Whether a corner is round the low ground, so that its foot is but a point.
static func is_hollow(plan: RefCounted, at: int) -> bool:
	return _holds(plan, at + plan.falls[at].x)


## How a lip goes along its cell from west to east, or with [param step] a row
## from north to south: over it to its foot, or along it to where it peters out.
static func bends(plan: RefCounted, at: int, step: int) -> Array[Vector3]:
	var way: int = plan.falls[at].x if step == 1 else plan.falls[at].y
	if way == 0:
		return _run(_holds(plan, at - step), _holds(plan, at + step))
	return BENDS if way > 0 else _turned(BENDS)


static func _run(before: bool, after: bool) -> Array[Vector3]:
	var out: Array[Vector3] = WHOLE.duplicate()
	if not before:
		out.assign([Vector3.ZERO, Vector3(END, 1.0, END), Vector3.ONE])
	if not after:
		out[-1].y = 0.0
		out.insert(out.size() - 1, Vector3(1.0 - END, 1.0, 1.0 - END))
	return out


static func _holds(plan: RefCounted, at: int) -> bool:
	return plan.kinds[at] == Plan.LEDGE or plan.is_rock(at)


static func _turned(bends: Array[Vector3]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for at: int in range(bends.size() - 1, -1, -1):
		out.append(Vector3(1.0 - bends[at].x, bends[at].y, 1.0 - bends[at].z))
	return out


## How high a lip is where a bend of each side meets, from 0 to 1.
static func height(fall: Vector2i, hollow: bool, east: Vector3, south: Vector3) -> float:
	if fall.x == 0 or fall.y == 0:
		return minf(east.y, south.y)
	var across: float = 1.0 - east.x if fall.x > 0 else east.x
	var down: float = 1.0 - south.x if fall.y > 0 else south.x
	return east.y if (across > down) == hollow else south.y
