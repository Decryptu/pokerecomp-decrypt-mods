extends RefCounted

const Charm := preload("charm.gd")
const Policy := preload("policy.gd")

var _policy: Policy = null
var _host: Gen2ModHost = null


func register(host: Gen2ModHost, manifest: PokeModManifest) -> void:
	_host = host
	host.register_content(Gen2ContentOverlay.KIND_ITEM, manifest.id, Charm.number(host), {
		"name": "SHINY CHARM",
		"description": Charm.DESCRIPTION,
		"pocket": &"key",
		"field_menu": Gen2WorldPack.ITEMMENU_NOUSE,
		"permissions": Gen2WorldPack.CANT_SELECT | Gen2WorldPack.CANT_TOSS,
		"icon": int(Charm.STAR_PIECE.get(host.generation(), 0)),
	})
	_policy = Policy.new(host)
	host.register_shiny_rolls(manifest.id, _policy)
	host.subscribe(Gen2ModHost.CHANNEL_WORLD, manifest.id, _on_world_event)


func _on_world_event(event: Dictionary) -> void:
	var staged: Variant = event.get("event", {})
	if not staged is Dictionary:
		return
	if StringName((staged as Dictionary).get("type", &"")) != &"runtime_request":
		return
	var request: Variant = (staged as Dictionary).get("request", {})
	if not request is Dictionary:
		return
	if StringName((request as Dictionary).get("kind", &"")) != &"diploma_requested":
		return
	if _host == null or Charm.is_held(_host) or not Charm.is_earned(_host, request):
		return
	_host.request_item_gift(Charm.number(_host), 1)
