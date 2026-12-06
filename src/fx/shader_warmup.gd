class_name ShaderWarmup
extends Node3D

signal finished

const OFFSET := Vector3(1.4, 0.0, 1.4)
const GROUP := &"shader_warmup"
const CURTAIN := Color(0.04, 0.05, 0.13)
const FADE_TIME := 0.35
const SETTLE_FRAMES := 3
const QUICK_FRAME := 0.1
const LABEL_DELAY := 0.3
const BAR_SIZE := Vector2(360.0, 6.0)
const LAYER_NAME := &"LoadingCurtain"
const FROZEN_TIME_SCALE := 0.001
const SNOWBALL: PackedScene = preload("res://src/combat/snowball.tscn")
const VIEW_SIZE := 30.0

static var _kept: Array[Material] = []

var _stage := 0
var _settle_left := SETTLE_FRAMES
var _spot := Vector3.ZERO
var _things: Node3D
var _layer: CanvasLayer
var _curtain: ColorRect
var _loading: Control
var _bar: ColorRect
var _warmers: Array[Node] = []
var _spawned: Array[Node] = []
var _frozen := false
var _views: Array[Vector3] = []
var _scout: Camera3D
var _camera: Camera3D
var _last_frame_usec := 0


static func run(level: Node) -> ShaderWarmup:
	var warmup := ShaderWarmup.new()
	level.add_child.call_deferred(warmup)
	return warmup


static func cover(tree: SceneTree) -> CanvasLayer:
	var layer := tree.root.get_node_or_null(NodePath(LAYER_NAME)) as CanvasLayer
	if layer == null:
		layer = _build_curtain()
		tree.root.add_child(layer)
	return layer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = FROZEN_TIME_SCALE
	_frozen = true
	_last_frame_usec = Time.get_ticks_usec()
	_layer = cover(get_tree())
	_curtain = _layer.get_node(^"Curtain")
	_loading = _curtain.get_node(^"Loading")
	_bar = _loading.get_node(^"Track/Bar")
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	_spot = (player.global_position if player else Vector3.ZERO) + OFFSET
	_things = Node3D.new()
	add_child(_things)
	_things.global_position = _spot
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 2.0, 0.0)
	lamp.omni_range = 6.0
	lamp.light_energy = 0.5
	lamp.shadow_enabled = false
	_things.add_child(lamp)
	_warmers = get_tree().get_nodes_in_group(GROUP)
	_camera = get_viewport().get_camera_3d()
	if _camera:
		for node in get_parent().get_children():
			if node is Zone or node is Staircase:
				_views.append((node as Node3D).global_position)


func _process(_delta: float) -> void:
	if not _frozen:
		return
	var now := Time.get_ticks_usec()
	var real_delta := (now - _last_frame_usec) / 1000000.0
	_last_frame_usec = now
	_loading.visible = Time.get_ticks_msec() - int(_layer.get_meta(&"since")) > LABEL_DELAY * 1000.0
	if _stage < _stage_count():
		if real_delta < QUICK_FRAME:
			_build_stage(_stage)
			_stage += 1
		_bar.size.x = BAR_SIZE.x * _stage / _stage_count()
		return
	_settle_left -= 1
	if _settle_left > 0:
		return
	var kept: Array[Material] = []
	_keep_materials(_things, kept)
	for node in _spawned:
		if is_instance_valid(node):
			_keep_materials(node, kept)
	_kept = kept
	_things.queue_free()
	for node in _spawned:
		if is_instance_valid(node):
			node.queue_free()
	_unfreeze()
	var tween := create_tween().set_ignore_time_scale(true)
	tween.tween_property(_curtain, "modulate:a", 0.0, FADE_TIME)
	tween.tween_callback(queue_free)


func _unfreeze() -> void:
	if _frozen:
		_frozen = false
		Engine.time_scale = 1.0
		finished.emit()


func _exit_tree() -> void:
	_unfreeze()
	if is_instance_valid(_layer):
		_layer.name = &"LoadingCurtainGone"
		_layer.queue_free()


func _stage_count() -> int:
	return _views.size() + 6 + _warmers.size()


func _build_stage(stage: int) -> void:
	if stage < _views.size():
		_view(_views[stage])
		return
	stage -= _views.size()
	if is_instance_valid(_scout):
		_scout.queue_free()
		if is_instance_valid(_camera):
			_camera.make_current()
	if stage < _warmers.size():
		if is_instance_valid(_warmers[stage]):
			_warmers[stage].warm_up(_spot)
		return
	var scene := get_tree().current_scene
	var count_before := scene.get_child_count()
	_build_effects(stage - _warmers.size(), scene)
	for i in range(count_before, scene.get_child_count()):
		var node := scene.get_child(i)
		if not node is SkidMarks:
			_spawned.append(node)


func _build_effects(stage: int, scene: Node) -> void:
	match stage:
		0:
			var models: Array[RigModel] = []
			for variant in [MouseModel.Variant.SCOUT, MouseModel.Variant.HEAVY, MouseModel.Variant.KING, MouseModel.Variant.SHOOTER]:
				var model := MouseModel.new()
				model.variant = variant
				model.position = Vector3(variant * 0.8, 0.0, 0.0)
				_things.add_child(model)
				models.append(model)
			models[0].flash(1.0)
			models[1].tint(MouseEnemy.FROZEN_TINT)
			IceBlock.encase(models[1], 0.4, 1.2)
			models[2].spawn_ghost(Color(1.0, 0.8, 0.35, 0.45), 0.1)
			for model in models:
				model.process_mode = Node.PROCESS_MODE_DISABLED
		1:
			var nutcracker := NutcrackerModel.new()
			nutcracker.position = Vector3(-1.2, 0.0, 0.0)
			_things.add_child(nutcracker)
			nutcracker.flash(1.0)
			nutcracker.spawn_ghost(NutcrackerModel.GHOST, 0.1)
			nutcracker.process_mode = Node.PROCESS_MODE_DISABLED
		2:
			var icons := _icon_sampler()
			_curtain.add_child(icons)
			_curtain.move_child(icons, 0)
			_spawned.append(icons)
			var treat := Pickup.new()
			treat.process_mode = Node.PROCESS_MODE_DISABLED
			treat.monitoring = false
			_things.add_child(treat)
			_things.add_child(_frost_line())
			_things.add_child(_callout_label())
			var ball := SNOWBALL.instantiate() as Node3D
			ball.process_mode = Node.PROCESS_MODE_DISABLED
			ball.position = Vector3(0.6, 0.5, -0.6)
			_things.add_child(ball)
			SnowSplat.stick(_things, _spot + Vector3(-0.6, 0.02, 0.6), Vector3.UP)
		3:
			Fx.snow_burst(_spot, 4)
			Fx.ice_burst(_spot, 4)
			Fx.confetti(_spot, 4)
		4:
			Fx.shockwave(_spot, 1.0, Color(1.0, 0.8, 0.4))
			Fx.skid_mark(_spot + Vector3(-1, 0, 1), _spot + Vector3(1, 0, 1), 0.3, Color(1.0, 1.0, 1.0, 0.0), 0.03)
			Fx.danger_line(_spot, Vector3.FORWARD, 2.0, 0.6, 1.0)
			Fx.danger_zone(_spot + Vector3.RIGHT, 1.0, 1.0)
		5:
			SlashFx.slash(scene, _spot, Vector3.FORWARD, 2.0, 150.0, 1.0)
			SlashFx.impact(scene, _spot + Vector3.UP * 0.6)


func _view(center: Vector3) -> void:
	if not is_instance_valid(_scout):
		_scout = Camera3D.new()
		_scout.projection = Camera3D.PROJECTION_ORTHOGONAL
		_scout.size = VIEW_SIZE
		_scout.far = _camera.far
		add_child(_scout)
		_scout.global_basis = _camera.global_basis
		_scout.make_current()
	var focus := Vector3(center.x, center.y * IsoCamera.VERTICAL_FOLLOW, center.z)
	var reach := (_camera as IsoCamera).distance if _camera is IsoCamera else 30.0
	_scout.global_position = focus + _scout.global_basis.z * reach


static func _keep_materials(node: Node, kept: Array[Material]) -> void:
	if node is GeometryInstance3D:
		_keep(node.material_override, kept)
		_keep(node.material_overlay, kept)
	if node is MeshInstance3D:
		for surface in node.get_surface_override_material_count():
			_keep(node.get_surface_override_material(surface), kept)
		_keep_mesh(node.mesh, kept)
	elif node is CPUParticles3D:
		_keep_mesh(node.mesh, kept)
	elif node is GPUParticles3D:
		_keep(node.process_material, kept)
		_keep_mesh(node.draw_pass_1, kept)
	elif node is MultiMeshInstance3D and node.multimesh:
		_keep_mesh(node.multimesh.mesh, kept)
	for child in node.get_children():
		_keep_materials(child, kept)


static func _keep_mesh(mesh: Mesh, kept: Array[Material]) -> void:
	if mesh == null:
		return
	for surface in mesh.get_surface_count():
		_keep(mesh.surface_get_material(surface), kept)
	if mesh is PrimitiveMesh:
		_keep(mesh.material, kept)


static func _keep(material: Material, kept: Array[Material]) -> void:
	while material and not kept.has(material):
		kept.append(material)
		material = material.next_pass


static func _build_curtain() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = LAYER_NAME
	layer.layer = 100
	layer.set_meta(&"since", Time.get_ticks_msec())
	var curtain := ColorRect.new()
	curtain.name = &"Curtain"
	curtain.color = CURTAIN
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(curtain)
	var loading := VBoxContainer.new()
	loading.name = &"Loading"
	loading.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	loading.grow_horizontal = Control.GROW_DIRECTION_BOTH
	loading.grow_vertical = Control.GROW_DIRECTION_BOTH
	loading.add_theme_constant_override(&"separation", 14)
	loading.visible = false
	curtain.add_child(loading)
	var label := Label.new()
	label.text = TranslationServer.translate("LOADING")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 30)
	label.add_theme_color_override(&"font_color", Color(0.9, 0.94, 1.0))
	Typography.use(label, &"button")
	loading.add_child(label)
	var track := ColorRect.new()
	track.name = &"Track"
	track.custom_minimum_size = BAR_SIZE
	track.color = Color(1.0, 1.0, 1.0, 0.12)
	loading.add_child(track)
	var bar := ColorRect.new()
	bar.name = &"Bar"
	bar.size = Vector2(0.0, BAR_SIZE.y)
	bar.color = UiPalette.GOLD
	track.add_child(bar)
	return layer


static func _icon_sampler() -> Control:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = Vector2(16.0, 16.0)
	holder.add_child(row)
	var cover := ColorRect.new()
	cover.color = CURTAIN
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(cover)
	for device in [InputDevice.Device.KEYBOARD, InputDevice.Device.PLAYSTATION, InputDevice.Device.XBOX]:
		for action in [&"move", &"attack_saber", &"throw_snowball", &"dash", &"lock_on", &"taunt", &"pause"]:
			for icon in InputIcons.icons_for(action, device):
				row.add_child(icon)
	row.add_child(BackArrow.new())
	row.add_child(InputIcons.slash())
	return holder


static func _callout_label() -> Label3D:
	var label := Label3D.new()
	label.text = "SSS 0123456789 " + _callout_text()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.width = 900.0
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10
	label.outline_render_priority = 9
	label.font = Typography.font(&"badge")
	label.font_size = 72
	label.outline_size = 18
	label.pixel_size = 0.003
	label.shaded = false
	label.double_sided = true
	label.position = Vector3.UP
	return label


static func _callout_text() -> String:
	var translation := TranslationServer.get_translation_object(TranslationServer.get_locale())
	if translation == null:
		return ""
	var seen := {}
	for message in translation.get_translated_message_list():
		for letter in message:
			seen[letter] = true
	return "".join(PackedStringArray(seen.keys()))


static func _frost_line() -> MeshInstance3D:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 4:
		mesh.surface_set_uv(Vector2(i / 3.0, 0.0))
		mesh.surface_add_vertex(Vector3(i * 0.5 - 0.75, 0.06, -0.08))
		mesh.surface_set_uv(Vector2(i / 3.0, 1.0))
		mesh.surface_add_vertex(Vector3(i * 0.5 - 0.75, 0.06, 0.08))
	mesh.surface_end()
	var material := ShaderMaterial.new()
	material.shader = SkateFigure.SHADER
	var line := MeshInstance3D.new()
	line.mesh = mesh
	line.material_override = material
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return line

