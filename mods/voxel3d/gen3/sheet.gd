extends RefCounted

## The one picture a map's meshes are cut from: a square for every metatile drawn
## some way, handed out as it is asked for. Places in it are in pixels until the
## map is whole and its size is known.

const Tiles: GDScript = preload("tiles.gd")

const SIDE: int = Tiles.SIDE
const COLUMNS: int = 64
## What keeps an edge from reading the square beside it.
const INSET: float = 0.02

var texture: ImageTexture = null

var _image: Image = null
var _slots: Dictionary = {}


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
	var drawn := Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, words.to_byte_array())
	_image.blit_rect(drawn, Rect2i(0, 0, SIDE, SIDE), at)


@warning_ignore("integer_division")
static func _corner(number: int) -> Vector2i:
	return Vector2i(number % COLUMNS, number / COLUMNS) * SIDE


static func cut(corner: Vector2i, part: Rect2) -> Rect2:
	return Rect2(Vector2(corner) + part.position, part.size).grow(-INSET)


func paint(key: Variant, shown: Image) -> void:
	_image.blit_rect(shown, Rect2i(0, 0, SIDE, SIDE), _corner(_slots[key]))


## Draws again every square that shows one of [param ids], a square's key being
## its metatile, or its metatile and the ground put under it.
func redraw(ids: Dictionary, tiles: RefCounted, art: Gen3WorldArt) -> bool:
	var drawn: bool = false
	tiles.forget(ids, art)
	for key: Variant in _slots:
		if key is int and ids.has(key):
			write(key, tiles.look(key).full)
			drawn = true
		elif key is Vector2i and (ids.has(key.x) or ids.has(key.y)):
			write(key, tiles.cleared(tiles.look(key.x), key.y))
			drawn = true
	return drawn


## The picture as it is now, and what turns its pixels into places on it.
func finish() -> Transform2D:
	texture = ImageTexture.create_from_image(_image)
	return Transform2D(0.0, Vector2.ONE / Vector2(_image.get_size()), 0.0, Vector2.ZERO)


func refresh() -> void:
	texture.update(_image)
