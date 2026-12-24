extends RefCounted

## What no rule can tell of a tileset: a sample of the rock its cliffs are drawn
## in and each of its trees whole, for [code]marks.gd[/code] to know the rest by,
## and the few metatiles that are not what they look like.

const HOENN: Dictionary = {
	"cliffs": ["108 125"],
	"trees": [
		{"art": [[462, 463], [470, 471], [486, 487]], "rows": Vector2i(39, 44), "feet": "476 478 484 486 38 54"},
		{"art": [[14], [22]], "rows": Vector2i(23, 28)},
	],
	"face": "100 167",
	"alone": "3 27",
}
const KANTO: Dictionary = {
	"cliffs": ["108 125"],
	"trees": [
		{"art": [[14, 15], [30, 31], [38, 39]], "rows": Vector2i(35, 43), "feet": "20 22 36 38"},
		{"art": [[19], [26], [35]], "rows": Vector2i(36, 42)},
	],
	"face": "169",
	"alone": "2 3 360 361",
}
const SPRING := "665-669 673-677 681-685 689-693 699 700 797"
const LAVARIDGE: Dictionary = {
	"cliffs": ["617 628"],
	"thing": SPRING + " 585",
	"low": SPRING,
	"trees": [
		{"art": [[704, 705], [712, 713]], "rows": Vector2i(20, 25), "feet": "712 714 694", "on": 625},
		{"art": [[734, 735], [728, 729], [738, 739]], "rows": Vector2i(37, 42), "feet": "726 738", "on": 625},
		{"art": [[709], [716]], "rows": Vector2i(21, 26), "on": 625},
	],
}
const MOSSDEEP: Dictionary = {
	"cliffs": ["850 697 846"],
	"trees": [
		{"art": [[796, 797], [802, 803]], "rows": Vector2i(20, 28), "feet": "802 760 804"},
		{"art": [[754, 755, 756], [769, 779, 773], [786, 787, 788]], "rows": Vector2i(36, 43), "feet": "786"},
	],
}
const DEWFORD: Dictionary = {
	"trees": [{"art": [[808, 809, 810], [816, 817, 818], [824, 825, 826]], "rows": Vector2i(33, 41), "feet": "824"}],
}
const FORTREE: Dictionary = {"thing": "548-550 556-559 584-586 592-594 624-626"}
const RUBY_DEWFORD: Dictionary = {"trees": [{"art": [[569], [570]], "rows": Vector2i(22, 28), "on": 292}]}
const FALLARBOR: Dictionary = {
	"cliffs": ["564 585", "616 617 624 632"],
	"flat": "667 671 679",
	"trees": [
		{"art": [[518, 519], [526, 527]], "rows": Vector2i(25, 29), "feet": "526 620 627 714 719", "on": 633},
		{"art": [[516, 517], [524, 525]], "rows": Vector2i(25, 29), "feet": "524 622 629", "on": 536},
	],
}
const SOOTOPOLIS: Dictionary = {"cliffs": ["731 737"], "hung": "642-644"}
const EVER_GRANDE: Dictionary = {"cliffs": ["566 564"]}
const PACIFIDLOG: Dictionary = {"cliffs": ["630 648"], "hung": "560-563"}
const CAVES: Dictionary = {"cliffs": ["521 537", "731 737", "745 761", "804 813", "889 905"], "edge": "600", "flat": "601"}
const MT_PYRE: Dictionary = {"flat": "818 824 825"}
const UNDERWATER: Dictionary = {"cliffs": ["531 539"], "dry": true}
const CAVE: Dictionary = {"cliffs": ["521 537"]}
const FALLS_CAVE: Dictionary = {"cliffs": ["521 537 534"]}
const DESERT_CAVES: Dictionary = {"cliffs": ["583 537", "836 876"]}
const KANTO_CAVE: Dictionary = {"cliffs": ["657 665"]}
const DEEP_CAVE: Dictionary = {"cliffs": ["657 665", "784 774 780"]}
const PALE_CAVE: Dictionary = {"cliffs": ["657 665", "805 778"]}
const CANYON: Dictionary = {"cliffs": ["844 858"]}
const FOREST: Dictionary = {
	"trees": [
		{"art": [[8, 641, 9], [648, 665, 650], [672, 673, 674], [675, 676, 677]], "rows": Vector2i(46, 54), "feet": "675 664"},
	],
}
const SAFARI: Dictionary = {
	"trees": [
		{"art": [[797, 798, 799], [773, 774, 775], [781, 782, 783]], "rows": Vector2i(24, 38), "feet": "781 805 765"},
	],
}
const RUSTBORO: Dictionary = {"thing": "553 660", "whole": "544-546 552-554 560 561 563 570 575 583 648-653 656-661"}
const RUBY_VERDANTURF: Dictionary = {"thing": "912 913", "whole": "904-908 912-914 920 921"}
const CELADON: Dictionary = {"thing": "717-728", "low": "717-728"}
## By the first eight digits of the MD5 of a tileset's metatiles.
const TILESETS: Dictionary = {
	"0e41bc7e": HOENN, "f2cca7dc": HOENN, "a1490ba7": KANTO,
	"420de675": LAVARIDGE, "2e150779": MOSSDEEP, "90807443": DEWFORD, "dac97522": FORTREE,
	"1a6a3c75": FALLARBOR, "5a369c98": SOOTOPOLIS, "0957ed81": EVER_GRANDE, "cc58514e": PACIFIDLOG,
	"5e54ba85": RUSTBORO, "e2edb1fe": RUSTBORO, "0622df2a": RUBY_VERDANTURF,
	"0735fbf2": RUBY_DEWFORD, "db8ec316": LAVARIDGE, "b918f5f6": MOSSDEEP, "45be2982": FORTREE,
	"a42ba222": FALLARBOR, "a7802397": SOOTOPOLIS, "9a93a72c": PACIFIDLOG,
	"fe9651ee": MT_PYRE, "1a5c6c90": MT_PYRE, "7514561f": UNDERWATER, "5b6c77a6": CAVES, "cd2f48f3": CAVES, "3cea21d0": FALLS_CAVE, "488b08db": FALLS_CAVE, "fc040838": CAVE, "22f9a95c": DESERT_CAVES,
	"d3866687": KANTO_CAVE, "5f3f5f56": KANTO_CAVE, "7c40d5b4": KANTO_CAVE, "60e9e205": KANTO_CAVE,
	"a10fe2ee": KANTO_CAVE, "e6b74521": DEEP_CAVE, "9274aafe": PALE_CAVE, "19dec96c": CANYON,
	"b7f365cd": CELADON, "6db4b357": FOREST, "68bb05d3": FOREST, "c9691dd1": SAFARI,
}
const NAMES: Dictionary = {"flat": 0, "face": 4, "edge": 5, "slope": 6, "tree": 7, "thing": 8, "hung": 9}

static var _named: Dictionary = {}

## Metatiles in each kind of rock, and `{art, rows}` of each tree: its metatiles
## from the top, the pixel rows its leaves and its trunk end on, the `feet` a broad
## one stands by, leftmost, and the ground it is drawn `on` where that is no grass.
var cliffs: Array[Array] = []
var trees: Array[Dictionary] = []
## What never joins what it touches: a sign against a wall.
var alone: Dictionary = {}
## What is drawn from above and stands no higher than a step.
var low: Dictionary = {}
## What is the thing's from side to side, though some of it has the ground's colours.
var whole: Dictionary = {}
## Whether what looks like water is rock, as it does on the sea's floor.
var dry: bool = false

var _kinds: Dictionary = {}


func _init(grid: Gen3MapGrid) -> void:
	for tileset: Dictionary in [grid.primary, grid.secondary]:
		_add(TILESETS.get(named(tileset), {}))


func _add(table: Dictionary) -> void:
	for name: String in table:
		if NAMES.has(name):
			for id: int in numbers(table[name]):
				_kinds[id] = NAMES[name]
	for id: int in numbers(table.get("alone", "")):
		alone[id] = true
	for id: int in numbers(table.get("low", "")):
		low[id] = true
	for id: int in numbers(table.get("whole", "")):
		whole[id] = true
	for sample: String in table.get("cliffs", []):
		cliffs.append(numbers(sample))
	trees.append_array(table.get("trees", []))
	dry = dry or table.get("dry", false)


## Which of the plan's kinds a metatile is pinned to, or -1.
func kind_of(id: int) -> int:
	return _kinds.get(id, -1)


static func named(tileset: Dictionary) -> String:
	var key: Array = [tileset.get("metatile_offset", 0), (tileset["metatiles"]["bytes"] as PackedByteArray).size(), hash(tileset["metatiles"]["bytes"])]
	if not _named.has(key):
		var hashing := HashingContext.new()
		hashing.start(HashingContext.HASH_MD5)
		hashing.update(tileset["metatiles"]["bytes"])
		_named[key] = hashing.finish().hex_encode().left(8)
	return _named[key]


static func numbers(text: String) -> Array[int]:
	var out: Array[int] = []
	for part: String in text.split(" ", false):
		var last: int = int(part.get_slice("-", 1)) if "-" in part else int(part)
		for id: int in range(int(part.get_slice("-", 0)), last + 1):
			out.append(id)
	return out
