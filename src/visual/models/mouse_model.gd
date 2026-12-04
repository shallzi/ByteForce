@tool
class_name MouseModel
extends RigModel
## Soldiers of the Mouse King, built in code like the Nutcracker.
##   SCOUT  purple vest, little shako, a spear
##   HEAVY  steel breastplate and kettle helmet, shield and war hammer
##   KING   three crowned heads, royal robe with ermine, ruby sceptre
## All share one skeleton and one set of moves: scurrying with a waving
## tail, rearing back to wind up, a lunging strike, a dizzy stagger, and the
## belly-down sled pose with flailing paws when knocked over or ridden.

enum Variant { SCOUT, HEAVY, KING }

const FUR := Color(0.45, 0.4, 0.45)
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
const TAIL_SEGMENTS := 5

@export var variant := Variant.SCOUT:
	set(value):
		variant = value
		if is_inside_tree():
			_rebuild()

var _root: Node3D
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

var _enemy: MouseEnemy
var _phase := 0.0
var _time := 0.0
var frozen := false


func _rebuild() -> void:
	if _root:
		_root.free()
	_ears.clear()
	_tail.clear()
	_meshes.clear()
	_build()
	_merge_parts()
	_collect_meshes()


func _cache_key() -> String:
	return "mouse_%d" % variant


func _build() -> void:
	_time = randf() * 10.0
	_root = ModelKit.joint(self, "Scale")
	_root.scale = Vector3.ONE * [1.0, 1.35, 1.9][variant]
	var hips := ModelKit.joint(_root, "Hips", Vector3(0.0, 0.3, 0.0))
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
	_head.scale = Vector3.ONE * (1.25 if variant != Variant.KING else 1.12)  # Big-eared caricature.
	if variant == Variant.KING:
		for side: float in [-1.0, 1.0]:
			var extra := ModelKit.joint(_torso, "SideHead", Vector3(0.21 * side, 0.34, 0.03))
			extra.rotation_degrees = Vector3(0.0, -38.0 * side, 22.0 * side)
			extra.scale = Vector3.ONE * 0.72
			_build_head(extra, "side")


# --- Parts --------------------------------------------------------------------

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
	ModelKit.part(torso, ModelKit.lathe("mouse_belt", PackedVector2Array([
		Vector2(0.276, 0.03), Vector2(0.282, 0.035), Vector2(0.282, 0.075), Vector2(0.276, 0.08)]), 16, Vector2(1.0, 0.92)),
		ModelKit.paint(GOLD if variant != Variant.HEAVY else BLACK, true))


func _build_arm(torso: Node3D, side: float) -> Node3D:
	var arm := ModelKit.joint(torso, "Arm", Vector3(0.23 * side, 0.3, -0.03))
	var sleeve: Color = [PURPLE, STEEL, ROYAL][variant]
	ModelKit.part(arm, ModelKit.tube("mouse_arm", PackedVector3Array([Vector3(0, 0.03, 0), Vector3(0, -0.1, 0), Vector3(0, -0.2, 0)]),
		PackedFloat32Array([0.06, 0.052, 0.045]), 8), ModelKit.paint(sleeve, variant == Variant.HEAVY))
	ModelKit.part(arm, ModelKit.ellipsoid("mouse_paw", Vector3(0.048, 0.054, 0.048), 8, 6), ModelKit.paint(PINK), Vector3(0.0, -0.24, 0.0))
	return arm


## Built pointing along -Z from the paw; rests pointing up.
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


# --- Animation ----------------------------------------------------------------

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_tick_flash(delta)
	# Frozen in a block of ice: the pose stays exactly as it was.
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

	var body_y := 0.0
	var torso := Vector3.ZERO
	var head := Vector3.ZERO
	var arm_l := Vector3(-0.25, -1.0, -0.1)
	var arm_r := Vector3(0.25, -1.0, -0.2)
	var grip := _rest_grip
	var swing_l := 0.0
	var swing_r := 0.0
	var ears := 0.0
	var tail_lift := -0.25
	var tail_wave := sin(_time * 3.0) * 0.25
	var limb_speed := 16.0

	match state:
		MouseEnemy.State.CHASE:
			if speed > 0.3:
				_phase += delta * speed / 0.42 * PI
				swing_l = sin(_phase) * 0.75 * stride
				swing_r = -swing_l
				body_y = absf(sin(_phase)) * 0.05 * stride
				torso.x = -0.28 * stride
				head.x = 0.18 * stride + sin(_phase * 2.0) * 0.05
				arm_l = Vector3(-0.2, -1.0, sin(_phase) * 0.7 * stride - 0.2)
				arm_r = Vector3(0.2, -1.0, -sin(_phase) * 0.5 * stride - 0.3)
				ears = 0.35 * stride
				tail_wave = sin(_time * 9.0) * 0.35
				tail_lift = -0.1
			else:
				head.y = sin(_time * 0.9) * 0.25  # Looking around, sniffing.
				head.x = sin(_time * 7.0) * 0.03
		MouseEnemy.State.WINDUP:
			var k := clampf(t / maxf(_enemy.windup_time, 0.01), 0.0, 1.0)
			torso.x = 0.4 * k
			head.x = -0.2 * k
			if variant == Variant.SCOUT:
				arm_r = Vector3(0.3, -0.2, 0.9)  # Spear cocked back, point forward.
				grip = 1.36
			else:
				arm_r = Vector3(0.2, 0.9, 0.35)  # Hammer / sceptre raised overhead.
				grip = -PI * 0.5
			arm_l = Vector3(-0.5, -0.3, -0.8)
			ears = -0.4
			tail_lift = -0.9 * k
			tail_wave = sin(_time * 30.0) * 0.12 * k  # Trembling with rage.
			limb_speed = 10.0
		MouseEnemy.State.STRIKE:
			torso.x = -0.5
			head.x = 0.25
			arm_r = Vector3(0.05, 0.05 if variant == Variant.SCOUT else -0.35, -1.0)
			arm_l = Vector3(-0.4, -0.6, 0.6)
			grip = -PI * 0.5
			swing_l = 0.6
			swing_r = -0.5
			ears = 0.6
			limb_speed = 40.0
		MouseEnemy.State.STAGGER:
			var wobble := sin(t * 28.0) * 0.3 * maxf(0.0, 1.0 - t * 2.5)
			torso.z = wobble
			head.z = -wobble * 1.5
			arm_l = Vector3(-0.9, -0.2, 0.2)
			arm_r = Vector3(0.9, -0.2, 0.2)
			ears = -0.5
			limb_speed = 30.0
		MouseEnemy.State.KNOCKED_DOWN, MouseEnemy.State.RIDDEN, MouseEnemy.State.DEAD:
			# Lying belly down (MouseEnemy tips the whole model): paws reach
			# ahead like a sled, legs trail and kick, the tail whips.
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
	_torso.rotation = _torso.rotation.lerp(torso, b)
	_head.rotation = _head.rotation.lerp(head, b)
	aim_limb(_arm_l, arm_l, blend(limb_speed, delta))
	aim_limb(_arm_r, arm_r, blend(limb_speed, delta))
	_grip.rotation.x = lerpf(_grip.rotation.x, grip, blend(limb_speed, delta))
	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, swing_l, b)
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, swing_r, b)
	for ear in _ears:
		ear.rotation.x = lerpf(ear.rotation.x, ears, b)
	for i in _tail.size():
		var joint := _tail[i]
		joint.rotation.x = lerpf(joint.rotation.x, tail_lift * (1.0 if i == 0 else 0.35), b)
		joint.rotation.y = sin(_time * 6.0 - i * 0.9) * 0.08 + tail_wave * (0.4 + i * 0.25)
