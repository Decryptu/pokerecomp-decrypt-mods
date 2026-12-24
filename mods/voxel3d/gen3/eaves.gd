extends RefCounted

## Where a building's wall ends and its roof begins, read off its colours: the
## height that parts the rows of its drawing into the two least alike.

const SIDE: int = 16
const BAND: int = 8
const LEAST: int = 2
const MOST: int = 6
const ROOF_LEAST: int = 1
const DEFAULT: float = 24.0


## Pixels from the foot of the lowest columns to the eave.
static func height(plan: RefCounted, columns: Array[PackedInt32Array]) -> float:
	var foot: int = 0
	for column: PackedInt32Array in columns:
		foot = maxi(foot, plan.place(column[0]).y)
	var bands: Array[Dictionary] = []
	for column: PackedInt32Array in columns:
		var over: int = (foot - plan.place(column[0]).y) * SIDE / BAND
		for row: int in column.size():
			var look: RefCounted = plan.tiles.look(plan.ids[column[row]])
			for half: int in SIDE / BAND:
				_add(bands, over + row * SIDE / BAND + half, look, SIDE - (half + 1) * BAND)
	return _split(bands) * BAND


static func _add(bands: Array[Dictionary], band: int, look: RefCounted, from: int) -> void:
	while bands.size() <= band:
		bands.append({})
	for at: int in range(from * SIDE, (from + BAND) * SIDE):
		if look.mask[at] == 1:
			var word: int = look.full[at]
			bands[band][word] = int(bands[band].get(word, 0)) + 1


static func _split(bands: Array[Dictionary]) -> float:
	var best: float = DEFAULT / BAND
	var widest: float = 0.0
	for at: int in range(LEAST, mini(MOST, bands.size() - ROOF_LEAST) + 1):
		var apart: float = _apart(_shares(bands.slice(0, at)), _shares(bands.slice(at)))
		apart *= sqrt(float(at * (bands.size() - at))) / bands.size()
		if apart > widest:
			widest = apart
			best = at
	return minf(best, bands.size())


static func _shares(bands: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = {}
	var held: float = 0.0
	for band: Dictionary in bands:
		for word: int in band:
			out[word] = float(out.get(word, 0.0)) + band[word]
			held += band[word]
	for word: int in out:
		out[word] /= maxf(held, 1.0)
	return out


static func _apart(one: Dictionary, other: Dictionary) -> float:
	var out: float = 0.0
	for word: int in one:
		out += absf(one[word] - other.get(word, 0.0))
	for word: int in other:
		out += other[word] if not one.has(word) else 0.0
	return out
