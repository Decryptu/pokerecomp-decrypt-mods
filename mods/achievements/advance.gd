extends RefCounted

## From Generation III on: a region's own rows, then the shared ones. HeartGold and
## SoulSilver keep Johto's, with the larger Pokédex of their time.

const GYMS: Dictionary = {
	&"hoenn": [
		["STONE BADGE", "BEAT ROXANNE"], ["KNUCKLE BADGE", "BEAT BRAWLY"],
		["DYNAMO BADGE", "BEAT WATTSON"], ["HEAT BADGE", "BEAT FLANNERY"],
		["BALANCE BADGE", "BEAT NORMAN"], ["FEATHER BADGE", "BEAT WINONA"],
		["MIND BADGE", "BEAT TATE&LIZA"], ["RAIN BADGE", "BEAT WALLACE"],
	],
	&"kanto": [
		["BOULDERBADGE", "BEAT BROCK"], ["CASCADEBADGE", "BEAT MISTY"],
		["THUNDERBADGE", "BEAT LT.SURGE"], ["RAINBOWBADGE", "BEAT ERIKA"],
		["SOULBADGE", "BEAT KOGA"], ["MARSHBADGE", "BEAT SABRINA"],
		["VOLCANOBADGE", "BEAT BLAINE"], ["EARTHBADGE", "BEAT GIOVANNI"],
	],
	&"sinnoh": [
		["COAL BADGE", "BEAT ROARK"], ["FOREST BADGE", "BEAT GARDENIA"],
		["COBBLE BADGE", "BEAT MAYLENE"], ["FEN BADGE", "BEAT WAKE"],
		["RELIC BADGE", "BEAT FANTINA"], ["MINE BADGE", "BEAT BYRON"],
		["ICICLE BADGE", "BEAT CANDICE"], ["BEACON BADGE", "BEAT VOLKNER"],
	],
	&"unova": [
		["TRIO BADGE", "BEAT THE TRIO"], ["BASIC BADGE", "BEAT LENORA"],
		["INSECT BADGE", "BEAT BURGH"], ["BOLT BADGE", "BEAT ELESA"],
		["QUAKE BADGE", "BEAT CLAY"], ["JET BADGE", "BEAT SKYLA"],
		["FREEZE BADGE", "BEAT BRYCEN"], ["LEGEND BADGE", "BEAT DRAYDEN"],
	],
	&"later_unova": [
		["BASIC BADGE", "BEAT CHEREN"], ["TOXIC BADGE", "BEAT ROXIE"],
		["INSECT BADGE", "BEAT BURGH"], ["BOLT BADGE", "BEAT ELESA"],
		["QUAKE BADGE", "BEAT CLAY"], ["JET BADGE", "BEAT SKYLA"],
		["LEGEND BADGE", "BEAT DRAYDEN"], ["WAVE BADGE", "BEAT MARLON"],
	],
}
const OTHER_LAST: Dictionary = {RomRegistry.EMERALD: "BEAT JUAN", RomRegistry.WHITE: "BEAT IRIS"}
const LAST_BADGE: int = 7
const ALL_BADGES: int = 0xFF

const LATIOS: int = 381
const RAYQUAZA: int = 384
const MEW: int = 151
const LUGIA: int = 249
const GIRATINA: int = 487
const HO_OH: int = 250
const RESHIRAM: int = 643
const KYUREM: int = 646
## How many there are, and who stands for them all.
const EVERY: Dictionary = {
	RomRegistry.GEN3: [386, 385], RomRegistry.GEN4: [493, 493], RomRegistry.GEN5: [649, 649],
}

## What the diploma asks for, the regional legends left out.
const REGIONS: Dictionary = {
	&"hoenn": {"name": "HOENN", "dex": 200, "icon": RAYQUAZA},
	&"kanto": {"name": "KANTO", "dex": 150, "icon": MEW},
	&"sinnoh": {"name": "SINNOH", "dex": 150, "icon": GIRATINA},
	&"johto": {"name": "JOHTO", "dex": 254, "icon": HO_OH},
	&"unova": {"name": "UNOVA", "dex": 152, "icon": RESHIRAM},
	&"later_unova": {"name": "UNOVA", "dex": 297, "icon": KYUREM},
}
const PLATINUM_DEX: int = 210

const JOHTO: Array[StringName] = [RomRegistry.HEARTGOLD, RomRegistry.SOULSILVER]
const NOT_IN_JOHTO: Array[StringName] = [&"pokedex", &"unown"] ## Counted anew, or that the run does not tell.
const REGION_OF: Dictionary = {
	RomRegistry.FIRERED: &"kanto", RomRegistry.LEAFGREEN: &"kanto",
	RomRegistry.DIAMOND: &"sinnoh", RomRegistry.PEARL: &"sinnoh", RomRegistry.PLATINUM: &"sinnoh",
	RomRegistry.HEARTGOLD: &"johto", RomRegistry.SOULSILVER: &"johto",
	RomRegistry.BLACK: &"unova", RomRegistry.WHITE: &"unova",
	RomRegistry.BLACK2: &"later_unova", RomRegistry.WHITE2: &"later_unova",
}

const SYMBOLS: Array[Dictionary] = [
	{
		"id": &"silver_symbols", "name": "SILVER SYMBOLS", "detail": "SEVEN SYMBOLS",
		"rule": &"symbols", "at": 7, "icon": {"species": LATIOS}, "sound": &"get_badge",
	},
	{
		"id": &"gold_symbols", "name": "GOLD SYMBOLS", "detail": "ALL 14 SYMBOLS",
		"rule": &"symbols", "at": 14, "icon": {"species": RAYQUAZA}, "sound": &"get_badge",
	},
]

const SHARED: Array[StringName] = [
	&"champion", &"first_catch", &"hundred_caught", &"full_party", &"level_100",
	&"shiny", &"rich", &"high_roller", &"one_day",
]
const NOT_IN_UNOVA: Array[StringName] = [&"high_roller"] ## Which has no Game Corner.


static func region(game: StringName) -> StringName:
	return REGION_OF.get(game, &"hoenn")


static func rows(every: Array[Dictionary], game: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = _badges(game)
	var in_unova: bool = RomRegistry.generation_for(game) == RomRegistry.GEN5
	for row: Dictionary in every:
		var id := StringName(row["id"])
		if id in SHARED and not (in_unova and id in NOT_IN_UNOVA):
			out.append(row)
	out.append_array(dex(game))
	if game == RomRegistry.EMERALD:
		out.append_array(SYMBOLS)
	return out


static func _badges(game: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var gyms: Array = GYMS[region(game)]
	for index: int in gyms.size():
		var name: String = gyms[index][0]
		out.append({
			"id": StringName(name.to_snake_case().replace(" ", "_")), "name": name,
			"detail": gyms[index][1], "rule": &"badge", "at": index,
			"icon": {"badge": index}, "sound": &"get_badge",
		})
	out[LAST_BADGE]["detail"] = OTHER_LAST.get(game, out[LAST_BADGE]["detail"])
	out.append({
		"id": &"region_cleared", "name": "%s CLEARED" % REGIONS[region(game)]["name"],
		"detail": "EIGHT BADGES", "rule": &"badge_set", "at": ALL_BADGES,
		"icon": {"badge": LAST_BADGE}, "sound": &"get_badge",
	})
	return out


static func dex(game: StringName) -> Array[Dictionary]:
	var place: Dictionary = REGIONS[region(game)]
	var wanted: int = PLATINUM_DEX if game == RomRegistry.PLATINUM else int(place["dex"])
	var every: Array = EVERY[RomRegistry.generation_for(game)]
	return [
		{
			"id": &"regional_dex", "name": "%s DEX" % place["name"],
			"detail": "%d CAUGHT" % wanted, "rule": &"regional", "at": wanted,
			"icon": {"species": place["icon"]}, "sound": &"key_item",
		},
		{
			"id": &"national_dex", "name": "NATIONAL DEX", "detail": "THE WIDER WORLD",
			"rule": &"national", "at": 1,
			"icon": {"species": LUGIA}, "sound": &"key_item",
		},
		{
			"id": &"pokedex", "name": "POK\u00e9DEX", "detail": "ALL %d CAUGHT" % every[0],
			"rule": &"caught", "at": every[0],
			"icon": {"species": every[1]}, "sound": &"key_item",
		},
	]
