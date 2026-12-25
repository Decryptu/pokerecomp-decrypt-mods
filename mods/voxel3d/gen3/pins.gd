extends RefCounted

## What no rule can tell of a tileset: a sample of the rock its cliffs are drawn
## in and each of its trees whole, for [code]marks.gd[/code] to know the rest by,
## and the few metatiles that are not what they look like.

## A fence's post and the rail beside it, as they are drawn in one of its metatiles.
const STONES: Dictionary = {
	"from": 329, "post": Rect2i(2, 5, 4, 8), "top": Rect2i(2, 5, 4, 1), "knob": Rect2i(3, 3, 2, 2), "rail": Rect2i(0, 6, 1, 3),
}
const LOGS: Dictionary = {"from": 657, "post": Rect2i(1, 7, 5, 8), "top": Rect2i(1, 4, 5, 3)}
const STEEL: Dictionary = {"from": 231, "post": Rect2i(1, 5, 6, 8), "top": Rect2i(2, 3, 4, 2), "rail": Rect2i(0, 6, 1, 4)}
const HOENN: Dictionary = {
	"cliffs": ["108 125"],
	"trees": [
		{"art": [[462, 463], [470, 471], [486, 487]], "rows": Vector2i(39, 44), "feet": "476 478 484 486 38 54"},
		{"art": [[14], [22]], "rows": Vector2i(23, 28)},
	],
	"face": "100 167",
	"alone": "3 27",
	"bloom": "4",
	"fences": [[STONES, {
		"308 329": "w e", "320": "nw sw", "322": "ne se", "313": "tw sw", "321": "te se", "306": "nw", "307": "ne",
		"328": "w e nw", "330": "w e ne", "312": "e sw", "314": "w se",
	}]],
}
const KANTO: Dictionary = {
	"cliffs": ["108 125"],
	"trees": [
		{"art": [[14, 15], [30, 31], [38, 39]], "rows": Vector2i(35, 43), "feet": "20 22 36 38"},
		{"art": [[19], [26], [35]], "rows": Vector2i(36, 42)},
	],
	"face": "169",
	"alone": "2 3 360 361",
	"bloom": "4",
	"fences": [[STEEL, {
		"214 215 223 231": "w e", "244": "nw sw", "245": "ne se", "236": "w e sw", "237": "w e se", "252": "w e nw", "253": "w e ne",
		"239": "w sw", "238": "e se", "247": "w nw", "246": "e ne", "309": "w e nw sw", "310": "w e ne se",
	}]],
}
const SPRING := "665-669 673-677 681-685 689-693 699 700 797"
const LAVARIDGE: Dictionary = {
	"bloom": "542 543",
	"fences": [[STONES, {"662": "w e", "659": "e ne", "660": "w nw", "645": "e sw", "647": "w se", "646": "tw sw", "661": "e nw"}]],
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
const EVER_GRANDE: Dictionary = {"cliffs": ["566 564"], "bloom": "656-663"}
const PETALBURG: Dictionary = {
	"bloom": "518 520-535",
	"fences": [
		[STONES, {"845": "w e", "803": "nw"}],
		[LOGS, {
			"657": "w e", "648": "nw sw", "650": "ne se", "640": "w e sw", "642": "w e se", "656": "w e nw", "658": "w e ne",
			"690": "nw", "689": "ne", "627": "w e nw sw",
		}],
	],
}
const FRONTIER_WEST: Dictionary = {"fences": [[STONES, {"559": "w e"}]]}
const FRONTIER_EAST: Dictionary = {"bloom": "562 563 567 608", "fences": [[STONES, {"804": "e sw", "800": "w se", "997": "w e nw", "999": "w e ne"}]]}
const PALLET: Dictionary = {
	"tree": "682 683 690 698",
	"fences": [[STEEL, {"644 647": "w e", "682": "nw sw", "683": "ne se", "690": "nw", "698": "ne"}]],
}
const CERULEAN: Dictionary = {"fences": [[STEEL, {"743": "w e"}]]}
const VERMILION: Dictionary = {"fences": [[STEEL, {"648 649": "w e"}]]}
const LAVENDER: Dictionary = {
	"fences": [[STEEL, {"728": "w e", "822 823": "w e sw se", "830": "nw sw ne se", "831": "w e nw ne"}]],
}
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
const CANYON: Dictionary = {
	"cliffs": ["844 858"],
	"fences": [[STEEL, {"813": "w e", "811": "w e nw sw", "812": "e ne", "814": "w nw"}]],
}
const FOREST: Dictionary = {
	"bloom": "642",
	"trees": [
		{"art": [[8, 641, 9], [648, 665, 650], [672, 673, 674], [675, 676, 677]], "rows": Vector2i(46, 54), "feet": "675 664"},
	],
}
const SAFARI: Dictionary = {
	"fences": [[STEEL, {"822": "w e", "823": "w e se"}]],
	"trees": [
		{"art": [[797, 798, 799], [773, 774, 775], [781, 782, 783]], "rows": Vector2i(24, 38), "feet": "781 805 765"},
	],
}
const RUSTBORO: Dictionary = {"thing": "553 660", "whole": "544-546 552-554 560 561 563 570 575 583 648-653 656-661"}
const RUBY_VERDANTURF: Dictionary = {
	"bloom": "518 520-535", "fences": PETALBURG["fences"], "thing": "912 913", "whole": "904-908 912-914 920 921",
}
const CELADON: Dictionary = {"thing": "717-728", "low": "717-728", "fences": [[STEEL, {"851": "w e nw", "852": "w e ne"}]]}
## By the first eight digits of the MD5 of a tileset's metatiles.
const TILESETS: Dictionary = {
	"54d276c8": PETALBURG, "219cbe8b": FRONTIER_WEST, "ed03ed77": FRONTIER_EAST,
	"833085f3": PALLET, "48820eb9": CERULEAN, "0245e553": VERMILION, "f0f4cf07": LAVENDER,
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
const NAMES: Dictionary = {"flat": 0, "face": 4, "edge": 5, "slope": 6, "tree": 7, "thing": 8, "hung": 9, "bloom": 11}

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
## `{id: {style, marks}}` of each cell a fence runs through, for [code]fences.gd[/code].
var fences: Dictionary = {}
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
	for built: Array in table.get("fences", []):
		_add_fence(built[0], built[1])
	dry = dry or table.get("dry", false)


func _add_fence(style: Dictionary, cells: Dictionary) -> void:
	for ids: String in cells:
		for id: int in numbers(ids):
			fences[id] = {"style": style, "marks": (cells[ids] as String).split(" ")}
			_kinds[id] = _kinds.get(id, NAMES["thing"])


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
