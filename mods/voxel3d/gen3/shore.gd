extends RefCounted

## How far each piece of water is from its bank, for the foam and the shallows.

const Plan: GDScript = preload("plan.gd")

const CELL: float = 16.0
const SPAN: int = 8
## The water shader counts its reaches in Game Boy tiles, two to a cell.
const TILES: int = 2
const FOAM_WHITE: float = 0.6


static func lap(water: ShaderMaterial, plan: RefCounted) -> void:
	var size: Vector2i = plan.size * TILES
	var field := PackedByteArray()
	field.resize(size.x * size.y)
	var queue := PackedInt32Array()
	for at: int in field.size():
		@warning_ignore("integer_division")
		var cell: int = at / size.x / TILES * plan.size.x + at % size.x / TILES
		field[at] = SPAN if plan.kinds[cell] == Plan.WATER else 0
		if field[at] == 0:
			queue.append(at)
	_reach(field, queue, size.x)
	for at: int in field.size():
		field[at] = field[at] * 255 / SPAN
	var drawn := Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, field)
	water.set_shader_parameter("bank_field", ImageTexture.create_from_image(drawn))
	water.set_shader_parameter("bank_world", Vector2(plan.size) * CELL)
	water.set_shader_parameter("bank_origin", Vector2.ONE * Plan.RIM * CELL)
	water.set_shader_parameter("bank_span", float(SPAN))
	water.set_shader_parameter("bank_ready", 1.0)
	_tint(water, plan)


## The commonest water of a map colours its shallows, its deeps and its foam.
static func _tint(water: ShaderMaterial, plan: RefCounted) -> void:
	var counts: Dictionary = {}
	for at: int in plan.kinds.size():
		if plan.is_wet(at):
			counts[plan.ids[at]] = int(counts.get(plan.ids[at], 0)) + 1
	if counts.is_empty():
		return
	var ranked: Array = counts.keys()
	ranked.sort_custom(func(one: int, other: int) -> bool: return counts[one] > counts[other])
	var worn: PackedColorArray = plan.tiles.waters(ranked[0])
	water.set_shader_parameter("foam_color", worn[0].lerp(Color.WHITE, FOAM_WHITE))
	water.set_shader_parameter("shallow_color", worn[0])
	water.set_shader_parameter("deep_color", worn[1])


static func _reach(field: PackedByteArray, queue: PackedInt32Array, wide: int) -> void:
	var head: int = 0
	while head < queue.size():
		var at: int = queue[head]
		head += 1
		var next: int = field[at] + 1
		for step: int in [-1, 1, -wide, wide]:
			var to: int = at + step
			if to >= 0 and to < field.size() and field[to] > next and (absi(step) > 1 or to / wide == at / wide):
				field[to] = next
				queue.append(to)
