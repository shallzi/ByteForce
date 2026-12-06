class_name SurfaceKick
extends Node3D

const SLIDE_SPEED := 6.0
const ICE_GRIP := 0.5
const WARM_FRAMES := 3

var _snow_stream: GPUParticles3D
var _ice_stream: GPUParticles3D
var _snow_burst: GPUParticles3D
var _ice_burst: GPUParticles3D
var _was_dashing := false
var _warm_until := 0

@onready var _player: Player = get_parent() as Player


func _ready() -> void:
	top_level = true
	_snow_stream = _make(_snow_material(false), _puff_mesh(), 28, 0.6, false)
	_snow_burst = _make(_snow_material(true), _puff_mesh(), 22, 0.65, true)
	_ice_stream = _make(_ice_material(false), _shard_mesh(), 26, 0.45, false)
	_ice_burst = _make(_ice_material(true), _shard_mesh(), 24, 0.55, true)
	add_to_group(ShaderWarmup.GROUP)


func warm_up(spot: Vector3) -> void:
	global_position = spot
	for particles: GPUParticles3D in [_snow_stream, _snow_burst, _ice_stream, _ice_burst]:
		particles.emitting = true
	_warm_until = Engine.get_frames_drawn() + WARM_FRAMES


func _physics_process(_delta: float) -> void:
	if _warm_until > 0:
		if Engine.get_frames_drawn() < _warm_until:
			return
		_warm_until = 0
		for particles: GPUParticles3D in [_snow_stream, _snow_burst, _ice_stream, _ice_burst]:
			particles.restart()
			particles.emitting = false
	global_position = _player.global_position + Vector3.UP * 0.08
	var on_ice := _player.current_surface().grip < ICE_GRIP
	var grounded := not _player.is_airborne() and _player.state != Player.State.RIDE
	var dashing := _player.state == Player.State.DASH
	var sliding := grounded and _player.planar_speed() > SLIDE_SPEED and (dashing or on_ice)
	_snow_stream.emitting = sliding and not on_ice
	_ice_stream.emitting = sliding and on_ice
	if dashing and not _was_dashing and grounded:
		var burst := _ice_burst if on_ice else _snow_burst
		var away := -IsoMath.flat(_player.velocity).normalized()
		(burst.process_material as ParticleProcessMaterial).direction = (away + Vector3.UP * 0.8).normalized()
		burst.restart()
		burst.emitting = true
	_was_dashing = dashing


func _make(material: ParticleProcessMaterial, mesh: Mesh, amount: int, lifetime: float, one_shot: bool) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.process_material = material
	particles.draw_pass_1 = mesh
	particles.amount = amount
	particles.lifetime = lifetime
	particles.one_shot = one_shot
	particles.explosiveness = 0.9 if one_shot else 0.0
	particles.emitting = false
	particles.local_coords = false
	particles.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 5, 8))
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
	return particles


func _snow_material(burst: bool) -> ParticleProcessMaterial:
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.emission_sphere_radius = 0.3
	material.direction = Vector3.UP
	material.spread = 70.0 if burst else 50.0
	material.initial_velocity_min = 2.0 if burst else 0.8
	material.initial_velocity_max = 4.5 if burst else 2.0
	material.gravity = Vector3(0, -3.0, 0)
	material.damping_min = 2.0
	material.damping_max = 4.0
	material.scale_min = 0.6
	material.scale_max = 1.4
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(0.4, 1.0))
	grow.add_point(Vector2(1.0, 1.25))
	var grow_texture := CurveTexture.new()
	grow_texture.curve = grow
	material.scale_curve = grow_texture
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.95))
	fade.set_color(1, Color(0.85, 0.9, 1.0, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	material.color_ramp = ramp
	return material


func _ice_material(burst: bool) -> ParticleProcessMaterial:
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.emission_sphere_radius = 0.25
	material.direction = Vector3.UP
	material.spread = 65.0 if burst else 45.0
	material.initial_velocity_min = 3.0 if burst else 1.5
	material.initial_velocity_max = 6.0 if burst else 3.0
	material.gravity = Vector3(0, -12.0, 0)
	material.angular_velocity_min = -720.0
	material.angular_velocity_max = 720.0
	material.particle_flag_rotate_y = true
	material.scale_min = 0.5
	material.scale_max = 1.2
	var sparkle := Gradient.new()
	sparkle.set_color(0, Color(1, 1, 1, 1))
	sparkle.add_point(0.25, Color(0.6, 0.9, 1.0, 1))
	sparkle.add_point(0.45, Color(1, 1, 1, 1))
	sparkle.add_point(0.7, Color(0.55, 0.85, 1.0, 0.9))
	sparkle.set_color(sparkle.get_point_count() - 1, Color(0.8, 0.95, 1.0, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = sparkle
	material.color_ramp = ramp
	return material


func _puff_mesh() -> Mesh:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.add_point(0.45, Color(0.9, 0.94, 1.0, 0.95))
	gradient.add_point(0.75, Color(0.62, 0.72, 0.93, 0.8))
	gradient.set_color(gradient.get_point_count() - 1, Color(0.62, 0.72, 0.93, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 32
	texture.height = 32
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture
	var quad := QuadMesh.new()
	quad.size = Vector2(0.6, 0.6)
	quad.material = material
	return quad


func _shard_mesh() -> Mesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var prism := PrismMesh.new()
	prism.size = Vector3(0.11, 0.28, 0.06)
	prism.material = material
	return prism

