extends SceneTree

## Plays a Generation 3 session with mods loaded and writes a picture at each `shot`.
##   <cartridge> <group> <number> <x> <y> <out prefix> keys=... [mods=all] [party=25,6] [items=13:5]
##   [options=quality_of_life.pc_access:1] [at=40]

const Staging: GDScript = preload("staging.gd")
const Session: GDScript = preload("gen3_session.gd")


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 6 or not args[5].is_absolute_path():
		print("usage: <cartridge> <group> <number> <x> <y> <absolute out prefix> keys=start,shot")
		quit(1)
		return
	Gen2ModHost.reset()
	var data: GameData = GameData.open_argument(args[0])
	if data == null:
		print("no cache for %s" % args[0])
		quit(1)
		return
	var host: Gen2ModHost = Gen2ModHost.instance()
	print("mods: %s" % str(Staging.load_mods(host, data, _named(args, "mods", "all"))))
	host.activate_save(null)
	var bound: Dictionary = {}
	for manifest: PokeModManifest in host.manifests():
		bound[manifest.id] = {}
	PokeModOptions.bind_run(bound)
	_set_options(host, _named(args, "options", ""))
	var session: RefCounted = Session.new()
	if not session.open(data, _events(data, args), Vector2i(int(args[1]), int(args[2])), Vector2i(int(args[3]), int(args[4]))):
		print("map %s,%s did not open" % [args[1], args[2]])
		quit(1)
		return
	for step: String in session.play(_named(args, "keys", "shot")):
		print("not a key: %s" % step)
	_write(session.shots, args[5])
	print("problems: %s, failures: %s" % [str(session.game.problems), str(Staging.refusals(host))])
	PokeModOptions.unbind_run()
	Gen3Mods.close()
	quit()


static func _named(args: PackedStringArray, name: String, otherwise: String) -> String:
	for arg: String in args:
		if arg.begins_with(name + "="):
			return arg.trim_prefix(name + "=")
	return otherwise


static func _events(data: GameData, args: PackedStringArray) -> Gen3EventData:
	var items: Dictionary = {}
	for pair: String in _named(args, "items", "").split(",", false):
		items[int(pair.get_slice(":", 0))] = maxi(int(pair.get_slice(":", 1)), 1)
	return Session.events_for(data, Array(_named(args, "party", "25,129,6").split(",", false)), items)


static func _set_options(host: Gen2ModHost, spec: String) -> void:
	for pair: String in spec.split(",", false):
		var name: String = pair.get_slice(":", 0)
		var set: Dictionary = host.set_option(
			StringName(name.get_slice(".", 0)), StringName(name.get_slice(".", 1)), str_to_var(pair.get_slice(":", 1))
		)
		if not bool(set.get("ok", false)):
			print("option refused: %s" % str(set))


static func _write(shots: Array[Image], prefix: String) -> void:
	for index: int in shots.size():
		shots[index].save_png("%s_%d.png" % [prefix, index])
