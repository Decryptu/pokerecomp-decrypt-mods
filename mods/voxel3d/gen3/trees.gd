extends RefCounted

## A tree wherever its trunk is drawn.

const Plan: GDScript = preload("plan.gd")
const Models: GDScript = preload("models.gd")
const Relief: GDScript = preload("relief.gd")
const Ground: GDScript = preload("ground.gd")

const CELL: float = 16.0
## How far behind the last row of its trunk a tree's middle is.
const TRUNK_HALF: float = 3.0


static func stand(models: RefCounted, plan: RefCounted, relief: RefCounted, at: int) -> void:
	if not plan.trees.has(at):
		return
	var tree: Dictionary = plan.trees[at]
	var shape: RefCounted = models.crown(tree["drawing"], tree["rows"])
	var cells: Vector2i = tree["cells"]
	var place: Vector2i = plan.place(at)
	var half: float = TRUNK_HALF if tree["rows"] != Models.NO_TRUNK else shape.radius() - 1.0
	var down: float = shape.root - (cells.y - 1) * CELL - half
	var height: float = Relief.height_in(relief.corners(at), 0.5 if cells.x == 1 else 1.0, clampf(down / CELL, 0.0, 1.0))
	if plan.is_wet(at):
		height -= Ground.WATER_DROP
	models.stand(
		shape, Vector3((place.x + cells.x * 0.5) * CELL, height, place.y * CELL + down), Rect2i(place, Vector2i(cells.x, 1))
	)
