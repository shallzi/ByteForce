@tool
class_name MouseModel
extends RigModel

enum Variant { SCOUT, HEAVY, KING, SHOOTER }

const FUR := Color(0.4, 0.35, 0.42)
const FUR_LIGHT := Color(0.74, 0.68, 0.7)
const PINK := Color(0.97, 0.62, 0.68)
const PURPLE := Color(0.38, 0.17, 0.5)
const GOLD := Color(0.96, 0.74, 0.26)
const STEEL := Color(0.7, 0.76, 0.84)
const WOOD := Color(0.52, 0.32, 0.17)
const BLACK := Color(0.05, 0.05, 0.07)
const WHITE := Color(0.97, 0.96, 0.94)
const ROYAL := Color(0.56, 0.07, 0.2)
const RUBY := Color(0.9, 0.06, 0.18)
const GREEN := Color(0.2, 0.42, 0.22)
const LEATHER := Color(0.42, 0.25, 0.13)
const FEATHER := Color(0.95, 0.35, 0.2)
const TAIL_SEGMENTS := 5

@export var variant := Variant.SCOUT:
	set(value):
		variant = value
		if is_inside_tree():
			_rebuild()

var _root: Node3D
var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _ears: Array[Node3D] = []
var _arm_l: Node3D
var _arm_r: Node3D
var _grip: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _tail: Array[Node3D] = []
var _rest_grip := 1.3
var _bolt: Node3D
var _leg_axis := Vector3.RIGHT

var _enemy: MouseEnemy
var _phase := 0.0
var _time := 0.0
var frozen := false


func _rebuild() -> void:
	if _root:
		_root.free()
	_ears.clear()
	_tail.clear()
	_bolt = null
	_meshes.clear()
	_build()
	_merge_parts()
	_collect_meshes()


func _cache_key() -> String:
	return "mouse_%d" % variant


func _build() -> void:
	_time = randf() * 10.0
	_root = ModelKit.joint(self, "Scale")
	_root.scale = Vector3.ONE * [1.0, 1.35, 1.9, 1.0][variant]
	var hips := ModelKit.joint(_root, "Hips", Vector3(0.0, 0.3, 0.0))
	_hips = hips
	_leg_l = _build_leg(hips, -1.0)
	_leg_r = _build_leg(hips, 1.0)
	_build_tail(hips)
	_torso = ModelKit.joint(hips, "Torso")
	_build_body(_torso)
	_arm_l = _build_arm(_torso, -1.0)
	_arm_r = _build_arm(_torso, 1.0)
	_grip = ModelKit.joint(_arm_r, "Grip", Vector3(0.0, -0.24, 0.0))
	_build_weapon(_grip)
	if variant == Variant.HEAVY:
		_build_shield(_arm_l)
	_head = ModelKit.joint(_torso, "Head", Vector3(0.0, 0.4, -0.03))
	_build_head(_head, "main")
	_head.scale = Vector3.ONE * (1.25 if variant != Variant.KING else 1.12)
	if variant == Variant.KING:
		for side: float in [-1.0, 1.0]:
			var extra := ModelKit.joint(_torso, "SideHead", Vector3(0.21 * side, 0.34, 0.03))
			extra.rotation_degrees = Vector3(0.0, -38.0 * side, 22.0 * side)
			extra.scale = Vector3.ONE * 0.72
			_build_head(extra, "side")


func _build_leg(hips: Node3D, side: float) -> Node3D:
	var leg := ModelKit.joint(hips, "Leg", Vector3(0.11 * side, 0.0, 0.02))
	ModelKit.part(leg, ModelKit.tube("mouse_thigh", PackedVector3Array([Vector3(0, 0.03, 0), Vector3(0, -0.1, 0.01), Vector3(0, -0.2, 0.02)]),
		PackedFloat32Array([0.08, 0.065, 0.05]), 8), ModelKit.paint(FUR))
	ModelKit.part(leg, ModelKit.ellipsoid("mouse_foot", Vector3(0.058, 0.036, 0.105), 10, 6),
		ModelKit.paint(PINK), Vector3(0.0, -0.265, -0.05))
	return leg


func _build_tail(hips: Node3D) -> void:
	var parent := ModelKit.joint(hips, "Tail", Vector3(0.0, 0.02, 0.2))
	var length := 0.15 if variant != Variant.KING else 0.19
	for i in TAIL_SEGMENTS:
		var radius_from := 0.036 - i * 0.0055
		var radius_to := 0.036 - (i + 1) * 0.0055
		ModelKit.part(parent, ModelKit.tube("mouse_tail_%d_%d" % [i, variant], PackedVector3Array([Vector3.ZERO, Vector3(0, 0, length)]),
			PackedFloat32Array([radius_from, radius_to]), 6), ModelKit.paint(PINK))
		_tail.append(parent)
		parent = ModelKit.joint(parent, "Tail%d" % i, Vector3(0.0, 0.0, length))


func _build_body(torso: Node3D) -> void:
	ModelKit.part(torso, ModelKit.lathe("mouse_body", PackedVector2Array([
		Vector2(0.0, -0.1), Vector2(0.19, -0.07), Vector2(0.26, 0.05), Vector2(0.25, 0.2),
		Vector2(0.2, 0.33), Vector2(0.12, 0.42), Vector2(0.0, 0.45)]), 16, Vector2(1.0, 0.92)), ModelKit.paint(FUR))
	var cover := PackedVector2Array([Vector2(0.272, -0.005), Vector2(0.274, 0.05), Vector2(0.263, 0.2),
		Vector2(0.213, 0.33), Vector2(0.0, 0.34)])
	match variant:
		Variant.SCOUT:
			ModelKit.part(torso, ModelKit.lathe("mouse_vest", cover, 16, Vector2(1.0, 0.92)), ModelKit.paint(PURPLE))
			for y: float in [0.12, 0.22]:
				ModelKit.part(torso, ModelKit.ellipsoid("mouse_button", Vector3(0.022, 0.022, 0.012), 8, 5),
					ModelKit.paint(GOLD, true), Vector3(0.0, y, -0.245))
		Variant.HEAVY:
			ModelKit.part(torso, ModelKit.lathe("mouse_breastplate", cover, 16, Vector2(1.0, 0.92)), ModelKit.paint(STEEL, true))
			for side: float in [-1.0, 1.0]:
				ModelKit.part(torso, ModelKit.ellipsoid("mouse_pauldron", Vector3(0.12, 0.085, 0.12), 12, 7),
					ModelKit.paint(STEEL, true), Vector3(0.22 * side, 0.33, -0.02))
		Variant.KING:
			ModelKit.part(torso, ModelKit.lathe("king_robe", PackedVector2Array([
				Vector2(0.35, -0.29), Vector2(0.31, -0.1), Vector2(0.28, 0.08), Vector2(0.266, 0.2),
				Vector2(0.215, 0.33), Vector2(0.0, 0.345)]), 18, Vector2(1.0, 0.92)), ModelKit.paint(ROYAL))
			var white := ModelKit.paint(WHITE)
			ModelKit.part(torso, ModelKit.lathe("king_hem", PackedVector2Array([
				Vector2(0.345, -0.3), Vector2(0.365, -0.28), Vector2(0.35, -0.22), Vector2(0.325, -0.22)]), 18, Vector2(1.0, 0.92)), white)
			ModelKit.part(torso, ModelKit.lathe("king_collar", PackedVector2Array([
				Vector2(0.19, 0.29), Vector2(0.245, 0.33), Vector2(0.2, 0.39), Vector2(0.14, 0.39)]), 18), white)
			var spot := ModelKit.ellipsoid("king_spot", Vector3(0.014, 0.024, 0.01), 6, 4)
			for i in 12:
				var angle := TAU * i / 12.0
				ModelKit.part(torso, spot, ModelKit.paint(BLACK), Vector3(cos(angle) * 0.36, -0.25, sin(angle) * 0.335))
				ModelKit.part(torso, spot, ModelKit.paint(BLACK), Vector3(cos(angle + 0.26) * 0.228, 0.34, sin(angle + 0.26) * 0.228))
			ModelKit.part(torso, ModelKit.tube("king_chain", PackedVector3Array([
				Vector3(-0.2, 0.3, -0.1), Vector3(-0.13, 0.2, -0.22), Vector3(0.0, 0.15, -0.255), Vector3(0.13, 0.2, -0.22), Vector3(0.2, 0.3, -0.1)]),
				PackedFloat32Array([0.016, 0.016, 0.016, 0.016, 0.016]), 6), ModelKit.paint(GOLD, true))
			ModelKit.part(torso, ModelKit.ellipsoid("king_medal", Vector3(0.045, 0.045, 0.02), 10, 6),
				ModelKit.paint(GOLD, true, Color(0.3, 0.2, 0.02)), Vector3(0.0, 0.13, -0.26))
	if variant == Variant.SHOOTER:
		ModelKit.part(torso, ModelKit.lathe("shooter_vest", cover, 16, Vector2(1.0, 0.92)), ModelKit.paint(GREEN))
		ModelKit.part(torso, ModelKit.tube("shooter_strap", PackedVector3Array([
			Vector3(-0.2, 0.32, -0.12), Vector3(0.0, 0.17, -0.27), Vector3(0.21, 0.02, -0.15)]),
			PackedFloat32Array([0.02, 0.02, 0.02]), 6), ModelKit.paint(LEATHER))
		var quiver := ModelKit.joint(torso, "Quiver", Vector3(0.08, 0.2, 0.25))
		quiver.rotation_degrees = Vector3(15, 0, -25)
		ModelKit.part(quiver, ModelKit.lathe("shooter_quiver", PackedVector2Array([Vector2(0.06, -0.12), Vector2(0.07, 0.12), Vector2(0.0, 0.12)]), 10), ModelKit.paint(LEATHER))
		for i in 3:
			ModelKit.part(quiver, ModelKit.tube("quiver_bolt", PackedVector3Array([Vector3(0, 0.0, 0), Vector3(0, 0.1, 0)]),
				PackedFloat32Array([0.012, 0.012]), 5), ModelKit.paint(WOOD), Vector3(-0.03 + i * 0.03, 0.1, 0.0))
			ModelKit.part(quiver, ModelKit.ellipsoid("quiver_fletch", Vector3(0.02, 0.03, 0.008), 6, 4),
				ModelKit.paint(FEATHER if i != 1 else WHITE), Vector3(-0.03 + i * 0.03, 0.2, 0.0))
	ModelKit.part(torso, ModelKit.lathe("mouse_belt", PackedVector2Array([
		Vector2(0.276, 0.03), Vector2(0.282, 0.035), Vector2(0.282, 0.075), Vector2(0.276, 0.08)]), 16, Vector2(1.0, 0.92)),
		ModelKit.paint(GOLD if variant != Variant.HEAVY else BLACK, true))


func _build_arm(torso: Node3D, side: float) -> Node3D:
	var arm := ModelKit.joint(torso, "Arm", Vector3(0.23 * side, 0.3, -0.03))
	var sleeve: Color = [PURPLE, STEEL, ROYAL, GREEN][variant]
	ModelKit.part(arm, ModelKit.tube("mouse_arm", PackedVector3Array([Vector3(0, 0.03, 0), Vector3(0, -0.1, 0), Vector3(0, -0.2, 0)]),
		PackedFloat32Array([0.06, 0.052, 0.045]), 8), ModelKit.paint(sleeve, variant == Variant.HEAVY))
	ModelKit.part(arm, ModelKit.ellipsoid("mouse_paw", Vector3(0.048, 0.054, 0.048), 8, 6), ModelKit.paint(PINK), Vector3(0.0, -0.24, 0.0))
	return arm


func _build_weapon(grip: Node3D) -> void:
	match variant:
		Variant.SCOUT:
			_rest_grip = 1.3
			ModelKit.part(grip, ModelKit.tube("spear_shaft", PackedVector3Array([Vector3(0, 0, 0.3), Vector3(0, 0, -0.55)]),
				PackedFloat32Array([0.018, 0.018]), 6), ModelKit.paint(WOOD))
			ModelKit.part(grip, ModelKit.lathe("spear_tip", PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.045, 0.0), Vector2(0.0, 0.17)]), 8),
				ModelKit.paint(STEEL, true), Vector3(0, 0, -0.55), Vector3(-90, 0, 0))
			ModelKit.part(grip, ModelKit.extrude("spear_pennant", PackedVector2Array([Vector2(0, 0), Vector2(0.16, -0.04), Vector2(0, -0.09)]), 0.01),
				ModelKit.paint(Color(0.85, 0.2, 0.25)), Vector3(0, 0, -0.5), Vector3(0, 90, 0))
		Variant.HEAVY:
			_rest_grip = 1.1
			ModelKit.part(grip, ModelKit.tube("hammer_handle", PackedVector3Array([Vector3(0, 0, 0.14), Vector3(0, 0, -0.5)]),
				PackedFloat32Array([0.026, 0.026]), 6), ModelKit.paint(WOOD))
			ModelKit.part(grip, ModelKit.lathe("hammer_head", PackedVector2Array([
				Vector2(0.0, -0.15), Vector2(0.075, -0.15), Vector2(0.085, -0.12), Vector2(0.085, 0.12), Vector2(0.075, 0.15), Vector2(0.0, 0.15)]), 10),
				ModelKit.paint(STEEL, true), Vector3(0, 0, -0.52))
		Variant.SHOOTER:
			_rest_grip = 0.25
			var wood := ModelKit.paint(WOOD)
			ModelKit.part(grip, ModelKit.tube("xbow_stock", PackedVector3Array([Vector3(0, -0.01, 0.22), Vector3(0, 0, 0.0), Vector3(0, 0, -0.3)]),
				PackedFloat32Array([0.036, 0.03, 0.026]), 6), wood)
			ModelKit.part(grip, ModelKit.ellipsoid("xbow_butt", Vector3(0.032, 0.055, 0.06), 8, 5),
				ModelKit.paint(LEATHER), Vector3(0, -0.015, 0.22))
			ModelKit.part(grip, ModelKit.tube("xbow_prod", PackedVector3Array([
				Vector3(-0.21, 0, -0.2), Vector3(-0.11, 0, -0.28), Vector3(0, 0, -0.31), Vector3(0.11, 0, -0.28), Vector3(0.21, 0, -0.2)]),
				PackedFloat32Array([0.012, 0.017, 0.02, 0.017, 0.012]), 6), ModelKit.paint(STEEL, true))
			var string_points := [Vector3(-0.21, 0.0, -0.2), Vector3(-0.1, 0.01, -0.13), Vector3(0.0, 0.015, -0.06),
				Vector3(0.1, 0.01, -0.13), Vector3(0.21, 0.0, -0.2)]
			for i in 4:
				ModelKit.part(grip, ModelKit.tube("xbow_string_%d" % i, PackedVector3Array([string_points[i], string_points[i + 1]]),
					PackedFloat32Array([0.006, 0.006]), 4), ModelKit.paint(Color(0.92, 0.88, 0.78)))
			ModelKit.part(grip, ModelKit.extrude("xbow_trigger", PackedVector2Array([Vector2(-0.01, 0.0), Vector2(0.01, 0.0),
				Vector2(0.008, -0.06), Vector2(-0.012, -0.055)]), 0.012), ModelKit.paint(BLACK), Vector3(0.0, -0.03, 0.03), Vector3(0, 90, 0))
			_bolt = ModelKit.joint(grip, "Bolt", Vector3(0.0, 0.034, 0.0))
			ModelKit.part(_bolt, ModelKit.tube("xbow_bolt", PackedVector3Array([Vector3(0, 0, 0.0), Vector3(0, 0, -0.3)]),
				PackedFloat32Array([0.014, 0.014]), 5), ModelKit.paint(Color(0.5, 0.32, 0.17)))
			ModelKit.part(_bolt, ModelKit.lathe("xbow_bolt_head", PackedVector2Array([Vector2(0.0, -0.01), Vector2(0.032, 0.0), Vector2(0.0, 0.07)]), 6),
				ModelKit.paint(STEEL, true), Vector3(0, 0, -0.3), Vector3(-90, 0, 0))
			ModelKit.part(_bolt, ModelKit.ellipsoid("xbow_bolt_fletch", Vector3(0.008, 0.03, 0.035), 6, 4),
				ModelKit.paint(FEATHER), Vector3(0, 0.015, 0.0))
		Variant.KING:
			_rest_grip = 1.2
			var gold := ModelKit.paint(GOLD, true)
			ModelKit.part(grip, ModelKit.tube("sceptre_rod", PackedVector3Array([Vector3(0, 0, 0.2), Vector3(0, 0, -0.42)]),
				PackedFloat32Array([0.022, 0.02]), 8), gold)
			ModelKit.part(grip, ModelKit.lathe("sceptre_cup", PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.06, 0.05), Vector2(0.05, 0.07)]), 10),
				gold, Vector3(0, 0, -0.42), Vector3(-90, 0, 0))
			ModelKit.part(grip, ModelKit.ellipsoid("sceptre_ruby", Vector3(0.06, 0.07, 0.06), 10, 7),
				ModelKit.paint(RUBY, true, Color(0.55, 0.0, 0.08)), Vector3(0, 0, -0.52))


func _build_shield(arm: Node3D) -> void:
	ModelKit.part(arm, ModelKit.lathe("mouse_shield", PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.26, 0.0), Vector2(0.275, 0.02), Vector2(0.245, 0.045), Vector2(0.0, 0.055)]), 18),
		ModelKit.paint(Color(0.62, 0.1, 0.16)), Vector3(-0.02, -0.15, -0.07), Vector3(-90, 0, 0))
	ModelKit.part(arm, ModelKit.ellipsoid("mouse_shield_boss", Vector3(0.07, 0.07, 0.05), 10, 6),
		ModelKit.paint(GOLD, true), Vector3(-0.02, -0.15, -0.13))


func _build_head(head: Node3D, role: String) -> void:
	var fur := ModelKit.paint(FUR)
	ModelKit.part(head, ModelKit.ellipsoid("mouse_skull", Vector3(0.18, 0.16, 0.17), 14, 8), fur, Vector3(0, 0.12, 0))
	ModelKit.part(head, ModelKit.ellipsoid("mouse_cheeks", Vector3(0.13, 0.095, 0.1), 12, 7), ModelKit.paint(FUR_LIGHT), Vector3(0, 0.06, -0.1))
	ModelKit.part(head, ModelKit.lathe("mouse_snout", PackedVector2Array([
		Vector2(0.1, 0.0), Vector2(0.086, 0.07), Vector2(0.056, 0.14), Vector2(0.026, 0.18), Vector2(0.0, 0.19)]), 12),
		ModelKit.paint(FUR_LIGHT), Vector3(0, 0.075, -0.1), Vector3(-90, 0, 0))
	ModelKit.part(head, ModelKit.ellipsoid("mouse_nose", Vector3(0.042, 0.036, 0.036), 8, 6), ModelKit.paint(PINK, true), Vector3(0, 0.08, -0.29))
	ModelKit.part(head, ModelKit.extrude("mouse_teeth", PackedVector2Array([
		Vector2(-0.025, -0.035), Vector2(0.025, -0.035), Vector2(0.025, 0.0), Vector2(-0.025, 0.0)]), 0.012),
		ModelKit.paint(WHITE), Vector3(0, 0.035, -0.235))
	for side: float in [-1.0, 1.0]:
		ModelKit.part(head, ModelKit.ellipsoid("mouse_eye", Vector3(0.036, 0.046, 0.03), 8, 6),
			ModelKit.paint(BLACK, true), Vector3(0.08 * side, 0.17, -0.125))
		ModelKit.part(head, ModelKit.ellipsoid("mouse_eye_shine", Vector3(0.012, 0.012, 0.008), 6, 4),
			ModelKit.paint(WHITE, false, Color(0.6, 0.6, 0.6)), Vector3(0.07 * side, 0.19, -0.152))
		for k: float in [-1.0, 1.0]:
			ModelKit.part(head, ModelKit.tube("mouse_whisker_%d_%d" % [side, k], PackedVector3Array([
				Vector3(0.04 * side, 0.075, -0.25), Vector3(0.24 * side, 0.09 + 0.045 * k, -0.2)]),
				PackedFloat32Array([0.006, 0.003]), 4), ModelKit.paint(BLACK))
		var ear := ModelKit.joint(head, "Ear", Vector3(0.13 * side, 0.24, 0.02))
		ear.rotation_degrees = Vector3(0, 0, -28.0 * side)
		ModelKit.part(ear, ModelKit.ellipsoid("mouse_ear", Vector3(0.135, 0.135, 0.03), 14, 7), fur, Vector3(0, 0.1, 0))
		ModelKit.part(ear, ModelKit.ellipsoid("mouse_ear_inner", Vector3(0.09, 0.09, 0.02), 12, 6), ModelKit.paint(PINK), Vector3(0, 0.1, -0.017))
		if role == "main":
			_ears.append(ear)
	match variant:
		Variant.SCOUT:
			var hat := ModelKit.joint(head, "Shako", Vector3(0, 0.255, 0.01))
			hat.rotation_degrees.x = -12.0
			ModelKit.part(hat, ModelKit.lathe("scout_shako", PackedVector2Array([Vector2(0.085, 0.0), Vector2(0.098, 0.13), Vector2(0.0, 0.135)]), 12), ModelKit.paint(PURPLE))
			ModelKit.part(hat, ModelKit.lathe("scout_band", PackedVector2Array([Vector2(0.086, 0.0), Vector2(0.092, 0.0), Vector2(0.094, 0.03), Vector2(0.088, 0.03)]), 12), ModelKit.paint(GOLD, true))
			ModelKit.part(hat, ModelKit.ellipsoid("scout_pompom", Vector3(0.035, 0.035, 0.035), 8, 5), ModelKit.paint(Color(0.9, 0.2, 0.25)), Vector3(0, 0.16, -0.02))
		Variant.SHOOTER:
			var cap := ModelKit.joint(head, "Cap", Vector3(0, 0.25, 0.02))
			cap.rotation_degrees = Vector3(-10, 0, 8)
			ModelKit.part(cap, ModelKit.lathe("shooter_cap", PackedVector2Array([
				Vector2(0.16, 0.0), Vector2(0.17, 0.012), Vector2(0.1, 0.03), Vector2(0.075, 0.1), Vector2(0.0, 0.12)]), 12, Vector2(1.0, 1.3)),
				ModelKit.paint(GREEN))
			ModelKit.part(cap, ModelKit.tube("shooter_feather", PackedVector3Array([
				Vector3(0.06, 0.05, 0.05), Vector3(0.1, 0.15, 0.12), Vector3(0.12, 0.25, 0.22)]),
				PackedFloat32Array([0.02, 0.03, 0.005]), 5), ModelKit.paint(FEATHER))
		Variant.HEAVY:
			ModelKit.part(head, ModelKit.lathe("heavy_helmet", PackedVector2Array([
				Vector2(0.22, 0.0), Vector2(0.23, 0.015), Vector2(0.175, 0.03), Vector2(0.16, 0.1), Vector2(0.09, 0.155), Vector2(0.0, 0.165)]), 16),
				ModelKit.paint(STEEL, true), Vector3(0, 0.2, 0.01))
		Variant.KING:
			var crown := ModelKit.joint(head, "Crown", Vector3(0, 0.25, 0.0))
			var gold := ModelKit.paint(GOLD, true)
			ModelKit.part(crown, ModelKit.lathe("king_crown", PackedVector2Array([
				Vector2(0.11, 0.0), Vector2(0.125, 0.0), Vector2(0.13, 0.07), Vector2(0.115, 0.07)]), 14), gold)
			var spike := ModelKit.lathe("king_spike", PackedVector2Array([Vector2(0.028, 0.0), Vector2(0.0, 0.08)]), 6)
			for i in 6:
				var angle := TAU * i / 6.0
				ModelKit.part(crown, spike, gold, Vector3(cos(angle) * 0.122, 0.065, sin(angle) * 0.122))
			ModelKit.part(crown, ModelKit.ellipsoid("king_crown_ruby", Vector3(0.03, 0.035, 0.02), 8, 5),
				ModelKit.paint(RUBY, true, Color(0.5, 0.0, 0.08)), Vector3(0, 0.035, -0.13))


func _shade_radius() -> float:
	match variant:
		Variant.KING:
			return 1.05
		Variant.HEAVY:
			return 0.8
	return 0.5


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_tick_flash(delta)
	if frozen:
		return
	if _enemy == null:
		_enemy = get_parent() as MouseEnemy
		if _enemy == null:
			return
	_time += delta
	var state := _enemy.state
	var t := _enemy.state_time()
	var speed := _enemy.planar_speed()
	var stride := clampf(speed / 5.0, 0.0, 1.3)
	var local_velocity := Basis(Vector3.UP, global_rotation.y).inverse() * IsoMath.flat(_enemy.velocity)
	if local_velocity.length() > 0.3:
		_leg_axis = _leg_axis.lerp(local_velocity.normalized().cross(Vector3.UP).normalized(), blend(10.0, delta)).normalized()
	var shooter := variant == Variant.SHOOTER

	var body_y := 0.0
	var hips := Vector3.ZERO
	var torso := Vector3.ZERO
	var head := Vector3.ZERO
	var arm_l := Vector3(-0.25, -1.0, -0.1)
	var arm_r := Vector3(0.25, -1.0, -0.2)
	var grip := _rest_grip
	var swing_l := 0.0
	var swing_r := 0.0
	var leg_axis := Vector3.RIGHT
	var ears := 0.0
	var tail_lift := -0.25
	var tail_wave := sin(_time * 3.0) * 0.25
	var limb_speed := 16.0
	var spin := 0.0
	var loaded := true

	match state:
		MouseEnemy.State.CHASE:
			leg_axis = _leg_axis
			if speed > 0.3:
				_phase += delta * speed / 0.42 * PI
				var step := sin(_phase)
				swing_l = step * 0.8 * stride
				swing_r = -swing_l
				body_y = absf(step) * 0.06 * stride
				hips.z = step * 0.08 * stride
				hips.y = step * 0.1 * stride
				torso.x = -0.26 * stride
				torso.y = -step * 0.24 * stride
				head.x = 0.16 * stride + cos(_phase * 2.0) * 0.05 * stride
				head.y = step * 0.2 * stride
				arm_l = Vector3(-0.2, -1.0, step * 0.9 * stride - 0.1)
				arm_r = Vector3(0.2, -1.0, -step * 0.9 * stride - 0.15)
				if shooter:
					arm_r = Vector3(0.22, -1.0, -0.25 - step * 0.2 * stride)
				ears = 0.35 * stride + sin(_phase * 2.0) * 0.15
				tail_wave = sin(_time * 9.0) * 0.35
				tail_lift = -0.1
			else:
				var breath := sin(_time * 2.2)
				body_y = breath * 0.008
				hips.z = sin(_time * 0.9) * 0.06
				torso.x = breath * 0.03
				torso.z = -sin(_time * 0.9) * 0.04
				swing_l = sin(_time * 0.9) * 0.05
				swing_r = -swing_l
				head.y = sin(_time * 0.7) * 0.45
				head.x = sin(_time * 7.0) * 0.03 + 0.05
				arm_l += Vector3(0.0, 0.0, sin(_time * 1.6) * 0.08)
				arm_r += Vector3(0.0, 0.0, sin(_time * 1.6 + 1.0) * 0.08)
				grip += sin(_time * 1.3) * 0.08
				ears = 0.35 if fmod(_time + get_instance_id() % 7, 3.7) < 0.12 else 0.0
		MouseEnemy.State.WINDUP:
			var k := clampf(t / maxf(_enemy.current_windup(), 0.01), 0.0, 1.0)
			torso.x = 0.4 * k
			head.x = -0.2 * k
			body_y = -0.05 * k
			if variant == Variant.SCOUT:
				arm_r = Vector3(0.3, -0.2, 0.9)
				grip = 1.36
			else:
				arm_r = Vector3(0.2, 0.9, 0.35)
				grip = -PI * 0.5
			arm_l = Vector3(-0.5, -0.3, -0.8)
			swing_l = 0.35 * k
			swing_r = -0.25 * k
			ears = -0.4
			tail_lift = -0.9 * k
			tail_wave = sin(_time * 30.0) * 0.12 * k
			limb_speed = 10.0
			match _enemy.attack_pose():
				&"thrust":
					torso.x = 0.55 * k
					torso.y = 0.35 * k
					body_y = -0.08 * k
					swing_l = 0.5 * k
					swing_r = -0.4 * k
				&"sweep":
					torso.y = 1.3 * k
					hips.y = 0.4 * k
					arm_r = Vector3(1.0, -0.15, 0.1)
					grip = 0.0
					body_y = -0.07 * k
				&"leap", &"pounce", &"hop":
					body_y = -0.16 * k
					torso.x = 0.65 * k
					swing_l = 0.8 * k
					swing_r = 0.8 * k
					arm_l = Vector3(-0.5, -0.4, 0.7)
					arm_r = Vector3(0.4, -0.5, 0.7)
				&"slam":
					arm_l = Vector3(-0.25, 1.0, 0.2)
					arm_r = Vector3(0.25, 1.0, 0.2)
					torso.x = 0.6 * k
					body_y = 0.04 * k
					tail_lift = 0.4 * k
				&"smash":
					arm_r = Vector3(0.3, 1.0, 0.25)
					arm_l = Vector3(-0.45, -0.2, 0.6)
					torso.x = 0.5 * k
					torso.y = -0.35 * k
					body_y = -0.06 * k
					tail_lift = 0.3 * k
				&"hammer_leap":
					arm_l = Vector3(-0.25, 1.0, 0.2)
					arm_r = Vector3(0.25, 1.0, 0.2)
					torso.x = 0.55 * k
					body_y = -0.18 * k
					swing_l = 0.8 * k
					swing_r = 0.8 * k
					tail_lift = 0.4 * k
				&"charge":
					arm_l = Vector3(-0.1, -0.05, -1.0)
					torso.x = -0.45 * k
					head.x = 0.3
					swing_l = sin(_time * 18.0) * 0.6
					swing_r = 0.3
				&"aim", &"volley":
					if shooter:
						var raise := smoothstep(0.0, 0.45, k)
						var steady := (1.0 - k) * 0.03
						arm_r = Vector3(0.22, -1.0, -0.25).lerp(Vector3(-0.12, 0.06 + sin(_time * 9.0) * steady, -1.0), raise)
						arm_l = Vector3(-0.25, -1.0, -0.1).lerp(Vector3(0.25, -0.04, -1.0), raise)
						grip = lerpf(_rest_grip, -PI * 0.5, raise)
						torso.y = -0.3 * raise
						torso.x = 0.05
						head.x = -0.08 * raise
						head.z = -0.18 * raise
						head.y = 0.25 * raise
						swing_l = 0.3 * raise
						swing_r = -0.2 * raise
						body_y = -0.03 * raise
					else:
						arm_r = Vector3(0.1, 0.15, -1.0)
						arm_l = Vector3(-0.05, 0.3, 0.6 + 0.3 * k)
						grip = 0.0
						torso.y = -0.35
					tail_lift = -0.4
				&"summon", &"roar":
					arm_l = Vector3(-0.8, 0.6, -0.1)
					arm_r = Vector3(0.8, 0.6, -0.1)
					torso.x = 0.5 * k
					head.x = -0.45 * k
					ears = 0.8
		MouseEnemy.State.STRIKE:
			torso.x = -0.5
			head.x = 0.25
			arm_r = Vector3(0.05, 0.05 if variant == Variant.SCOUT else -0.35, -1.0)
			arm_l = Vector3(-0.4, -0.6, 0.6)
			grip = -PI * 0.5
			swing_l = 0.6
			swing_r = -0.5
			torso.y = -0.3
			ears = 0.6
			limb_speed = 40.0
			match _enemy.attack_pose():
				&"sweep":
					spin = t / 0.3 * TAU
					arm_r = Vector3(1.0, -0.2, -0.1)
					grip = 0.0
					torso.x = 0.1
					torso.y = 0.0
				&"leap", &"pounce":
					torso.x = -0.8
					torso.y = 0.0
					arm_r = Vector3(0.05, -0.2, -1.0)
					arm_l = Vector3(-0.3, -0.2, -0.9)
					swing_l = -0.8
					swing_r = -0.8
					tail_lift = 0.5
				&"hop":
					var chop := smoothstep(0.12, 0.26, t)
					arm_r = Vector3(0.15, 1.0, 0.2).lerp(Vector3(0.05, -0.3, -1.0), chop)
					arm_l = Vector3(-0.6, 0.5, 0.1)
					grip = -PI * 0.5
					torso.x = lerpf(0.3, -0.6, chop)
					torso.y = 0.0
					swing_l = -0.6
					swing_r = 0.4
					tail_lift = 0.6
				&"slam":
					arm_l = Vector3(-0.2, -0.6, -0.8)
					arm_r = Vector3(0.2, -0.6, -0.8)
					torso.x = -0.75
					torso.y = 0.0
					body_y = -0.1
				&"smash":
					arm_r = Vector3(0.15, -0.55, -0.85)
					arm_l = Vector3(-0.4, -0.5, 0.5)
					torso.x = -0.7
					torso.y = 0.25
					body_y = -0.1
				&"hammer_leap":
					torso.y = 0.0
					if t > 0.12 and _enemy.is_on_floor():
						arm_l = Vector3(-0.2, -0.6, -0.8)
						arm_r = Vector3(0.2, -0.6, -0.8)
						torso.x = -0.75
						body_y = -0.1
					else:
						arm_l = Vector3(-0.25, 1.0, 0.2)
						arm_r = Vector3(0.25, 1.0, 0.2)
						torso.x = 0.35
						swing_l = -0.7
						swing_r = -0.7
						tail_lift = 0.6
				&"charge":
					arm_l = Vector3(-0.1, -0.05, -1.0)
					torso.x = -0.55
					torso.y = 0.0
					head.x = 0.35
					_phase += delta * 30.0
					swing_l = sin(_phase) * 0.9
					swing_r = -swing_l
					leg_axis = _leg_axis
				&"aim", &"volley":
					if shooter:
						var since := _enemy.time_since_shot()
						var kick := exp(-since * 14.0) if since < INF else 0.0
						arm_r = Vector3(-0.12, 0.06 + 0.45 * kick, -1.0)
						arm_l = Vector3(0.25, -0.04 + 0.3 * kick, -1.0)
						grip = -PI * 0.5 - 0.35 * kick
						torso.x = 0.05 + 0.2 * kick
						torso.y = -0.3
						head.x = -0.08 + 0.2 * kick
						head.z = -0.18
						head.y = 0.25
						body_y = -0.03 - 0.03 * kick
						swing_l = 0.3
						swing_r = -0.2
						var single := _enemy.attack_pose() == &"aim"
						if single and since > 0.14:
							var cock := sin(clampf((since - 0.14) / 0.3, 0.0, 1.0) * PI)
							arm_l = arm_l.lerp(Vector3(0.3, -0.35, -0.45), cock)
							arm_r.y -= 0.15 * cock
							grip += 0.25 * cock
						loaded = since > (0.4 if single else 0.12)
					else:
						arm_r = Vector3(0.1, 0.18, -1.0)
						arm_l = Vector3(-0.15, 0.0, -0.4)
						grip = 0.0
						torso.y = -0.35
					torso.x = maxf(torso.x, -0.1)
					limb_speed = 50.0
				&"summon", &"roar":
					arm_l = Vector3(-0.9, 0.9, 0.0)
					arm_r = Vector3(0.9, 0.9, 0.0)
					head.x = -0.6
					torso.x = 0.3
					torso.y = 0.0
					ears = 1.0
					tail_wave = sin(_time * 30.0) * 0.4
		MouseEnemy.State.EVADE:
			torso.x = 0.55
			head.x = -0.2
			body_y = sin(clampf(t / 0.3, 0.0, 1.0) * PI) * 0.25
			swing_l = 0.9
			swing_r = 0.7
			arm_l = Vector3(-0.7, 0.2, 0.3)
			arm_r = Vector3(0.7, 0.2, 0.3)
			ears = 0.7
			limb_speed = 30.0
		MouseEnemy.State.STAGGER:
			var wobble := sin(t * 28.0) * 0.3 * maxf(0.0, 1.0 - t * 2.5)
			var snap := maxf(0.0, 1.0 - t * 6.0)
			torso.z = wobble
			torso.x = 0.35 * snap
			head.z = -wobble * 1.5
			head.x = 0.5 * snap
			arm_l = Vector3(-0.9, -0.2 + sin(t * 20.0) * 0.4, 0.2)
			arm_r = Vector3(0.9, -0.2 - sin(t * 20.0) * 0.4, 0.2)
			swing_l = -0.3 * snap
			swing_r = 0.2 * snap
			ears = -0.5
			limb_speed = 30.0
		MouseEnemy.State.AIRBORNE:
			arm_l = Vector3(-0.8, 0.4 + sin(_time * 21.0) * 0.4, 0.2)
			arm_r = Vector3(0.8, 0.4 - sin(_time * 21.0) * 0.4, 0.2)
			swing_l = sin(_time * 18.0) * 0.7
			swing_r = -swing_l
			head.x = -0.3
			ears = 1.0
			tail_lift = 0.5
			tail_wave = sin(_time * 20.0) * 0.6
			limb_speed = 30.0
		MouseEnemy.State.KNOCKED_DOWN, MouseEnemy.State.RIDDEN, MouseEnemy.State.DEAD:
			var kick := sin(_time * 22.0) * 0.45 if state != MouseEnemy.State.DEAD else 0.0
			arm_l = Vector3(-0.55, 0.8, -0.2)
			arm_r = Vector3(0.55, 0.8, -0.2)
			swing_l = -0.9 + kick
			swing_r = -0.9 - kick
			head.x = -0.4
			ears = 0.7
			tail_lift = 0.2
			tail_wave = sin(_time * 16.0) * 0.5 if state != MouseEnemy.State.DEAD else 0.0
			limb_speed = 20.0

	var b := blend(16.0, delta)
	_root.position.y = lerpf(_root.position.y, body_y, b)
	_hips.rotation = _hips.rotation.lerp(hips, b)
	_torso.rotation = _torso.rotation.lerp(torso, b)
	if spin != 0.0:
		_torso.rotation.y = torso.y + spin
	_head.rotation = _head.rotation.lerp(head, b)
	aim_limb(_arm_l, arm_l, blend(limb_speed, delta))
	aim_limb(_arm_r, arm_r, blend(limb_speed, delta))
	_grip.rotation.x = lerpf(_grip.rotation.x, grip, blend(limb_speed, delta))
	_leg_l.basis = _leg_l.basis.slerp(Basis(leg_axis, swing_l), b)
	_leg_r.basis = _leg_r.basis.slerp(Basis(leg_axis, swing_r), b)
	for ear in _ears:
		ear.rotation.x = lerpf(ear.rotation.x, ears, b)
	for i in _tail.size():
		var joint := _tail[i]
		joint.rotation.x = lerpf(joint.rotation.x, tail_lift * (1.0 if i == 0 else 0.35), b)
		joint.rotation.y = sin(_time * 6.0 - i * 0.9) * 0.08 + tail_wave * (0.4 + i * 0.25)
	if _bolt:
		_bolt.position.y = 0.034 if loaded else -0.002
		_bolt.scale = Vector3.ONE if loaded else Vector3.ONE * 0.5

