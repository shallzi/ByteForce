extends Node
## Game-feel helpers: hitstop, screen shake, snow bursts and skid trails.
## Everything here is fire-and-forget, so combat code stays short.

const HITSTOP_TIME_SCALE := 0.05
const FLAKE_MESH: Mesh = preload("res://src/fx/snow_flake_mesh.tres")

var _hitstop_token := 0
var _skid_marks: SkidMarks
var _shard_mesh: PrismMesh
var _confetti_mesh: QuadMesh
var _confetti_colors: Gradient


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Nearly freezes the game for a moment on a strong hit. The timer ignores
## time scale, otherwise it would barely tick while the game is frozen.
func hitstop(duration: float) -> void:
	if duration <= 0.0:
		return
	_hitstop_token += 1
	var token := _hitstop_token
	Engine.time_scale = HITSTOP_TIME_SCALE
	await get_tree().create_timer(duration, true, false, true).timeout
	# A newer hitstop may have started meanwhile; it restores time itself.
	if token == _hitstop_token:
		Engine.time_scale = 1.0


func reset() -> void:
	_hitstop_token += 1
	Engine.time_scale = 1.0


func shake(strength: float) -> void:
	Events.shake_requested.emit(strength)


## One-shot puff of snow flakes, e.g. on hits, wall splats and deaths.
func snow_burst(at: Vector3, amount := 14) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var particles := CPUParticles3D.new()
	particles.mesh = FLAKE_MESH
	particles.amount = amount
	particles.lifetime = 0.55
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.direction = Vector3.UP
	particles.spread = 75.0
	particles.gravity = Vector3(0.0, -14.0, 0.0)
	particles.initial_velocity_min = 2.5
	particles.initial_velocity_max = 6.0
	particles.scale_amount_min = 0.6
	particles.scale_amount_max = 1.4
	scene.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	get_tree().create_timer(particles.lifetime + 0.3, false).timeout.connect(particles.queue_free)


## Shards of ice flying apart (a frozen mouse shattering).
func ice_burst(at: Vector3, amount := 18) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	if _shard_mesh == null:
		_shard_mesh = PrismMesh.new()
		_shard_mesh.size = Vector3(0.12, 0.22, 0.06)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.75, 0.92, 1.0)
		_shard_mesh.material = material
	var particles := CPUParticles3D.new()
	particles.mesh = _shard_mesh
	particles.amount = amount
	particles.lifetime = 0.7
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = Vector3.UP
	particles.spread = 80.0
	particles.gravity = Vector3(0.0, -18.0, 0.0)
	particles.initial_velocity_min = 3.0
	particles.initial_velocity_max = 8.0
	particles.angular_velocity_min = -540.0
	particles.angular_velocity_max = 540.0
	particles.particle_flag_rotate_y = true
	particles.scale_amount_min = 0.6
	particles.scale_amount_max = 1.6
	scene.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	get_tree().create_timer(particles.lifetime + 0.3, false).timeout.connect(particles.queue_free)


## Paper confetti in Christmas colours (a smashed present).
func confetti(at: Vector3, amount := 26) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	if _confetti_mesh == null:
		_confetti_mesh = QuadMesh.new()
		_confetti_mesh.size = Vector2(0.12, 0.08)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.vertex_color_use_as_albedo = true
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_confetti_mesh.material = material
		_confetti_colors = Gradient.new()
		_confetti_colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		_confetti_colors.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
		_confetti_colors.colors = PackedColorArray([Color(0.9, 0.15, 0.2), Color(1.0, 0.8, 0.3), Color(0.2, 0.7, 0.35), Color(0.95, 0.95, 1.0)])
	var particles := CPUParticles3D.new()
	particles.mesh = _confetti_mesh
	particles.amount = amount
	particles.lifetime = 1.1
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = Vector3.UP
	particles.spread = 60.0
	particles.gravity = Vector3(0.0, -9.0, 0.0)
	particles.damping_min = 2.0
	particles.damping_max = 4.0
	particles.initial_velocity_min = 4.0
	particles.initial_velocity_max = 8.0
	particles.angular_velocity_min = -720.0
	particles.angular_velocity_max = 720.0
	particles.color_initial_ramp = _confetti_colors
	scene.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	get_tree().create_timer(particles.lifetime + 0.3, false).timeout.connect(particles.queue_free)


## Big floating words over the action ("Grand Waltz!"), from a translation key.
func callout(at: Vector3, key: String, color: Color, size := 1.0) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var label := Label3D.new()
	label.text = tr(key)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10
	label.outline_render_priority = 9
	label.font = Typography.font(&"badge")
	label.font_size = 72
	label.outline_size = 18
	label.pixel_size = 0.006 * size
	label.modulate = color
	label.outline_modulate = Color(0.06, 0.07, 0.16)
	label.shaded = false
	label.double_sided = true
	scene.add_child(label)
	label.global_position = at
	label.scale = Vector3.ONE * 0.4
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "global_position", at + Vector3.UP * 0.9, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.8)
	tween.parallel().tween_property(label, "outline_modulate:a", 0.0, 0.35).set_delay(0.8)
	tween.tween_callback(label.queue_free)


## A piece of skid trail on the ground (see SkidMarks). One buffer per
## scene: a reload frees it with the scene and the next mark makes a new one.
func skid_mark(from: Vector3, to: Vector3, width: float, color: Color, height: float) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	if not is_instance_valid(_skid_marks) or _skid_marks.get_parent() != scene:
		_skid_marks = SkidMarks.new()
		scene.add_child(_skid_marks)
	_skid_marks.add(from, to, width, color, height)
