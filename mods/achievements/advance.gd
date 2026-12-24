extends RefCounted

## The Game Boy Advance's lists: a region's own rows, then the shared ones.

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
}
const JUAN: String = "BEAT JUAN"
const LAST_BADGE: int = 7
const ALL_BADGES: int = 0xFF

const FULL_DEX: int = 386
const LATIOS: int = 381
const JIRACHI: int = 385
const RAYQUAZA: int = 384
const MEW: int = 151
const LUGIA: int = 249

## What the diploma asks for, the regional legends left out.
const REGIONS: Dictionary = {
	&"hoenn": {"name": "HOENN", "dex": 200, "icon": RAYQUAZA},
	&"kanto": {"name": "KANTO", "dex": 150, "icon": MEW},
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


static func region(game: StringName) -> StringName:
	return &"kanto" if game in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN] else &"hoenn"


static func rows(every: Array[Dictionary], game: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = _badges(game)
	for row: Dictionary in every:
		if StringName(row["id"]) in SHARED:
			out.append(row)
	out.append_array(_dex(REGIONS[region(game)]))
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
	if game == RomRegistry.EMERALD:
		out[LAST_BADGE]["detail"] = JUAN
	out.append({
		"id": &"region_cleared", "name": "%s CLEARED" % REGIONS[region(game)]["name"],
		"detail": "EIGHT BADGES", "rule": &"badge_set", "at": ALL_BADGES,
		"icon": {"badge": LAST_BADGE}, "sound": &"get_badge",
	})
	return out


static func _dex(place: Dictionary) -> Array[Dictionary]:
	return [
		{
			"id": &"regional_dex", "name": "%s DEX" % place["name"],
			"detail": "%d CAUGHT" % place["dex"], "rule": &"regional", "at": place["dex"],
			"icon": {"species": place["icon"]}, "sound": &"key_item",
		},
		{
			"id": &"national_dex", "name": "NATIONAL DEX", "detail": "THE WIDER WORLD",
			"rule": &"national", "at": 1,
			"icon": {"species": LUGIA}, "sound": &"key_item",
		},
		{
			"id": &"pokedex", "name": "POK\u00e9DEX", "detail": "ALL %d CAUGHT" % FULL_DEX,
			"rule": &"caught", "at": FULL_DEX,
			"icon": {"species": JIRACHI}, "sound": &"key_item",
		},
	]
