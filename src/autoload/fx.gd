extends Node

const HITSTOP_TIME_SCALE := 0.05
const SLOW_MOTION_SCALE := 0.3
const FLAKE_MESH: Mesh = preload("res://src/fx/snow_flake_mesh.tres")

var _hitstop_until := 0.0
var _slow_until := 0.0
var _slow_scale := SLOW_MOTION_SCALE
var _owns_time := false
var _spark_mesh: PrismMesh
var _spark_materials := {}
var _skid_marks: SkidMarks
var _shard_mesh: PrismMesh
var _confetti_mesh: QuadMesh
var _confetti_colors: Gradient
var _pinned_materials: Array[Material] = []
var _line_material: StandardMaterial3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var see_through := StandardMaterial3D.new()
	see_through.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	see_through.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pinned_materials.append(see_through)
	_line_material = StandardMaterial3D.new()
	_line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_line_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pinned_materials.append(_line_material)


func hitstop(duration: float) -> void:
	if duration <= 0.0:
		return
	_hitstop_until = maxf(_hitstop_until, _now() + duration)
	_owns_time = true
	_apply_time_scale()


func slow_motion(duration: float, time_scale := SLOW_MOTION_SCALE) -> void:
	_slow_until = maxf(_slow_until, _now() + duration)
	_slow_scale = time_scale
	_owns_time = true
	_apply_time_scale()


func is_slow_motion() -> bool:
	return _now() < _slow_until


func reset() -> void:
	_hitstop_until = 0.0
	_slow_until = 0.0
	_owns_time = false
	Engine.time_scale = 1.0


func _process(_delta: float) -> void:
	if _owns_time:
		_apply_time_scale()


func _apply_time_scale() -> void:
	var now := _now()
	if now < _hitstop_until:
		Engine.time_scale = HITSTOP_TIME_SCALE
	elif now < _slow_until:
		Engine.time_scale = _slow_scale
	else:
		Engine.time_scale = 1.0
		_owns_time = false


func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0


func shake(strength: float) -> void:
	Events.shake_requested.emit(strength)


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


func skid_mark(from: Vector3, to: Vector3, width: float, color: Color, height: float) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	if not is_instance_valid(_skid_marks) or _skid_marks.get_parent() != scene:
		_skid_marks = SkidMarks.new()
		scene.add_child(_skid_marks)
	_skid_marks.add(from, to, width, color, height)


func shockwave(center: Vector3, radius: float, color: Color) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.82
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 6
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color.lightened(0.2), 0.95)
	torus.material = material
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(ring)
	ring.global_position = Vector3(center.x, 0.12, center.z)
	ring.scale = Vector3(0.3, 0.25, 0.3)
	var rim := ring.duplicate() as MeshInstance3D
	var rim_material := material.duplicate() as StandardMaterial3D
	rim_material.albedo_color = Color(0.06, 0.07, 0.16, 0.45)
	rim.material_override = rim_material
	scene.add_child(rim)
	rim.global_position = ring.global_position - Vector3.UP * 0.02
	var tween := ring.create_tween().set_parallel(true)
	var end := Vector3(radius, 0.12, radius)
	tween.tween_property(ring, "scale", end, 0.32).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.32).set_delay(0.08)
	tween.tween_property(rim, "scale", end * Vector3(1.04, 1.0, 1.04), 0.36).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(rim_material, "albedo_color:a", 0.0, 0.36).set_delay(0.1)
	tween.chain().tween_callback(ring.queue_free)
	tween.chain().tween_callback(rim.queue_free)
	snow_burst(center + Vector3.UP * 0.2, 22)


func sparks(at: Vector3, color: Color, amount := 16, speed := 7.0, lifetime := 0.5) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	if _spark_mesh == null:
		_spark_mesh = PrismMesh.new()
		_spark_mesh.size = Vector3(0.08, 0.3, 0.05)
	var key := color.to_html()
	var material: StandardMaterial3D = _spark_materials.get(key)
	if material == null:
		material = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = color
		_spark_materials[key] = material
	var particles := CPUParticles3D.new()
	particles.mesh = _spark_mesh
	particles.material_override = material
	particles.amount = amount
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = Vector3.UP
	particles.spread = 180.0
	particles.gravity = Vector3(0.0, -6.0, 0.0)
	particles.initial_velocity_min = speed * 0.5
	particles.initial_velocity_max = speed
	particles.damping_min = 3.0
	particles.damping_max = 6.0
	particles.particle_flag_align_y = true
	particles.scale_amount_min = 0.6
	particles.scale_amount_max = 1.4
	scene.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	get_tree().create_timer(lifetime + 0.4, false).timeout.connect(particles.queue_free)


func danger_zone(center: Vector3, radius: float, time: float, color := Color(1.0, 0.25, 0.2)) -> Node3D:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	var zone := DangerZone.new()
	zone.radius = radius
	zone.duration = time
	zone.color = color
	scene.add_child(zone)
	zone.global_position = Vector3(center.x, 0.06, center.z)
	return zone


func explosion(at: Vector3, radius: float) -> void:
	sparks(at + Vector3.UP * 0.4, Color(1.0, 0.55, 0.15), 30, 11.0, 0.7)
	sparks(at + Vector3.UP * 0.4, Color(1.0, 0.9, 0.5), 16, 7.0, 0.45)
	snow_burst(at + Vector3.UP * 0.3, 30)
	shockwave(at, radius, Color(1.0, 0.6, 0.25))
	shake(0.8)
	hitstop(0.06)


func perfect_dodge(at: Vector3) -> void:
	sparks(at + Vector3.UP * 0.9, Color(1.0, 1.0, 1.0), 26, 10.0, 0.55)
	sparks(at + Vector3.UP * 0.9, Color(0.7, 0.9, 1.0), 14, 6.0, 0.7)
	shockwave(at, 3.2, Color(0.95, 0.98, 1.0))
	callout(at + Vector3.UP * 2.6, "CALLOUT_PERFECT_DODGE", Color(0.95, 0.98, 1.0), 1.2)


func danger_line(from: Vector3, direction: Vector3, length: float, width: float, time: float,
		color := Color(1.0, 0.25, 0.2)) -> Node3D:
	var scene := get_tree().current_scene
	if scene == null or direction.length_squared() < 0.0001:
		return null
	var strip := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, length)
	strip.mesh = plane
	var material := _line_material.duplicate() as StandardMaterial3D
	material.albedo_color = Color(color, 0.0)
	strip.material_override = material
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(strip)
	var flat := Vector3(direction.x, 0.0, direction.z).normalized()
	strip.global_position = Vector3(from.x, 0.07, from.z) + flat * length * 0.5
	strip.global_basis = Basis(Vector3.UP, atan2(-flat.x, -flat.z))
	var tween := strip.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.5, maxf(time * 0.8, 0.05))
	tween.tween_property(material, "albedo_color:a", 0.75, maxf(time * 0.2, 0.02))
	tween.tween_property(material, "albedo_color:a", 0.0, 0.15)
	tween.tween_callback(strip.queue_free)
	return strip

