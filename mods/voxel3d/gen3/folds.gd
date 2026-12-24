extends RefCounted

## A drawing stood up: its foot rows as an upright front, and what is over them
## laid back as a top. The cartridge draws a building's wall face on and its roof
## from above, so a fold along the eave is what it was drawn from.

const Sheet: GDScript = preload("sheet.gd")
const Rects: GDScript = preload("rects.gd")
const Quads: GDScript = preload("../shape/quads.gd")

const CELL: float = 16.0
const SIDE_SHADE := Color(0.84, 0.82, 0.86)
## How far in from its outline a side takes its colours.
const SIDE_IN: float = 3.0
const TOP_SHADE := Color(1.0, 1.0, 1.0)

## One column of a drawing, a cell wide.
class Run extends RefCounted:
	var foot := Vector2i.ZERO
	var height: float = 0.0
	## From the foot up, by cell; a mask is null where the cell is whole.
	var arts: Array[Vector2i] = []
	var masks: Array = []
	## Pixels of upright front, and how far back and up each one over it goes.
	var front: float = 0.0
	var back: float = 1.0
	var rise: float = 0.0
	var depth: float = 0.0
	## Pixels its foot stands in from its cell's south edge.
	var inset: float = 0.0


static func total(run: Run) -> float:
	return run.arts.size() * CELL


## Where a pixel [param up] the drawing is: `(height, how far back)`.
static func at(run: Run, up: float) -> Vector2:
	if up <= run.front:
		return Vector2(up, 0.0)
	return Vector2(run.front + (up - run.front) * run.rise, (up - run.front) * run.back)


static func reach(run: Run) -> float:
	return maxf(at(run, total(run)).y, run.depth)


static func emit(into: RefCounted, run: Run) -> void:
	for row: int in run.arts.size():
		for part: Rect2i in [Rects.WHOLE] if run.masks[row] == null else Rects.of(run.masks[row]):
			_part(into, run, row, part)


static func _part(into: RefCounted, run: Run, row: int, part: Rect2i) -> void:
	var low: float = (row + 1) * CELL - part.end.y
	var high: float = (row + 1) * CELL - part.position.y
	for span: Vector2 in ([Vector2(low, high)] if high <= run.front or low >= run.front
			else [Vector2(low, run.front), Vector2(run.front, high)]):
		var art := Rect2(part.position.x, (row + 1) * CELL - span.y, part.size.x, span.y - span.x)
		_face(into, run, span, art, run.arts[row])


static func _face(into: RefCounted, run: Run, span: Vector2, art: Rect2, square: Vector2i) -> void:
	var foot: Vector2 = at(run, span.x)
	var head: Vector2 = at(run, span.y)
	var from := Vector3(run.foot.x * CELL + art.position.x, run.height, (run.foot.y + 1) * CELL - run.inset)
	var across := Vector3(art.size.x, 0.0, 0.0)
	var a: Vector3 = from + Vector3(0.0, foot.x, -foot.y)
	var d: Vector3 = from + Vector3(0.0, head.x, -head.y)
	var normal: Vector3 = Vector3.BACK if span.y <= run.front else across.cross(d - a).normalized()
	into.quad(a, a + across, d + across, d, normal, Sheet.cut(square, art), TOP_SHADE)


## Closes the drawing's column [param along] in the colours of its edge.
static func flank(into: RefCounted, run: Run, along: float, facing: float) -> void:
	var x: float = run.foot.x * CELL + along
	var z: float = (run.foot.y + 1) * CELL - run.inset
	var edge: float = clampf(along - facing * SIDE_IN - (0.0 if facing < 0.0 else 1.0), 0.0, CELL - 1.0)
	var drawn: float = _drawn(run, int(edge))
	var tall: float = minf(run.front, drawn)
	var ends: Vector2 = at(run, drawn)
	var deep: float = maxf(ends.y, run.depth)
	var back: float = maxf(ends.x, tall) if run.depth <= ends.y else tall
	var front := Vector3(x, run.height, z - _clear(run, int(edge)))
	var rear := Vector3(x, run.height, z - deep)
	var uv: Rect2 = Sheet.cut(run.arts[0], Rect2(edge, 0.0, 1.0, CELL))
	if facing < 0.0:
		into.quad(rear, front, front + Vector3.UP * tall, rear + Vector3.UP * back, Vector3.LEFT, uv, SIDE_SHADE)
	else:
		into.quad(front, rear, rear + Vector3.UP * back, front + Vector3.UP * tall, Vector3.RIGHT, uv, SIDE_SHADE)


static func _drawn(run: Run, column: int) -> float:
	for row: int in range(run.arts.size() - 1, -1, -1):
		for down: int in Rects.SIDE:
			if run.masks[row] == null or run.masks[row][down * Rects.SIDE + column] == 1:
				return (row + 1) * CELL - down
	return 0.0


static func _clear(run: Run, column: int) -> float:
	if run.masks[0] == null:
		return 0.0
	var row: int = Rects.SIDE - 1
	while row > 0 and run.masks[0][row * Rects.SIDE + column] == 0:
		row -= 1
	return Rects.SIDE - 1.0 - row


static func cap(into: RefCounted, run: Run, from: float, to: float) -> void:
	if total(run) > run.front:
		return
	var top: float = run.height + total(run)
	var z: float = (run.foot.y + 1) * CELL - run.inset
	var x: float = run.foot.x * CELL
	into.quad(
		Vector3(x + from, top, z), Vector3(x + to, top, z),
		Vector3(x + to, top, z - run.depth), Vector3(x + from, top, z - run.depth),
		Vector3.UP, Sheet.cut(run.arts[-1], Rect2(from, 0.0, to - from, 1.0)), TOP_SHADE
	)
