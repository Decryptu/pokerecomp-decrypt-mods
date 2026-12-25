extends Control

## Generation 3's world on the stage: its maps, whoever is on them, and the
## camera over the player.

const Options: GDScript = preload("../options.gd")
const Steering: GDScript = preload("../steering.gd")
const CameraRig: GDScript = preload("../world/camera_rig.gd")
const Diorama: GDScript = preload("../world/diorama.gd")
const Grid: GDScript = preload("../world/grid.gd")
const Maps: GDScript = preload("maps.gd")
const Cards: GDScript = preload("cards.gd")

const CELL: float = 16.0
const REACH_PIXELS: int = 640
const SLICE_USEC: int = 4000

var _world: Gen3WorldAPI = null
var _art: Gen3WorldArt = null
var _list: Gen3WorldDrawList = null
var _stage: RefCounted = null
var _maps: RefCounted = null
var _rig: RefCounted = null
var _cards: RefCounted = Cards.new()
var _held := Steering.Glide.new()
var _snap: float = 0.0
var _axes: Array = []
var _text_box := Rect2i()
var _screen := Rect2i()


func _init() -> void:
	_rig = CameraRig.new()
	_stage = Diorama.new()
	_stage.warm_crowns()
	_maps = Maps.new(_stage)
	_stage.set_time_of_day(Gen2WorldPalette.TIME_DAY)
	add_child(_stage.container)
	_read_options()
	Options.listen(_on_option_changed)
	Options.listen_actions(_on_action_changed)


## The 3D stage this view draws on, for a bench pricing one of its layers.
func stage() -> RefCounted:
	return _stage


func set_native_size(size_pixels: Vector2i) -> void:
	size = Vector2(size_pixels)
	_stage.container.size = Vector2(size_pixels)
	_clear_text_box()


func set_screen_rect(rect: Rect2i) -> void:
	_screen = rect
	_clear_text_box()


func set_text_box_rect(rect: Rect2i) -> void:
	_text_box = rect
	_clear_text_box()


## Moves the view up from under an open text box.
func _clear_text_box() -> void:
	var high: float = _stage.container.size.y
	if _text_box.size.y <= 0 or _screen.size.y <= 0 or high <= 0.0:
		_rig.pan_for_text_box(0.0, high)
		return
	var scaled: float = _screen.size.y / float(Gen3Canvas.SIZE.y)
	_rig.pan_for_text_box(_screen.position.y + _text_box.position.y * scaled, high, scaled)


func set_draw_list(list: RefCounted) -> void:
	_list = list


## How far past the screen the draw list tells of people.
func draw_reach_pixels() -> int:
	return REACH_PIXELS


func set_time_of_day(time_of_day: int) -> void:
	_stage.set_time_of_day(time_of_day)


func set_tone(gain: Vector3, lift: Vector3) -> void:
	_stage.set_tone(gain, lift)


func handle_world_input(event: InputEvent) -> bool:
	return _rig.handle_input(event)


func set_world(world: RefCounted, art: RefCounted = null) -> void:
	_world = world
	_art = art
	_maps.stand(_world, _art)
	refresh()


func refresh_animation() -> void:
	if _art == null or not _maps.slab() != null:
		return
	var changed: PackedInt32Array = _art.take_changed()
	if not changed.is_empty():
		_maps.slab().redraw(changed, _art)
	_maps.slab().swing(_art)


func refresh() -> void:
	if _world == null:
		return
	_frame()
	_cards.show(_stage, _list, _stand)


func _process(delta: float) -> void:
	if _world == null:
		return
	var held: Dictionary = _held.notches(delta, Options.strength)
	for command: StringName in held:
		_rig.steer_by(command, float(held[command]))
	_rig.advance(delta)
	_maps.advance(SLICE_USEC)
	_frame()


## A place on the maps, in pixels of the one the player is on, on its ground.
func _stand(at: Vector2, lift: float) -> Vector3:
	return _snapped(Vector3(at.x, _maps.height_at(at / CELL) + lift, at.y))


func _frame() -> void:
	var here: Vector2 = _world.player_position_cells() + Vector2.ONE * 0.5
	var ground := Vector3(here.x * CELL, _maps.height_at(here), here.y * CELL)
	_stage.set_walker(ground)
	if _maps.slab() != null:
		_maps.slab().set_walker(_stage.walker())
	_stage.camera.fov = _rig.fov()
	_snap = Grid.step(2.0 * _rig.distance() * tan(deg_to_rad(_rig.fov()) * 0.5), float(_stage.viewport.size.y))
	_axes = Grid.axes(_rig.offset())
	var focus: Vector3 = _snapped(ground + _rig.pan())
	_stage.aim_camera(focus + _rig.offset(), focus)


func _snapped(point: Vector3) -> Vector3:
	return Grid.snapped(point, _axes, _snap)


func _read_options() -> void:
	_stage.set_render_scale(int(Options.value(Options.SCALE, Options.default_scale())))
	_maps.set_distance(int(Options.value(Options.DISTANCE, 0)))
	_rig.set_wheel_sign(int(Options.value(Options.WHEEL, 1)))
	_rig.set_default_pitch(float(Options.value(Options.CAMERA, Options.CAMERA_VALUES[2])))


func _on_option_changed(id: StringName, key: StringName, _value: Variant) -> void:
	if id != Options.MOD_ID:
		return
	if key == Options.RECENTRE:
		_rig.steer(Steering.RESET)
	else:
		_read_options()


func _on_action_changed(id: StringName, key: StringName, pressed: bool) -> void:
	if id == Options.MOD_ID and pressed:
		_rig.steer(key)
