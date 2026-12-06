class_name DodgeAura
extends Node3D

const WARM_FRAMES := 3
const COLORS := [Color(0.85, 0.95, 1.0), Color(0.75, 0.92, 1.0), Color(1.0, 1.0, 1.0)]

var _wisps: GPUParticles3D
var _process_material: ParticleProcessMaterial
var _warm_frames := 0


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.22)
	quad.material = material

	_process_material = ParticleProcessMaterial.new()
	_process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	_process_material.emission_ring_axis = Vector3.UP
	_process_material.emission_ring_radius = 0.75
	_process_material.emission_ring_inner_radius = 0.55
	_process_material.emission_ring_height = 1.2
	_process_material.direction = Vector3.UP
	_process_material.spread = 6.0
	_process_material.gravity = Vector3(0, 2.5, 0)
	_process_material.initial_velocity_min = 0.6
	_process_material.initial_velocity_max = 1.4
	_process_material.scale_min = 0.6
	_process_material.scale_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.add_point(0.25, Color(1, 1, 1, 1.0))
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	_process_material.color_ramp = ramp

	_wisps = GPUParticles3D.new()
	_wisps.process_material = _process_material
	_wisps.draw_pass_1 = quad
	_wisps.amount = 36
	_wisps.lifetime = 0.8
	_wisps.local_coords = false
	_wisps.emitting = false
	_wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wisps.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	_wisps.position = Vector3(0.0, 0.2, 0.0)
	add_child(_wisps)
	add_to_group(ShaderWarmup.GROUP)


func warm_up(spot: Vector3) -> void:
	_wisps.global_position = spot
	_wisps.emitting = true
	_warm_frames = WARM_FRAMES


func _process(_delta: float) -> void:
	if _warm_frames <= 0:
		return
	_warm_frames -= 1
	if _warm_frames == 0:
		_wisps.position = Vector3(0.0, 0.2, 0.0)
		_wisps.restart()
		set_level(0)


func set_level(level: int) -> void:
	_wisps.emitting = level > 0
	if level > 0:
		_process_material.color = COLORS[clampi(level - 1, 0, 2)]
		_wisps.amount_ratio = 0.35 + 0.22 * level

