class_name SlashFx
## Bold saber feedback: a glowing crescent for every swing (a full ring for
## the spinning finisher) and a star where a blow lands.

const SLASH_SHADER: Shader = preload("res://src/visual/shaders/slash.gdshader")
const STAR_SHADER: Shader = preload("res://src/visual/shaders/impact_star.gdshader")
const SWEEP_TIME := 0.09
const FADE_TIME := 0.16


## `sweep`: +1 right-to-left, -1 left-to-right, 2 a full spin.
static func slash(scene: Node, at: Vector3, aim: Vector3, reach: float, arc_degrees: float, sweep: float, color := Color(1.0, 0.78, 0.4)) -> void:
	if scene == null:
		return
	var is_spin := absf(sweep) > 1.0
	var arc := TAU if is_spin else deg_to_rad(arc_degrees)
	var mesh := ModelKit.arc_band("slash_%d" % roundi(rad_to_deg(arc)), 0.42, 1.0, arc, 32)
	var material := ShaderMaterial.new()
	material.shader = SLASH_SHADER
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"tail", 0.85 if is_spin else 0.6)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(instance)
	instance.global_position = at
	var yaw := IsoMath.yaw_of(aim)
	if is_spin:
		instance.rotation.y = yaw
		instance.scale = Vector3(reach, 1.0, reach)
	elif sweep > 0.0:
		instance.rotation.y = yaw - arc * 0.5
		instance.scale = Vector3(reach, 1.0, reach)
	else:
		# Mirrored: the same crescent sweeping the other way.
		instance.rotation.y = yaw + arc * 0.5
		instance.scale = Vector3(-reach, 1.0, reach)
	var tween := instance.create_tween()
	tween.tween_method(func(v: float) -> void: material.set_shader_parameter(&"progress", v), 0.0, 1.0 + 0.6, SWEEP_TIME * (2.0 if is_spin else 1.0))
	tween.parallel().tween_method(func(v: float) -> void: material.set_shader_parameter(&"fade", v), 1.0, 0.0, FADE_TIME).set_delay(SWEEP_TIME * 0.6)
	tween.tween_callback(instance.queue_free)


static func impact(scene: Node, at: Vector3, size := 1.1, color := Color(1.0, 0.9, 0.6)) -> void:
	if scene == null:
		return
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var material := ShaderMaterial.new()
	material.shader = STAR_SHADER
	material.set_shader_parameter(&"color", color)
	var instance := MeshInstance3D.new()
	instance.mesh = quad
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(instance)
	instance.global_position = at
	var tween := instance.create_tween()
	tween.tween_method(func(v: float) -> void: material.set_shader_parameter(&"age", v), 0.0, 1.0, 0.18)
	tween.tween_callback(instance.queue_free)
