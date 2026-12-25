extends RefCounted

## The one picture a map's meshes are cut from: a square for every metatile drawn
## some way, handed out as it is asked for. Places in it are in pixels until the
## map is whole and its size is known.

const Tiles: GDScript = preload("tiles.gd")

const SIDE: int = Tiles.SIDE
const COLUMNS: int = 64
## What keeps an edge from reading the square beside it.
const INSET: float = 0.02
const SEEN_MOST: int = 4096

var texture: ImageTexture = null

var _image: Image = null
var _slots: Dictionary = {}
## `{[square's key, state of its art]: its picture}`, for art that moves comes round again.
var _seen: Dictionary = {}
## The squares whose art moved that are not drawn again yet.
var _waiting: Dictionary = {}


func _init() -> void:
	_image = Image.create_empty(COLUMNS * SIDE, SIDE, false, Image.FORMAT_RGBA8)


func has(key: Variant) -> bool:
	return _slots.has(key)


## The corner of [param key]'s square, drawn by [param words] the first time.
func slot(key: Variant, words: Callable) -> Vector2i:
	if not _slots.has(key):
		_slots[key] = _slots.size()
		write(key, words.call())
	return _corner(_slots[key])


func write(key: Variant, words: PackedInt32Array) -> void:
	var at: Vector2i = _corner(_slots[key])
	if at.y + SIDE > _image.get_height():
		_image.crop(_image.get_width(), _image.get_height() * 2)
	paint(key, _picture(words))


static func _picture(words: PackedInt32Array) -> Image:
	return Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, words.to_byte_array())


@warning_ignore("integer_division")
static func _corner(number: int) -> Vector2i:
	return Vector2i(number % COLUMNS, number / COLUMNS) * SIDE


static func cut(corner: Vector2i, part: Rect2) -> Rect2:
	return Rect2(Vector2(corner) + part.position, part.size).grow(-INSET)


func paint(key: Variant, shown: Image) -> void:
	_image.blit_rect(shown, Rect2i(0, 0, SIDE, SIDE), _corner(_slots[key]))


## Draws again every square that shows one of [param ids], a square's key being
## its metatile, or its metatile and the ground put under it. What was never seen
## as it is now is made for [param budget] microseconds and goes on at the next call.
func redraw(ids: Dictionary, tiles: RefCounted, art: Gen3WorldArt, budget: int) -> bool:
	tiles.forget(ids, art)
	if not ids.is_empty():
		_await(ids)
	var end: int = Time.get_ticks_usec() + budget
	var drawn: bool = false
	for key: Variant in _waiting.keys():
		var state: Array = [key, tiles.state(key), 0] if key is int else [key, tiles.state(key.x), tiles.state(key.y)]
		if _seen.has(state) or Time.get_ticks_usec() < end:
			paint(key, _in_state(state, tiles))
			_waiting.erase(key)
			drawn = true
	return drawn


func _await(ids: Dictionary) -> void:
	for key: Variant in _slots:
		if key is int and ids.has(key) or key is Vector2i and (ids.has(key.x) or ids.has(key.y)):
			_waiting[key] = true


func _in_state(state: Array, tiles: RefCounted) -> Image:
	if not _seen.has(state):
		if _seen.size() >= SEEN_MOST:
			_seen.clear()
		var key: Variant = state[0]
		_seen[state] = _picture(tiles.look(key).full if key is int else tiles.cleared(tiles.look(key.x), key.y))
	return _seen[state]


## The picture as it is now, and what turns its pixels into places on it.
func finish() -> Transform2D:
	texture = ImageTexture.create_from_image(_image)
	return Transform2D(0.0, Vector2.ONE / Vector2(_image.get_size()), 0.0, Vector2.ZERO)


func refresh() -> void:
	texture.update(_image)
