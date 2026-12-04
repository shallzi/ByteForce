class_name IceBlock
extends MeshInstance3D
## The block of ice around a frozen mouse (see MouseEnemy.freeze).

const SHADER: Shader = preload("res://src/visual/shaders/ice_block.gdshader")
const PAINT_NOISE: Texture2D = preload("res://assets/textures/paint_noise.png")

var _material := ShaderMaterial.new()


## Encases `body` (feet at its origin) in a crystal sized to its capsule.
static func encase(body: Node3D, radius: float, height: float) -> IceBlock:
	var block := IceBlock.new()
	# A faceted crystal: few sides, slightly wider at the shoulders.
	block.mesh = ModelKit.lathe("ice_block", PackedVector2Array([
		Vector2(0.0, -0.02), Vector2(0.86, 0.0), Vector2(1.0, 0.35),
		Vector2(0.96, 0.8), Vector2(0.7, 1.0), Vector2(0.0, 1.06),
	]), 7)
	block.scale = Vector3(radius * 1.7, height * 1.12, radius * 1.7)
	block.rotation.y = randf() * TAU
	body.add_child(block)
	return block


func _ready() -> void:
	_material.shader = SHADER
	_material.set_shader_parameter(&"paint_noise", PAINT_NOISE)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var full := scale
	scale = full * Vector3(1.2, 0.2, 1.2)
	create_tween().tween_property(self, "scale", full, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Cracks spread over the last moments before it melts or breaks (0..1).
func set_crack(amount: float) -> void:
	_material.set_shader_parameter(&"crack", amount)


## Gone: a burst of shards (big when smashed, small when it just thaws).
func break_apart(smashed: bool) -> void:
	Fx.ice_burst(global_position + Vector3.UP * scale.y * 0.5, 26 if smashed else 10)
	Audio.play(&"shatter", 0.1, 0.0 if smashed else -8.0)
	queue_free()
