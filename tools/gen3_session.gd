extends RefCounted

## A Generation 3 game with no screen around it: the engine's own session, stood
## on a map with a party, a bag and every badge, and driven a frame at a time.

const Staging: GDScript = preload("staging.gd")

const KEYS: Dictionary = {
	"a": PokeButton.A, "b": PokeButton.B, "start": PokeButton.START,
	"select": PokeButton.SELECT, "up": PokeButton.UP, "down": PokeButton.DOWN,
	"left": PokeButton.LEFT, "right": PokeButton.RIGHT,
}
const NONE: Array[int] = []
## The first route by its map and a cell with room to run and grass within reach.
const ROUTES: Dictionary = {
	&"ruby": [Vector2i(0, 16), Vector2i(2, 8)],
	&"emerald": [Vector2i(0, 16), Vector2i(2, 8)],
	&"firered": [Vector2i(3, 19), Vector2i(10, 12)],
}
const PARTY: Array[int] = [25, 129, 6]
const LEVEL: int = 40
const BADGES: int = 8
const SPECIES: int = 386
const SETTLE: int = 90
## Between two presses, past the longest key delay a menu asks for.
const REST: int = 14

var game: Gen3Game
var shots: Array[Image] = []


static func events_for(data: GameData, species: Array = PARTY, items: Dictionary = {}) -> Gen3EventData:
	var events: Gen3EventData = Gen3NewGame.events(data, {"player_name": "RED", "rival_name": "BLUE"})
	var engine: StringName = Gen3FieldInput.ENGINES[data.id]
	for name: String in ["pokemon", "pokedex", "pokenav"]:
		if Gen3FieldInput.FLAGS[engine].has(name):
			events.flag_set(int(Gen3FieldInput.FLAGS[engine][name]))
	for badge: int in BADGES:
		events.flag_set(int(Gen3PartyScreen.BADGE_FLAGS[engine]) + badge)
	for number: Variant in species:
		events.party.append(Gen3Mon.create(data, int(number), LEVEL, events.random, {"ot_name": "RED", "ot_id": events.trainer_id}))
	for number: int in range(1, SPECIES + 1):
		events.dex_seen[number] = true
	for item: int in items:
		events.bag.add(item, int(items[item]))
	return events


## [param at] of -1, -1 lets the map's first warp say where to stand.
func open(data: GameData, events: Gen3EventData, map: Vector2i, at: Vector2i) -> bool:
	var field: Gen3FieldScreen = Gen3NewGame.enter(
		data, events, Gen3Warp.record(map.x, map.y, 0 if at.x < 0 else -1, at.x, at.y)
	)
	if field == null:
		return false
	game = Gen3Game.new(field)
	wait(SETTLE)
	return true


func wait(frames: int, held: Array[int] = NONE) -> void:
	for frame: int in frames:
		game.frame(held, NONE)


func press(button: int, times: int = 1) -> void:
	for time: int in times:
		var keys: Array[int] = [button]
		game.frame(keys, keys)
		wait(REST)


## `start,down*3,a,wait=30,hold=b+right*40,wild=16:5,shot`, in order. Answers what it could not read.
func play(script: String) -> Array[String]:
	var unread: Array[String] = []
	for raw: String in script.split(",", false):
		if not _step(raw.strip_edges()):
			unread.append(raw)
	return unread


func _step(step: String) -> bool:
	if step == "shot":
		shots.append(game.picture().duplicate())
		return true
	var parts: PackedStringArray = step.split("*")
	var times: int = int(parts[1]) if parts.size() > 1 else 1
	if parts[0].begins_with("wait="):
		wait(int(parts[0].trim_prefix("wait=")))
		return true
	if parts[0].begins_with("wild="):
		meet(int(step.get_slice("=", 1).get_slice(":", 0)), int(step.get_slice(":", 1)))
		return true
	if parts[0].begins_with("hold="):
		wait(times, _buttons(parts[0].trim_prefix("hold=")))
		return true
	if not KEYS.has(parts[0]):
		return false
	press(int(KEYS[parts[0]]), times)
	return true


## The field's own request for a wild battle, as a step in the grass makes it.
func meet(species: int, level: int) -> void:
	game.field.host.freeze_for_menu()
	game.events.controls_locked = true
	game.take({"kind": "wild_battle", "species": species, "level": level})


static func _buttons(names: String) -> Array[int]:
	var out: Array[int] = []
	for name: String in names.split("+", false):
		out.append(int(KEYS[name]))
	return out
