extends RefCounted

const Quads: GDScript = preload("quads.gd")

const VOXEL: float = 2.0
const ROCK_VOXEL: float = 1.0
const POT_STALK: float = 5.0
const LEAF_FLANK: float = 0.9
const DEPTH_MOST: int = 3
const DEPTH_SKY: float = 0.25
const ROW_WEIGHT: float = 0.5

const LEAF_NOISE: float = 0.22
const RAGGED_FULL: float = 6.0
const RAGGED_LEAST: float = 0.3
const ROCK_NOISE: float = 0.08
const ROOT_REACH: float = 1.6
const ROOT_RISE: float = 0.45

const CROWN_STRETCH: float = 1.3
const TRUNK_MIN: float = 0.5
const TRUNK_THICKNESS: float = 0.22
const TONE_SHARE: int = 8
const CROWN_LEAST: int = 4
const SPECK_RUN: int = 2
const LOBE_SHARE: float = 0.36

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _sways := PackedVector2Array()
var _uvs := PackedVector2Array()
var _sway_foot: float = 0.0
var _sway_span: float = 1.0
var _sway_still: bool = false
var _band := Color(0.5, 0.5, 0.5)
var _wrap := PackedColorArray()
var _row_depth: float = 0.0
var _voxel: float = VOXEL


class Measure extends RefCounted:
	var profile := PackedFloat32Array()
	var trunk_width: int = 6
	var trunk_height: int = 10
	var shrub: bool = false
	var potted: bool = false
	var pot := PackedFloat32Array()
	var pot_bands: PackedColorArray = PackedColorArray()
	var rock: bool = false
	var column: bool = false
	var stretch: float = 0.0
	var tones: PackedColorArray = PackedColorArray()
	var shades: PackedColorArray = PackedColorArray()
	var shares: PackedFloat32Array = PackedFloat32Array()
	var depths: PackedFloat32Array = PackedFloat32Array()
	var bark: PackedColorArray = PackedColorArray()
	var bands: PackedColorArray = PackedColorArray()
	var cap := Color(0.5, 0.5, 0.5)
	var lobes := PackedFloat32Array()
	var cap_rows: int = 0
	var side_bands: PackedColorArray = PackedColorArray()
	var wraps: Array = []

	func width() -> int:
		var widest: float = 0.0
		for radius: float in profile:
			widest = maxf(widest, radius)
		return int(widest * 2.0)

	func height() -> int:
		return profile.size() + trunk_height


class Rows:
	var width := PackedInt32Array()
	var first: int = -1
	var last: int = -1
	var widest: int = 0


static func _rows(mask: PackedByteArray, span: Vector2i) -> Rows:
	var out := Rows.new()
	out.width.resize(span.y)
	for py: int in span.y:
		var first: int = -1
		var last: int = -1
		for px: int in span.x:
			if mask[py * span.x + px] == 1:
				if first < 0:
					first = px
				last = px
		out.width[py] = 0 if first < 0 else last + 1 - first
		out.widest = maxi(out.widest, out.width[py])
		if out.width[py] > 0:
			if out.first < 0:
				out.first = py
			out.last = py
	return out


static func _crown_bottom(rows: Rows) -> int:
	var narrow: int = maxi(rows.widest / 2, 1)
	var at: int = rows.first
	for py: int in range(rows.first, rows.last + 1):
		if rows.width[py] == rows.widest:
			at = py
			break
	while at <= rows.last and rows.width[at] > narrow:
		at += 1
	return at


static func _crown_top(rows: Rows, crown_bottom: int) -> int:
	var at: int = rows.first
	while at < crown_bottom - 1 and rows.width[at] < CROWN_LEAST:
		at += 1
	return at


static func _trunk_bottom(rows: Rows, crown_bottom: int) -> int:
	var narrow: int = maxi(rows.widest / 2, 1)
	var at: int = crown_bottom
	while at <= rows.last and rows.width[at] > 0 and rows.width[at] <= narrow:
		at += 1
	return at


static func _pot_top(rows: Rows, crown_bottom: int) -> int:
	var thin: int = 0
	for py: int in range(crown_bottom, rows.last + 1):
		if rows.width[py] > 0 and (thin == 0 or rows.width[py] < thin):
			thin = rows.width[py]
	var at: int = crown_bottom
	while at <= rows.last and rows.width[at] <= thin:
		at += 1
	return at


## The trunk's colours less the ground's. The mask is grown by an outline the
## drawing does not own, so the row the trunk stands in reaches into grass, and
## grass is lighter than any leaf.
static func _wood(bark: PackedColorArray, tones: PackedColorArray) -> PackedColorArray:
	var lightest: float = 0.0
	for leaf: Color in tones:
		lightest = maxf(lightest, leaf.get_luminance())
	var out := PackedColorArray()
	for colour: Color in bark:
		if colour.get_luminance() <= lightest:
			out.append(colour)
	return out


static func _unshared(
	wood: PackedColorArray, tones: PackedColorArray
) -> PackedColorArray:
	var out := PackedColorArray()
	for colour: Color in wood:
		var claimed: bool = false
		for leaf: Color in tones:
			claimed = claimed or leaf.is_equal_approx(colour)
		if not claimed:
			out.append(colour)
	return out


static func _greenery(out: Measure) -> Measure:
	if out.tones.is_empty():
		out.tones = PackedColorArray([
			Color(0.35, 0.62, 0.28), Color(0.2, 0.42, 0.18)
		])
	if out.shades.is_empty():
		out.shades = out.tones
	if out.bark.is_empty():
		out.bark = PackedColorArray([Color(0.42, 0.28, 0.14)])
	return out


static func measure(
	mask: PackedByteArray, span: Vector2i, tiles: Array, across: Vector2i,
	atlas: RefCounted, measured_pot: bool = false
) -> Measure:
	var out := Measure.new()
	out.potted = measured_pot
	var rows: Rows = _rows(mask, span)
	if rows.first < 0:
		out.profile = PackedFloat32Array([6.0, 8.0, 8.0, 6.0])
		return _greenery(out)

	var crown_bottom: int = _crown_bottom(rows)
	var trunk_bottom: int = _trunk_bottom(rows, crown_bottom)
	var trunk: int = 0
	for py: int in range(crown_bottom, trunk_bottom):
		trunk = maxi(trunk, rows.width[py])
	for py: int in range(_crown_top(rows, crown_bottom), crown_bottom):
		out.profile.append(float(rows.width[py]) * 0.5)
	if out.profile.is_empty():
		out.profile.append(float(rows.widest) * 0.5)
	out.trunk_height = maxi(trunk_bottom - crown_bottom, 2)
	out.trunk_width = maxi(trunk, 3)

	var pot_top: int = crown_bottom
	if measured_pot:
		pot_top = _pot_top(rows, crown_bottom)
		out.trunk_height = maxi(pot_top - crown_bottom, 1)
		_measure_pot(out, rows, pot_top, mask, span, tiles, across, atlas)
	_measure_crown(out, rows, crown_bottom, mask, span, tiles, across, atlas)
	var bark_bottom: int = (pot_top - 1) if pot_top > crown_bottom else rows.last
	out.bark = _tones(
		mask, span, tiles, across, atlas, crown_bottom, bark_bottom
	)
	_measure_bark(out)
	return _greenery(out)


static func _measure_pot(
	out: Measure, rows: Rows, pot_top: int, mask: PackedByteArray,
	span: Vector2i, tiles: Array, across: Vector2i, atlas: RefCounted
) -> void:
	for py: int in range(pot_top, rows.last + 1):
		out.pot.append(float(rows.width[py]) * 0.5)
	if pot_top <= rows.last:
		out.pot_bands = _bands(mask, span, tiles, across, atlas, pot_top, rows.last)


static func _measure_crown(
	out: Measure, rows: Rows, crown_bottom: int, mask: PackedByteArray,
	span: Vector2i, tiles: Array, across: Vector2i, atlas: RefCounted
) -> void:
	var top: int = rows.first
	var end: int = crown_bottom - 1
	out.tones = _tones(mask, span, tiles, across, atlas, top, end)
	out.shades = _rungs(
		out.tones, _tones(mask, span, tiles, across, atlas, top, end, false)
	)
	out.shares = _shares(out.shades, _tally(
		mask, span, tiles, across, atlas, Vector2i(top, end), DARK_INSIDE
	))
	for py: int in range(top, end + 1):
		out.depths.append(_mean_rung(out.shades, _tally(
			mask, span, tiles, across, atlas, Vector2i(py, py), DARK_INSIDE
		)))
	out.bands = _bands(mask, span, tiles, across, atlas, top, end)
	out.cap = _cap(out.bands)
	out.cap_rows = _cap_rows(out.bands, out.cap)
	for at: int in range(out.cap_rows, out.bands.size()):
		out.side_bands.append(out.bands[at])
	if out.side_bands.is_empty():
		out.side_bands = out.bands
	out.wraps = _wraps(
		mask, span, tiles, across, atlas, top + out.cap_rows, end
	)
	out.lobes = _lobes(mask, span, top, end)


static func _lobes(
	mask: PackedByteArray, span: Vector2i, from_row: int, to_row: int
) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for py: int in range(maxi(from_row, 0), mini(to_row + 1, span.y)):
		var islands: Array = _islands(mask, span, py)
		out.append(0.0 if islands.size() < 2 else
			(float(islands[islands.size() - 1]) - float(islands[0])) * 0.5)
	return out


static func _islands(mask: PackedByteArray, span: Vector2i, py: int) -> Array:
	var out: Array = []
	var first: int = -1
	for px: int in span.x + 1:
		var solid: bool = px < span.x and mask[py * span.x + px] == 1
		if solid and first < 0:
			first = px
		elif not solid and first >= 0:
			if px - first >= SPECK_RUN:
				out.append(float(first + px - 1) * 0.5)
			first = -1
	return out


## The trunk prefers a colour of its own and keeps the shared ones where it has
## none: a light trunk under dark leaves is drawn in the one green both wear,
## and a shape whose every colour is a leaf's is not therefore made of leaves.
static func _measure_bark(out: Measure) -> void:
	var wood: PackedColorArray = _wood(out.bark, out.tones)
	var own: PackedColorArray = _unshared(wood, out.tones)
	if not own.is_empty():
		out.bark = own
	elif not wood.is_empty():
		out.bark = wood


const DARK_ALL: int = 0
const DARK_INSIDE: int = 1
const DARK_NONE: int = 2


static func _rungs(
	tones: PackedColorArray, shaded: PackedColorArray
) -> PackedColorArray:
	var kept: Array = []
	for colour: Color in tones:
		kept.append(colour)
	for colour: Color in shaded:
		var seen: bool = false
		for taken: Color in kept:
			seen = seen or taken.is_equal_approx(colour)
		if not seen:
			kept.append(colour)
	kept.sort_custom(func(a: Color, b: Color) -> bool:
		return _luminance(a) > _luminance(b))
	var out := PackedColorArray()
	for colour: Color in kept:
		out.append(colour)
	return out

static func _tones(
	mask: PackedByteArray, span: Vector2i, tiles: Array, across: Vector2i,
	atlas: RefCounted, from_row: int, to_row: int, drop_dark: bool = true
) -> PackedColorArray:
	var counts: Dictionary = _tally(
		mask, span, tiles, across, atlas, Vector2i(from_row, to_row),
		DARK_NONE if drop_dark else DARK_ALL
	)
	var total: int = 0
	for key: int in counts:
		total += int(counts[key])
	var ranked: Array = counts.keys()
	ranked.sort_custom(func(a: int, b: int) -> bool: return counts[a] > counts[b])
	var kept: Array = []
	for key: int in ranked:
		if int(counts[key]) * 100 < total * TONE_SHARE:
			break
		kept.append(Color.hex(key))
	if kept.is_empty() and not ranked.is_empty():
		kept.append(Color.hex(ranked[0]))
	kept.sort_custom(func(a: Color, b: Color) -> bool:
		return _luminance(a) > _luminance(b))
	var out := PackedColorArray()
	for colour: Color in kept:
		out.append(colour)
	return out


## The pixels of each colour the drawing wears between two rows, keyed by the
## colour. A silhouette's own line is no surface, so a share leaves it out.
static func _tally(
	mask: PackedByteArray, span: Vector2i, tiles: Array, across: Vector2i,
	atlas: RefCounted, rows: Vector2i, darks: int
) -> Dictionary:
	var counts: Dictionary = {}
	for py: int in range(maxi(rows.x, 0), mini(rows.y + 1, span.y)):
		for px: int in span.x:
			if mask[py * span.x + px] == 0:
				continue
			@warning_ignore("integer_division")
			var tile: int = tiles[(py / 8) * across.x + px / 8]
			var index: int = atlas.pixel(tile, px % 8, py % 8)
			if index < 0 or (darks != DARK_ALL and atlas.is_dark(tile, index, 1)
					and (darks == DARK_NONE or _on_line(mask, span, px, py))):
				continue
			var key: int = atlas.color_of(tile, index).to_rgba32()
			counts[key] = int(counts.get(key, 0)) + 1
	return counts


static func _on_line(mask: PackedByteArray, span: Vector2i, px: int, py: int) -> bool:
	if px == 0 or py == 0 or px == span.x - 1 or py == span.y - 1:
		return true
	var at: int = py * span.x + px
	return mask[at - 1] == 0 or mask[at + 1] == 0 \
		or mask[at - span.x] == 0 or mask[at + span.x] == 0


static func _mean_rung(shades: PackedColorArray, counts: Dictionary) -> float:
	var rungs: float = 0.0
	var held: float = 0.0
	for at: int in shades.size():
		var worn: float = float(counts.get(shades[at].to_rgba32(), 0))
		rungs += worn * float(at)
		held += worn
	return rungs / held if held > 0.0 else 0.0


## How much of the drawing is each shade or a lighter one, light to dark.
static func _shares(shades: PackedColorArray, counts: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var held: float = 0.0
	for shade: Color in shades:
		held += float(counts.get(shade.to_rgba32(), 0))
		out.append(held)
	for at: int in out.size():
		out[at] = out[at] / held if held > 0.0 else 1.0
	return out


static func _bands(
	mask: PackedByteArray, span: Vector2i, tiles: Array, across: Vector2i,
	atlas: RefCounted, from_row: int, to_row: int
) -> PackedColorArray:
	var out := PackedColorArray()
	var last := Color(0.5, 0.5, 0.5)
	var seen: bool = false
	for py: int in range(maxi(from_row, 0), mini(to_row + 1, span.y)):
		var counts: Dictionary = {}
		var colours: Dictionary = {}
		for px: int in span.x:
			if mask[py * span.x + px] == 0:
				continue
			@warning_ignore("integer_division")
			var tile: int = tiles[(py / 8) * across.x + px / 8]
			var index: int = atlas.pixel(tile, px % 8, py % 8)
			if index < 0 or atlas.is_dark(tile, index, 1):
				continue
			var colour: Color = atlas.color_of(tile, index)
			var key: int = colour.to_rgba32()
			counts[key] = int(counts.get(key, 0)) + 1
			colours[key] = colour
		var best: int = -1
		for key: int in counts:
			if best < 0 or int(counts[key]) > int(counts[best]):
				best = key
		if best >= 0:
			last = colours[best]
			seen = true
		out.append(last)
	if seen:
		for at: int in out.size():
			if out[at].is_equal_approx(Color(0.5, 0.5, 0.5)):
				continue
			for above: int in at:
				out[above] = out[at]
			break
	return out


static func _cap_half(bands: PackedColorArray) -> int:
	return mini(maxi(bands.size() / 2, 1), bands.size())


static func _cap(bands: PackedColorArray) -> Color:
	if bands.is_empty():
		return Color(0.5, 0.5, 0.5)
	var counts: Dictionary = {}
	var colours: Dictionary = {}
	for at: int in _cap_half(bands):
		var key: int = bands[at].to_rgba32()
		counts[key] = int(counts.get(key, 0)) + 1
		colours[key] = bands[at]
	var best: int = -1
	for key: int in counts:
		if best < 0 or int(counts[key]) > int(counts[best]):
			best = key
	return colours[best]


static func _cap_rows(bands: PackedColorArray, cap: Color) -> int:
	var deepest: int = -1
	for at: int in _cap_half(bands):
		if bands[at].is_equal_approx(cap):
			deepest = at
	return deepest + 1


static func _wraps(
	mask: PackedByteArray, span: Vector2i, tiles: Array, across: Vector2i,
	atlas: RefCounted, from_row: int, to_row: int
) -> Array:
	var out: Array = []
	for py: int in range(maxi(from_row, 0), mini(to_row + 1, span.y)):
		var row := PackedColorArray()
		var first: int = -1
		var last: int = -1
		for px: int in span.x:
			if mask[py * span.x + px] == 1:
				if first < 0:
					first = px
				last = px
		if first >= 0:
			for px: int in range(first, last + 1):
				@warning_ignore("integer_division")
				var tile: int = tiles[(py / 8) * across.x + px / 8]
				var index: int = atlas.pixel(tile, px % 8, py % 8)
				if index < 0 or atlas.is_dark(tile, index, 1):
					row.append(Color(0.0, 0.0, 0.0, 0.0))
				else:
					row.append(atlas.color_of(tile, index))
			var carried := Color(0.5, 0.5, 0.5)
			for at: int in row.size():
				if row[at].a > 0.0:
					carried = row[at]
				else:
					row[at] = carried
			for step: int in row.size():
				var at: int = row.size() - 1 - step
				if row[at].a > 0.0:
					carried = row[at]
				else:
					row[at] = carried
		out.append(row)
	return out


static func _luminance(colour: Color) -> float:
	return colour.r * 0.299 + colour.g * 0.587 + colour.b * 0.114

const EMPTY: int = 0
const BARK: int = 1
const LEAF: int = 2
const POT: int = 3


class Frame:
	var reach: int = 0
	var wide: int = 0
	var tall: int = 0
	var pot_high: int = 0
	var trunk_high: int = 0
	var crown_high: int = 0
	var trunk_half: float = 0.0


func tree(measured: Measure) -> ArrayMesh:
	_vertices = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	_sways = PackedVector2Array()
	_voxel = ROCK_VOXEL if measured.rock or measured.potted else VOXEL
	var frame: Frame = _frame(measured)
	_sway_still = measured.rock
	_sway_foot = float(frame.pot_high + frame.trunk_high) * _voxel
	_sway_span = float(maxi(frame.crown_high - 1, 1)) * _voxel
	var solid: PackedByteArray = _carve(measured, frame)
	_shell(solid, measured, frame)
	return _tree_mesh()


func _frame(measured: Measure) -> Frame:
	var out := Frame.new()
	var stretch: float = measured.stretch
	if stretch <= 0.0:
		stretch = 1.0 if measured.shrub else CROWN_STRETCH
	out.crown_high = maxi(ceili(float(measured.profile.size()) * stretch / _voxel), 2)
	out.trunk_high = 0 if measured.shrub else _trunk_high(measured)
	out.trunk_half = maxf(
		float(measured.width()) * TRUNK_THICKNESS * 0.5 / _voxel, 1.0
	)
	var widest: float = 0.0
	for radius: float in measured.profile:
		widest = maxf(widest, radius / _voxel)
	var pot_wide: float = 0.0
	if not measured.pot.is_empty():
		out.pot_high = maxi(ceili(float(measured.pot.size()) / _voxel), 1)
		for radius: float in measured.pot:
			pot_wide = maxf(pot_wide, radius / _voxel)
	var roots: float = 0.0 if measured.shrub or out.pot_high > 0 else ROOT_REACH
	out.reach = ceili(maxf(widest, pot_wide) + roots) + 1
	out.wide = out.reach * 2 + 1
	out.tall = out.pot_high + out.trunk_high + out.crown_high + 1
	return out


func _trunk_high(measured: Measure) -> int:
	var high: float = maxf(float(measured.trunk_height), POT_STALK)
	if measured.pot.is_empty():
		high = maxf(
			float(measured.trunk_height), float(measured.width()) * TRUNK_MIN
		)
	return maxi(ceili(high / _voxel), 2)


func _carve(measured: Measure, frame: Frame) -> PackedByteArray:
	var solid := PackedByteArray()
	solid.resize(frame.wide * frame.wide * frame.tall)
	for vy: int in frame.tall:
		for vz: int in frame.wide:
			for vx: int in frame.wide:
				var x: float = float(vx - frame.reach)
				var z: float = float(vz - frame.reach)
				solid[(vy * frame.wide + vz) * frame.wide + vx] = _fill(
					measured, frame, vy, x, z, sqrt(x * x + z * z)
				)
	return solid


func _fill(
	measured: Measure, frame: Frame, vy: int, x: float, z: float, plan: float
) -> int:
	var fill: int = EMPTY
	if vy < frame.pot_high:
		fill = _pot_fill(measured, frame, vy, plan)
	elif vy < frame.pot_high + frame.trunk_high:
		fill = _bark_fill(frame, vy, x, z, plan)
	if fill != EMPTY:
		return fill
	return _leaf_fill(measured, frame, vy, x, z, plan)


func _pot_fill(measured: Measure, frame: Frame, vy: int, plan: float) -> int:
	var at_row: int = mini(
		int(float(frame.pot_high - 1 - vy) * _voxel), measured.pot.size() - 1
	)
	var wall: float = measured.pot[at_row] / _voxel
	if vy == frame.pot_high - 1:
		wall += 1.0
	return POT if plan <= wall else EMPTY


func _bark_fill(
	frame: Frame, vy: int, x: float, z: float, plan: float
) -> int:
	if plan <= frame.trunk_half:
		return BARK
	var root: float = 0.0
	if frame.pot_high == 0:
		root = maxf(
			1.0 - float(vy - frame.pot_high) / (float(frame.trunk_high) * ROOT_RISE),
			0.0
		) * ROOT_REACH
	var along: float = maxf(absf(x), absf(z))
	var across: float = minf(absf(x), absf(z))
	if across <= frame.trunk_half * 0.55 and along <= frame.trunk_half + root:
		return BARK
	return EMPTY


func _leaf_fill(
	measured: Measure, frame: Frame, vy: int, x: float, z: float, plan: float
) -> int:
	var radius: float = _radius(
		measured, vy - frame.pot_high - frame.trunk_high, frame.crown_high
	)
	if radius <= 0.0:
		return EMPTY
	var ragged: float = 0.0
	if not measured.column:
		ragged = ROCK_NOISE if measured.rock else LEAF_NOISE
		ragged *= clampf(radius / RAGGED_FULL, RAGGED_LEAST, 1.0)
	var reach: float = _reach(
		measured, radius, vy - frame.pot_high - frame.trunk_high, frame.crown_high,
		Vector2(x, z)
	)
	return LEAF if reach <= radius * _wobble(x, z, plan, vy, ragged) else EMPTY


func _reach(
	measured: Measure, radius: float, up: int, crown_high: int, at: Vector2
) -> float:
	var plan: float = at.length()
	if measured.lobes.is_empty():
		return plan
	var gap: float = minf(
		_row_of(measured.lobes, up, crown_high) / _voxel, radius * LOBE_SHARE
	)
	if gap <= 0.0:
		return plan
	var lobe: float = radius - gap
	var near: float = minf(absf(at.x - gap), absf(at.x + gap))
	return sqrt(near * near + at.y * at.y) * radius / lobe


func _shell(solid: PackedByteArray, measured: Measure, frame: Frame) -> void:
	var faces: Dictionary = _exposed(solid, measured, frame)
	for side: Vector3i in SIDES:
		var axes: Array = _plane_axes(side)
		var planes: Dictionary = faces[side]
		for plane: int in planes:
			for run: Array in _fewest_runs(planes[plane]):
				_emit_run(run, plane, side, axes, frame)


func _exposed(
	solid: PackedByteArray, measured: Measure, frame: Frame
) -> Dictionary:
	var out: Dictionary = {}
	for side: Vector3i in SIDES:
		out[side] = {}
	for vy: int in frame.tall:
		_bands_at(measured, frame, vy)
		for vz: int in frame.wide:
			for vx: int in frame.wide:
				if solid[(vy * frame.wide + vz) * frame.wide + vx] != EMPTY:
					_expose(out, solid, measured, frame, Vector3i(vx, vy, vz))
	_grade(out, measured)
	return out


## Every leaf face holds how deep it lies until here, and takes its shade by its
## rank among them, so the model wears each shade over as much of itself as the
## drawing does.
func _grade(faces: Dictionary, measured: Measure) -> void:
	var depths: PackedFloat32Array = _depths_of(faces)
	if depths.is_empty():
		return
	depths.sort()
	var limits := PackedFloat32Array()
	for share: float in measured.shares:
		limits.append(depths[clampi(
			roundi(share * float(depths.size())) - 1, 0, depths.size() - 1
		)])
	for cells: Dictionary in _planes_of(faces, SIDES):
		for key: Vector2i in cells:
			if cells[key] is float:
				cells[key] = _shade_of(measured.shades, limits, cells[key])


## What every leaf face but the undersides measured, which nobody looks up at.
static func _depths_of(faces: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for cells: Dictionary in _planes_of(faces, SIDES.filter(
		func(side: Vector3i) -> bool: return side.y >= 0
	)):
		for tone: Variant in cells.values():
			if tone is float:
				out.append(tone)
	return out


static func _planes_of(faces: Dictionary, sides: Array) -> Array:
	var out: Array = []
	for side: Vector3i in sides:
		out.append_array((faces[side] as Dictionary).values())
	return out


static func _shade_of(
	shades: PackedColorArray, limits: PackedFloat32Array, depth: float
) -> Color:
	for at: int in limits.size():
		if depth <= limits[at]:
			return shades[at]
	return shades[shades.size() - 1]


func _expose(
	out: Dictionary, solid: PackedByteArray, measured: Measure, frame: Frame,
	at: Vector3i
) -> void:
	var fill: int = solid[(at.y * frame.wide + at.z) * frame.wide + at.x]
	var light: Array = []
	for side: Vector3i in SIDES:
		if not _open(solid, frame, at + side) or (side.y < 0 and at.y == 0):
			continue
		if light.is_empty():
			light = _light_at(solid, frame, at)
		var axes: Array = _plane_axes(side)
		var planes: Dictionary = out[side]
		var plane: int = _dot(at, side)
		if not planes.has(plane):
			planes[plane] = {}
		(planes[plane] as Dictionary)[Vector2i(
			_dot(at, axes[0]), _dot(at, axes[1])
		)] = _tone(
			measured, fill, side, light[0], light[1], float(at.x - frame.reach)
		)


static func _open(
	solid: PackedByteArray, frame: Frame, at: Vector3i
) -> bool:
	if at.x < 0 or at.x >= frame.wide or at.z < 0 or at.z >= frame.wide \
			or at.y < 0 or at.y >= frame.tall:
		return true
	return solid[(at.y * frame.wide + at.z) * frame.wide + at.x] == EMPTY


static func _light_at(
	solid: PackedByteArray, frame: Frame, at: Vector3i
) -> Array:
	var sky: int = 0
	for above: int in range(at.y + 1, frame.tall):
		if solid[(above * frame.wide + at.z) * frame.wide + at.x] != EMPTY:
			sky += 1
	var near: int = -1
	for dy: int in range(maxi(at.y - 1, 0), mini(at.y + 2, frame.tall)):
		for dz: int in range(maxi(at.z - 1, 0), mini(at.z + 2, frame.wide)):
			for dx: int in range(maxi(at.x - 1, 0), mini(at.x + 2, frame.wide)):
				if solid[(dy * frame.wide + dz) * frame.wide + dx] != EMPTY:
					near += 1
	return [sky, near]


func _bands_at(measured: Measure, frame: Frame, vy: int) -> void:
	var up: int = vy - frame.pot_high - frame.trunk_high
	_band = _band_at(measured, up, frame.crown_high)
	_wrap = _wrap_at(measured, up, frame.crown_high)
	_row_depth = _row_of(measured.depths, up, frame.crown_high)
	if vy < frame.pot_high and not measured.pot_bands.is_empty():
		_band = measured.pot_bands[clampi(
			measured.pot_bands.size() - 1 - int(float(vy) * _voxel),
			0, measured.pot_bands.size() - 1
		)]


static func _plane_axes(side: Vector3i) -> Array:
	var normal := Vector3(side)
	var along := Vector3(0.0, 0.0, 1.0) if absf(normal.y) > 0.5 \
		else Vector3(0.0, 1.0, 0.0)
	var right: Vector3 = along.cross(normal).normalized()
	return [
		Vector3i(right.round()), Vector3i(normal.cross(right).normalized().round()),
	]


static func _dot(at: Vector3i, axis: Vector3i) -> int:
	return at.x * axis.x + at.y * axis.y + at.z * axis.z


## A plane merged along its rows or its columns, whichever leaves fewer faces.
static func _fewest_runs(cells: Dictionary) -> Array:
	var rows: Array = _merge(cells)
	var turned: Dictionary = {}
	for at: Vector2i in cells:
		turned[Vector2i(at.y, at.x)] = cells[at]
	var columns: Array = _merge(turned)
	if rows.size() <= columns.size():
		return rows
	for run: Array in columns:
		var cell: Vector2i = run[0]
		var wide: int = run[2]
		run[0] = Vector2i(cell.y, cell.x)
		run[2] = run[1]
		run[1] = wide
	return columns


static func _merge(cells: Dictionary) -> Array:
	var todo: Dictionary = cells.duplicate()
	var order: Array = cells.keys()
	order.sort()
	var out: Array = []
	for key: Vector2i in order:
		if not todo.has(key):
			continue
		var tone: Color = todo[key]
		var wide: int = 1
		while todo.get(key + Vector2i(wide, 0)) == tone:
			wide += 1
		var high: int = 1
		while _row_alike(todo, key, wide, high, tone):
			high += 1
		for across: int in wide:
			for down: int in high:
				todo.erase(key + Vector2i(across, down))
		out.append([key, wide, high, tone])
	return out


static func _row_alike(
	todo: Dictionary, key: Vector2i, wide: int, row: int, tone: Color
) -> bool:
	for across: int in wide:
		if todo.get(key + Vector2i(across, row)) != tone:
			return false
	return true


func _emit_run(
	run: Array, plane: int, side: Vector3i, axes: Array, frame: Frame
) -> void:
	var cell: Vector2i = run[0]
	var at: Vector3i = (axes[0] as Vector3i) * cell.x \
		+ (axes[1] as Vector3i) * cell.y + side * plane
	_quad_span(Vector3(
		float(at.x - frame.reach) * _voxel, float(at.y) * _voxel,
		float(at.z - frame.reach) * _voxel
	), side, run[3], run[1], run[2])


func _tree_mesh() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_INDEX] = Quads.indices(_vertices.size())
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _sways
	var mesh := ArrayMesh.new()
	if not _vertices.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

const RAY_STEPS: float = 8.0


func _wobble(x: float, z: float, plan: float, vy: int, ragged: float) -> float:
	if ragged <= 0.0:
		return 1.0
	var ray: float = maxf(plan, 1.0)
	return 1.0 - _hash(
		int(roundf(x / ray * RAY_STEPS)), vy, int(roundf(z / ray * RAY_STEPS))
	) * ragged


func _radius(measured: Measure, up: int, crown_high: int) -> float:
	if up < 0 or up >= crown_high:
		return 0.0
	if measured.column:
		var straight: float = float(measured.width()) * 0.5 / _voxel
		if up == 0 or up == crown_high - 1:
			return maxf(straight - 1.0, 1.0)
		return straight
	var rows: int = measured.profile.size()
	var at: int = clampi(
		int(round(float(crown_high - 1 - up) * float(rows - 1) / float(maxi(crown_high - 1, 1)))),
		0, rows - 1
	)
	return measured.profile[at] / _voxel


static func _row_at(rows: int, up: int, crown_high: int) -> int:
	return clampi(
		int(round(float(crown_high - 1 - up) * float(rows - 1)
			/ float(maxi(crown_high - 1, 1)))),
		0, rows - 1
	)


static func _row_of(rows: PackedFloat32Array, up: int, crown_high: int) -> float:
	if rows.is_empty():
		return 0.0
	return rows[_row_at(rows.size(), up, crown_high)]


func _wrap_at(measured: Measure, up: int, crown_high: int) -> PackedColorArray:
	if measured.wraps.is_empty():
		return PackedColorArray()
	return measured.wraps[_row_at(measured.wraps.size(), up, crown_high)]


func _band_at(measured: Measure, up: int, crown_high: int) -> Color:
	var bands: PackedColorArray = measured.bands
	if measured.column and not measured.side_bands.is_empty():
		bands = measured.side_bands
	if bands.is_empty():
		return Color(0.5, 0.5, 0.5)
	return bands[_row_at(bands.size(), up, crown_high)]


func _hash(x: int, y: int, z: int) -> float:
	var value: float = sin(float(x) * 12.9898 + float(y) * 78.233 + float(z) * 37.719) \
		* 43758.5453
	return value - floorf(value)

const SIDES: Array[Vector3i] = [
	Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1),
	Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
]


func _tone(
	measured: Measure, fill: int, side: Vector3i, sky: int, near: int,
	across: float
) -> Variant:
	if fill == POT:
		return _band if side.y >= 0 else _band.darkened(0.25)
	var palette: PackedColorArray = _palette_for(measured, fill)
	if palette.is_empty():
		return Color(0.3, 0.5, 0.25)
	if measured.rock:
		return _rock_tone(measured, palette, side, across)
	if fill == BARK:
		return _barked(palette, side)
	var flank: float = 0.0
	if not measured.pot.is_empty():
		flank = -LEAF_FLANK if side.x < 0 or side.z < 0 else LEAF_FLANK
	return _depth(side, sky, near) + flank + _row_depth * ROW_WEIGHT


## Bark for the trunk, and for leaves the shaded copy where there is one: a rock
## has no shading of its own to take. A trunk stands under its own crown, so
## counting that shadow darkens every trunk there is; it is shaded by the way
## its faces lie instead, which is what the drawing shows.
func _palette_for(measured: Measure, fill: int) -> PackedColorArray:
	if fill == BARK:
		return measured.bark
	if fill == LEAF and not measured.rock and not measured.shades.is_empty():
		return measured.shades
	return measured.tones


## A rock is flat colour rather than lit: its own band on top and around, and one
## rung darker underneath. A column wears its cap and its wrap instead.
func _rock_tone(
	measured: Measure, palette: PackedColorArray, side: Vector3i, across: float
) -> Color:
	if measured.column and side.y > 0:
		return measured.cap
	if measured.column and side.y == 0 and not _wrap.is_empty():
		var at: int = int(round(float(_wrap.size()) * 0.5 + across * _voxel))
		return _wrap[clampi(at, 0, _wrap.size() - 1)]
	if side.y >= 0:
		return _band
	return palette[clampi(_ladder(palette, _band) + 1, 0, palette.size() - 1)]


func _barked(palette: PackedColorArray, side: Vector3i) -> Color:
	return palette[0] if side.y >= 0 or palette.size() < 2 \
		else palette[0].lerp(palette[1], 0.6)


## How deep in the crown a face lies: what stands over it, and what crowds it.
static func _depth(side: Vector3i, sky: int, near: int) -> float:
	var rung: float = float(mini(sky, DEPTH_MOST)) * DEPTH_SKY + float(near) / 26.0 * 1.6
	if side.y > 0:
		return rung - 0.5
	return rung + 0.6 if side.y < 0 else rung


func _ladder(palette: PackedColorArray, colour: Color) -> int:
	for at: int in palette.size():
		if palette[at].is_equal_approx(colour):
			return at
	return 0


func _sway_at(height: float) -> float:
	if _sway_still:
		return 0.0
	return clampf((height - _sway_foot) / _sway_span, 0.0, 1.0)


func _quad_span(
	origin: Vector3, side: Vector3i, color: Color, wide: int, high: int
) -> void:
	var normal := Vector3(float(side.x), float(side.y), float(side.z))
	var along := Vector3(0.0, 0.0, 1.0) if absf(normal.y) > 0.5 else Vector3(0.0, 1.0, 0.0)
	var right: Vector3 = along.cross(normal).normalized() * _voxel
	var up: Vector3 = normal.cross(right.normalized()).normalized() * _voxel
	var centre: Vector3 = origin + Vector3(_voxel, _voxel, _voxel) * 0.5 \
		+ normal * (_voxel * 0.5) \
		+ right * (float(wide - 1) * 0.5) + up * (float(high - 1) * 0.5)
	var across: Vector3 = right * (float(wide) * 0.5)
	var rise: Vector3 = up * (float(high) * 0.5)
	var a: Vector3 = centre - across - rise
	var b: Vector3 = centre + across - rise
	var c: Vector3 = centre + across + rise
	var d: Vector3 = centre - across + rise
	for vertex: Vector3 in [a, b, c, d]:
		_vertices.push_back(vertex)
		_normals.push_back(normal)
		_colors.push_back(color)
		_sways.push_back(Vector2(_sway_at(vertex.y), 0.0))


func impostor(measured: Measure) -> ArrayMesh:
	_vertices = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	_sways = PackedVector2Array()
	_voxel = ROCK_VOXEL if measured.rock or measured.potted else VOXEL
	var rows: int = measured.profile.size()
	var stretch: float = measured.stretch
	if stretch <= 0.0:
		stretch = 1.0 if measured.shrub else CROWN_STRETCH
	var crown_high: int = maxi(ceili(float(rows) * stretch / _voxel), 2)
	var trunk_high: int = 0 if measured.shrub else maxi(ceili(
		maxf(float(measured.trunk_height), POT_STALK) / _voxel
		if not measured.pot.is_empty()
		else maxf(float(measured.trunk_height), float(measured.width()) * TRUNK_MIN)
			/ _voxel
	), 2)
	var trunk_half: float = maxf(
		float(measured.width()) * TRUNK_THICKNESS * 0.5 / _voxel, 1.0
	)
	var pot_high: int = 0
	if not measured.pot.is_empty():
		pot_high = maxi(ceili(float(measured.pot.size()) / _voxel), 1)
	var tall: int = pot_high + trunk_high + crown_high + 1
	_sway_still = measured.rock
	_sway_foot = float(pot_high + trunk_high) * _voxel
	_sway_span = float(maxi(crown_high - 1, 1)) * _voxel

	var widths := PackedFloat32Array()
	var tones: PackedColorArray = PackedColorArray()
	for vy: int in tall:
		var half: float = 0.0
		var tone: Color = Color(0.5, 0.5, 0.5)
		if vy < pot_high:
			var at_row: int = mini(
				int(float(pot_high - 1 - vy) * _voxel), measured.pot.size() - 1
			)
			half = measured.pot[at_row] / _voxel
			if vy == pot_high - 1:
				half += 1.0
			if not measured.pot_bands.is_empty():
				tone = measured.pot_bands[clampi(
					measured.pot_bands.size() - 1 - int(float(vy) * _voxel),
					0, measured.pot_bands.size() - 1
				)]
		elif vy < pot_high + trunk_high:
			half = trunk_half
			tone = measured.bark[measured.bark.size() / 2] if not measured.bark.is_empty() \
				else Color(0.35, 0.25, 0.18)
		else:
			half = _radius(measured, vy - pot_high - trunk_high, crown_high)
			tone = _band_at(measured, vy - pot_high - trunk_high, crown_high)
		widths.push_back(half)
		tones.push_back(tone)

	var run: int = 0
	while run < tall:
		if widths[run] <= 0.0:
			run += 1
			continue
		var last: int = run
		while last + 1 < tall and is_equal_approx(widths[last + 1], widths[run]) \
				and tones[last + 1] == tones[run]:
			last += 1
		var half: float = widths[run] * _voxel
		var foot: float = float(run) * _voxel
		var head: float = float(last + 1) * _voxel
		_band_quad(Vector3(0.0, 0.0, 1.0), half, foot, head, tones[run])
		_band_quad(Vector3(1.0, 0.0, 0.0), half, foot, head, tones[run])
		run = last + 1
	return _tree_mesh()


func sprite(measured: Measure) -> ArrayMesh:
	_vertices = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	_sways = PackedVector2Array()
	_uvs = PackedVector2Array()
	_voxel = ROCK_VOXEL if measured.rock or measured.potted else VOXEL
	var frame: Vector3 = _stand(measured)
	_sway_still = measured.rock
	_sway_foot = frame.x
	_sway_span = frame.y
	var half: float = maxf(float(measured.width()) * 0.5, _voxel)
	_sprite_quad(Vector3(0.0, 0.0, 1.0), half, frame.z)
	_sprite_quad(Vector3(1.0, 0.0, 0.0), half, frame.z)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_TEX_UV2] = _sways
	var mesh := ArrayMesh.new()
	if not _vertices.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _sprite_quad(normal: Vector3, half: float, high: float) -> void:
	var across: Vector3 = Vector3(normal.z, 0.0, normal.x) * half
	var corners: Array[Vector3] = [
		-across, across, across + Vector3(0.0, high, 0.0),
		-across + Vector3(0.0, high, 0.0),
	]
	var map: Array[Vector2] = [
		Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0),
	]
	for corner: int in [0, 2, 1, 0, 3, 2]:
		_vertices.push_back(corners[corner])
		_normals.push_back(normal)
		_colors.push_back(Color.WHITE)
		_uvs.push_back(map[corner])
		_sways.push_back(Vector2(_sway_at(corners[corner].y), 0.0))


func _stand(measured: Measure) -> Vector3:
	var rows: int = measured.profile.size()
	var stretch: float = measured.stretch
	if stretch <= 0.0:
		stretch = 1.0 if measured.shrub else CROWN_STRETCH
	var crown_high: int = maxi(ceili(float(rows) * stretch / _voxel), 2)
	var trunk_high: int = 0 if measured.shrub else maxi(ceili(
		maxf(float(measured.trunk_height), POT_STALK) / _voxel
		if not measured.pot.is_empty()
		else maxf(float(measured.trunk_height), float(measured.width()) * TRUNK_MIN)
			/ _voxel
	), 2)
	var pot_high: int = 0
	if not measured.pot.is_empty():
		pot_high = maxi(ceili(float(measured.pot.size()) / _voxel), 1)
	return Vector3(
		float(pot_high + trunk_high) * _voxel,
		float(maxi(crown_high - 1, 1)) * _voxel,
		float(pot_high + trunk_high + crown_high + 1) * _voxel
	)


func _band_quad(
	normal: Vector3, half: float, foot: float, head: float, tone: Color
) -> void:
	var across: Vector3 = Vector3(normal.z, 0.0, normal.x) * half
	var a: Vector3 = -across + Vector3(0.0, foot, 0.0)
	var b: Vector3 = across + Vector3(0.0, foot, 0.0)
	var c: Vector3 = across + Vector3(0.0, head, 0.0)
	var d: Vector3 = -across + Vector3(0.0, head, 0.0)
	for side: float in [1.0, -1.0]:
		var facing: Vector3 = normal * side
		for vertex: Vector3 in ([a, b, c, d] if side > 0.0 else [b, a, d, c]):
			_vertices.push_back(vertex)
			_normals.push_back(facing)
			_colors.push_back(tone)
			_sways.push_back(Vector2(_sway_at(vertex.y), 0.0))
