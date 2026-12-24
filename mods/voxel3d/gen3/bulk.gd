extends RefCounted

## Parts a drawing that touches all the way along into the things it is of: what
## is two cells thick each way is a body, and the fences and posts that run up to
## it are each their own.

const CHIMNEY_MOST: int = 2


## `[{cells, box}]` of [param cells], a set of the plan's indices.
static func parts(plan: RefCounted, cells: Dictionary) -> Array[Dictionary]:
	var body: Dictionary = {}
	for at: int in cells:
		var block: PackedInt32Array = [at, at + 1, at + plan.size.x, at + plan.size.x + 1]
		if Array(block).all(func(next: int) -> bool: return cells.has(next)):
			for next: int in block:
				body[next] = true
	_add_chimneys(plan, cells, body)
	var rest: Dictionary = {}
	for at: int in cells:
		if not body.has(at):
			rest[at] = true
	return _gathered(plan, body) + _gathered(plan, rest)


## A little that stands on a body is part of it.
static func _add_chimneys(plan: RefCounted, cells: Dictionary, body: Dictionary) -> void:
	for at: int in body.keys():
		var over := PackedInt32Array()
		var next: int = at - plan.size.x
		while cells.has(next) and not body.has(next):
			over.append(next)
			next -= plan.size.x
		if over.size() <= CHIMNEY_MOST and not body.has(next):
			for part: int in over:
				body[part] = true


static func _gathered(plan: RefCounted, cells: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var left: Dictionary = cells.duplicate()
	for from: int in cells:
		if not left.erase(from):
			continue
		var found: Dictionary = {from: true}
		var box := Rect2i(plan.place(from), Vector2i.ONE)
		var queue: Array[int] = [from]
		while not queue.is_empty():
			for next: int in plan.beside(queue.pop_back()):
				if left.erase(next):
					found[next] = true
					box = box.merge(Rect2i(plan.place(next), Vector2i.ONE))
					queue.append(next)
		out.append({"cells": found, "box": box})
	return out
