extends RefCounted

## Which metatiles are cliffs and trees, by the colours they are drawn in: a
## tileset's pins name a sample of its rock and draw each of its trees whole.

const Plan: GDScript = preload("plan.gd")
const Drawing: GDScript = preload("drawing.gd")

const SIDE: int = 16
const AREA: int = SIDE * SIDE
const HALF: int = 8
const SHARE_LEAST: float = 0.25
const SHARE_ENOUGH: float = 0.42
const OTHERS_SHARE: float = 0.4
const OTHERS_MOST: int = 64
## A face is dark all the way across, and a cliff's top and its sides are not.
const FACE_DARK: float = 0.53
const FACE_LEAN: float = 0.17
const BARK_ROWS := Vector2i(6, 14)
const BARK_LEAST: int = 6
const BARK_ASIDE: float = 3.0
const MIRROR_LEAST: float = 0.68

var _tiles: RefCounted = null
## `{word: how dark, 0 to 1}` for each rock, and `{word: true}` for each tree.
var _rocks: Array[Dictionary] = []
var _trees: Array[Dictionary] = []
var _kinds: Dictionary = {}
## `{id: tree}` where the next tree hides a trunk.
var _feet: Dictionary = {}
var _slims: Dictionary = {}


func _init(tiles: RefCounted, pins: RefCounted) -> void:
	_tiles = tiles
	for ids: Array[int] in pins.cliffs:
		_rocks.append(_ramp(ids))
	for tree: Dictionary in pins.trees:
		_trees.append(_palette(tree))
		for id: int in pins.numbers(tree.get("feet", "")):
			_feet[id] = _trees[-1]


func _ramp(ids: Array[int]) -> Dictionary:
	var worn: Dictionary = {}
	for id: int in ids:
		for word: int in _tiles.look(id).drawn:
			worn[word] = true
	var order: Array = worn.keys()
	order.sort_custom(func(one: int, other: int) -> bool: return _tiles.light(one) > _tiles.light(other))
	var out: Dictionary = {}
	for at: int in order.size():
		out[order[at]] = float(at) / maxf(order.size() - 1.0, 1.0)
	return out


## A tree's drawing, what is drawn of it, and its bark: the colours between the
## last of its leaves and its foot that no leaf is.
func _palette(tree: Dictionary) -> Dictionary:
	var drawing: RefCounted = Drawing.new((tree["art"] as Array).map(
		func(row: Array) -> Array: return row.map(_tiles.look)
	))
	drawing.cut_from(_tiles.ground_colors(tree.get("on", -1)))
	var leaves: Dictionary = {}
	var bark: Dictionary = {}
	for at: int in (tree["rows"].y + 1) * drawing.span.x:
		if drawing.mask[at] == 1:
			if at < (tree["rows"].x + 1) * drawing.span.x:
				leaves[drawing.words[at]] = true
			elif not leaves.has(drawing.words[at]):
				bark[drawing.words[at]] = true
	return {
		"drawing": drawing, "rows": tree["rows"], "worn": leaves.merged(bark), "bark": bark,
		"cells": drawing.span / SIDE, "feet": tree.get("feet", ""),
	}


## The plan's kind for a metatile no one walks on, or -1.
func kind_of(id: int) -> int:
	if _rocks.is_empty() and _trees.is_empty():
		return -1
	if not _kinds.has(id):
		_kinds[id] = _read(id)
	return _kinds[id]


func _read(id: int) -> int:
	var look: RefCounted = _tiles.look(id)
	var worn: Array = _trees.filter(_is_drawn.bind(look)).map(func(tree: Dictionary) -> Dictionary: return tree["worn"])
	var rock: int = _rock_of(look.base)
	if not worn.is_empty() and (rock < 0 or _outdoes(look.drawn, worn, 1) and _outdoes(look.base, worn, 0)):
		return Plan.TREE
	return rock if rock >= 0 else _rock_of(look.drawn)


func _is_drawn(tree: Dictionary, look: RefCounted) -> bool:
	return _wears(look.drawn, tree["worn"]) and _others(look.base, tree["worn"]) < OTHERS_MOST


## Whether a drawing is [param by] pixels more a tree's than any rock's.
func _outdoes(words: PackedInt32Array, worn: Array, by: int) -> bool:
	return _most_own(words, worn) >= _most_own(words, _rocks) + by


## How much of a drawing is in the colours of one of these that no ground has.
func _most_own(words: PackedInt32Array, palettes: Array) -> int:
	var out: int = 0
	for colors: Dictionary in palettes:
		out = maxi(out, Array(words).filter(func(word: int) -> bool: return colors.has(word) and not _tiles.is_ground_color(word)).size())
	return out


func _rock_of(words: PackedInt32Array) -> int:
	for rock: Dictionary in _rocks:
		if _wears(words, rock):
			return Plan.FACE if _is_face(words, rock) else Plan.EDGE
	return -1


## Whether a drawing is of these colours, but for the ground and the water by it.
func _wears(words: PackedInt32Array, colors: Dictionary) -> bool:
	var worn: int = 0
	for word: int in words:
		worn += 1 if colors.has(word) else 0
	return worn >= AREA * SHARE_ENOUGH or worn >= AREA * SHARE_LEAST and _others(words, colors) <= worn * OTHERS_SHARE


func _others(words: PackedInt32Array, colors: Dictionary) -> int:
	var out: int = 0
	for word: int in words:
		out += 1 if word != 0 and not colors.has(word) and not _tiles.is_ground_color(word) else 0
	return out


static func _is_face(words: PackedInt32Array, rock: Dictionary) -> bool:
	var summed: Array[float] = [0.0, 0.0]
	var held: Array[int] = [0, 0]
	for at: int in AREA:
		if rock.has(words[at]):
			var half: int = 0 if at % SIDE < HALF else 1
			summed[half] += rock[words[at]]
			held[half] += 1
	var dark: float = (summed[0] + summed[1]) / (held[0] + held[1])
	var lean: float = summed[0] / maxi(held[0], 1) - summed[1] / maxi(held[1], 1)
	return dark >= FACE_DARK and absf(lean) <= FACE_LEAN


## The tree more than a cell wide whose trunk's foot a metatile holds, or none.
## It is stood from its leftmost cell.
func broad_on(id: int) -> Dictionary:
	if _feet.has(id):
		return _feet[id]
	var words: PackedInt32Array = _tiles.look(id).drawn
	for tree: Dictionary in _trees:
		if tree["cells"].x > 1 and tree["feet"] == "" and _is_rooted(words, tree["bark"]):
			return tree
	return {}


static func _is_rooted(words: PackedInt32Array, bark: Dictionary) -> bool:
	var held: int = 0
	var summed: float = 0.0
	for at: int in range(BARK_ROWS.x * SIDE, BARK_ROWS.y * SIDE):
		if bark.has(words[at]):
			held += 1
			summed += at % SIDE + 0.5
	return held >= BARK_LEAST and absf(summed / held - (SIDE - BARK_ASIDE)) <= BARK_ASIDE


## The tree one cell wide that a metatile holds some of, or none. It is drawn the
## same from either side.
func slim_on(id: int) -> Dictionary:
	if not _slims.has(id):
		_slims[id] = {}
		var words: PackedInt32Array = _tiles.look(id).drawn
		for tree: Dictionary in _trees:
			if tree["cells"].x == 1 and _is_mirrored(words) and _wears(words, tree["worn"]):
				_slims[id] = tree
				break
	return _slims[id]


static func _is_mirrored(words: PackedInt32Array) -> bool:
	var same: int = 0
	for at: int in AREA:
		@warning_ignore("integer_division")
		same += 1 if words[at] == words[at / SIDE * SIDE + SIDE - 1 - at % SIDE] else 0
	return same >= AREA * MIRROR_LEAST
