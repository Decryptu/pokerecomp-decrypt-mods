extends RefCounted

const Options := preload("options.gd")

const MARK_SUPER: Array[int] = [0x3C, 0x42, 0x81, 0x99, 0x99, 0x81, 0x42, 0x3C]
const MARK_RESISTED: Array[int] = [0x00, 0x10, 0x38, 0x38, 0x7C, 0x7C, 0xFE, 0x00]
const MARK_IMMUNE: Array[int] = [0x00, 0x42, 0x24, 0x18, 0x18, 0x24, 0x42, 0x00]

const WEATHER_SUN: Array[int] = [0x24, 0x18, 0x7E, 0xDB, 0xDB, 0x7E, 0x18, 0x24]
const WEATHER_RAIN: Array[int] = [0x00, 0x38, 0x7C, 0xFE, 0x7C, 0x00, 0x52, 0x24]
const WEATHER_SAND: Array[int] = [0x00, 0x7C, 0x02, 0x3C, 0x40, 0x3E, 0x00, 0x6A]
const WEATHER_HAIL: Array[int] = [0x10, 0x54, 0x38, 0xEE, 0x38, 0x54, 0x10, 0x00]
const WEATHER_TILES: Dictionary = {
	Gen2Weather.RAIN: WEATHER_RAIN,
	Gen2Weather.SUN: WEATHER_SUN,
	Gen2Weather.SANDSTORM: WEATHER_SAND,
	Gen2Weather.HAIL: WEATHER_HAIL,
}

## Generation I stages one SPECIAL, which the host mirrors onto both keys.
const STAGE_ORDERS: Dictionary = {
	RomRegistry.GEN1: [&"attack", &"defense", &"speed", &"sp_attack", &"accuracy", &"evasion"],
	RomRegistry.GEN2: [
		&"attack", &"defense", &"speed", &"sp_attack", &"sp_defense",
		&"accuracy", &"evasion",
	],
	RomRegistry.GEN3: [
		&"attack", &"defense", &"sp_attack", &"sp_defense", &"speed",
		&"accuracy", &"evasion",
	],
	RomRegistry.GEN4: [
		&"attack", &"defense", &"sp_attack", &"sp_defense", &"speed",
		&"accuracy", &"evasion",
	],
	RomRegistry.GEN5: [
		&"attack", &"defense", &"sp_attack", &"sp_defense", &"speed",
		&"accuracy", &"evasion",
	],
}
const STAGE_LABELS: Dictionary = {
	RomRegistry.GEN1: {&"sp_attack": "SPC"},
	RomRegistry.GEN2: {&"sp_attack": "SP.A", &"sp_defense": "SP.D"},
	RomRegistry.GEN3: {&"sp_attack": "SPA", &"sp_defense": "SPD", &"speed": "SPE"},
	RomRegistry.GEN4: {&"sp_attack": "SPA", &"sp_defense": "SPD", &"speed": "SPE"},
	RomRegistry.GEN5: {&"sp_attack": "SPA", &"sp_defense": "SPD", &"speed": "SPE"},
}
const SHARED_LABELS: Dictionary = {
	&"attack": "ATK",
	&"defense": "DEF",
	&"speed": "SPD",
	&"accuracy": "ACC",
	&"evasion": "EVA",
}
## Cells no cartridge draws on while the battle menu is open.
const GB_PLACES: Dictionary = {
	"enemy": Vector2i(13, 0), "player": Vector2i(1, 13), "last": 17, "weather": Vector2i(0, 5),
}
const GBA_PLACES: Dictionary = {
	"enemy": Vector2i(26, 0), "player": Vector2i(0, 7), "last": 13, "weather": Vector2i(0, 0),
}
## Of the top screen, where a line is two cells tall.
const DS_PLACES: Dictionary = {
	"enemy": Vector2i(28, 0), "player": Vector2i(0, 6), "last": 16, "weather": Vector2i(0, 0),
}

var _host: Gen2ModHost


func _init(host: Gen2ModHost) -> void:
	_host = host


func annotate_battle(snapshot: Dictionary) -> Array:
	var out: Array = []
	if Options.enabled(_host, Options.MOVE_GUIDE):
		out.append_array(_effectiveness(snapshot))
	if Options.enabled(_host, Options.STAT_STAGES):
		out.append_array(_stages(snapshot))
	if Options.enabled(_host, Options.WEATHER):
		out.append_array(_weather(snapshot))
	return out


func _effectiveness(snapshot: Dictionary) -> Array:
	var out: Array = []
	if String(snapshot.get("menu_stage", "")) != "move" \
		or not bool(snapshot.get("enemy_seen_before", false)):
		return out
	var rows: Array = snapshot.get("move_rows", []) as Array
	var neutral: int = int(snapshot.get("neutral", 10))
	var marks_at: Array = snapshot["move_marks_at"]
	for index: int in rows.size():
		var against: int = int((rows[index] as Dictionary).get("effectiveness", neutral))
		if against == neutral:
			continue
		var mark: Array[int] = MARK_IMMUNE if against == 0 else (
			MARK_SUPER if against > neutral else MARK_RESISTED
		)
		out.append({"tile": mark, "at": marks_at[index]})
	return out


func _stages(snapshot: Dictionary) -> Array:
	if not bool(snapshot.get("hud_visible", false)) \
		or String(snapshot.get("menu_stage", "")) != "main":
		return []
	var out: Array = []
	var generation: int = int(snapshot.get("generation", RomRegistry.GEN2))
	var places: Dictionary = _places(snapshot)
	if bool(snapshot.get("enemy_hud_visible", false)):
		out.append_array(_stage_side(
			snapshot.get("enemy_stages", {}) as Dictionary, generation, places["enemy"], places["last"], true
		))
	if bool(snapshot.get("player_hud_visible", false)):
		out.append_array(_stage_side(
			snapshot.get("player_stages", {}) as Dictionary, generation, places["player"], places["last"], generation >= RomRegistry.GEN3
		))
	return out


static func _places(snapshot: Dictionary) -> Dictionary:
	match int(snapshot.get("generation", 0)):
		RomRegistry.GEN3: return GBA_PLACES
		RomRegistry.GEN4, RomRegistry.GEN5: return DS_PLACES
	return GB_PLACES


func _stage_side(
	stages: Dictionary, generation: int, start: Vector2i, last: int, field: bool
) -> Array:
	var out: Array = []
	var at: Vector2i = start
	var labels: Dictionary = STAGE_LABELS[generation]
	for key: StringName in STAGE_ORDERS[generation]:
		if at.y > last:
			break
		var stage: int = int(stages.get(key, stages.get(String(key), 0)))
		if stage == 0:
			continue
		var placement: Dictionary = {
			"text": "%s%d" % [String(labels.get(key, SHARED_LABELS.get(key, ""))), stage],
			"at": at,
		}
		if field:
			placement["field"] = true
		out.append(placement)
		at += Vector2i(0, 2 if generation >= RomRegistry.GEN4 else 1)
	return out


func _weather(snapshot: Dictionary) -> Array:
	if not bool(snapshot.get("hud_visible", false)):
		return []
	var weather: int = int(snapshot.get("weather", 0))
	if not WEATHER_TILES.has(weather):
		return []
	return [{"tile": WEATHER_TILES[weather], "at": _places(snapshot)["weather"], "field": true}]
