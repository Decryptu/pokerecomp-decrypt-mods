extends RefCounted

## Goldenrod Dept Store 2F's gadget counter, by the Generation II mart index.
const DEPT_STORE_GADGETS: int = 6

## One counter a cartridge, by its map and something else it sells: a floor may
## have two. Celadon 4F's evolution stones, and Lilycove 3F's vitamins, since no
## counter in Hoenn sells a stone.
const CELADON_STONES: Dictionary = {"map": Vector2i(0, 125), "beside": 0}
const CELADON_GBA: Dictionary = {"map": Vector2i(10, 3), "beside": 95}
const LILYCOVE_RUBY: Dictionary = {"map": Vector2i(13, 19), "beside": 64}
const LILYCOVE_EMERALD: Dictionary = {"map": Vector2i(13, 18), "beside": 64}
## From Generation IV on a region's one counter of vitamins, whatever map it stands on.
const PROTEIN: Dictionary = {"beside": 46}
const COUNTERS: Dictionary = {
	RomRegistry.RED: CELADON_STONES,
	RomRegistry.BLUE: CELADON_STONES,
	RomRegistry.YELLOW: CELADON_STONES,
	RomRegistry.RUBY: LILYCOVE_RUBY,
	RomRegistry.SAPPHIRE: LILYCOVE_RUBY,
	RomRegistry.EMERALD: LILYCOVE_EMERALD,
	RomRegistry.FIRERED: CELADON_GBA,
	RomRegistry.LEAFGREEN: CELADON_GBA,
	RomRegistry.DIAMOND: PROTEIN,
	RomRegistry.PEARL: PROTEIN,
	RomRegistry.PLATINUM: PROTEIN,
	RomRegistry.HEARTGOLD: PROTEIN,
	RomRegistry.SOULSILVER: PROTEIN,
	RomRegistry.BLACK: PROTEIN,
	RomRegistry.WHITE: PROTEIN,
	RomRegistry.BLACK2: PROTEIN,
	RomRegistry.WHITE2: PROTEIN,
}


static func sells(game: StringName, mart: Dictionary) -> bool:
	if not COUNTERS.has(game):
		return int(mart.get("mart_id", -1)) == DEPT_STORE_GADGETS
	var counter: Dictionary = COUNTERS[game]
	var map := Vector2i(int(mart.get("map_group", -1)), int(mart.get("map_number", -1)))
	if counter.get("map", map) != map:
		return false
	return int(counter["beside"]) == 0 or (mart.get("items", []) as Array).any(
		func(item: Variant) -> bool: return item is not Dictionary and int(item) == int(counter["beside"])
	)
