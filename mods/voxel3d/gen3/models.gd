extends RefCounted

## The round things of a map, one crown for each drawing and a place for each
## time it is drawn.

const Crown: GDScript = preload("crown.gd")

const MOST: int = 256
const NO_TRUNK := Vector2i(-1, -1)

static var _made: Dictionary = {}

## `{key: {crown, places, phases, cells}}`
var placed: Dictionary = {}


## The crown a drawing shows. [param rows] are its last of leaves and last of
## trunk.
func crown(drawing: RefCounted, rows: Vector2i = NO_TRUNK) -> RefCounted:
	var key: int = hash([rows, drawing.span, drawing.words, drawing.mask])
	if not _made.has(key):
		if _made.size() >= MOST:
			_made.clear()
		_made[key] = Crown.new(drawing, rows.x, rows.y)
	return _made[key]


func stand(shape: RefCounted, at: Vector3, cells: Rect2i) -> void:
	if not placed.has(shape):
		placed[shape] = {
			"crown": shape, "places": [] as Array[Transform3D], "phases": PackedFloat32Array(),
			"cells": [] as Array[Rect2i],
		}
	placed[shape]["places"].append(Transform3D(Basis.IDENTITY, at))
	placed[shape]["phases"].append(fposmod(at.x * 0.0171 + at.z * 0.0293, 1.0))
	placed[shape]["cells"].append(cells)
