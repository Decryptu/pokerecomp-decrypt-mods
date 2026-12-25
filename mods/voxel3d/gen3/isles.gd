extends RefCounted

## What stands in the water of a map: water no one swims in is water still, and
## what little it runs round is rocks.

const Tiles: GDScript = preload("tiles.gd")
const Drawing: GDScript = preload("drawing.gd")
const Models: GDScript = preload("models.gd")

const AFLOAT: int = 1
const WET_LEAST: float = 0.8
const ROCK_MOST: int = 3
const SHIP_WET: float = 0.6

var _plan: RefCounted = null
var _tiles: RefCounted = null
var _rocks: Dictionary = {}
## `{rows of metatiles: the one drawing of the rock they show}`.
var _drawings: Dictionary = {}


func _init(plan: RefCounted, boulders: Dictionary) -> void:
	_plan = plan
	_tiles = plan.tiles
	_rocks = boulders


## What sorts the cells of the plan that its boulders and islets take.
func steps() -> Array[Callable]:
	return [_flood, _sort_boulders, _sort_islets, _stand_all]


func _sort_boulders() -> void:
	for found: PackedInt32Array in _plan.gathered(func(at: int) -> bool: return _rocks.has(at)):
		if Array(found).any(_is_ashore):
			_mark(found, _plan.WATER)
		elif _plan.outside:
			_mark(found, _plan.TREE)
		else:
			_leave(found)


func _sort_islets() -> void:
	for found: PackedInt32Array in _plan.gathered(_is_islet, _plan.joins):
		if Array(found).all(_is_afloat) and Array(found).any(_is_ashore):
			_float(found)


func _stand_all() -> void:
	for at: int in _rocks:
		if not _goes_on(at, -1) and not _goes_on(at, _plan.size.x):
			_stand(at)


## A roof can be as blue as water, but touches none and is not on its level.
func _flood() -> void:
	var level: Dictionary = {}
	for at: int in _plan.ids.size():
		if _plan.elevations[at] == AFLOAT:
			level[_plan.ids[at]] = true
	for found: PackedInt32Array in _plan.gathered(_is_soaked):
		if Array(found).any(_is_ashore) or Array(found).any(_is_level.bind(level)):
			for at: int in found:
				_plan.kinds[at] = _plan.WATER


func _is_level(at: int, level: Dictionary) -> bool:
	return level.has(_plan.ids[at])


func _is_soaked(at: int) -> bool:
	return _plan.kinds[at] == _plan.THING and not _plan.pins.low.has(_plan.ids[at]) and _tiles.look(_plan.ids[at]).wet >= Tiles.AREA * WET_LEAST


func _mark(found: PackedInt32Array, kind: int) -> void:
	for at: int in found:
		_rocks[at] = true
		_plan.kinds[at] = kind


## What is too wide for a rock is a ship, or no more than a shade on the water.
func _float(found: PackedInt32Array) -> void:
	if _plan.box_of(found).size.x <= ROCK_MOST:
		_mark(found, _plan.WATER)
		return
	var wet: int = 0
	for at: int in found:
		wet += _tiles.look(_plan.ids[at]).wet
	for at: int in found:
		_plan.kinds[at] = _plan.THING if wet < found.size() * Tiles.AREA * SHIP_WET else _plan.WATER


func _leave(found: PackedInt32Array) -> void:
	for at: int in found:
		_rocks.erase(at)


func _is_islet(at: int) -> bool:
	return _plan.kinds[at] == _plan.THING or _plan.walls[at] == 1 and _is_dotted(at)


func _is_ashore(at: int) -> bool:
	return Array(_plan.beside(at)).any(_plan.is_wet)


func _is_afloat(at: int) -> bool:
	return Array(_plan.beside(at)).all(func(next: int) -> bool:
		return _plan.is_wet(next) or _plan.is_rock(next) or _is_islet(next))


## Whether a cell is water with something dry drawn in it.
func _is_dotted(at: int) -> bool:
	return _plan.is_wet(at) and _tiles.is_dotted(_plan.ids[at])


func _goes_on(at: int, step: int) -> bool:
	return _rocks.has(at) and _rocks.has(at + step) and _plan.joins(at, at + step)


## A rock from its lowest cell to the west, with what the cells over it show of it.
func _stand(at: int) -> void:
	var wide: int = _plan.size.x
	var cells := Vector2i.ONE
	while _goes_on(at + cells.x - 1, 1) and cells.x < ROCK_MOST:
		cells.x += 1
	while cells.y < ROCK_MOST and (_goes_on(at - cells.y * wide, wide) or cells.y == 1 and range(at - wide, at - wide + cells.x).all(_is_dotted)):
		cells.y += 1
	var ids: Array = range(cells.y - 1, -1, -1).map(func(up: int) -> PackedInt32Array:
		return _plan.ids.slice(at - up * wide, at - up * wide + cells.x))
	if not _drawings.has(ids):
		_drawings[ids] = _draw(ids)
	_plan.trees[at] = {"drawing": _drawings[ids], "rows": Models.NO_TRUNK, "cells": cells}


func _draw(ids: Array) -> RefCounted:
	var out: RefCounted = Drawing.new(ids.map(func(row: PackedInt32Array) -> Array: return Array(row).map(_tiles.look)))
	out.cut_from(_tiles.is_ground_color)
	return out
