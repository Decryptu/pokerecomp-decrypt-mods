extends RefCounted

## Several metatiles put together as one picture, and which of its pixels are the
## thing drawn there.

const Tiles: GDScript = preload("tiles.gd")

const SIDE: int = Tiles.SIDE

var span := Vector2i.ZERO
var words := PackedInt32Array()
var mask := PackedByteArray()


## [param looks] are rows of metatiles from the top.
func _init(looks: Array) -> void:
	span = Vector2i((looks[0] as Array).size(), looks.size()) * SIDE
	words.resize(span.x * span.y)
	mask.resize(span.x * span.y)
	for at: int in words.size():
		@warning_ignore("integer_division")
		var pixel := Vector2i(at % span.x, at / span.x)
		var look: RefCounted = looks[pixel.y / SIDE][pixel.x / SIDE]
		var from: int = pixel.y % SIDE * SIDE + pixel.x % SIDE
		words[at] = look.drawn[from]
		mask[at] = look.thing[from]


## Cuts the thing out again as all that no ground reaches from the picture's
## edges, [param is_ground] telling its colours.
func cut_from(is_ground: Callable) -> void:
	mask.fill(1)
	var queue := PackedInt32Array()
	for at: int in words.size():
		@warning_ignore("integer_division")
		if beside(at).size() < 4 and is_ground.call(words[at]):
			mask[at] = 0
			queue.append(at)
	var head: int = 0
	while head < queue.size():
		for next: int in beside(queue[head]):
			if mask[next] == 1 and is_ground.call(words[next]):
				mask[next] = 0
				queue.append(next)
		head += 1


func beside(at: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	if at % span.x > 0:
		out.append(at - 1)
	if at % span.x < span.x - 1:
		out.append(at + 1)
	if at >= span.x:
		out.append(at - span.x)
	if at + span.x < words.size():
		out.append(at + span.x)
	return out
