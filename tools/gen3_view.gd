extends SceneTree

## Photographs places in a Generation 3 game through a view mod, in a real window,
## with the hardware's own picture of each beside it as `<prefix>_<n>_flat.png`.
##   <cartridge> <absolute out prefix> <group>.<number>.<x>.<y>... [mods=voxel3d] [wait=40]
##   [window=960x640] [options=voxel3d.camera:74.0] [wild=16:5] [foe=<trainer>]
##   [keys=600:a,640:a], a button pressed that many frames after a place opens

const Staging: GDScript = preload("staging.gd")
const Session: GDScript = preload("gen3_session.gd")
const Shot: GDScript = preload("gen3_shot.gd")
const HOLD: int = 4
const SCREEN: String = "res://game/gen3/gen3_game_screen.tscn"

var _data: GameData = null
var _args := PackedStringArray()
var _places: Array[PackedStringArray] = []
var _at: int = -1
var _left: int = 0
var _screen: Node = null


func _initialize() -> void:
	_args = OS.get_cmdline_user_args()
	if _args.size() < 3 or not _args[1].is_absolute_path():
		print("usage: <cartridge> <absolute out prefix> <group>.<number>.<x>.<y>...")
		quit(1)
		return
	Gen2ModHost.reset()
	_data = GameData.open_argument(_args[0])
	if _data == null:
		print("no cache for %s" % _args[0])
		quit(1)
		return
	for arg: String in _args.slice(2):
		if not "=" in arg:
			_places.append(arg.split("."))
	var window: PackedStringArray = Shot._named(_args, "window", "960x640").split("x")
	root.size = Vector2i(int(window[0]), int(window[1]))
	var host: Gen2ModHost = Gen2ModHost.instance()
	print("mods: %s" % str(Staging.load_mods(host, _data, Shot._named(_args, "mods", "voxel3d"))))
	host.activate_save(null)
	host.select_view(&"voxel3d")
	Shot._set_options(host, Shot._named(_args, "options", ""))


func _process(_delta: float) -> bool:
	if _data == null:
		return true
	_left -= 1
	_press(int(Shot._named(_args, "wait", "40")) - _left)
	if _left == 0:
		_take()
	if _left <= 0 and not _next():
		quit()
	return false


func _next() -> bool:
	_at += 1
	if _screen != null:
		_screen.queue_free()
		_screen = null
	if _at >= _places.size():
		return false
	var place: PackedStringArray = _places[_at]
	var session: RefCounted = Session.new()
	var began: int = Time.get_ticks_msec()
	if not session.open(_data, Session.events_for(_data), Vector2i(int(place[0]), int(place[1])), Vector2i(int(place[2]), int(place[3]))):
		print("%s did not open" % ".".join(place))
		return _next()
	_screen = (load(SCREEN) as PackedScene).instantiate()
	_screen.walk(session.game.field)
	root.add_child(_screen)
	_meet()
	print("%s: %d ms" % [".".join(place), Time.get_ticks_msec() - began])
	_left = int(Shot._named(_args, "wait", "40"))
	return true


func _meet() -> void:
	var wild: PackedStringArray = Shot._named(_args, "wild", "").split(":")
	var foe: String = Shot._named(_args, "foe", "")
	if wild.size() < 2 and foe.is_empty():
		return
	_screen.game.field.host.freeze_for_menu()
	_screen.game.events.controls_locked = true
	if foe.is_empty():
		_screen.game.take({"kind": "wild_battle", "species": int(wild[0]), "level": int(wild[1])})
	else:
		_screen.game.take({"kind": "trainer_battle", "opponent_a": int(foe), "opponent_b": 0, "defeat_a": 0, "defeat_b": 0, "victory": 0})


func _press(frame: int) -> void:
	for row: String in Shot._named(_args, "keys", "").split(",", false):
		if int(row.get_slice(":", 0)) in [frame, frame - HOLD]:
			var event := InputEventAction.new()
			event.action = PokeButton.ACTIONS[int(Session.KEYS[row.get_slice(":", 1)])]
			event.pressed = int(row.get_slice(":", 0)) == frame
			Input.parse_input_event(event)


func _take() -> void:
	_screen.game.picture().save_png("%s_%d_flat.png" % [_args[1], _at])
	root.get_texture().get_image().save_png("%s_%d.png" % [_args[1], _at])
	for problem: String in _screen.game.problems:
		print("problem: %s" % problem)
