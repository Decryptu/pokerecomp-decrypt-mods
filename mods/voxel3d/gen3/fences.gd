extends RefCounted

## Fences, built from the one post that their drawing repeats: a square post
## every half cell and a rail between, whichever way the fence runs.

const Relief: GDScript = preload("relief.gd")
const Sheet: GDScript = preload("sheet.gd")

const CELL: float = 16.0
const HALF: float = CELL * 0.5
const SHADE_FLANK := Color(0.8, 0.78, 0.84)
const SHADE_BACK := Color(0.64, 0.62, 0.68)
const RAIL_THICK: float = 2.0

var _into: RefCounted = null
var _plan: RefCounted = null
var _relief: RefCounted = null
var _sheet: RefCounted = null
var _art := Vector2i.ZERO
var _style: Dictionary = {}
var _at: int = 0


func _init(into: RefCounted, plan: RefCounted, relief: RefCounted, sheet: RefCounted) -> void:
	_into = into
	_plan = plan
	_relief = relief
	_sheet = sheet


## Stands a cell of a fence. Its pin names what it holds: a post `w` or `e` with
## the rail to that side, and a run `n` or `s` of it to the cell's edge there, or
## `t` from the first post down.
func stand(at: int) -> void:
	var fence: Dictionary = _plan.pins.fences.get(_plan.ids[at], {})
	if fence.is_empty():
		return
	_at = at
	_style = fence["style"]
	var from: int = _style["from"]
	_art = _sheet.slot(from, func() -> PackedInt32Array: return _plan.tiles.look(from).full)
	var marks: PackedStringArray = fence["marks"]
	var feet: Dictionary = {}
	for mark: String in marks:
		_add_run(mark, feet)
	var west := Vector2(_across("w"), _line())
	var east := Vector2(_across("e"), _line())
	if (marks.has("w") or marks.has("e")) and feet.has(west) and feet.has(east):
		_rail(west, east)
	for foot: Vector2 in feet:
		_post(foot)


func _add_run(mark: String, feet: Dictionary) -> void:
	var x: float = _across(mark.right(1))
	var near := Vector2(x, _line())
	var back := Vector2(x, _line() - HALF)
	feet[near] = true
	match mark.left(-1):
		"":
			_rail(Vector2(0.0, near.y) if mark == "w" else near, near if mark == "w" else Vector2(CELL, near.y))
		"n":
			feet[back] = true
			_rail(Vector2(x, 0.0), near)
		"t":
			feet[back] = true
			_rail(back, near)
		"s":
			_rail(near, Vector2(x, CELL))


## The middle of the west or the east post, from the cell's west side.
func _across(side: String) -> float:
	var post: Rect2i = _style["post"]
	return post.position.x + post.size.x * 0.5 + (HALF if side == "e" else 0.0)


## How far down the cell the middle of the front posts stands.
func _line() -> float:
	var post: Rect2i = _style["post"]
	return post.end.y - post.size.x * 0.5


func _spot(foot: Vector2) -> Vector3:
	var place: Vector2 = Vector2(_plan.place(_at)) * CELL + foot
	return Vector3(place.x, Relief.height_in(_relief.corners(_at), foot.x / CELL, foot.y / CELL), place.y)


func _post(foot: Vector2) -> void:
	var post: Rect2i = _style["post"]
	var at: Vector3 = _spot(foot)
	_box(at, Vector3(post.size.x, post.size.y, post.size.x), post, _style["top"])
	if _style.has("knob"):
		var knob: Rect2i = _style["knob"]
		_box(at + Vector3.UP * post.size.y, Vector3(knob.size.x, knob.size.y, knob.size.x), knob, knob)


func _box(at: Vector3, size: Vector3, art: Rect2i, top: Rect2i) -> void:
	var half: Vector3 = Vector3(size.x, 0.0, size.z) * 0.5
	var up: Vector3 = Vector3.UP * size.y
	for way: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
		var right: Vector3 = Vector3.UP.cross(way) * half.x
		var face: Vector3 = at + way * half.x
		_into.quad(face - right, face + right, face + right + up, face - right + up, way, Sheet.cut(_art, art), _shade(way))
	_into.quad(at + up + Vector3(-half.x, 0.0, half.z), at + up + half, at + up + Vector3(half.x, 0.0, -half.z), at + up - half,
		Vector3.UP, Sheet.cut(_art, top), Color.WHITE)


static func _shade(way: Vector3) -> Color:
	if way == Vector3.BACK:
		return Color.WHITE
	return SHADE_BACK if way == Vector3.FORWARD else SHADE_FLANK


func _rail(from: Vector2, to: Vector2) -> void:
	if not _style.has("rail"):
		return
	var rail: Rect2i = _style["rail"]
	var low: Vector3 = Vector3.UP * float((_style["post"] as Rect2i).end.y - rail.end.y)
	var up: Vector3 = Vector3.UP * rail.size.y
	var a: Vector3 = _spot(from) + low
	var b: Vector3 = _spot(to) + low
	var way: Vector3 = Vector3.BACK if from.y == to.y else Vector3.LEFT
	var out: Vector3 = way * RAIL_THICK * 0.5
	var face: Rect2 = Sheet.cut(_art, rail)
	var lid: Rect2 = Sheet.cut(_art, Rect2(rail.position, Vector2(rail.size.x, 1.0)))
	_into.quad(a + out, b + out, b + out + up, a + out + up, way, face, _shade(way))
	_into.quad(b - out, a - out, a - out + up, b - out + up, -way, face, _shade(-way))
	_into.quad(a + out + up, b + out + up, b - out + up, a - out + up, Vector3.UP, lid, Color.WHITE)
