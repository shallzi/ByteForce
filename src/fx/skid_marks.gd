class_name SkidMarks
extends MultiMeshInstance3D
## Skid trails on snow and ice: short ground quads in one ring buffer, drawn
## in a single call. Each mark fades out in the shader from its birth time,
## so placing one is the only CPU work. Fx.skid_mark() creates this lazily.

const CAPACITY := 512
const LIFETIME := 4.0
const SHADER: Shader = preload("res://src/visual/shaders/skid_mark.gdshader")
const PAINT_NOISE: Texture2D = preload("res://assets/textures/paint_noise.png")

var _material := ShaderMaterial.new()
var _next := 0
var _clock := 0.0


func _init() -> void:
	name = "SkidMarks"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shader = SHADER
	_material.set_shader_parameter(&"lifetime", LIFETIME)
	_material.set_shader_parameter(&"paint_noise", PAINT_NOISE)
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	quad.material = _material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	# Marks can be anywhere on the level: never cull, never recompute bounds.
	multimesh.custom_aabb = AABB(Vector3(-500.0, -1.0, -500.0), Vector3(1000.0, 2.0, 1000.0))


func _process(delta: float) -> void:
	_clock += delta
	_material.set_shader_parameter(&"now", _clock)


## A mark from `from` to `to` (only their XZ matters), lying at `height`.
func add(from: Vector3, to: Vector3, width: float, color: Color, height: float) -> void:
	var along := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var length := along.length()
	if length < 0.01:
		return
	var forward := along / length
	# Overlap the previous segment a little, so the trail has no gaps.
	var basis := Basis(Vector3.UP.cross(forward) * width, Vector3.UP, forward * (length + width * 0.5))
	var center := (from + to) * 0.5
	center.y = height
	multimesh.set_instance_transform(_next, Transform3D(basis, center))
	multimesh.set_instance_color(_next, color)
	multimesh.set_instance_custom_data(_next, Color(_clock, 0.0, 0.0, 0.0))
	_next = (_next + 1) % CAPACITY
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, _next if _next > 0 else CAPACITY)
