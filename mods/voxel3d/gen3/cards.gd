extends RefCounted

## Whoever stands on the map as cards on the stage, from the host's draw list.

const MOST: int = 1024
## The flat view's stand-ins for depth, which the stage has.
const FLAT_ONLY: Array[StringName] = [Gen3WorldDrawList.GRASS, Gen3WorldDrawList.SHADOW]
const LIT: Array[StringName] = [Gen3WorldDrawList.EMOTE]

var _textures: Dictionary = {}


func show(stage: RefCounted, list: Gen3WorldDrawList, stand: Callable) -> void:
	stage.begin_cards()
	stage.begin_shadow_casters()
	stage.begin_tracks()
	for row: Dictionary in list.rows():
		if row["role"] not in FLAT_ONLY:
			_add(stage, list, row, stand)
	stage.end_cards()
	stage.end_shadow_casters()
	stage.end_tracks()


func _add(stage: RefCounted, list: Gen3WorldDrawList, row: Dictionary, stand: Callable) -> void:
	var texture: Texture2D = _texture(list, row)
	if texture == null:
		return
	var at: Vector2 = row["ground"]
	if row["role"] == Gen3WorldDrawList.TRACK:
		stage.add_track(texture, stand.call(at, 0.0))
		return
	var ground: Vector3 = stand.call(at, float(row["lift"]))
	var anchor: Vector2 = -Vector2(row["offset"])
	stage.add_card(texture, ground, anchor)
	if row["role"] not in LIT:
		stage.add_shadow_caster(texture, ground, 1.0, anchor)


func _texture(list: Gen3WorldDrawList, row: Dictionary) -> Texture2D:
	var key: Array = row["key"]
	if not _textures.has(key):
		if _textures.size() >= MOST:
			_textures.clear()
		var shown: Image = list.picture(row)
		_textures[key] = ImageTexture.create_from_image(shown) if shown != null else null
	return _textures[key]
