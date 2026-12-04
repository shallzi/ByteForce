@tool
class_name NutcrackerModel
extends RigModel
## The Nutcracker, turned like a wooden toy: tall busby with a gold band and
## a white plume, square jaw on a hinge (it chomps on every swing), red coat
## with gold buttons, white crossbelts and epaulettes, stiff toy limbs.
##
## Poses come from the Player every frame: running (legs step along the
## real movement, the body keeps facing the cursor), skating strides on ice,
## forehand / backhand slashes and the spinning finisher, overhand snowball
## throws, dash lean with golden afterimages, a hop onto a mouse and a
## snowboard stance, a flip when jumping off, a flinch, and a stiff fall.

const RED := Color(0.78, 0.1, 0.13)
const NAVY := Color(0.13, 0.15, 0.34)
const BLACK := Color(0.07, 0.07, 0.09)
const GOLD := Color(0.96, 0.74, 0.26)
const WHITE := Color(0.97, 0.96, 0.93)
const SKIN := Color(0.99, 0.84, 0.7)
const CHEEK := Color(0.96, 0.48, 0.5)
const STEEL := Color(0.86, 0.91, 0.97)
const MOUTH := Color(0.32, 0.06, 0.08)
const GHOST := Color(1.0, 0.8, 0.35, 0.45)

const REST_GRIP := -0.5
const EXTENDED_GRIP := -PI * 0.5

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
	# A big toy head under a lower hat: the face stays readable from above.
	_head.scale = Vector3.ONE * 1.15
	_hat.scale = Vector3(1.0, 0.8, 1.0)


# --- Parts --------------------------------------------------------------------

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
	# White crossbelts over the chest, following its curve.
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


## Built pointing along -Z from the fist.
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
	for i in 9:  # Cutting edge, base to tip, with a sabre's upward curve.
		var t := i / 8.0
		outline.append(Vector2(t * length, -0.026 * (1.0 - 0.45 * t) + 0.075 * t * t))
	outline.append(Vector2(length + 0.07, 0.092))
	for i in range(8, -1, -1):  # Back of the blade, tip to base.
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
	# The jaw: a hinged beard block that drops open.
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


# --- Animation ----------------------------------------------------------------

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
		_flip_left = 0.42  # Jumping off the mouse: a front flip.
	_last_state = state

	# Pose targets; everything eases toward them below.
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
				# Skating: long side pushes, leaning forward, arms out.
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
				swing_l = sin(_phase) * 0.6 * stride
				swing_r = -swing_l
				body_pos.y = absf(sin(_phase)) * 0.06 * stride
				body_basis = Basis(_leg_axis, -0.12 * stride)
				var arm_swing := sin(_phase) * 0.55 * stride
				arm_l = Vector3(-0.15, -1.0, arm_swing)
				arm_r = Vector3(0.15, -1.0, -arm_swing)
				head_rot.x = sin(_phase * 2.0) * 0.04 * stride
			else:
				arm_l += Vector3(0.0, 0.0, sin(_time * 1.6) * 0.04)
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
			# Snowboard stance on the mouse, after a hop onto it.
			body_pos.y = -0.12
			swing_l = 0.4
			swing_r = -0.4
			arm_l = Vector3(-1.0, -0.35, -0.1)
			arm_r = Vector3(1.0, -0.35, 0.1)
			torso_rot.y = 0.5
			if state_time < 0.3:
				body_pos.y += sin(state_time / 0.3 * PI) * 0.55
		Player.State.HURT:
			torso_rot.x = 0.35
			head_rot.x = 0.3
			arm_l = Vector3(-0.8, -0.5, 0.35)
			arm_r = Vector3(0.8, -0.5, 0.35)
			jaw = 0.5
			arm_speed = 25.0
		Player.State.DEAD:
			arm_l = Vector3(-0.05, -1.0, 0.0)
			arm_r = Vector3(0.05, -1.0, 0.0)
			jaw = 0.6

	# Attacks override the arms whatever the legs are doing.
	if _saber.is_swinging:
		var progress := _saber.swing_progress()
		var step := _saber.swing_step()
		arm_speed = 45.0
		grip = EXTENDED_GRIP
		jaw = 0.45 if progress < 0.35 else 0.0  # Chomp!
		if step < 2:
			var sweep := 1.0 if step == 0 else -1.0
			var start := -1.5 * sweep
			var finish := 1.3 * sweep
			var angle := start - 0.25 * sweep * clampf(progress / 0.12, 0.0, 1.0)
			if progress > 0.12:
				angle = lerpf(start, finish, _ease_out(clampf((progress - 0.12) / 0.33, 0.0, 1.0)))
			arm_r = Vector3(-sin(angle), 0.12, -cos(angle))
			torso_rot.y = angle * 0.35
			body_basis = body_basis * Basis(Vector3.RIGHT, -0.1)
		else:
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

	# Apply, easing toward the targets.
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

	# Secondary motion: the tall hat lags behind accelerations, the plume more.
	_hat_tilt = lerpf(_hat_tilt, clampf(-local_accel.z * 0.006, -0.22, 0.22), blend(8.0, delta))
	_hat.rotation.x = _hat_tilt
	_plume.rotation.x = _hat_tilt * 1.8 + sin(_time * 3.1) * 0.05 + speed * 0.025
	_plume.rotation.z = sin(_time * 2.3) * 0.06

	_blink(delta, state == Player.State.DEAD)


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
