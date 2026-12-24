extends RefCounted

## A mask as few rectangles: each run of a row, grown down while the rows under
## it have the same one.

const SIDE: int = 16
const WHOLE := Rect2i(0, 0, SIDE, SIDE)


static func of(mask: PackedByteArray, within: Rect2i = WHOLE) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	var open: Dictionary = {}
	for y: int in range(within.position.y, within.end.y):
		var kept: Dictionary = {}
		for run: Vector2i in _runs(mask, y, within.position.x, within.end.x):
			if open.has(run):
				kept[run] = open[run]
				out[open[run]].size.y += 1
			else:
				kept[run] = out.size()
				out.append(Rect2i(run.x, y, run.y - run.x, 1))
		open = kept
	return out


## Each run of 1s in a row, as where it starts and ends.
static func _runs(mask: PackedByteArray, y: int, from: int, to: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var start: int = -1
	for x: int in range(from, to):
		var held: bool = mask[y * SIDE + x] == 1
		if held and start < 0:
			start = x
		elif not held and start >= 0:
			out.append(Vector2i(start, x))
			start = -1
	if start >= 0:
		out.append(Vector2i(start, to))
	return out
