extends Control

const Options: GDScript = preload("../options.gd")
const Steering: GDScript = preload("../steering.gd")

const Profiles: GDScript = preload("../shape/profiles.gd")
const TileShapeScript: GDScript = preload("../shape/tile_shape.gd")
const MapSourceScript: GDScript = preload("../shape/map_source.gd")
const AtlasScript: GDScript = preload("../shape/atlas.gd")
const MesherScript: GDScript = preload("../shape/mesher.gd")
const CameraRigScript: GDScript = preload("camera_rig.gd")
const DioramaScript: GDScript = preload("diorama.gd")
const Grid: GDScript = preload("grid.gd")
const TransitionScript: GDScript = preload("transition.gd")
const SpriteCards: GDScript = preload("sprite_cards.gd")

const CELL: float = 16.0
const TILE: float = 8.0

const FIELD_OPACITY: float = 0.75
const CONNECTED_REACH_PIXELS: int = 2400

var _world: Gen2WorldAPI = null
var _animation: Gen2WorldAnimation = null

## The surface pixel a drawn position is put on, and the camera's own two screen
## axes it is measured in. See `grid.gd`.
var _snap: float = 0.0
var _axes: Array = []
var _time_of_day: int = Gen2WorldPalette.TIME_MORNING

var _stage: RefCounted = null
var _atlas: RefCounted = null
var _mesher: RefCounted = null
var _rig: RefCounted = null
var _held := Steering.Glide.new()
var _shape: RefCounted = null

var _draw_list: Gen2WorldDrawList = null
var _cards: RefCounted = SpriteCards.new()
var _shape_tileset: StringName = &""

var _draw_cells: int = 0
var _window_centre := Vector2i.MAX
var _outside: bool = true

const BUILD_BUDGET_USEC: int = 4000
const FIRST_BUILD_BUDGET_USEC: int = 12000
var _building: bool = false
var _resolving: bool = false
var _recolouring: bool = false
var _standing: bool = false
var _first_build: bool = true
var _drawn_revision: int = -1
var _band_offset: float = 0.0
var _flooded: bool = false
var _chunks: Array = []
var _water: Array = []
var _tufts: Array = []
var _text_box := Rect2i()
var _screen_rect := Rect2i()
var _interface_masked: bool = false
var _transition: Control = null
var _fade_order: int = Gen2WorldPalette.FADE_IDENTITY
var _transition_order: int = Gen2BattleTransition.IDENTITY
var _pending_hole := Rect2()
const NO_MAP := Vector2i(-1, -1)
var _resolved_map := NO_MAP
## What the working mesher read, and the meshers last replaced with theirs,
## most recent last, so walking back out of a building stands the map it left
## without measuring it again. A measure always starts in a mesher of its own.
const KEPT_MAPS: int = 2
var _mesher_state: Array = []
var _kept: Array = []
## The mesher whose terrain is on the stage, which walkers stand on while the
## working one measures, or none while the stage is empty.
var _stood: RefCounted = null


func _init() -> void:
	_atlas = AtlasScript.new()
	_mesher = MesherScript.new()
	_rig = CameraRigScript.new()
	_stage = DioramaScript.new()
	_stage.warm_tufts()
	add_child(_stage.container)
	_transition = TransitionScript.new()
	add_child(_transition)
	_read_options()
	Options.listen(_on_option_changed)
	Options.listen_actions(_on_action_changed)


## The 3D stage this view draws on, for a bench pricing one of its layers.
func stage() -> RefCounted:
	return _stage


func uses_hardware_viewport() -> bool:
	return false


func interface_opacity() -> float:
	return FIELD_OPACITY


func set_text_box_rect(rect: Rect2i) -> void:
	_text_box = rect
	_apply_text_box()


func set_screen_rect(rect: Rect2i) -> void:
	_screen_rect = rect
	_transition.place(_screen_place())
	_apply_text_box()
	_apply_interface_mask()


## The wipe alone: which sprites it leaves standing is in the draw list.
func set_transition(
	cells: PackedByteArray, tiles: PackedByteArray, palette: PackedColorArray,
	_sprites: int = Gen2BattleTransition.SPRITES_ALL, _opponent: int = -1,
	order: int = Gen2BattleTransition.IDENTITY,
	sources: PackedInt32Array = PackedInt32Array()
) -> void:
	_transition.place(_screen_place())
	_transition.set_frame(
		cells, tiles, Gen2WorldPalette.fade_palette(palette, order), sources,
		_stage.picture(), _stage.container.size
	)
	_transition_order = order
	_apply_flash()


func clear_transition() -> void:
	_transition.clear()
	_transition_order = Gen2BattleTransition.IDENTITY
	_apply_flash()

@warning_ignore("unused_parameter")
func set_fade(order: int, white_fill: bool = false) -> void:
	if order == _fade_order:
		return
	_fade_order = order
	_apply_flash()


func _apply_flash() -> void:
	_stage.set_flash(_flash_bytes(_compose_orders(_fade_order, _transition_order)))


static func _compose_orders(first: int, second: int) -> int:
	if first == Gen2BattleTransition.IDENTITY:
		return second
	if second == Gen2BattleTransition.IDENTITY:
		return first
	var out: int = 0
	for level: int in 4:
		var through: int = (second >> (level * 2)) & 3
		out |= ((first >> (through * 2)) & 3) << (level * 2)
	return out


static func _flash_bytes(order: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(7)
	out.fill(order & 0xFF)
	return out


func set_interface_masked(masked: bool) -> void:
	_interface_masked = masked
	_apply_interface_mask()


func _apply_interface_mask() -> void:
	_stage.set_interface_mask(_screen_rect, _interface_masked)


func _screen_place() -> Rect2i:
	if _screen_rect.size.x > 0 and _screen_rect.size.y > 0:
		return _screen_rect
	return Rect2i(Vector2i.ZERO, Vector2i(_stage.container.size))


func _apply_text_box() -> void:
	var height: float = _stage.container.size.y
	if _text_box.size.y <= 0 or _text_box.position.y <= 0:
		_rig.pan_for_text_box(0.0, float(Gen2Screen.HEIGHT))
		return
	if _screen_rect.size.y <= 0 or height <= 0.0:
		_rig.pan_for_text_box(float(_text_box.position.y), float(Gen2Screen.HEIGHT))
		return
	var per_pixel: float = float(_screen_rect.size.y) / float(Gen2Screen.HEIGHT)
	_rig.pan_for_text_box(
		float(_screen_rect.position.y) + float(_text_box.position.y) * per_pixel,
		height, per_pixel
	)


func set_native_size(size_pixels: Vector2i) -> void:
	size = Vector2(size_pixels)
	_stage.container.size = Vector2(size_pixels)
	_transition.place(_screen_place())
	_apply_text_box()
	_apply_interface_mask()


func set_draw_list(list: Gen2WorldDrawList) -> void:
	_draw_list = list


## The neighbouring maps' people the draw list carries, as far out as the far
## field draws their ground.
func draw_reach_pixels() -> int:
	return CONNECTED_REACH_PIXELS


func set_world(world: Gen2WorldAPI, animation: Gen2WorldAnimation = null) -> void:
	_world = world
	_animation = animation
	_cards.clear()
	_rebuild()


func set_time_of_day(time_of_day: int) -> void:
	_time_of_day = clampi(time_of_day, 0, 3)
	_stage.set_time_of_day(_time_of_day)
	_stage.far_field().set_time_of_day(_time_of_day)
	if _build_atlas():
		_stage.set_texture(_atlas.texture)
		_apply_background()
		if _mesher != null:
			_mesher.begin_recolour(_atlas)
			_recolouring = true
			_bank()


func refresh_animation() -> void:
	if _world == null:
		return
	if _atlas.refresh_animation(
		_world.data, _world.current_map, _world.current_tileset,
		_time_of_day, _animation
	):
		_stage.set_texture(_atlas.texture)
		_apply_background()


func refresh() -> void:
	_follow_map_edits()
	_frame_camera()
	_rebuild_actors()


func handle_world_input(event: InputEvent) -> bool:
	return _rig.handle_input(event)


func _process(delta: float) -> void:
	_glide(delta)
	_rig.advance(delta)
	if _resolving:
		_advance_resolve()
		return
	_follow_map_edits()
	_advance_build()
	_advance_recolour()
	_recentre_window()
	_frame_camera()
	_rebuild_actors()


func _read_options() -> void:
	_draw_cells = int(Options.value(Options.DISTANCE, 0))
	_stage.set_render_scale(int(Options.value(Options.SCALE, Options.default_scale())))
	_rig.set_wheel_sign(int(Options.value(Options.WHEEL, 1)))
	_rig.set_default_pitch(float(Options.value(Options.CAMERA, Options.CAMERA_VALUES[1])))
	_stage.set_depth_of_field(dof_mode, dof_radius, dof_near, dof_far)


func _on_option_changed(id: StringName, key: StringName, value: Variant) -> void:
	if id != Options.MOD_ID:
		return
	match key:
		Options.DISTANCE:
			_draw_cells = int(value)
			_window_centre = Vector2i.MAX
			_recentre_window()
		Options.SCALE:
			_stage.set_render_scale(int(value))
		Options.WHEEL:
			_rig.set_wheel_sign(int(value))
		Options.CAMERA:
			_rig.set_default_pitch(float(value))
		Options.RECENTRE:
			_rig.steer(Steering.RESET)


func _on_action_changed(id: StringName, key: StringName, pressed: bool) -> void:
	if id != Options.MOD_ID or not pressed:
		return
	_rig.steer(key)


func _glide(delta: float) -> void:
	var held: Dictionary = _held.notches(delta, Options.strength)
	for command: StringName in held:
		_rig.steer_by(command, float(held[command]))


func _build_atlas() -> bool:
	if _world == null or _world.current_map == null or _world.current_tileset == null:
		return false
	if not _atlas.build(
		_world.data, _world.current_map, _world.current_tileset,
		_time_of_day, _animation, _world.gen1_last_map(), _world.gen1_map_pal_offset
	):
		return false
	_apply_background()
	return true


func _apply_background() -> void:
	if _outside:
		_stage.set_background(_atlas.background(), true, _atlas.sky_ramp())
	else:
		_stage.set_background(_atlas.void_color(), false)


func _rebuild() -> void:
	_standing = false
	_resolve()


func _resolve() -> void:
	_building = false
	if _world == null or _world.current_map == null or _world.current_tileset == null:
		_clear_stage()
		_resolved_map = NO_MAP
		_stage.far_field().configure(null, _time_of_day, true)
		return
	var map := Vector2i(_world.current_map.group, _world.current_map.number)
	if map != _resolved_map:
		_clear_stage()
		_resolved_map = map
	_drawn_revision = _draw_list.drawn_revision() if _draw_list != null else -1
	var tileset: StringName = _world.current_tileset.name
	if _shape == null or tileset != _shape_tileset:
		_shape = TileShapeScript.new(Profiles.of(_world.data), tileset)
		_shape_tileset = tileset
	var source: RefCounted = MapSourceScript.new(_world)
	source.set_draw_list(_draw_list)
	_outside = source.outside()
	if _build_atlas():
		_stage.set_texture(_atlas.texture)
	_stage.far_field().configure(_world, _time_of_day, _outside, _atlas)
	_stage.set_time_of_day(_time_of_day)
	_measure(source)
	_window_centre = Vector2i.MAX
	_resolving = true
	_advance_resolve()


## A mesher that read this state already keeps its measure, and one taken back
## from the kept list only wears the atlas again. Anything else is measured in a
## new mesher, so the one standing is never measured under the walkers.
func _measure(source: RefCounted) -> void:
	var state: Array = source.live_state()
	if not state.is_empty() and state == _mesher_state:
		return
	if not _mesher_state.is_empty():
		_kept.append([_mesher_state, _mesher])
	_mesher_state = state
	_mesher = _take_kept(state)
	if _mesher != null:
		_mesher.begin_recolour(_atlas)
		_recolouring = true
		return
	_mesher = MesherScript.new()
	_mesher.begin_resolve(source, _shape)


func _take_kept(state: Array) -> RefCounted:
	var found: RefCounted = null
	for index: int in range(_kept.size() - 1, -1, -1):
		if _kept[index][0] == state:
			found = _kept[index][1]
			_kept.remove_at(index)
			break
	while _kept.size() > KEPT_MAPS:
		_kept.pop_front()
	return found


## Another map's terrain no longer describes the world, and would wear this
## map's atlas until the new one stands, so it goes when the new map is read.
func _clear_stage() -> void:
	_stood = null
	_stage.set_terrain([])
	_stage.set_water([])
	_stage.set_tufts([])
	_stage.set_models([])


## A `changeblock` (a Cut tree, an opened door, a gate), a tile the screen
## writes, or a band starting or stopping its scroll edits the loaded map without
## a new `set_world`, and the terrain standing stays up until its replacement is
## built.
func _follow_map_edits() -> void:
	if _world == null or _draw_list == null or _resolving:
		return
	if _draw_list.drawn_revision() != _drawn_revision:
		_resolve()


## Measuring a map is sliced the way emitting it is, except on the first build,
## which runs whole rather than opening on an empty world.
func _advance_resolve() -> void:
	if not _resolving:
		return
	var done: bool = false
	while not done:
		done = _mesher.resolve_step(FIRST_BUILD_BUDGET_USEC)
		if not _first_build:
			break
	if not done:
		return
	_resolving = false
	_recentre_window()
	refresh()


func _recentre_window() -> void:
	if _world == null or _building or _resolving \
			or _mesher.size_tiles() == Vector2i.ZERO:
		return
	if _draw_cells <= 0:
		if _window_centre == Vector2i.MAX:
			_window_centre = Vector2i.ZERO
			_stage.set_view_distance(0.0)
			_begin_terrain(Rect2i())
		return
	var at := Vector2i(_world.player_position_cells().floor())
	var margin: int = maxi(4, _draw_cells / 3)
	if _window_centre != Vector2i.MAX \
			and absi(at.x - _window_centre.x) <= margin \
			and absi(at.y - _window_centre.y) <= margin:
		return
	_window_centre = at
	var span: int = _draw_cells * 2 + 1
	_stage.set_view_distance(float(_draw_cells) * CELL, true)
	_begin_terrain(Rect2i(
		(at - Vector2i(_draw_cells, _draw_cells)) * Gen2Layout.MAP_BLOCK_CELL_WIDTH,
		Vector2i(span, span) * Gen2Layout.MAP_BLOCK_CELL_WIDTH
	))

static var far_trees: bool = true

static var dof_mode: int = 1
static var dof_radius: float = 4.0
static var dof_near: float = 900.0
static var dof_far: float = 2600.0


func _dress_far_field() -> void:
	var far: RefCounted = _stage.far_field()
	if far == null:
		return
	far.set_far_trees(far_trees)
	if not far_trees:
		return
	var tree: Array = _mesher.far_tree()
	if tree.size() == 2:
		far.set_far_tree(
			tree[0] as Mesh, _stage.foliage_material(tree[1] as Texture2D)
		)
	else:
		far.set_far_tree(null, null)


func _begin_terrain(window: Rect2i) -> void:
	_chunks = []
	_water = []
	_tufts = []
	_stage.far_field().set_stamped_bounds(_stamped_pixels())
	var focus: Vector2i = Vector2i(_world.player_position_cells().floor()) \
		* Gen2Layout.MAP_BLOCK_CELL_WIDTH
	if not _mesher.begin_emit(_atlas, window, focus):
		_pending_hole = Rect2()
		_stood = _mesher
		_stage.set_terrain([])
		_stage.set_water([])
		_stage.set_tufts([])
		_stage.far_field().set_hole(Rect2())
		_standing = false
		return
	_pending_hole = _hole_pixels()
	_building = true
	_advance_build()


func _advance_build() -> void:
	if not _building:
		return
	var done: bool = false
	while true:
		done = _mesher.emit_step(
			BUILD_BUDGET_USEC if _standing else FIRST_BUILD_BUDGET_USEC
		)
		_chunks.append_array(_mesher.take_chunks())
		_water.append_array(_mesher.take_water())
		_tufts.append_array(_mesher.take_tufts())
		if done or not _first_build:
			break
	if done or not _standing:
		_stood = _mesher
		_stage.far_field().set_hole(_pending_hole)
		_stage.set_terrain(_chunks)
		_stage.set_water(_water)
		_bank()
		_stage.set_tufts(_tufts)
		_stage.set_models(_mesher.take_models())
	if done:
		_building = false
		_standing = true
		_first_build = false
		_dress_far_field()


func _advance_recolour() -> void:
	if not _recolouring:
		return
	if _mesher == null or _mesher.recolour_step(BUILD_BUDGET_USEC):
		_recolouring = false


func _frame_camera() -> void:
	if _world == null:
		return
	var here: Vector3 = _walker()
	_stage.set_walker(here)
	_stage.camera.fov = _rig.fov()
	_measure_grid()
	var focus: Vector3 = _snapped(here + _rig.pan())
	_stage.aim_camera(focus + _rig.offset(), focus)
	_stage.advance_far_field(focus)


func _measure_grid() -> void:
	_snap = Grid.step(
		2.0 * _rig.distance() * tan(deg_to_rad(_rig.fov()) * 0.5),
		float(_stage.viewport.size.y)
	)
	_axes = Grid.axes(_rig.offset())


func _snapped(point: Vector3) -> Vector3:
	return Grid.snapped(point, _axes, _snap)


func _stamped_pixels() -> Rect2:
	var bounds: Rect2i = _mesher.stamped_bounds_tiles()
	if bounds.size.x <= 0 or bounds.size.y <= 0:
		return Rect2()
	return Rect2(Vector2(bounds.position) * TILE, Vector2(bounds.size) * TILE)


func _hole_pixels() -> Rect2:
	var bounds: Rect2i = _mesher.emitted_bounds_tiles()
	if bounds.size.x <= 0 or bounds.size.y <= 0:
		return Rect2()
	return Rect2(Vector2(bounds.position) * TILE, Vector2(bounds.size) * TILE)


## Where a walker stands. A step in flight is asked for as the two CELLS it runs
## between rather than as one fractional cell, because a fold is a step function
## of that cell and a crossing would land between two of its values and cut. Both
## ends through the geometry, and the move between them rides. [param shift] puts
## a neighbouring map's own cell numbering into this one's, and reaches the span
## as well as the position: a span answers the cells of the map its object is on.
func _ground(
	cells: Vector2, span: Dictionary = {}, shift: Vector2 = Vector2.ZERO
) -> Vector3:
	var at: Vector2 = cells + shift
	if _stood == null:
		return Vector3(at.x * CELL + CELL * 0.5, 0.0, at.y * CELL + CELL * 0.5)
	if span.is_empty():
		return _stood.standing_at(at)
	return _stood.standing_at(Vector2(span["from"] as Vector2i) + shift).lerp(
		_stood.standing_at(Vector2(span["to"] as Vector2i) + shift),
		float(span["progress"])
	)


func _walker() -> Vector3:
	return _ground(_world.player_position_cells(), _world.player_step_span())


func _rebuild_actors() -> void:
	if _world == null or _draw_list == null:
		return
	_stage.begin_cards()
	_stage.begin_shadow_casters()
	for card: Dictionary in _cards.cards(_draw_list):
		var ground: Vector3 = _snapped(_ground(card["position_cells"], card["span"]))
		_stage.add_card(card["texture"], ground, card["anchor"])
		if card["caster"] != null:
			_stage.add_shadow_caster(card["caster"], ground, 1.0, card["anchor"])
	_stage.end_cards()
	_stage.end_shadow_casters()
	_stage.set_ground_offset(_draw_list.background_offset())
	_edit_background()


## The frame's edits under the sprites that change faster than a rebuild: the
## band's scroll, which holds its last offset until the terrain without it
## stands, the Headbutt tree's hiding and the poison flash.
func _edit_background() -> void:
	var scroll: Dictionary = _draw_list.band_scroll()
	if not scroll.is_empty():
		_band_offset = float(scroll["offset"])
	_stage.set_band_offset(_band_offset)
	_stage.hide_model_cells(_draw_list.hidden_tree_cells())
	if _draw_list.poison_flash == _flooded:
		return
	_flooded = _draw_list.poison_flash
	_stage.set_flood(
		Gen2WorldPalette.poison_flash_palette()[0] if _flooded else Color(0, 0, 0, 0)
	)


func _bank() -> void:
	var shore: PackedColorArray = _atlas.shore_colors()
	if shore.size() == 2:
		_stage.set_shore_colors(_atlas.background(), shore[0], shore[1])
	_stage.set_bank(
		_mesher.bank_field(), _mesher.bank_world(), _mesher.bank_origin(),
		_mesher.bank_span()
	)
