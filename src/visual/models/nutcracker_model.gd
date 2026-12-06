@tool
class_name NutcrackerModel
extends RigModel

const RED := Color(0.78, 0.1, 0.13)
const NAVY := Color(0.13, 0.15, 0.34)
const BLACK := Color(0.07, 0.07, 0.09)
const GOLD := Color(0.96, 0.74, 0.26)
const WHITE := Color(0.97, 0.96, 0.93)
const SKIN := Color(0.99, 0.84, 0.7)
const CHEEK := Color(0.96, 0.48, 0.5)
const STEEL := Color(0.86, 0.91, 0.97)
const MOUTH := Color(0.32, 0.06, 0.08)
const GHOST := Color(0.94, 0.97, 1.0, 0.5)

const REST_GRIP := -0.5
const EXTENDED_GRIP := -PI * 0.5
const WOOD := Color(0.82, 0.6, 0.36)
const WOOD_DARK := Color(0.6, 0.38, 0.2)
const WING_MIN_SCALE := 1.0
const WING_MAX_SCALE := 2.35
const WING_FULL_HEIGHT := 2.6
const WING_HIDE_BELOW := 0.08
const WING_FROST_FROM := 0.35
const ICE_FEATHER := Color(0.8, 0.94, 1.0)
const ICE_GLOW := Color(0.32, 0.58, 0.9)
const FROST_COLOR := Color(0.82, 0.95, 1.0)

static var _frost_mesh: QuadMesh

var _body: Node3D
var _torso: Node3D
var _head: Node3D
var _jaw: Node3D
var _hat: Node3D
var _plume: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _grip: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _eyes: Array[Node3D] = []

var _player: Player
var _saber: Saber
var _phase := 0.0
var _time := 0.0
var _blink_in := 2.0
var _blink_left := 0.0
var _last_state := -1
var _ghost_in := 0.0
var _flip_left := 0.0
var _leg_axis := Vector3.RIGHT
var _hat_tilt := 0.0
var _last_velocity := Vector3.ZERO
var _wings: Array[Node3D] = []
var _frost: Array[CPUParticles3D] = []
var _was_airborne := false
var _land_left := 0.0
var _wing_scale := 0.0
var _wing_flap := 0.0


func _ready() -> void:
	super()
	_build_wings()
	_collect_meshes()


func _build() -> void:
	_body = ModelKit.joint(self, "Body")
	var hips := ModelKit.joint(_body, "Hips", Vector3(0.0, 0.82, 0.0))
	_leg_l = _build_leg(hips, -1.0)
	_leg_r = _build_leg(hips, 1.0)
	_torso = ModelKit.joint(hips, "Torso")
	_build_coat(_torso)
	_arm_l = _build_arm(_torso, -1.0)
	_arm_r = _build_arm(_torso, 1.0)
	_grip = ModelKit.joint(_arm_r, "Grip", Vector3(0.0, -0.47, 0.0))
	_grip.rotation.x = REST_GRIP
	_build_saber(_grip)
	_head = ModelKit.joint(_torso, "Head", Vector3(0.0, 0.6, 0.0))
	_build_head(_head)
	_head.scale = Vector3.ONE * 1.15
	_hat.scale = Vector3(1.0, 0.8, 1.0)


func _build_leg(hips: Node3D, side: float) -> Node3D:
	var leg := ModelKit.joint(hips, "Leg", Vector3(0.12 * side, 0.0, 0.0))
	ModelKit.part(leg, ModelKit.tube("nut_trousers", PackedVector3Array([
		Vector3(0.0, 0.03, 0.0), Vector3(0.0, -0.25, 0.0), Vector3(0.0, -0.47, 0.0)]),
		PackedFloat32Array([0.11, 0.1, 0.085]), 10), ModelKit.paint(NAVY))
	ModelKit.part(leg, ModelKit.lathe("nut_boot", PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.095, 0.0), Vector2(0.1, 0.03), Vector2(0.09, 0.12),
		Vector2(0.088, 0.3), Vector2(0.107, 0.36), Vector2(0.1, 0.41), Vector2(0.0, 0.41)]), 12),
		ModelKit.paint(BLACK, true), Vector3(0.0, -0.82, 0.0))
	ModelKit.part(leg, ModelKit.ellipsoid("nut_toe", Vector3(0.088, 0.06, 0.13), 10, 6),
		ModelKit.paint(BLACK, true), Vector3(0.0, -0.765, -0.07))
	return leg


func _build_coat(torso: Node3D) -> void:
	var chest := Vector2(1.0, 0.78)
	ModelKit.part(torso, ModelKit.lathe("nut_coat", PackedVector2Array([
		Vector2(0.3, -0.22), Vector2(0.285, -0.1), Vector2(0.25, 0.0), Vector2(0.25, 0.12),
		Vector2(0.28, 0.3), Vector2(0.276, 0.42), Vector2(0.22, 0.52), Vector2(0.12, 0.58), Vector2(0.0, 0.6)]),
		18, chest), ModelKit.paint(RED))
	ModelKit.part(torso, ModelKit.lathe("nut_belt", PackedVector2Array([
		Vector2(0.256, -0.035), Vector2(0.263, -0.03), Vector2(0.263, 0.04), Vector2(0.256, 0.045)]), 18, chest),
		ModelKit.paint(BLACK, true))
	ModelKit.part(torso, ModelKit.extrude("nut_buckle", PackedVector2Array([
		Vector2(-0.05, -0.04), Vector2(0.05, -0.04), Vector2(0.05, 0.045), Vector2(-0.05, 0.045)]), 0.03),
		ModelKit.paint(GOLD, true), Vector3(0.0, 0.003, -0.21))
	var button := ModelKit.ellipsoid("nut_button", Vector3(0.022, 0.022, 0.012), 8, 5)
	for row: Vector2 in [Vector2(0.15, -0.203), Vector2(0.27, -0.219), Vector2(0.39, -0.222)]:
		for side: float in [-1.0, 1.0]:
			ModelKit.part(torso, button, ModelKit.paint(GOLD, true), Vector3(0.065 * side, row.x, row.y))
	for side: float in [-1.0, 1.0]:
		var points := PackedVector3Array()
		for p: Vector3 in [Vector3(-0.21, 0.48, -0.15), Vector3(-0.11, 0.36, -0.212), Vector3(0.0, 0.24, -0.226),
				Vector3(0.11, 0.12, -0.212), Vector3(0.2, 0.03, -0.18)]:
			points.append(Vector3(p.x * side, p.y, p.z))
		ModelKit.part(torso, ModelKit.tube("nut_crossbelt_%d" % side, points,
			PackedFloat32Array([0.024, 0.026, 0.026, 0.026, 0.024]), 6), ModelKit.paint(WHITE))
	var epaulette := ModelKit.lathe("nut_epaulette", PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.118, 0.016), Vector2(0.1, 0.042), Vector2(0.0, 0.05)]), 14)
	var fringe := ModelKit.lathe("nut_fringe", PackedVector2Array([
		Vector2(0.098, -0.075), Vector2(0.116, -0.07), Vector2(0.118, 0.0), Vector2(0.1, 0.0)]), 14)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(0.25 * side, 0.49, 0.0)
		ModelKit.part(torso, epaulette, ModelKit.paint(GOLD, true), at, Vector3(0.0, 0.0, -18.0 * side))
		ModelKit.part(torso, fringe, ModelKit.paint(GOLD.darkened(0.15)), at, Vector3(0.0, 0.0, -18.0 * side))
	ModelKit.part(torso, ModelKit.lathe("nut_collar", PackedVector2Array([
		Vector2(0.11, 0.53), Vector2(0.135, 0.56), Vector2(0.128, 0.63), Vector2(0.105, 0.63)]), 14, Vector2(1.0, 0.9)),
		ModelKit.paint(GOLD, true))


func _build_arm(torso: Node3D, side: float) -> Node3D:
	var arm := ModelKit.joint(torso, "Arm", Vector3(0.31 * side, 0.45, 0.0))
	ModelKit.part(arm, ModelKit.tube("nut_sleeve", PackedVector3Array([
		Vector3(0.0, 0.03, 0.0), Vector3(0.0, -0.2, 0.0), Vector3(0.0, -0.38, 0.0)]),
		PackedFloat32Array([0.082, 0.076, 0.068]), 10), ModelKit.paint(RED))
	ModelKit.part(arm, ModelKit.lathe("nut_cuff", PackedVector2Array([
		Vector2(0.07, -0.03), Vector2(0.083, -0.022), Vector2(0.083, 0.025), Vector2(0.07, 0.035)]), 12),
		ModelKit.paint(GOLD, true), Vector3(0.0, -0.38, 0.0))
	ModelKit.part(arm, ModelKit.ellipsoid("nut_glove", Vector3(0.07, 0.08, 0.07), 10, 7),
		ModelKit.paint(WHITE), Vector3(0.0, -0.47, 0.0))
	return arm


func _build_wings() -> void:
	for side: float in [-1.0, 1.0]:
		var wing := ModelKit.joint(_torso, "Wing", Vector3(0.08 * side, 0.43, 0.19))
		var mesh_node := MeshInstance3D.new()
		mesh_node.name = "Feathers"
		mesh_node.mesh = _wing_mesh(side)
		mesh_node.set_meta(&"outline", 0.02)
		wing.add_child(mesh_node)
		wing.scale = Vector3.ONE * 0.001
		wing.visible = false
		_wings.append(wing)
		var frost := make_frost()
		frost.position = Vector3(0.3 * side, 0.02, 0.0)
		frost.emission_box_extents = Vector3(0.24, 0.2, 0.04)
		wing.add_child(frost)
		_frost.append(frost)
	if not Engine.is_editor_hint():
		add_to_group(ShaderWarmup.GROUP)


static func make_frost() -> CPUParticles3D:
	if _frost_mesh == null:
		var texture := GradientTexture2D.new()
		texture.width = 32
		texture.height = 32
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
		gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
		texture.gradient = gradient
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.vertex_color_use_as_albedo = true
		material.albedo_texture = texture
		_frost_mesh = QuadMesh.new()
		_frost_mesh.size = Vector2.ONE * 0.17
		_frost_mesh.material = material
	var frost := CPUParticles3D.new()
	frost.name = "Frost"
	frost.mesh = _frost_mesh
	frost.emitting = false
	frost.amount = 46
	frost.lifetime = 1.05
	frost.randomness = 0.5
	frost.local_coords = false
	frost.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	frost.emission_box_extents = Vector3(0.24, 0.2, 0.04)
	frost.direction = Vector3(0.0, -0.4, 0.0)
	frost.spread = 180.0
	frost.initial_velocity_min = 0.2
	frost.initial_velocity_max = 0.8
	frost.gravity = Vector3(0.0, -1.6, 0.0)
	frost.damping_min = 0.4
	frost.damping_max = 1.0
	frost.scale_amount_min = 0.45
	frost.scale_amount_max = 1.4
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.15))
	frost.scale_amount_curve = shrink
	frost.color = FROST_COLOR
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(0.55, 0.8, 1.0, 0.0)])
	frost.color_ramp = fade
	frost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return frost


func warm_up(spot: Vector3) -> void:
	var probe := make_frost()
	get_tree().current_scene.add_child(probe)
	probe.global_position = spot + Vector3.UP
	probe.preprocess = 0.5
	probe.emitting = true
	get_tree().create_timer(0.4, true, false, true).timeout.connect(probe.queue_free)


func _wing_mesh(side: float) -> ArrayMesh:
	var key := "nut_wing_%d" % int(side)
	var mesh := ModelKit.cached(key)
	if mesh:
		return mesh
	var sketch := ModelKit.Sketch.new()
	var wood := ModelKit.paint(WOOD)
	var dark := ModelKit.paint(WOOD_DARK)
	var gold := ModelKit.paint(GOLD, true)
	var tip := Vector3(0.42 * side, 0.27, 0.0)
	sketch.add(ModelKit.tube("nut_wing_bone_%d" % int(side), PackedVector3Array([
		Vector3.ZERO, Vector3(0.2 * side, 0.17, 0.0), tip]), PackedFloat32Array([0.034, 0.027, 0.016]), 8), wood)
	var ice := ModelKit.paint(ICE_FEATHER, true, ICE_GLOW)
	var ice_lengths := [0.3, 0.38, 0.46, 0.5, 0.44, 0.34]
	for i in ice_lengths.size():
		var t := i / float(ice_lengths.size() - 1)
		var base := Vector3(0.2 * side, 0.17, 0.0) * minf(t * 2.0, 1.0) if t <= 0.5 else \
			Vector3(0.2 * side, 0.17, 0.0).lerp(tip, (t - 0.5) * 2.0)
		var plume := ModelKit.extrude("nut_ice_feather_%d" % i, _ice_outline(ice_lengths[i]), 0.016)
		sketch.add(plume, ice, base + Vector3(0.0, 0.0, -0.016), Vector3(0.0, 0.0, (-2.0 + i * 15.0) * side))
	var lengths := [0.17, 0.23, 0.28, 0.31, 0.25]
	for i in lengths.size():
		var length: float = lengths[i]
		var base := Vector3(0.2 * side, 0.17, 0.0) * (i / 2.0) if i <= 2 else \
			Vector3(0.2 * side, 0.17, 0.0).lerp(tip, (i - 2) / 2.0)
		var leaf := ModelKit.extrude("nut_feather_%d" % i, _feather_outline(length), 0.022)
		sketch.add(leaf, wood if i % 2 == 0 else dark, base + Vector3(0.0, 0.0, 0.003 * i), Vector3(0.0, 0.0, (6.0 + i * 12.0) * side))
	var patch := PackedVector2Array()
	for point: Vector2 in [Vector2(-0.03, 0.05), Vector2(0.2, 0.19), Vector2(0.25, 0.11), Vector2(0.19, -0.06),
			Vector2(0.06, -0.13), Vector2(-0.03, -0.07)]:
		patch.append(Vector2(point.x * side, point.y))
	sketch.add(ModelKit.extrude("nut_wing_coat_%d" % int(side), patch, 0.034), ModelKit.paint(RED))
	var piping := PackedVector3Array()
	for point: Vector3 in [Vector3(0.2, 0.19, 0.0), Vector3(0.25, 0.11, 0.0), Vector3(0.19, -0.06, 0.0), Vector3(0.06, -0.13, 0.0)]:
		piping.append(Vector3(point.x * side, point.y, point.z))
	sketch.add(ModelKit.tube("nut_wing_piping_%d" % int(side), piping, PackedFloat32Array([0.016, 0.016, 0.016, 0.016]), 6), gold)
	var button := ModelKit.ellipsoid("nut_button", Vector3(0.022, 0.022, 0.012), 8, 5)
	for at: Vector2 in [Vector2(0.08, 0.04), Vector2(0.13, -0.04)]:
		for face: float in [-1.0, 1.0]:
			sketch.add(button, gold, Vector3(at.x * side, at.y, 0.019 * face))
	sketch.add(ModelKit.ellipsoid("nut_wing_hinge", Vector3(0.05, 0.05, 0.05), 10, 6), gold)
	return sketch.build(key)


static func _ice_outline(length: float) -> PackedVector2Array:
	var w := 0.075
	return PackedVector2Array([Vector2(-w * 0.5, 0.02), Vector2(w * 0.5, 0.02), Vector2(w, -length * 0.4),
		Vector2(w * 0.7, -length * 0.75), Vector2(0.0, -length), Vector2(-w * 0.7, -length * 0.75), Vector2(-w, -length * 0.4)])


static func _feather_outline(length: float) -> PackedVector2Array:
	var w := 0.052
	return PackedVector2Array([Vector2(-w * 0.6, 0.02), Vector2(w * 0.6, 0.02), Vector2(w, -length * 0.45),
		Vector2(w * 0.55, -length * 0.85), Vector2(0.0, -length), Vector2(-w * 0.55, -length * 0.85), Vector2(-w, -length * 0.45)])


func _build_saber(grip: Node3D) -> void:
	var gold := ModelKit.paint(GOLD, true)
	ModelKit.part(grip, ModelKit.tube("saber_handle", PackedVector3Array([Vector3(0, 0, 0.09), Vector3(0, 0, -0.08)]),
		PackedFloat32Array([0.022, 0.024]), 8), ModelKit.paint(BLACK))
	ModelKit.part(grip, ModelKit.ellipsoid("saber_pommel", Vector3(0.03, 0.03, 0.03), 8, 5), gold, Vector3(0, 0, 0.1))
	ModelKit.part(grip, ModelKit.tube("saber_bow", PackedVector3Array([
		Vector3(0.0, 0.0, -0.09), Vector3(0.055, 0.0, -0.06), Vector3(0.078, 0.0, 0.0), Vector3(0.052, 0.0, 0.07), Vector3(0.0, 0.0, 0.1)]),
		PackedFloat32Array([0.013, 0.013, 0.013, 0.013, 0.013]), 6), gold)
	ModelKit.part(grip, ModelKit.lathe("saber_guard", PackedVector2Array([
		Vector2(0.0, -0.012), Vector2(0.06, -0.012), Vector2(0.066, 0.0), Vector2(0.06, 0.012), Vector2(0.0, 0.012)]), 12),
		gold, Vector3(0.0, 0.0, -0.095), Vector3(90.0, 0.0, 0.0))
	var length := 0.92
	var outline := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		outline.append(Vector2(t * length, -0.026 * (1.0 - 0.45 * t) + 0.075 * t * t))
	outline.append(Vector2(length + 0.07, 0.092))
	for i in range(8, -1, -1):
		var t := i / 8.0
		outline.append(Vector2(t * length, 0.022 * (1.0 - 0.5 * t) + 0.075 * t * t))
	ModelKit.part(grip, ModelKit.extrude("saber_blade", outline, 0.014),
		ModelKit.paint(STEEL, true, Color(0.25, 0.32, 0.45)), Vector3(0.0, 0.0, -0.1), Vector3(0.0, 90.0, 0.0))


func _build_head(head: Node3D) -> void:
	var skin := ModelKit.paint(SKIN)
	var white := ModelKit.paint(WHITE)
	ModelKit.part(head, ModelKit.lathe("nut_face", PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.16, 0.005), Vector2(0.196, 0.06), Vector2(0.206, 0.18),
		Vector2(0.2, 0.3), Vector2(0.17, 0.36), Vector2(0.0, 0.372)]), 18, Vector2(1.0, 0.92)), skin)
	ModelKit.part(head, ModelKit.ellipsoid("nut_mouth", Vector3(0.11, 0.045, 0.04), 10, 6),
		ModelKit.paint(MOUTH), Vector3(0.0, 0.112, -0.165))
	ModelKit.part(head, ModelKit.extrude("nut_teeth", PackedVector2Array([
		Vector2(-0.085, -0.016), Vector2(0.085, -0.016), Vector2(0.085, 0.016), Vector2(-0.085, 0.016)]), 0.02),
		white, Vector3(0.0, 0.128, -0.188))
	_jaw = ModelKit.joint(head, "Jaw", Vector3(0.0, 0.11, -0.06))
	ModelKit.part(_jaw, ModelKit.ellipsoid("nut_beard", Vector3(0.175, 0.105, 0.115), 14, 8),
		white, Vector3(0.0, -0.07, -0.07))
	ModelKit.part(_jaw, ModelKit.extrude("nut_lower_teeth", PackedVector2Array([
		Vector2(-0.08, -0.014), Vector2(0.08, -0.014), Vector2(0.08, 0.014), Vector2(-0.08, 0.014)]), 0.02),
		white, Vector3(0.0, -0.002, -0.128))
	ModelKit.part(head, ModelKit.tube("nut_mustache", PackedVector3Array([
		Vector3(-0.2, 0.19, -0.11), Vector3(-0.13, 0.14, -0.185), Vector3(-0.05, 0.155, -0.215), Vector3(0.0, 0.145, -0.222),
		Vector3(0.05, 0.155, -0.215), Vector3(0.13, 0.14, -0.185), Vector3(0.2, 0.19, -0.11)]),
		PackedFloat32Array([0.008, 0.03, 0.036, 0.028, 0.036, 0.03, 0.008]), 8), white)
	ModelKit.part(head, ModelKit.ellipsoid("nut_nose", Vector3(0.042, 0.048, 0.058), 10, 6), skin, Vector3(0.0, 0.2, -0.205))
	for side: float in [-1.0, 1.0]:
		ModelKit.part(head, ModelKit.ellipsoid("nut_cheek", Vector3(0.045, 0.035, 0.015), 10, 6),
			ModelKit.paint(CHEEK), Vector3(0.125 * side, 0.165, -0.168), Vector3(0.0, -35.0 * side, 0.0))
		var eye := ModelKit.joint(head, "Eye", Vector3(0.07 * side, 0.255, -0.186))
		ModelKit.part(eye, ModelKit.ellipsoid("nut_eye", Vector3(0.038, 0.046, 0.02), 10, 6), white)
		ModelKit.part(eye, ModelKit.ellipsoid("nut_pupil", Vector3(0.02, 0.026, 0.012), 8, 5),
			ModelKit.paint(BLACK), Vector3(-0.003 * side, -0.006, -0.016))
		_eyes.append(eye)
		ModelKit.part(head, ModelKit.tube("nut_brow_%d" % side, PackedVector3Array([
			Vector3(0.118 * side, 0.315, -0.168), Vector3(0.035 * side, 0.297, -0.198)]),
			PackedFloat32Array([0.014, 0.018]), 6), ModelKit.paint(BLACK))
		ModelKit.part(head, ModelKit.ellipsoid("nut_hair", Vector3(0.06, 0.1, 0.09), 10, 6),
			white, Vector3(0.185 * side, 0.2, 0.06))

	_hat = ModelKit.joint(head, "Hat", Vector3(0.0, 0.33, 0.0))
	ModelKit.part(_hat, ModelKit.lathe("nut_busby", PackedVector2Array([
		Vector2(0.21, 0.0), Vector2(0.222, 0.06), Vector2(0.232, 0.25), Vector2(0.236, 0.4),
		Vector2(0.215, 0.46), Vector2(0.15, 0.49), Vector2(0.0, 0.5)]), 18), ModelKit.paint(BLACK))
	ModelKit.part(_hat, ModelKit.lathe("nut_hat_band", PackedVector2Array([
		Vector2(0.214, -0.012), Vector2(0.227, -0.012), Vector2(0.231, 0.065), Vector2(0.218, 0.065)]), 18),
		ModelKit.paint(GOLD, true))
	ModelKit.part(_hat, ModelKit.lathe("nut_hat_top", PackedVector2Array([
		Vector2(0.0, 0.465), Vector2(0.16, 0.465), Vector2(0.172, 0.49), Vector2(0.0, 0.515)]), 16), ModelKit.paint(RED))
	var star := PackedVector2Array()
	for i in 10:
		var angle := PI * 0.5 + TAU * i / 10.0
		star.append(Vector2(cos(angle), sin(angle)) * (0.062 if i % 2 == 0 else 0.028))
	ModelKit.part(_hat, ModelKit.extrude("nut_badge", star, 0.02), ModelKit.paint(GOLD, true, Color(0.3, 0.2, 0.02)),
		Vector3(0.0, 0.21, -0.236))
	_plume = ModelKit.joint(_hat, "Plume", Vector3(0.13, 0.34, -0.17))
	ModelKit.part(_plume, ModelKit.ellipsoid("nut_plume_base", Vector3(0.036, 0.036, 0.036), 8, 5), ModelKit.paint(GOLD, true))
	ModelKit.part(_plume, ModelKit.tube("nut_plume", PackedVector3Array([
		Vector3(0.0, 0.0, 0.0), Vector3(0.02, 0.12, 0.0), Vector3(0.0, 0.25, 0.05), Vector3(-0.05, 0.34, 0.12)]),
		PackedFloat32Array([0.03, 0.058, 0.045, 0.0]), 8), white)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _player == null:
		_player = get_parent() as Player
		if _player == null:
			return
		_saber = _player.get_node(^"Saber")
	_time += delta
	_tick_flash(delta)

	var state := _player.state
	var state_time := _player.state_time()
	var yaw_basis := Basis(Vector3.UP, global_rotation.y)
	var world_velocity := IsoMath.flat(_player.velocity)
	var local_velocity := yaw_basis.inverse() * world_velocity
	var speed := world_velocity.length()
	var on_ice := _player.current_surface().grip < 0.5
	var local_accel := yaw_basis.inverse() * (world_velocity - _last_velocity) / maxf(delta, 0.001)
	_last_velocity = world_velocity

	if _last_state == Player.State.RIDE and state != Player.State.RIDE and state != Player.State.DEAD:
		_flip_left = 0.42
	_last_state = state

	var body_pos := Vector3.ZERO
	var body_basis := Basis.IDENTITY
	var torso_rot := Vector3(0.0, 0.0, 0.0)
	var head_rot := Vector3.ZERO
	var arm_l := Vector3(-0.12, -1.0, 0.04)
	var arm_r := Vector3(0.12, -1.0, -0.05)
	var grip := REST_GRIP
	var swing_l := 0.0
	var swing_r := 0.0
	var push_l := 0.0
	var push_r := 0.0
	var jaw := 0.0
	var arm_speed := 14.0
	var torso_scale := 1.0 + sin(_time * 2.2) * 0.012

	var stride := clampf(speed / 7.0, 0.0, 1.25)
	if local_velocity.length() > 0.3:
		var target_axis := local_velocity.normalized().cross(Vector3.UP).normalized()
		_leg_axis = _leg_axis.lerp(target_axis, blend(12.0, delta)).normalized()

	match state:
		Player.State.MOVE, Player.State.ATTACK:
			if on_ice and speed > 2.5 and state == Player.State.MOVE:
				_phase += delta * speed / 2.6 * PI
				push_l = -maxf(0.0, sin(_phase)) * 0.5
				push_r = maxf(0.0, -sin(_phase)) * 0.5
				swing_l = 0.15 * stride
				swing_r = 0.15 * stride
				body_basis = Basis(_leg_axis, -0.22) * Basis(Vector3.BACK, sin(_phase) * 0.1)
				arm_l = Vector3(-0.9, -0.45, 0.15 + sin(_phase) * 0.2)
				arm_r = Vector3(0.9, -0.45, 0.15 - sin(_phase) * 0.2)
			elif speed > 0.4:
				_phase += delta * speed / 0.95 * PI
				var step := sin(_phase)
				swing_l = step * 0.65 * stride
				swing_r = -swing_l
				body_pos.y = absf(step) * 0.07 * stride
				var turn_lean := clampf(-local_accel.x * 0.004, -0.18, 0.18)
				body_basis = Basis(Vector3.BACK, turn_lean + step * 0.05 * stride) * Basis(_leg_axis, -0.12 * stride)
				torso_rot.y = -step * 0.2 * stride
				var arm_swing := step * 0.7 * stride
				arm_l = Vector3(-0.15, -1.0, arm_swing)
				arm_r = Vector3(0.15, -1.0, -arm_swing * 0.6)
				head_rot.x = sin(_phase * 2.0) * 0.04 * stride
				head_rot.y = step * 0.14 * stride
			else:
				var sway := sin(_time * 0.8)
				body_basis = Basis(Vector3.BACK, sway * 0.035)
				body_pos.x = sway * 0.02
				swing_l = 0.05 + sway * 0.03
				swing_r = -0.05 + sway * 0.03
				torso_rot.x = sin(_time * 2.0) * 0.02
				head_rot.y = sin(_time * 0.45) * 0.22
				arm_l += Vector3(0.0, 0.0, sin(_time * 1.6) * 0.04)
				var twirl := fmod(_time, 6.5)
				if twirl < 0.9 and state == Player.State.MOVE:
					grip = REST_GRIP + sin(twirl / 0.9 * TAU) * 0.9
					arm_r = Vector3(0.25, -0.75, -0.3)
		Player.State.DASH:
			body_basis = Basis(_leg_axis, -0.5)
			swing_l = -0.55
			swing_r = -0.35
			arm_l = Vector3(-0.35, -0.55, 0.8)
			arm_r = Vector3(0.35, -0.55, 0.8)
			arm_speed = 30.0
			_ghost_in -= delta
			if _ghost_in <= 0.0:
				_ghost_in = 0.045
				spawn_ghost(GHOST, 0.25)
		Player.State.RIDE:
			body_pos.y = -0.12
			swing_l = 0.4
			swing_r = -0.4
			arm_l = Vector3(-1.0, -0.35, -0.1)
			arm_r = Vector3(1.0, -0.35, 0.1)
			torso_rot.y = 0.5
			if state_time < 0.3:
				body_pos.y += sin(state_time / 0.3 * PI) * 0.55
		Player.State.HURT:
			var snap := maxf(0.0, 1.0 - state_time * 5.0)
			torso_rot.x = 0.35 + 0.2 * snap
			head_rot.x = 0.3 + 0.35 * snap
			swing_l = -0.35
			swing_r = 0.2
			arm_l = Vector3(-0.8, -0.5, 0.35)
			arm_r = Vector3(0.8, -0.5, 0.35)
			jaw = 0.5
			arm_speed = 25.0
		Player.State.DEAD:
			arm_l = Vector3(-0.05, -1.0, 0.0)
			arm_r = Vector3(0.05, -1.0, 0.0)
			jaw = 0.6
		Player.State.SCOOP:
			var k := sin(clampf(state_time / Player.SCOOP_TIME, 0.0, 1.0) * PI)
			body_pos.y = -0.22 * k
			body_basis = Basis(Vector3.RIGHT, -0.45 * k)
			arm_l = Vector3(-0.3, -0.9, -0.4).lerp(Vector3(-0.1, -0.45, -0.8), k)
			swing_l = 0.6 * k
			swing_r = -0.2 * k
			arm_speed = 25.0

	if _player.is_airborne() and state != Player.State.RIDE and state != Player.State.DEAD and state != Player.State.DASH:
		if _player.velocity.y > 0.5:
			swing_l = 0.75
			swing_r = -0.35
			if not _saber.is_swinging:
				arm_l = Vector3(-0.7, 0.35, 0.1)
				arm_r = Vector3(0.7, 0.35, 0.1)
		else:
			swing_l = 0.35
			swing_r = 0.1
			if not _saber.is_swinging:
				arm_l = Vector3(-0.85, -0.25, 0.0)
				arm_r = Vector3(0.85, -0.25, 0.0)

	if state == Player.State.TAUNT:
		arm_r = Vector3(0.15, 0.98, -0.05)
		arm_l = Vector3(-0.6, -0.75, 0.15)
		grip = EXTENDED_GRIP
		jaw = 0.5 if sin(state_time * 24.0) > 0.0 else 0.0
		head_rot.x = -0.18
		torso_rot.y = sin(state_time * 6.0) * 0.18
		body_pos.y = absf(sin(state_time * 11.0)) * 0.06
		arm_speed = 30.0

	if _saber.is_swinging:
		var progress := _saber.swing_progress()
		arm_speed = 45.0
		grip = EXTENDED_GRIP
		jaw = 0.45 if progress < 0.35 else 0.0
		match _saber.pose():
			&"slash_r", &"slash_l":
				var sweep := 1.0 if _saber.pose() == &"slash_r" else -1.0
				var start := -1.5 * sweep
				var finish := 1.3 * sweep
				var angle := start - 0.25 * sweep * clampf(progress / 0.12, 0.0, 1.0)
				if progress > 0.12:
					angle = lerpf(start, finish, _ease_out(clampf((progress - 0.12) / 0.33, 0.0, 1.0)))
				arm_r = Vector3(-sin(angle), 0.12, -cos(angle))
				torso_rot.y = angle * 0.35
				body_basis = body_basis * Basis(Vector3.RIGHT, -0.1)
			&"thrust":
				var k := _ease_out(clampf((progress - 0.15) / 0.2, 0.0, 1.0))
				arm_r = Vector3(0.45, -0.3, 0.75).lerp(Vector3(0.05, 0.05, -1.0), k)
				arm_l = Vector3(-0.3, -0.5, 0.75)
				torso_rot.y = lerpf(-0.55, 0.4, k)
				body_basis = body_basis * Basis(Vector3.RIGHT, -0.22 * k)
				swing_l = 0.45 * k
				swing_r = -0.35 * k
			&"flurry":
				var jab := absf(sin(progress * PI * 6.0))
				arm_r = Vector3(0.4, -0.25, 0.6).lerp(Vector3(0.05 + 0.12 * sin(progress * 37.0), 0.05, -1.0), jab)
				arm_l = Vector3(-0.35, -0.5, 0.7)
				torso_rot.y = lerpf(-0.35, 0.35, jab)
				body_basis = body_basis * Basis(Vector3.RIGHT, -0.18)
				swing_l = 0.4
				swing_r = -0.3
				arm_speed = 45.0
			&"uppercut":
				var k := _ease_out(clampf((progress - 0.1) / 0.4, 0.0, 1.0))
				arm_r = Vector3(0.35, -0.8, 0.45).lerp(Vector3(0.1, 0.92, -0.35), k)
				arm_l = Vector3(-0.7, -0.5, 0.3)
				torso_rot.x = lerpf(0.25, -0.2, k)
				body_pos.y += k * 0.12
			&"flourish":
				var k := _ease_out(clampf((progress - 0.3) / 0.18, 0.0, 1.0))
				var lift := smoothstep(0.0, 0.3, progress)
				arm_r = Vector3(0.2, 0.95, 0.3).lerp(Vector3(0.1, -0.5, -0.85), k)
				arm_l = Vector3(-0.15, 0.9 * lift, 0.25).lerp(Vector3(-0.1, -0.55, -0.8), k)
				body_pos.y += lift * 0.15 * (1.0 - k) - 0.14 * k
				body_basis = body_basis * Basis(Vector3.RIGHT, 0.12 * (1.0 - k) - 0.3 * k)
				head_rot.x = -0.15 * (1.0 - k)
				swing_l = 0.5 * k
				swing_r = -0.4 * k
			&"plunge":
				arm_r = Vector3(0.08, -0.75, -0.6)
				arm_l = Vector3(-0.05, -0.7, -0.65)
				body_basis = Basis(Vector3.RIGHT, -0.35)
				swing_l = 0.9
				swing_r = 0.55
				jaw = 0.45
				_ghost_in -= delta
				if _ghost_in <= 0.0 and _player.velocity.y < -5.0:
					_ghost_in = 0.05
					spawn_ghost(GHOST, 0.2)
			&"plunge_land":
				arm_r = Vector3(0.05, -0.92, -0.38)
				arm_l = Vector3(-0.9, -0.15, 0.3)
				body_pos.y = -0.18
				body_basis = Basis(Vector3.RIGHT, -0.3)
				swing_l = 0.55
				swing_r = -0.45
				arm_speed = 60.0
			&"surf_spin":
				var spin := smoothstep(0.05, 0.7, progress)
				body_basis = Basis(Vector3.UP, -TAU * spin)
				arm_r = Vector3(1.0, 0.05, -0.1)
				arm_l = Vector3(-1.0, -0.2, 0.1)
			_:
				var spin := smoothstep(0.08, 0.62, progress)
				body_basis = Basis(Vector3.UP, -TAU * spin)
				body_pos.y += sin(clampf(progress / 0.7, 0.0, 1.0) * PI) * 0.3
				arm_r = Vector3(1.0, 0.1, -0.15)
				arm_l = Vector3(-0.9, -0.3, 0.2)
				swing_l = 0.35
				swing_r = 0.2

	var throw_time := _player.time_since_throw
	if throw_time < 0.35:
		arm_speed = maxf(arm_speed, 40.0)
		if throw_time < 0.07:
			arm_l = Vector3(-0.2, 0.75, 0.65)
		elif throw_time < 0.2:
			arm_l = Vector3(-0.1, 0.15, -1.0)

	if _flip_left > 0.0:
		_flip_left -= delta
		var k := 1.0 - clampf(_flip_left / 0.42, 0.0, 1.0)
		body_basis = Basis(Vector3.RIGHT, -TAU * smoothstep(0.0, 1.0, k))
		body_pos.y += sin(k * PI) * 0.7

	var airborne_now := _player.is_airborne()
	if _was_airborne and not airborne_now and state != Player.State.RIDE:
		_land_left = 0.2
	_was_airborne = airborne_now
	if _land_left > 0.0:
		_land_left -= delta
		var squash := sin(clampf(_land_left / 0.2, 0.0, 1.0) * PI)
		body_pos.y -= 0.16 * squash
		swing_l = lerpf(swing_l, 0.3, squash)
		swing_r = lerpf(swing_r, -0.25, squash)
		if not _saber.is_swinging:
			arm_l = arm_l.lerp(Vector3(-0.8, -0.6, 0.1), squash)
			arm_r = arm_r.lerp(Vector3(0.8, -0.6, 0.1), squash)

	var b := blend(18.0, delta)
	_body.position = _body.position.lerp(body_pos, b)
	_body.quaternion = _body.quaternion.slerp(body_basis.get_rotation_quaternion(), blend(22.0, delta))
	_torso.rotation = _torso.rotation.lerp(torso_rot, b)
	_torso.scale.y = torso_scale
	_head.rotation = _head.rotation.lerp(head_rot, b)
	aim_limb(_arm_l, arm_l, blend(arm_speed, delta))
	aim_limb(_arm_r, arm_r, blend(arm_speed, delta))
	_grip.rotation.x = lerpf(_grip.rotation.x, grip, blend(arm_speed, delta))
	_leg_l.basis = _leg_l.basis.slerp(Basis(Vector3.BACK, push_l) * Basis(_leg_axis, swing_l), b)
	_leg_r.basis = _leg_r.basis.slerp(Basis(Vector3.BACK, push_r) * Basis(_leg_axis, swing_r), b)
	_jaw.rotation.x = lerpf(_jaw.rotation.x, jaw, blend(30.0, delta))

	_hat_tilt = lerpf(_hat_tilt, clampf(-local_accel.z * 0.006, -0.22, 0.22), blend(8.0, delta))
	_hat.rotation.x = _hat_tilt
	_plume.rotation.x = _hat_tilt * 1.8 + sin(_time * 3.1) * 0.05 + speed * 0.025
	_plume.rotation.z = sin(_time * 2.3) * 0.06

	_pose_wings(delta, state)
	_blink(delta, state == Player.State.DEAD)


func _pose_wings(delta: float, state: Player.State) -> void:
	if _wings.is_empty():
		return
	var airborne := _player.is_airborne() and state != Player.State.DEAD
	var target := 0.0
	if airborne:
		var height := _height_above_ground()
		target = clampf(lerpf(WING_MIN_SCALE, WING_MAX_SCALE, height / WING_FULL_HEIGHT), WING_MIN_SCALE, WING_MAX_SCALE)
	_wing_scale = lerpf(_wing_scale, target, blend(9.0 if airborne else 14.0, delta))
	var rising := _player.velocity.y > 0.5
	_wing_flap += delta * (15.0 if rising else 6.0)
	var flap := sin(_wing_flap) * (0.5 if rising else 0.16) + (0.25 if rising else 0.05)
	for i in _wings.size():
		var wing := _wings[i]
		var side := -1.0 if i == 0 else 1.0
		wing.visible = _wing_scale > WING_HIDE_BELOW
		wing.scale = Vector3.ONE * maxf(_wing_scale, 0.001)
		wing.rotation = Vector3(-0.2, -0.4 * side, flap * side)
		if i < _frost.size():
			_frost[i].emitting = airborne and _wing_scale > WING_FROST_FROM


func _height_above_ground() -> float:
	var from := _player.global_position + Vector3.UP * 0.2
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40.0, Layers.WORLD)
	query.exclude = [_player.get_rid()]
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
	var ground: float = hit["position"].y if not hit.is_empty() else 0.0
	return maxf(_player.global_position.y - ground, 0.0)


func _blink(delta: float, closed: bool) -> void:
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink_left = 0.12
		_blink_in = randf_range(2.0, 4.5)
	_blink_left -= delta
	var open := 0.12 if closed or _blink_left > 0.0 else 1.0
	for eye in _eyes:
		eye.scale.y = open


static func _ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)

