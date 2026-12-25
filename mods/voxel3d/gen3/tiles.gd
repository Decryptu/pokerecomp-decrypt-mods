extends RefCounted

## One tileset pair's metatiles as pixels, and which of them are the thing drawn
## on the ground. Colours are RGBA words, 0 where clear.

const SIDE: int = 16
const AREA: int = SIDE * SIDE
const COVERED: int = 1
const PLAIN: int = 0

const LEAF_HUES := Vector2(0.17, 0.36)
const GROUND_HUES := Vector2(0.37, 0.5)
const WATER_HUES := Vector2(0.52, 0.72)
const HUE_REACH: float = 0.05
const PALE: float = 0.25
const MATCH_LEAST: float = 0.4
const DARK: float = 0.15
const SHORE_LEAST: int = 24
const UNDER_LEAST: int = 12
const ROUND_WIDE: int = 9
const FOAM_BLUE: int = 8
const HALF: int = 8
const STRIPE_LEAST: int = 11
const STRIPES_LEAST: int = 12
const TURNS_LEAST: int = 4

class Look extends RefCounted:
	var base := PackedInt32Array()
	var over := PackedInt32Array()
	var full := PackedInt32Array()
	## The whole drawing and its thing, also where the ground under it is shown bare.
	var drawn := PackedInt32Array()
	var thing := PackedByteArray()
	## 1 where a pixel is the thing and not the ground it stands on.
	var mask := PackedByteArray()
	var cover: int = 0
	var leaves: int = 0
	var wet: int = 0
	var hung: int = 0
	## Nothing but darkness.
	var blank: bool = false

## The pixels beside each pixel of a metatile.
static var _beside: Array[PackedInt32Array] = []

var _art: Gen3WorldArt = null
var _looks: Dictionary = {}
var _blank := PackedInt32Array()
var _kinds: Dictionary = {}
var _ground: Array[PackedInt32Array] = []
var _ground_ids: Array[int] = []
## `{word: true}` of each ground, and the colour the most of it is.
var _worn: Array[Dictionary] = []
var _lawns := PackedInt32Array()
var _tones: Dictionary = {}
var _grounds: Dictionary = {}
var _hues := PackedFloat32Array()
var _bared: Dictionary = {}
var _unders: Dictionary = {}
var _rounds: Dictionary = {}
var _dry: Dictionary = {}
var _wet_hues: Dictionary = {}
var _dry_floor: bool = false
var _waters: Dictionary = {}
var _wets: Dictionary = {}
var _dotted: Dictionary = {}
var _striped: Dictionary = {}
var _states: Dictionary = {}
var _hangs: Dictionary = {}
var _joined: Dictionary = {}
var _whole: Dictionary = {}


func _init(art: Gen3WorldArt) -> void:
	_art = art
	_blank.resize(AREA)
	if _beside.is_empty():
		_set_beside()


func set_whole(ids: Dictionary) -> void:
	_whole = ids


## The plain grounds of a map, which its things are told apart from.
func set_ground(ids: Array[int]) -> void:
	_looks.clear()
	_ground_ids = ids
	_ground.clear()
	_worn.clear()
	_lawns.clear()
	_tones.clear()
	_grounds.clear()
	_hues.clear()
	for id: int in ids:
		var words: PackedInt32Array = _base_of(id, _art.layers(id))
		_ground.append(words)
		_lawns.append(_most_worn(words))
		_worn.append({})
		var hue: float = 0.0
		for word: int in words:
			_worn[-1][word] = true
			_tones[word] = true
			hue += color(word).h
		_hues.append(hue / AREA)


## Shows [param id] without what hangs over it, which stands there as a model.
func bare(id: int) -> void:
	if not _bared.has(id):
		_bared[id] = true
		_looks.erase(id)


func is_bare(id: int) -> bool:
	return _bared.has(id)


## Reads [param ids] again when next asked, from [param art] as it is then.
func forget(ids: Dictionary, art: Gen3WorldArt) -> void:
	_art = art
	for id: int in ids:
		_looks.erase(id)
		_states.erase(id)


## What tells a metatile's art as it is now from what it was.
func state(id: int) -> int:
	if not _states.has(id):
		_states[id] = hash(_art.layers(id).map(func(layer: Variant) -> Variant: return layer.get_data() if layer != null else null))
	return _states[id]


func is_ground(id: int) -> bool:
	return id in _ground_ids


func first_ground() -> int:
	return _ground_ids[0]


## The plain ground drawn round a metatile's thing, or -1 where none shows.
func ground_under(id: int) -> int:
	if not _unders.has(id):
		_unders[id] = _match_ground(look(id))
	return _unders[id]


func _match_ground(shown: Look) -> int:
	var best: int = -1
	var most: int = UNDER_LEAST
	for at: int in _ground.size():
		var same: int = 0
		for pixel: int in AREA:
			if shown.thing[pixel] == 0 and _worn[at].has(shown.drawn[pixel]):
				same += 2 if _ground[at][pixel] == shown.drawn[pixel] else 1
		if same > most:
			most = same
			best = _ground_ids[at]
	return best


func look(id: int) -> Look:
	if not _looks.has(id):
		_looks[id] = _read(id)
	return _looks[id]


func _read(id: int) -> Look:
	var out := Look.new()
	var layers: Array = _art.layers(id)
	out.base = _base_of(id, layers)
	out.over = _over_of(id, layers)
	out.drawn = merged(out.base, out.over)
	out.thing = _filled(id, _object_mask(out.drawn))
	out.full = out.base if _bared.has(id) else out.drawn
	out.mask = _filled(id, _object_mask(out.base)) if _bared.has(id) else out.thing
	for at: int in AREA:
		out.hung += 1 if out.over[at] != 0 and not _bared.has(id) else 0
		if out.mask[at] == 0:
			continue
		out.cover += 1
		out.leaves += 1 if kind_of(out.full[at]) == &"leaf" else 0
		out.wet += 1 if is_water(out.full[at]) else 0
	out.blank = out.full.count(out.full[0]) == AREA and color(out.full[0]).v < DARK
	return out


func _base_of(id: int, layers: Array) -> PackedInt32Array:
	if _art.grid.layer_type_of(id) == PLAIN:
		return _words(layers[1])
	var under: PackedInt32Array = _words(layers[0])
	return merged(under, _words(layers[1])) if _art.grid.layer_type_of(id) == COVERED else under


func _over_of(id: int, layers: Array) -> PackedInt32Array:
	return _blank if _art.grid.layer_type_of(id) == COVERED else _words(layers[2])


## Whether a metatile draws over whoever stands on it.
func is_hung(id: int) -> bool:
	if not _hangs.has(id):
		_hangs[id] = _over_of(id, _art.layers(id)) != _blank
	return _hangs[id]


func _words(image: Variant) -> PackedInt32Array:
	return _blank if image == null else (image as Image).get_data().to_int32_array()


func merged(under: PackedInt32Array, above: PackedInt32Array) -> PackedInt32Array:
	if above == _blank:
		return under
	var out: PackedInt32Array = under.duplicate()
	for at: int in AREA:
		if above[at] != 0:
			out[at] = above[at]
	return out


static func color(word: int) -> Color:
	return Color8(word & 0xFF, word >> 8 & 0xFF, word >> 16 & 0xFF)


static func light(word: int) -> float:
	return (0.299 * (word & 0xFF) + 0.587 * (word >> 8 & 0xFF) + 0.114 * (word >> 16 & 0xFF)) / 255.0


func kind_of(word: int) -> StringName:
	if not _kinds.has(word):
		_kinds[word] = _kind(color(word))
	return _kinds[word]


static func _kind(shown: Color) -> StringName:
	if shown.s < PALE:
		return &"stone"
	if shown.h >= LEAF_HUES.x and shown.h < LEAF_HUES.y:
		return &"leaf"
	if shown.h >= WATER_HUES.x and shown.h < WATER_HUES.y:
		return &"water"
	return &"grass" if shown.h >= GROUND_HUES.x and shown.h < GROUND_HUES.y else &"earth"


## Whether a pixel wears a ground's colour: one of its own, or for grass, which is
## shaded round whatever stands on it, any of its hue.
func _grounded(word: int) -> bool:
	if not _grounds.has(word):
		_grounds[word] = _is_grounded(word)
	return _grounds[word]


func _is_grounded(word: int) -> bool:
	if _tones.has(word):
		return true
	if kind_of(word) != &"grass":
		return false
	var hue: float = color(word).h
	for ground: float in _hues:
		if absf(ground - hue) < HUE_REACH:
			return true
	return false


## Tells the colours of the ground a drawing stands on, metatile [param id] or
## else grass of any shade.
func ground_colors(id: int) -> Callable:
	if id < 0:
		return func(word: int) -> bool: return _grounded(word) or kind_of(word) == &"grass"
	var worn: PackedInt32Array = look(id).drawn
	return func(word: int) -> bool: return worn.has(word)


func ground_ids() -> Array[int]:
	return _ground_ids


## Whether a metatile is drawn as steps are: each row of one colour, and the
## colour changing from row to row.
func is_striped(id: int) -> bool:
	if not _striped.has(id):
		var layers: Array = _art.layers(id)
		_striped[id] = _reads_striped(merged(_base_of(id, layers), _over_of(id, layers)))
	return _striped[id]


static func _reads_striped(words: PackedInt32Array) -> bool:
	var even: int = 0
	var turns: int = 0
	var last: int = 0
	for down: int in SIDE:
		var row: Array = Array(words.slice(down * SIDE, (down + 1) * SIDE))
		var most: int = row[HALF]
		if row.count(most) >= STRIPE_LEAST:
			turns += 1 if even > 0 and most != last else 0
			even += 1
			last = most
	return even >= STRIPES_LEAST and turns >= TURNS_LEAST


func is_ground_color(word: int) -> bool:
	return _grounded(word) or is_water(word)


## The ground reaches in from a metatile's edges, so a window in a ground's own
## colour stays part of its wall.
func _filled(id: int, mask: PackedByteArray) -> PackedByteArray:
	if _whole.has(id):
		mask.fill(1)
	return mask


func _object_mask(words: PackedInt32Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(AREA)
	out.fill(1)
	var open := PackedByteArray()
	open.resize(AREA)
	for at: int in AREA:
		open[at] = 1 if _grounded(words[at]) else 0
	for x: int in SIDE:
		for at: int in [x, AREA - SIDE + x, x * SIDE, x * SIDE + SIDE - 1]:
			if open[at] == 1 and out[at] == 1:
				_flood(open, out, at, words)
	return out


func _flood(open: PackedByteArray, out: PackedByteArray, from: int, words: PackedInt32Array) -> void:
	var found := PackedInt32Array([from])
	out[from] = 0
	var head: int = 0
	while head < found.size():
		var at: int = found[head]
		head += 1
		for next: int in _beside[at]:
			if open[next] == 1 and out[next] == 1:
				out[next] = 0
				found.append(next)
	if _likeness(found, words) < MATCH_LEAST:
		for at: int in found:
			out[at] = 1
			open[at] = 0


static func _set_beside() -> void:
	for at: int in AREA:
		var out := PackedInt32Array()
		if at >= SIDE:
			out.append(at - SIDE)
		if at < AREA - SIDE:
			out.append(at + SIDE)
		if at % SIDE > 0:
			out.append(at - 1)
		if at % SIDE < SIDE - 1:
			out.append(at + 1)
		_beside.append(out)


## How much of a patch is a ground's pattern in its own place, and not a wall
## that only shares its colours.
func _likeness(found: PackedInt32Array, words: PackedInt32Array) -> float:
	var best: float = 0.0
	for ground: PackedInt32Array in _ground:
		var same: int = 0
		for at: int in found:
			same += 1 if ground[at] == words[at] or kind_of(words[at]) == &"grass" else 0
		best = maxf(best, float(same) / found.size())
	return best


## The ground under a thing, the thing's own pixels filled from the plain
## ground [param id].
func cleared(shown: Look, id: int) -> PackedInt32Array:
	var fill: PackedInt32Array = look(id).base
	var out: PackedInt32Array = shown.base.duplicate()
	for at: int in AREA:
		if shown.mask[at] == 1 or out[at] == 0:
			out[at] = fill[at]
	return out


## Whether a metatile's thing is round, a boulder and not a box or a fence: it
## widens and then narrows, with no gaps.
func is_round(id: int) -> bool:
	if not _rounds.has(id):
		_rounds[id] = _reads_round(look(id).mask)
	return _rounds[id]


static func _reads_round(mask: PackedByteArray) -> bool:
	var widths := PackedInt32Array()
	for row: int in SIDE:
		var worn: PackedByteArray = mask.slice(row * SIDE, (row + 1) * SIDE)
		var wide: int = worn.rfind(1) + 1 - maxi(worn.find(1), 0)
		if worn.count(1) + 1 < wide:
			return false
		if wide > 0:
			widths.append(wide)
	var widest: int = Array(widths).max() if not widths.is_empty() else 0
	if widest < ROUND_WIDE or widths.size() < ROUND_WIDE or widths[0] * 4 > widest * 3:
		return false
	var full: int = Array(widths).filter(func(wide: int) -> bool: return wide >= widest - 1).size()
	return full * 2 <= widths.size() + 1 and _swells(widths, widths.find(widest))


static func _swells(widths: PackedInt32Array, middle: int) -> bool:
	for at: int in range(1, widths.size()):
		var step: int = widths[at] - widths[at - 1]
		if (step if at > middle else -step) > 1:
			return false
	return true


## 1 where a grass metatile draws its tuft: all but the ground that reaches in
## from its edges, in the one colour the ground is most of.
func blade_mask(id: int) -> PackedByteArray:
	var words: PackedInt32Array = look(id).full
	var plain: int = _lawn_of(words)
	var out := PackedByteArray()
	out.resize(AREA)
	for at: int in AREA:
		out[at] = 0 if words[at] == plain else 1
	return out


## The colour of the ground a drawing is mostly on.
func _lawn_of(words: PackedInt32Array) -> int:
	var best: int = 0
	for worn: int in _lawns:
		if words.count(worn) > words.count(best):
			best = worn
	return best


static func _most_worn(words: PackedInt32Array) -> int:
	var best: int = words[0]
	for word: int in words:
		if words.count(word) > words.count(best):
			best = word
	return best


## 1 where a water metatile draws the ground beside the water.
func dry_mask(id: int) -> PackedByteArray:
	if not _dry.has(id):
		_dry[id] = _dry_of(id)
	return _dry[id]


func _dry_of(id: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(AREA)
	var dry: int = 0
	for at: int in AREA:
		out[at] = 0 if is_wet(look(id).full[at]) else 1
		dry += out[at]
	if dry < SHORE_LEAST:
		out.fill(0)
	return out


## The palest and the deepest of the water drawn by a metatile.
func waters(id: int) -> PackedColorArray:
	var wet: Array = Array(look(id).full).filter(is_water)
	if wet.is_empty():
		return PackedColorArray([Color.CORNFLOWER_BLUE, Color.ROYAL_BLUE])
	wet.sort_custom(func(one: int, other: int) -> bool: return light(one) > light(other))
	return PackedColorArray([color(wet[0]), color(wet[-1])])


## Water is of these metatiles' hue, all of them being drawn in nothing else.
func set_waters(ids: Array[int], dry: bool) -> void:
	_dry_floor = dry
	_waters.clear()
	_wets.clear()
	for id: int in ids:
		for word: int in look(id).drawn:
			_wet_hues[color(word).h] = true


func is_water(word: int) -> bool:
	if not _waters.has(word):
		_waters[word] = kind_of(word) == &"water" and not _dry_floor and (_wet_hues.is_empty() or _wet_hues.keys().any(
			func(hue: float) -> bool: return absf(hue - color(word).h) < HUE_REACH * 0.5
		))
	return _waters[word]


## Whether what is drawn in [param one] goes on into [param other], east or south of it.
func is_joined(one: int, other: int, is_east: bool) -> bool:
	var pair := Vector3i(one, other, 1 if is_east else 0)
	if not _joined.has(pair):
		_joined[pair] = _is_joined(look(one).drawn, look(other).drawn, is_east)
	return _joined[pair]


func _is_joined(one: PackedInt32Array, other: PackedInt32Array, is_east: bool) -> bool:
	var along: int = SIDE if is_east else 1
	var across: int = SIDE - 1 if is_east else AREA - SIDE
	return range(SIDE).any(func(pixel: int) -> bool:
		return not is_ground_color(one[pixel * along + across]) and not is_ground_color(other[pixel * along]))


## Whether a metatile of water has more drawn in it.
func is_dotted(id: int) -> bool:
	if not _dotted.has(id):
		_dotted[id] = AREA - Array(look(id).drawn).filter(is_water).size() >= SHORE_LEAST
	return _dotted[id]


## Water, or its foam.
func is_wet(word: int) -> bool:
	if not _wets.has(word):
		_wets[word] = is_water(word) or kind_of(word) == &"stone" and (word >> 16 & 0xFF) > (word & 0xFF) + FOAM_BLUE
	return _wets[word]
