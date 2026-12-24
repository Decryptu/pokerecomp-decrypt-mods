extends RefCounted

const IV_COLUMN: int = 8
const ROW_STEP: int = 2

const ROWS: Array[String] = ["HP", "ATTACK", "DEFENSE", "SP. ATK", "SP. DEF", "SPEED"]
const KEYS: Array[String] = [
	"hp", "attack", "defense", "special_attack", "special_defense", "speed",
]


static func build(page: Dictionary) -> Array:
	var born: Dictionary = page.get("ivs", {})
	var trained: Dictionary = page.get("evs", {})
	var ev_column: int = (page["area"] as Rect2i).size.x - 1
	var out: Array = _row(0, "", "IV", "EV", ev_column)
	var total: int = 0
	for index: int in ROWS.size():
		var key: String = KEYS[index]
		total += int(trained.get(key, 0))
		out += _row(index + 1, ROWS[index], str(int(born.get(key, 0))), str(int(trained.get(key, 0))), ev_column)
	return out + _row(ROWS.size() + 1, "TOTAL", "", str(total), ev_column)


static func _row(line: int, name: String, iv: String, ev: String, ev_column: int) -> Array:
	return [
		{"text": name, "at": Vector2i(0, line * ROW_STEP)},
		{"text": iv, "at": Vector2i(IV_COLUMN, line * ROW_STEP), "right": true},
		{"text": ev, "at": Vector2i(ev_column, line * ROW_STEP), "right": true},
	]
