extends RefCounted

const Sky3D: GDScript = preload("sky.gd")
const Water3D: GDScript = preload("water.gd")
const Wind3D: GDScript = preload("wind.gd")
const Frame3D: GDScript = preload("frame.gd")
const Motes3D: GDScript = preload("motes.gd")
const FarField3D: GDScript = preload("far_field.gd")
const Grid: GDScript = preload("grid.gd")
const Warm3D: GDScript = preload("warm.gd")

const CELL: float = 16.0

const DAY_LIGHT: Array[Color] = [
	Color(1.0, 0.94, 0.86), Color(1.0, 1.0, 0.98),
	Color(0.72, 0.76, 1.0), Color(0.45, 0.5, 0.7),
]
const DAY_ENERGY: Array[float] = [0.58, 0.52, 0.38, 0.29]
const DAY_AMBIENT: Array[Color] = [
	Color("#8b8298"), Color("#9aa2b4"), Color("#4a5478"), Color("#2b3350"),
]
const SUN_ROTATION: Array[Vector3] = [
	Vector3(-40.0, 42.0, 0.0), Vector3(-58.0, -35.0, 0.0),
	Vector3(-46.0, -62.0, 0.0), Vector3(-42.0, -62.0, 0.0),
]
const AMBIENT_ENERGY: float = 0.28

const FAR_DEFAULT: float = 8000.0
const SHADOW_DISTANCE_DEFAULT: float = 600.0

const ONE_SPLIT_REACH: float = 256.0

const HAZE_BEGIN: float = 1400.0
const HAZE_END: float = 5200.0
const HAZE_CURVE: float = 2.0
const HAZE_DENSITY: float = 0.85

## Separate roots keep layer visibility across rebuilds.
const MESH_LAYERS: Array[StringName] = [&"terrain", &"water", &"tufts", &"models"]
const LAYERS: Array[StringName] = [
	&"terrain", &"water", &"tufts", &"models", &"far", &"actors", &"motes",
	&"shadows", &"pass",
]

var container: SubViewportContainer = null
var viewport: SubViewport = null
var _pass_viewport: SubViewport = null
var _pass_screen: TextureRect = null
var camera: Camera3D = null
var actors: Node3D = null

var _light: DirectionalLight3D = null
var _environment: Environment = null
var _sky: RefCounted = null
var _terrain: Array[MeshInstance3D] = []
var _material: StandardMaterial3D = null
var _water: Array[MeshInstance3D] = []
var _water_shader: RefCounted = null
var _tufts: Array[MeshInstance3D] = []
var _wind: RefCounted = null
var _frame: RefCounted = null
var _models: Array[MultiMeshInstance3D] = []
var _time_of_day: int = Gen2WorldPalette.TIME_MORNING
var _motes: RefCounted = null
var _warm: RefCounted = null
var _motes_node: MultiMeshInstance3D = null
var _far: RefCounted = null
var _reach: float = FAR_DEFAULT
var _roots: Dictionary = {}
var _hidden: Dictionary = {}
var _atlas: Texture2D = null
var _flood := Color(0.0, 0.0, 0.0, 0.0)
var _flood_sheet: ImageTexture = null
var _band_offset: float = 0.0
## Per model instance, its own placements and the tiles each one stands on.
var _placements: Array = []
var _footprints: Array = []
var _felled_cells: Array = []
var _felled: Array = []
## Per model instance, `&"near"`, `&"far"` or `&"whole"` from `take_models`.
var _model_kinds: Array[StringName] = []

## How far from the camera's ground point a model keeps its solid mesh before it
## wears its far form, or none for solid everywhere. Godot measures a visibility
## range from the camera itself, so the range is this reach lifted by the
## camera's height, which keeps a view looking down from wearing far forms.
static var solid_cells: float = 35.0
const REACH_STEP: float = CELL * 0.5
var _solid_reach: float = -1.0


func _init() -> void:
	container = SubViewportContainer.new()
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_pass_viewport = SubViewport.new()
	_pass_viewport.transparent_bg = false
	_pass_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(_pass_viewport)
	container.visibility_changed.connect(_rest)

	_pass_screen = TextureRect.new()
	_pass_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pass_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pass_viewport.add_child(_pass_screen)
	_pass_viewport.size_changed.connect(_on_pass_resized)

	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_pass_screen.add_child(viewport)

	_build_environment()

	_material = StandardMaterial3D.new()
	_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_material.vertex_color_use_as_albedo = true
	_material.roughness = 1.0
	_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	_water_shader = Water3D.new()
	_wind = Wind3D.new()
	_frame = Frame3D.new()
	_pass_screen.material = _frame.material

	actors = Node3D.new()
	viewport.add_child(actors)

	_far = FarField3D.new()
	_far.set_foliage_material_maker(foliage_material)
	viewport.add_child(_far.root)

	_motes = Motes3D.new()
	_motes_node = MultiMeshInstance3D.new()
	_motes_node.multimesh = _motes.mesh
	_motes_node.material_override = _motes.material
	_motes_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	viewport.add_child(_motes_node)

	_build_layers()
	_warm = Warm3D.new(camera, [_material, _water_shader.material, _wind.grass])
	set_time_of_day(_time_of_day)


## A stage no one sees draws nothing: its viewports would go on by themselves.
func _rest() -> void:
	var mode: int = SubViewport.UPDATE_ALWAYS if container.is_visible_in_tree() else SubViewport.UPDATE_DISABLED
	for each: SubViewport in [_pass_viewport, viewport]:
		each.render_target_update_mode = mode


## Readies a view whose trees are tufts and cards.
func warm_tufts() -> void:
	_warm.add_crowd([_wind.foliage, _wind.sprite_material(_blank())])


## Readies one whose trees are crowns and cards, and whose border is laid many
## times over.
func warm_crowns() -> void:
	_warm.add_crowd([_material, _water_shader.material, _wind.sprite_material(_blank()), _wind.crown_material(_blank())])


static func _blank() -> Texture2D:
	var out := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	out.fill(Color.WHITE)
	return ImageTexture.create_from_image(out)


func _build_environment() -> void:
	var holder := WorldEnvironment.new()
	_environment = Environment.new()
	_sky = Sky3D.new()
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = _sky.sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_environment.ambient_light_energy = AMBIENT_ENERGY
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_environment.fog_depth_begin = HAZE_BEGIN
	_environment.fog_depth_end = HAZE_END
	_environment.fog_depth_curve = HAZE_CURVE
	_environment.fog_density = HAZE_DENSITY
	_environment.fog_sky_affect = 0.0
	holder.environment = _environment
	viewport.add_child(holder)
	viewport.size_changed.connect(_on_viewport_resized)

	_light = DirectionalLight3D.new()
	_light.shadow_enabled = true
	_light.directional_shadow_max_distance = SHADOW_DISTANCE_DEFAULT
	_light.shadow_normal_bias = 1.5
	viewport.add_child(_light)

	camera = Camera3D.new()
	camera.fov = 42.0
	camera.far = FAR_DEFAULT
	viewport.add_child(camera)


func _build_layers() -> void:
	for layer: StringName in MESH_LAYERS:
		var root := Node3D.new()
		_roots[layer] = root
		viewport.add_child(root)
	_roots[&"far"] = _far.root
	_roots[&"actors"] = actors


func set_layer_visible(layer: StringName, shown: bool) -> bool:
	if not LAYERS.has(layer):
		return false
	if shown:
		_hidden.erase(layer)
	else:
		_hidden[layer] = true
	match layer:
		&"shadows":
			_light.shadow_enabled = shown
		&"pass":
			_pass_screen.material = _frame.material if shown else null
		&"motes":
			_show_motes()
		_:
			(_roots[layer] as Node3D).visible = shown
	return true


## The earthquake's and Generation 1's elevator hSCY: the ground moves by
## [param pixels], positive south and east, and no sprite does.
func set_ground_offset(pixels: Vector2) -> void:
	for layer: StringName in MESH_LAYERS:
		(_roots[layer] as Node3D).position = Vector3(pixels.x, 0.0, pixels.y)


func set_wind_still(still: bool) -> void:
	_wind.set_still(still)


func layer_visible(layer: StringName) -> bool:
	return not _hidden.has(layer)


func _show_motes() -> void:
	_motes_node.visible = _motes.drifting() and layer_visible(&"motes")


func set_time_of_day(row: int) -> void:
	_time_of_day = clampi(row, 0, DAY_LIGHT.size() - 1)
	_light.light_color = DAY_LIGHT[_time_of_day]
	_light.light_energy = DAY_ENERGY[_time_of_day]
	_light.rotation_degrees = SUN_ROTATION[_time_of_day]
	_water_shader.set_sun(
		-_light.global_transform.basis.z if _light.is_inside_tree()
			else -_light.transform.basis.z,
		DAY_LIGHT[_time_of_day] * DAY_ENERGY[_time_of_day]
	)
	_environment.ambient_light_color = DAY_AMBIENT[_time_of_day]
	_motes.set_time_of_day(_time_of_day)
	_show_motes()
	_frame.set_time_of_day(_time_of_day)


func time_of_day() -> int:
	return _time_of_day


func set_flash(maps: Variant) -> void:
	_frame.set_flash(maps)


func set_grayscale(graying: bool) -> void:
	_frame.set_grayscale(graying)


func set_interface_mask(screen: Rect2i, masked: bool) -> void:
	var whole: Vector2 = container.size
	if not masked or screen.size.x <= 0 or screen.size.y <= 0 \
			or whole.x <= 0.0 or whole.y <= 0.0:
		_frame.set_interface_mask(Vector4(0.0, 0.0, 1.0, 1.0), false)
		return
	_frame.set_interface_mask(Vector4(
		float(screen.position.x) / whole.x, float(screen.position.y) / whole.y,
		float(screen.end.x) / whole.x, float(screen.end.y) / whole.y
	), true)


func set_view_distance(pixels: float, horizon: bool = false) -> void:
	if pixels <= 0.0:
		camera.far = FAR_DEFAULT
		_set_shadow_reach(SHADOW_DISTANCE_DEFAULT)
		_reach = FAR_DEFAULT
		return
	camera.far = FAR_DEFAULT if horizon else minf(FAR_DEFAULT, pixels * 2.0)
	_set_shadow_reach(minf(SHADOW_DISTANCE_DEFAULT, pixels))
	_reach = camera.far


func _set_shadow_reach(pixels: float) -> void:
	_light.directional_shadow_max_distance = pixels
	_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL \
		if pixels <= ONE_SPLIT_REACH else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS


func picture() -> Texture2D:
	return _pass_viewport.get_texture()


func set_render_scale(divisor: int) -> void:
	container.stretch_shrink = clampi(divisor, 1, 4)


func set_pass_enabled(enabled: bool) -> void:
	_pass_screen.material = _frame.material if enabled else null


func set_depth_of_field(
	mode: int, radius: float, near: float = 900.0, far: float = 2600.0
) -> void:
	_frame.set_depth_of_field(mode, radius, near, far)


func set_eye_for_depth_of_field(eye: Vector3, focus: Vector3) -> void:
	var reach: Vector3 = focus - eye
	var flat: float = Vector2(reach.x, reach.z).length()
	_frame.set_eye(
		maxf(eye.y - focus.y, 1.0),
		atan2(maxf(eye.y - focus.y, 0.001), maxf(flat, 0.001)),
		deg_to_rad(camera.fov)
	)


func foliage_material(cutout: Texture2D) -> ShaderMaterial:
	return _wind.sprite_material(cutout) if cutout != null else _wind.foliage


## Leaves that wear their own drawing.
func crown_material(skin: Texture2D) -> ShaderMaterial:
	return _wind.crown_material(skin)


## The materials the stage draws ground, water and grass with, for one that
## brings its own picture.
func surfaces() -> Dictionary:
	return {"land": _material, "water": _water_shader.material, "blades": _wind.grass}


func add_layer(node: Node3D) -> void:
	viewport.add_child(node)


func walker() -> Variant:
	return _wind.grass.get_shader_parameter("walker")


func set_tone(gain: Vector3, lift: Vector3) -> void:
	_frame.set_tone(gain, lift)


func far_field() -> RefCounted:
	return _far


func advance_far_field(focus: Vector3) -> void:
	_far.advance(focus, _reach)


func set_terrain(meshes: Array) -> void:
	for index: int in meshes.size():
		if index >= _terrain.size():
			var instance := MeshInstance3D.new()
			instance.material_override = _material
			(_roots[&"terrain"] as Node3D).add_child(instance)
			_terrain.append(instance)
		_terrain[index].mesh = meshes[index]
		_terrain[index].visible = true
		_slide(_terrain[index])
	for index: int in range(meshes.size(), _terrain.size()):
		_terrain[index].mesh = null
		_terrain[index].visible = false


## `VermilionDock_SyncScrollWithLY`: the ground the mesher marked as the
## scrolled band slides [param pixels] west, and nothing else moves.
func set_band_offset(pixels: float) -> void:
	if pixels == _band_offset:
		return
	_band_offset = pixels
	for instance: MeshInstance3D in _terrain + _water + _tufts:
		_slide(instance)


func _slide(instance: MeshInstance3D) -> void:
	var banded: bool = instance.mesh != null and instance.mesh.has_meta(&"scrolled")
	instance.position.x = -_band_offset if banded else 0.0


func set_models(models: Array) -> void:
	_felled.clear()
	_placements.resize(models.size())
	_footprints.resize(models.size())
	_model_kinds.resize(models.size())
	for index: int in models.size():
		if index >= _models.size():
			var instance := MultiMeshInstance3D.new()
			(_roots[&"models"] as Node3D).add_child(instance)
			_models.append(instance)
		var cutout: Texture2D = models[index][3] as Texture2D \
			if models[index].size() > 3 else null
		_models[index].material_override = _wind.sprite_material(cutout) \
			if cutout != null else _wind.foliage
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_custom_data = true
		multi.use_colors = true
		multi.mesh = models[index][0]
		var placements: Array[Transform3D] = models[index][1]
		var phases: PackedFloat32Array = models[index][2]
		_placements[index] = placements
		_footprints[index] = models[index][4] if models[index].size() > 4 else []
		_model_kinds[index] = models[index][5] if models[index].size() > 5 else &"whole"
		multi.instance_count = placements.size()
		for spot: int in placements.size():
			multi.set_instance_transform(spot, placements[spot])
			multi.set_instance_custom_data(spot, Color(phases[spot], 0.0, 0.0, 0.0))
			multi.set_instance_color(spot, Color.WHITE)
		_models[index].multimesh = multi
		_wear_reach(index)
	for index: int in range(models.size(), _models.size()):
		_models[index].multimesh = null
		_models[index].visible = false
	_fell(_felled_cells)


## `HideHeadbuttTree`: the models standing on these walk cells are taken away
## while the tree's own sprite shakes in their place, and given back after.
func hide_model_cells(cells: Array) -> void:
	if cells == _felled_cells:
		return
	for spot: Vector2i in _felled:
		var multi: MultiMesh = _models[spot.x].multimesh
		if multi != null:
			multi.set_instance_transform(spot.y, _placements[spot.x][spot.y])
	_felled.clear()
	_fell(cells.duplicate())


func _fell(cells: Array) -> void:
	_felled_cells = cells
	for cell: Vector2i in cells:
		var tiles := Rect2i(cell * 2, Vector2i(2, 2))
		for index: int in _footprints.size():
			var footprints: Array = _footprints[index]
			for spot: int in footprints.size():
				if (footprints[spot] as Rect2i).intersects(tiles):
					_fell_one(index, spot)


func _fell_one(index: int, spot: int) -> void:
	var multi: MultiMesh = _models[index].multimesh
	var stood: Transform3D = _placements[index][spot]
	multi.set_instance_transform(spot, Transform3D(Basis().scaled(Vector3.ZERO), stood.origin))
	_felled.append(Vector2i(index, spot))


func set_bank(field: Texture2D, world: Vector2, origin: Vector2, span: float) -> void:
	_water_shader.set_bank(field, world, origin, span)


func set_shore_colors(foam: Color, shallow: Color, deep: Color) -> void:
	_water_shader.set_shore_colors(foam, shallow, deep)


func set_water(meshes: Array) -> void:
	for index: int in meshes.size():
		if index >= _water.size():
			var instance := MeshInstance3D.new()
			instance.material_override = _water_shader.material
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(_roots[&"water"] as Node3D).add_child(instance)
			_water.append(instance)
		_water[index].mesh = meshes[index]
		_water[index].visible = true
		_slide(_water[index])
	for index: int in range(meshes.size(), _water.size()):
		_water[index].mesh = null
		_water[index].visible = false


func set_tufts(meshes: Array) -> void:
	for index: int in meshes.size():
		if index >= _tufts.size():
			var instance := MeshInstance3D.new()
			instance.material_override = _wind.grass
			(_roots[&"tufts"] as Node3D).add_child(instance)
			_tufts.append(instance)
		_tufts[index].mesh = meshes[index]
		_tufts[index].visible = true
		_slide(_tufts[index])
	for index: int in range(meshes.size(), _tufts.size()):
		_tufts[index].mesh = null
		_tufts[index].visible = false


func set_walker(at: Vector3) -> void:
	_wind.set_walker(at)


func set_texture(texture: Texture2D) -> void:
	if _atlas == texture:
		return
	_atlas = texture
	_material.albedo_texture = _sheet()
	_water_shader.set_atlas(texture)
	_wind.set_atlas(texture)


## `LoadPoisonBGPals`: every background colour is [param color] and the sprites
## keep theirs. A clear colour gives the map its own back.
func set_flood(color: Color) -> void:
	if color == _flood:
		return
	_flood = color
	_flood_sheet = null
	if color.a > 0.0:
		var one := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		one.fill(color)
		_flood_sheet = ImageTexture.create_from_image(one)
	_material.albedo_texture = _sheet()
	_water_shader.set_flood(color)
	_wind.set_flood(color)
	_far.set_flood(color, _flood_sheet)


func _sheet() -> Texture2D:
	return _flood_sheet if _flood_sheet != null else _atlas


func set_background(
	color: Color, outside: bool = true, ramp: PackedColorArray = PackedColorArray()
) -> void:
	_sky.set_background(color, outside, ramp)
	_environment.fog_enabled = outside
	_environment.fog_light_color = _sky.horizon
	_frame.set_outside(outside)
	_water_shader.set_sky(_sky.horizon, _sky.zenith)
	if _far != null:
		_far.set_sky(_sky.horizon, Water3D.REFLECT_MOST if outside else 0.0)
	_motes.set_outside(outside)
	_show_motes()


func _on_pass_resized() -> void:
	var size: Vector2i = _pass_viewport.size
	if size.x <= 0 or size.y <= 0:
		return
	viewport.size = size
	_pass_screen.size = Vector2(size)
	_pass_screen.texture = viewport.get_texture()


func _on_viewport_resized() -> void:
	_sky.set_frame(Vector2(viewport.size))


func aim_camera(eye: Vector3, target: Vector3) -> void:
	_warm.advance()
	_motes_node.position = target
	var direction: Vector3 = target - eye
	if direction.length_squared() < 0.001:
		return
	var up := Vector3.UP
	if Grid.is_vertical(direction):
		up = Vector3.FORWARD
	camera.look_at_from_position(eye, target, up)
	_lift_reach(eye.y - target.y)
	if _frame.wants_eye():
		set_eye_for_depth_of_field(eye, target)


func _lift_reach(height: float) -> void:
	var reach: float = Vector2(solid_cells * CELL, maxf(height, 0.0)).length() \
		if solid_cells > 0.0 else 0.0
	if _solid_reach >= 0.0 and absf(reach - _solid_reach) < REACH_STEP:
		return
	_solid_reach = reach
	for index: int in _model_kinds.size():
		if _models[index].multimesh != null:
			_wear_reach(index)


func _wear_reach(index: int) -> void:
	var instance: MultiMeshInstance3D = _models[index]
	var reach: float = maxf(_solid_reach, 0.0)
	match _model_kinds[index]:
		&"near":
			instance.visibility_range_begin = 0.0
			instance.visibility_range_end = reach
			instance.visible = true
		&"far":
			instance.visibility_range_begin = reach
			instance.visibility_range_end = 0.0
			instance.visible = reach > 0.0
		_:
			instance.visibility_range_begin = 0.0
			instance.visibility_range_end = 0.0
			instance.visible = true


var _cards: Array[Sprite3D] = []
var _cards_used: int = 0


func begin_cards() -> void:
	_cards_used = 0


func add_standing_card(
	texture: Texture2D, ground: Vector3, pixel_size: float = 1.0
) -> Sprite3D:
	return add_card(texture, ground, _bottom_centre(texture), pixel_size)


## A card whose [param anchor] pixel, counted from its top-left, stands on
## [param ground].
func add_card(
	texture: Texture2D, ground: Vector3, anchor: Vector2, pixel_size: float = 1.0
) -> Sprite3D:
	var card: Sprite3D = _card()
	_stand(card, texture, ground, anchor, pixel_size)
	return card


func end_cards() -> void:
	for index: int in range(_cards_used, _cards.size()):
		_cards[index].visible = false


func add_shadow_caster(
	texture: Texture2D, ground: Vector3, pixel_size: float, anchor: Vector2 = Vector2.INF
) -> void:
	var caster: Sprite3D = _caster()
	_stand(caster, texture, ground, _bottom_centre(texture) if anchor == Vector2.INF else anchor,
		pixel_size)
	caster.rotation.y = _sun_bearing()


## A sprite's origin is its texture's bottom-left, with y up, so the anchor
## counted from the top-left is lifted by the rows under it.
static func _stand(
	sprite: Sprite3D, texture: Texture2D, ground: Vector3, anchor: Vector2, pixel_size: float
) -> void:
	sprite.texture = texture
	sprite.pixel_size = pixel_size
	sprite.centered = false
	sprite.offset = Vector2(-anchor.x, anchor.y - float(texture.get_height()))
	sprite.position = ground
	sprite.visible = true


static func _bottom_centre(texture: Texture2D) -> Vector2:
	return Vector2(float(texture.get_width()) * 0.5, float(texture.get_height()))


func begin_shadow_casters() -> void:
	_casters_used = 0


func end_shadow_casters() -> void:
	for index: int in range(_casters_used, _casters.size()):
		_casters[index].visible = false

var _casters: Array[Sprite3D] = []
var _casters_used: int = 0


## Prints and ripples, which lie on the ground.
var _tracks: Array[Sprite3D] = []
var _tracks_used: int = 0
const TRACK_LIFT: float = 0.4


func begin_tracks() -> void:
	_tracks_used = 0


func add_track(texture: Texture2D, ground: Vector3) -> void:
	if _tracks_used >= _tracks.size():
		var made := Sprite3D.new()
		made.axis = Vector3.AXIS_Y
		made.pixel_size = 1.0
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		made.shaded = false
		made.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		actors.add_child(made)
		_tracks.append(made)
	var track: Sprite3D = _tracks[_tracks_used]
	_tracks_used += 1
	track.texture = texture
	track.position = ground + Vector3.UP * TRACK_LIFT
	track.visible = true


func end_tracks() -> void:
	for index: int in range(_tracks_used, _tracks.size()):
		_tracks[index].visible = false


func _sun_bearing() -> float:
	var toward: Vector3 = -_light.transform.basis.z
	return atan2(toward.x, toward.z)


func _caster() -> Sprite3D:
	if _casters_used < _casters.size():
		var existing: Sprite3D = _casters[_casters_used]
		_casters_used += 1
		return existing
	var caster := Sprite3D.new()
	caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	caster.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	caster.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	caster.shaded = false
	actors.add_child(caster)
	_casters.append(caster)
	_casters_used += 1
	return caster


func _card() -> Sprite3D:
	if _cards_used < _cards.size():
		var existing: Sprite3D = _cards[_cards_used]
		_cards_used += 1
		return existing
	var card := Sprite3D.new()
	card.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	card.shaded = false
	card.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	actors.add_child(card)
	_cards.append(card)
	_cards_used += 1
	return card
