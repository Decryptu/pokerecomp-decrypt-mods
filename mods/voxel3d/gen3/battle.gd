extends Control

## The place of a Generation 3 battle: the map it began on, behind the battlers,
## the boxes and the attacks the engine draws over it.

const Options: GDScript = preload("../options.gd")
const Diorama: GDScript = preload("../world/diorama.gd")
const Maps: GDScript = preload("maps.gd")
const Arena: GDScript = preload("arena.gd")

const SLICE_USEC: int = 4000
const PICTURES: int = 64
## What is off the tall grass here, which would stand as high as the battlers.
const MOWN: float = 6.5

var _world: Gen3WorldAPI = null
var _scene: Gen3BattleScene = null
var _stage: RefCounted = null
var _maps: RefCounted = null
var _arena: RefCounted = Arena.new()
var _screen := Rect2i()
var _textures: Dictionary = {}


func _init() -> void:
	_stage = Diorama.new()
	_stage.set_time_of_day(Gen2WorldPalette.TIME_DAY)
	_stage.camera.near = _arena.near()
	_stage.warm_crowns()
	_stage.surfaces()["blades"].set_shader_parameter("mown", MOWN)
	_maps = Maps.new(_stage)
	add_child(_stage.container)
	_read_options()
	Options.listen(_on_option_changed)


func set_native_size(size_pixels: Vector2i) -> void:
	size = Vector2(size_pixels)
	_stage.container.size = size


func set_screen_rect(rect: Rect2i) -> void:
	_screen = rect


func set_battle_data(data: GameData) -> bool:
	return data != null


func set_world_context(world: RefCounted) -> void:
	_world = world
	_maps.stand(_world, _world.art())
	_arena.settle(_maps.slab(), Vector2i(_world.player_position_cells()))


func set_view(scene: RefCounted) -> void:
	_scene = scene
	_textures.clear()
	refresh()


func set_tone(gain: Vector3, lift: Vector3) -> void:
	_stage.set_tone(gain, lift)


func refresh() -> void:
	if _scene == null or _world == null:
		return
	var ground: Gen3BattleLayer = _scene.stage.layers[3]
	_arena.shake(Vector2(ground.x, ground.y))
	_stage.camera.fov = _arena.fov(_stage.container.size.y / maxf(_screen.size.y, 1.0))
	_stage.aim_camera(_arena.eye(), _arena.target())
	_stage.begin_shadow_casters()
	for row: Dictionary in _scene.standing():
		_cast(row)
	_stage.end_shadow_casters()


func _process(delta: float) -> void:
	if is_visible_in_tree() and _world != null:
		_maps.advance(SLICE_USEC)
		_arena.advance(delta)


## The shadow of a picture, as large on the ground as it is drawn over it.
func _cast(row: Dictionary) -> void:
	var feet: Vector2i = row["feet"]
	var foot: Vector3 = _arena.ground_at(_stage.camera, _on_view(feet))
	var above: Vector3 = _arena.ground_at(_stage.camera, _on_view(feet + Vector2i.RIGHT))
	_stage.add_shadow_caster(_texture_of(row["picture"]), foot, foot.distance_to(above), Vector2(feet - (row["corner"] as Vector2i)))


## A pixel of the hardware's screen, in pixels of the view.
func _on_view(pixel: Vector2i) -> Vector2:
	var drawn: Vector2 = Vector2(_screen.position) + Vector2(pixel) * _screen.size.x / Arena.SCREEN.x
	return drawn * Vector2(_stage.viewport.size) / _stage.container.size


func _texture_of(picture: Image) -> Texture2D:
	if not _textures.has(picture):
		if _textures.size() >= PICTURES:
			_textures.clear()
		_textures[picture] = ImageTexture.create_from_image(picture)
	return _textures[picture]


func _read_options() -> void:
	_stage.set_render_scale(int(Options.value(Options.SCALE, Options.default_scale())))
	_maps.set_distance(int(Options.value(Options.DISTANCE, 0)))


func _on_option_changed(id: StringName, _key: StringName, _value: Variant) -> void:
	if id == Options.MOD_ID:
		_read_options()
