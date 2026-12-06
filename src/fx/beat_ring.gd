class_name BeatRing
extends MeshInstance3D

const SHADER: Shader = preload("res://src/visual/shaders/beat_ring.gdshader")
const SIZE := 3.4

var _material := ShaderMaterial.new()
var _pulse := 0.0
var _flash := 0.0


func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * SIZE
	mesh = plane
	_material.shader = SHADER
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.y = 0.07
	Waltz.beat.connect(_on_beat)
	Waltz.judged.connect(_on_judged)


func _process(delta: float) -> void:
	global_basis = Basis.IDENTITY
	_pulse = maxf(_pulse - delta * 4.0, 0.0)
	_flash = maxf(_flash - delta * 3.0, 0.0)
	_material.set_shader_parameter(&"phase_a", Waltz.ring_phase(0))
	_material.set_shader_parameter(&"phase_b", Waltz.ring_phase(1))
	_material.set_shader_parameter(&"downbeat_a", 1.0 if Waltz.ring_lands_on_downbeat(0) else 0.0)
	_material.set_shader_parameter(&"downbeat_b", 1.0 if Waltz.ring_lands_on_downbeat(1) else 0.0)
	_material.set_shader_parameter(&"pulse", _pulse)
	_material.set_shader_parameter(&"streak", float(mini(Waltz.streak, 3)))
	_material.set_shader_parameter(&"flash", _flash)


func _on_beat(_index: int, downbeat: bool) -> void:
	_pulse = 1.0 if downbeat else 0.6


func _on_judged(on_beat: bool, _streak: int) -> void:
	if on_beat:
		_flash = 1.0

