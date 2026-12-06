class_name StyleAura
extends Node3D

const MIN_RANK := 4
const WARM_FRAMES := 3
const COLORS := [Color(1.0, 0.85, 0.3), Color(1.0, 0.55, 0.15), Color(1.0, 0.25, 0.3)]

var _embers: GPUParticles3D
var _process_material: ParticleProcessMaterial
var _warm_frames := 0


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.16)
	quad.material = material

	_process_material = ParticleProcessMaterial.new()
	_process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	_process_material.emission_ring_axis = Vector3.UP
	_process_material.emission_ring_radius = 0.55
	_process_material.emission_ring_inner_radius = 0.3
	_process_material.emission_ring_height = 0.1
	_process_material.direction = Vector3.UP
	_process_material.spread = 12.0
	_process_material.gravity = Vector3(0, 1.5, 0)
	_process_material.initial_velocity_min = 0.8
	_process_material.initial_velocity_max = 1.8
	_process_material.scale_min = 0.6
	_process_material.scale_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.add_point(0.2, Color(1, 1, 1, 1.0))
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	_process_material.color_ramp = ramp

	_embers = GPUParticles3D.new()
	_embers.process_material = _process_material
	_embers.draw_pass_1 = quad
	_embers.amount = 32
	_embers.lifetime = 0.9
	_embers.local_coords = false
	_embers.emitting = false
	_embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_embers.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	add_child(_embers)
	StyleMeter.rank_changed.connect(_on_rank_changed)
	add_to_group(ShaderWarmup.GROUP)


func warm_up(spot: Vector3) -> void:
	_embers.global_position = spot
	_embers.emitting = true
	_warm_frames = WARM_FRAMES


func _process(_delta: float) -> void:
	if _warm_frames <= 0:
		return
	_warm_frames -= 1
	if _warm_frames == 0:
		_embers.position = Vector3(0.0, 0.1, 0.0)
		_embers.restart()
		_on_rank_changed(StyleMeter.rank, 0)


func _on_rank_changed(new_rank: int, _old_rank: int) -> void:
	var on := new_rank >= MIN_RANK
	_embers.emitting = on
	if on:
		_process_material.color = COLORS[new_rank - MIN_RANK]
		_embers.amount_ratio = 0.5 + 0.25 * (new_rank - MIN_RANK)

