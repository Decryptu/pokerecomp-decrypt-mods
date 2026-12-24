extends SceneTree

## Every mod but the view, played on a Generation 3 cartridge through the
## engine's own session: <cartridge> [mod,...].

const Staging: GDScript = preload("staging.gd")
const Session: GDScript = preload("gen3_session.gd")

const CHECKS: Dictionary = {
	"linking_cord": [&"_cord_on_its_shelf", &"_cord_evolves"],
	"shiny_charm": [&"_charm_from_the_diploma"],
	"hidden_stats": [&"_stats_fit"],
	"quality_of_life": [&"_runs", &"_repel_renews", &"_field_moves", &"_pc_opens", &"_experience"],
	"catch_combo": [&"_combo_counts"],
	"achievements": [&"_page_opens"],
	"follower": [&"_follower_walks_and_is_petted"],
	"overworld_encounters": [&"_wild_is_met"],
}
const MASTER_BALL: int = 1
const REPEL: int = 86
const REPEL_STEPS: int = 100
const EXP_SHARE: int = 182
const HM01: int = 339
const TRADED: Dictionary = {64: 65, 67: 68, 75: 76, 93: 94}
const WILD: int = 19
const WILD_LEVEL: int = 12
const LONGEST: int = 6000
const RUN_FRAMES: int = 96
const STEP_FRAMES: int = 24
const EFFORT: Array = [252, 4, 0, 6, 252, 510]

var _data: GameData = null
var _host: Gen2ModHost = null
var _engine: StringName = &""
var _wrong: Array[String] = []
var _said: Dictionary = {}


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	Gen2ModHost.reset()
	_data = GameData.open_argument(args[0] if not args.is_empty() else "emerald")
	if _data == null or _data.generation != RomRegistry.GEN3:
		print("no Generation 3 cache for %s" % str(args))
		quit(1)
		return
	_engine = Gen3FieldInput.ENGINES[_data.id]
	for id: String in args[1].split(",") if args.size() > 1 else CHECKS.keys():
		_check_mod(id)
	print("%s: %s" % [_data.id, "ok" if _wrong.is_empty() else "FAILED"])
	quit(0 if _wrong.is_empty() else 1)


func _check_mod(id: String) -> void:
	for check: StringName in CHECKS[id]:
		Gen2ModHost.reset()
		_host = Gen2ModHost.instance()
		var before: int = _wrong.size()
		_expect(Staging.load_mods(_host, _data, id) == [id], "%s did not load" % id)
		_host.activate_save(null)
		PokeModOptions.bind_run({StringName(id): {}})
		_expect(call(check) == true, "%s stopped on an error" % check)
		PokeModOptions.unbind_run()
		Gen3Mods.close()
		print("  %-22s %-30s %s" % [id, String(check).trim_prefix("_"), "ok" if _wrong.size() == before else "WRONG"])


func _expect(holds: bool, otherwise: String) -> bool:
	if not holds:
		_wrong.append(otherwise)
		print("    ", otherwise)
	return holds


func _choose(id: StringName, options: Dictionary) -> void:
	for key: StringName in options:
		var answer: Dictionary = _host.set_option(id, key, options[key])
		_expect(bool(answer.get("ok", false)), "option %s refused: %s" % [key, str(answer)])


func _begin(events: Gen3EventData, map: Vector2i = Session.ROUTES[_engine][0], at: Vector2i = Session.ROUTES[_engine][1]) -> RefCounted:
	var session: RefCounted = Session.new()
	_expect(session.open(_data, events, map, at), "map %s did not open" % map)
	return session


## Plays on with [param button] every so often, and says whether [param done] came.
func _until(session: RefCounted, done: Callable, button: int = PokeButton.A) -> bool:
	for frame: int in LONGEST / int(Session.REST):
		if done.call():
			return true
		session.press(button)
	return false


func _cord() -> int:
	return _host.first_content_number()


func _charm() -> int:
	return _host.first_content_number() + 1


func _cord_on_its_shelf() -> bool:
	var shelves: GDScript = load("user://mods/linking_cord/shelves.gd")
	var counter: Dictionary = shelves.COUNTERS[_data.id]
	var session: RefCounted = _begin(Session.events_for(_data), counter["map"], Vector2i(-1, -1))
	for beside: Array in [[int(counter["beside"]), true], [MASTER_BALL, false]]:
		var goods: Array = _shelf(session, [int(beside[0])])
		_expect(goods.has(_cord()) == beside[1], "a counter selling %d has the shelf %s" % [beside[0], str(goods)])
	return true


func _shelf(session: RefCounted, items: Array) -> Array:
	session.game.take({"kind": "mart", "mode": "pokemart", "items": items})
	var mart: Gen3MartScreen = session.game.page() as Gen3MartScreen
	var goods: Array = [] if mart == null else mart.view.items.duplicate()
	_until(session, func() -> bool: return session.game.page() == null, PokeButton.B)
	return goods


func _cord_evolves() -> bool:
	for species: int in TRADED:
		var events: Gen3EventData = Session.events_for(_data, [species], {_cord(): 1})
		var session: RefCounted = _begin(events)
		session.game.field.host.freeze_for_menu()
		Gen3GameMenus.new(session.game).start_menu("bag")
		_until(session, func() -> bool: return int(events.party[0]["species"]) != species)
		_expect(int(events.party[0]["species"]) == TRADED[species], "the cord makes %d a %d" % [species, events.party[0]["species"]])
		_expect(not events.bag.has(_cord(), 1), "the cord is still in the bag")
	return true


func _charm_from_the_diploma() -> bool:
	var events: Gen3EventData = Session.events_for(_data)
	var session: RefCounted = _begin(events)
	var context: Dictionary = {"species": WILD, "level": WILD_LEVEL, "method": &"land", "map_group": 0, "map_number": 0}
	var plain: int = Gen2ModHost.shiny_roll_count(context)
	Gen3Mods.publish({"event": {"type": &"runtime_request", "request": {"kind": &"diploma_requested"}}})
	_expect(_until(session, func() -> bool: return events.bag.has(_charm(), 1)), "no charm came of the diploma")
	var rolls: int = Gen2ModHost.shiny_roll_count(context)
	_expect(plain == 1 and rolls == 3, "%d rolls without the charm and %d with it" % [plain, rolls])
	var pocket: StringName = Gen3Bag.kind_of_pocket(_data.id, events.bag.pocket_of(_charm()))
	_expect(pocket == &"key", "the charm goes to %s" % pocket)
	return true


func _stats_fit() -> bool:
	var events: Gen3EventData = Session.events_for(_data)
	var mon: Dictionary = events.party[0]
	mon["evs"] = EFFORT.duplicate()
	var area: Vector2i = (Gen3SummaryExtra.AREAS[_engine] as Rect2i).size
	var facts := Gen3SummaryFacts.new(_data, events)
	var build: Callable = _host.stats_pages()[0]["build"]
	var texts: Array[String] = []
	for placement: Dictionary in build.call(Gen3SummaryExtra.snapshot(_data, facts, mon, area)):
		var at: Vector2i = placement["at"]
		_expect(Rect2i(Vector2i.ZERO, area).has_point(at), "%s is outside the page's %s" % [str(placement), area])
		texts.append(String(placement["text"]))
	for value: Variant in EFFORT + (mon["ivs"] as Array) + [EFFORT.reduce(func(sum: int, one: int) -> int: return sum + one, 0)]:
		_expect(texts.has(str(int(value))), "the page never says %d" % int(value))
	return true


func _runs() -> bool:
	var walked: Array[int] = []
	for on: int in [0, 1]:
		_choose(&"quality_of_life", {&"run_shoes": on})
		var events: Gen3EventData = Session.events_for(_data)
		var session: RefCounted = _begin(events)
		walked.append(_walk(session, PokeButton.RIGHT, RUN_FRAMES, [PokeButton.B]))
	_expect(walked[1] > walked[0], "%d cells with the shoes on and %d without" % [walked[1], walked[0]])
	return true


## How many cells [param frames] of holding [param way] take the player.
func _walk(session: RefCounted, way: int, frames: int, held: Array = []) -> int:
	var avatar: Gen3PlayerAvatar = session.game.field.host.avatar
	var from: Vector2i = avatar.object().current
	var keys: Array[int] = [way]
	keys.append_array(held)
	session.wait(frames, keys)
	session.wait(Session.REST)
	var moved: Vector2i = (avatar.object().current - from).abs()
	return moved.x + moved.y


func _repel_renews() -> bool:
	_choose(&"quality_of_life", {&"auto_repel": 1})
	var events: Gen3EventData = Session.events_for(_data, Session.PARTY, {REPEL: 2})
	var session: RefCounted = _begin(events)
	var steps: int = int(Gen3FieldInput.FLAGS[_engine]["repel"])
	events.var_set(steps, 1)
	_expect(_walk(session, PokeButton.RIGHT, STEP_FRAMES) > 0, "the player never moved")
	_expect(_until(session, func() -> bool: return events.var_get(steps) > 1), "no REPEL was offered as the last one wore off")
	_expect(events.bag.counts()[REPEL] == 1 and events.var_get(steps) <= REPEL_STEPS, "a renewal left %s and %d steps" % [str(events.bag.counts()), events.var_get(steps)])
	return true


func _field_moves() -> bool:
	var events: Gen3EventData = Session.events_for(_data, Session.PARTY, {HM01: 1})
	var session: RefCounted = _begin(events)
	_expect(Gen3FieldMoves.offers(_data, events).is_empty(), "CUT is offered with the option off")
	_choose(&"quality_of_life", {&"field_moves": 1})
	_expect(not Gen3FieldMoves.offers(_data, events).is_empty(), "CUT is not offered by its HM")
	_expect(Gen3Mods.start_rows(_data, events).any(func(row: Dictionary) -> bool: return row["action"] == "moves"), "no MOVES row")
	session.game.push(session.game.open(&"mods", {"mode": &"moves"}))
	session.press(PokeButton.A)
	_expect(session.game.problems.is_empty(), "MOVES reports %s" % str(session.game.problems))
	return true


func _pc_opens() -> bool:
	var events: Gen3EventData = Session.events_for(_data)
	var session: RefCounted = _begin(events)
	_expect(not _start_row(events, "PC"), "a PC row with the option off")
	_choose(&"quality_of_life", {&"pc_access": 1})
	_expect(_start_row(events, "PC"), "no PC row")
	session.game.field.host.freeze_for_menu()
	Gen3GameMenus.new(session.game).start_menu(Gen3Mods.MOD_ROW + "quality_of_life")
	_expect(_until(session, func() -> bool: return session.game.field.menu.active), "the PC never listed whose to open")
	return true


static func _start_row_named(row: Dictionary, label: String) -> bool:
	return String(row["label"]) == label


func _start_row(events: Gen3EventData, label: String) -> bool:
	return Gen3Mods.start_rows(_data, events).any(_start_row_named.bind(label))


## What a catch pays, by what the options say of it.
func _experience() -> bool:
	var off: Array = _paid_for_a_catch({})
	var plain: Array = _paid_for_a_catch({&"catch_exp": 1})
	var doubled: Array = _paid_for_a_catch({&"catch_exp": 1, &"exp_scale": 2.0})
	var shared: Array = _paid_for_a_catch({&"catch_exp": 1, &"multi_exp": 1.0})
	print("    paid %s, %s, %s, %s" % [str(off), str(plain), str(doubled), str(shared)])
	_expect(off == [0, 0, 0], "a catch paid %s with the option off" % str(off))
	_expect(plain[0] > 0 and plain[1] == 0, "a catch paid %s" % str(plain))
	_expect(absi(doubled[0] - plain[0] * 2) <= 2, "twice %d is %d" % [plain[0], doubled[0]])
	_expect(shared[1] > 0 and shared[2] > 0, "everyone's share was %s" % str(shared))
	return true


func _paid_for_a_catch(options: Dictionary) -> Array:
	_choose(&"quality_of_life", {&"catch_exp": 0, &"exp_scale": 1.0, &"multi_exp": 0.0})
	_choose(&"quality_of_life", options)
	var events: Gen3EventData = Session.events_for(_data, Session.PARTY, {MASTER_BALL: 1})
	if options.has(&"multi_exp"):
		events.party[2]["item"] = EXP_SHARE
	var before: Array = events.party.map(func(mon: Dictionary) -> int: return mon["exp"])
	_expect(_catch(_begin(events)), "a MASTER BALL caught nothing")
	return range(before.size()).map(func(slot: int) -> int: return events.party[slot]["exp"] - before[slot])


## The bag's own way to a MASTER BALL, then no nickname. [member _said] keeps the lines.
func _catch(session: RefCounted) -> bool:
	var owned: int = session.game.events.party.size()
	_said.clear()
	session.meet(WILD, WILD_LEVEL)
	_until(session, func() -> bool: return _battle_asks(session))
	session.press(PokeButton.RIGHT)
	session.press(PokeButton.A)
	session.wait(Session.SETTLE)
	for turn: int in 2 if _engine == &"firered" else 1:
		session.press(PokeButton.RIGHT)
		session.wait(Session.SETTLE)
	session.press(PokeButton.A, 2)
	_until(session, _is_over.bind(session), PokeButton.B)
	return session.game.events.party.size() == owned + 1


func _is_over(session: RefCounted) -> bool:
	var battle: Gen3BattleScreen = session.game.page() as Gen3BattleScreen
	if battle != null:
		var line: PackedByteArray = battle.scene.box.printer.get("_text")
		_said[Gen3Text.decode_fixed(_data.id, line, 0, line.size())] = true
	return battle == null


static func _battle_asks(session: RefCounted) -> bool:
	var battle: Gen3BattleScreen = session.game.page() as Gen3BattleScreen
	return battle != null and battle.scene.box.page == Gen3BattleBox.ACTION


func _combo_counts() -> bool:
	for time: int in 2:
		_expect(_catch(_begin(Session.events_for(_data, Session.PARTY, {MASTER_BALL: 1}))), "a MASTER BALL caught nothing")
		_expect(_said.has("Catch Combo %d!" % (time + 1)), "catch %d says only %s" % [time + 1, str(_said.keys())])
	return true


func _page_opens() -> bool:
	var events: Gen3EventData = Session.events_for(_data)
	var session: RefCounted = _begin(events)
	_expect(_start_row(events, "ACHIEVEMENTS"), "no ACHIEVEMENTS row")
	session.game.field.host.freeze_for_menu()
	Gen3GameMenus.new(session.game).start_menu(Gen3Mods.MOD_ROW + "achievements")
	session.wait(Session.REST)
	_expect(session.game.page() is Gen3ModScreen, "the page did not open")
	_expect(_until(session, session.game.field.stands_free, PokeButton.B), "the field did not come back")
	return true


func _follower_walks_and_is_petted() -> bool:
	var session: RefCounted = _begin(Session.events_for(_data))
	var on_map: Gen3WorldMods = session.game.mods.on_map
	_expect(_walk(session, PokeButton.RIGHT, STEP_FRAMES) > 0, "the player never moved")
	var rows: Array = on_map.actors.sprites()
	if not _expect(rows.size() == 1, "%d followers are out" % rows.size()):
		return true
	session.press(PokeButton.LEFT)
	session.press(PokeButton.A)
	_expect(on_map.actors.sprites()[0].get("emote", -1) >= 0, "petting it brought no heart: %s" % str(on_map.actors.sprites()[0]))
	return true


func _wild_is_met() -> bool:
	var events: Gen3EventData = Session.events_for(_data)
	var session: RefCounted = _begin(events)
	var on_map: Gen3WorldMods = session.game.mods.on_map
	var entries: Array = on_map.encounters.entries()
	if not _expect(not entries.is_empty(), "no wild Pokémon walks the route"):
		return true
	var entry: Dictionary = entries[0]
	var met: Dictionary = on_map._met(Vector2i(entry["cell"]) + Gen3WorldAPI.OFFSET)
	_expect(int(met.get("species", 0)) == int(entry["species"]) and int(met.get("level", 0)) == int(entry["level"]), "%s is met as %s" % [str(entry), str(met)])
	session.game.field.host.freeze_for_menu()
	events.controls_locked = true
	session.game.take(met.merged({"kind": "wild_battle"}))
	_until(session, func() -> bool: return session.game.page() is Gen3BattleScreen)
	var battle: Gen3BattleScreen = session.game.page() as Gen3BattleScreen
	_expect(battle != null and int(battle.engine.setup["enemy"][0]["personality"]) == int(met["personality"]), "the battle is with another")
	_expect(battle != null and battle.engine.setup["area"] == met["area"], "the battle does not know it began in %s" % met["area"])
	return true
