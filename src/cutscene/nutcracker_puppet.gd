class_name NutcrackerPuppet
extends NutcrackerModel

var toy := false
var gesture := &"none"
var talking := false
var move_speed := 0.0
var look := Vector2.ZERO

var _awaken_time := -1.0
var _gesture_time := 0.0
var _shown_gesture := &"none"
var _talk_phase := 0.0


func _cache_key() -> String:
	return "res://src/visual/models/nutcracker_model.gd"


func awaken() -> void:
	toy = false
	_awaken_time = 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	_tick_flash(delta)
	if gesture != _shown_gesture:
		_shown_gesture = gesture
		_gesture_time = 0.0
	_gesture_time += delta

	var body_pos := Vector3.ZERO
	var body_basis := Basis.IDENTITY
	var torso_rot := Vector3.ZERO
	var head_rot := Vector3(look.y, look.x, 0.0)
	var arm_l := Vector3(-0.12, -1.0, 0.04)
	var arm_r := Vector3(0.12, -1.0, -0.05)
	var grip := REST_GRIP
	var swing_l := 0.0
	var swing_r := 0.0
	var jaw := 0.0
	var arm_speed := 10.0
	var torso_scale := 1.0 + sin(_time * 2.2) * 0.012
	var eyes_closed := false

	if toy:
		arm_l = Vector3(-0.04, -1.0, 0.0)
		arm_r = Vector3(0.04, -1.0, 0.0)
		torso_scale = 1.0
		head_rot = Vector3.ZERO
		eyes_closed = true
	elif move_speed > 0.3:
		var stride := clampf(move_speed / 5.0, 0.0, 1.25)
		_phase += delta * move_speed / 0.95 * PI
		swing_l = sin(_phase) * 0.6 * stride
		swing_r = -swing_l
		body_pos.y = absf(sin(_phase)) * 0.06 * stride
		body_basis = Basis(Vector3.RIGHT, -0.12 * stride)
		var arm_swing := sin(_phase) * 0.55 * stride
		arm_l = Vector3(-0.15, -1.0, arm_swing)
		arm_r = Vector3(0.15, -1.0, -arm_swing)
	else:
		arm_l += Vector3(0.0, 0.0, sin(_time * 1.6) * 0.04)

	match gesture:
		&"raise":
			arm_r = Vector3(0.08, 1.0, -0.2)
			grip = EXTENDED_GRIP
			arm_l = Vector3(-0.75, -0.55, 0.25)
			head_rot.x -= 0.18
			body_basis = body_basis * Basis(Vector3.RIGHT, 0.06)
			arm_speed = 9.0
		&"ready":
			arm_r = Vector3(0.4, -0.2, -0.9)
			grip = -1.15
			arm_l = Vector3(-0.7, -0.45, 0.35)
			swing_l = 0.28
			swing_r = -0.22
			body_pos.y -= 0.04 + sin(_time * 3.0) * 0.01
			arm_speed = 12.0
		&"point":
			arm_r = Vector3(0.12, 0.12, -1.0)
			grip = EXTENDED_GRIP
		&"salute":
			arm_r = Vector3(0.1, 0.55, -0.85)
			grip = -1.9
		&"fist":
			arm_l = Vector3(-0.25, 0.95, -0.25)
		&"surprised":
			var k := clampf(_gesture_time / 0.25, 0.0, 1.0)
			arm_l = Vector3(-0.9, -0.35, -0.35)
			arm_r = Vector3(0.9, -0.35, -0.35)
			head_rot.x -= 0.22 * k
			body_pos.y += sin(clampf(_gesture_time / 0.35, 0.0, 1.0) * PI) * 0.12
			arm_speed = 22.0

	if _awaken_time >= 0.0:
		_awaken_time += delta
		var t := _awaken_time
		if t < 0.6:
			jaw = 0.5 if fmod(t, 0.3) < 0.14 else 0.0
		var shiver := sin(t * 34.0) * 0.07 * clampf(1.0 - absf(t - 0.9) / 0.5, 0.0, 1.0)
		body_basis = body_basis * Basis(Vector3.BACK, shiver)
		if t > 0.5 and t < 1.2:
			arm_l = Vector3(-0.55, -0.7, 0.1)
			arm_r = Vector3(0.55, -0.7, 0.1)
		if t > 1.2 and t < 2.6:
			head_rot.y += sin((t - 1.2) / 1.4 * TAU) * 0.6
		torso_scale = 1.0 + sin(_time * 2.2) * 0.012 * clampf(t, 0.0, 1.0)
		if t > 2.8:
			_awaken_time = -1.0

	if talking:
		_talk_phase += delta
		var level := _voice_level()
		jaw = maxf(jaw, level * 0.55)
		head_rot.x += sin(_talk_phase * 7.0) * 0.035 * level
		torso_rot.y += sin(_talk_phase * 2.3) * 0.06

	var b := blend(14.0, delta)
	_body.position = _body.position.lerp(body_pos, b)
	_body.quaternion = _body.quaternion.slerp(body_basis.get_rotation_quaternion(), blend(18.0, delta))
	_torso.rotation = _torso.rotation.lerp(torso_rot, b)
	_torso.scale.y = torso_scale
	_head.rotation = _head.rotation.lerp(head_rot, blend(8.0, delta))
	aim_limb(_arm_l, arm_l, blend(arm_speed, delta))
	aim_limb(_arm_r, arm_r, blend(arm_speed, delta))
	_grip.rotation.x = lerpf(_grip.rotation.x, grip, blend(arm_speed, delta))
	_leg_l.basis = _leg_l.basis.slerp(Basis(Vector3.RIGHT, swing_l), b)
	_leg_r.basis = _leg_r.basis.slerp(Basis(Vector3.RIGHT, swing_r), b)
	_jaw.rotation.x = lerpf(_jaw.rotation.x, jaw, blend(30.0, delta))
	var alive := 0.0 if toy else 1.0
	_plume.rotation.x = (sin(_time * 3.1) * 0.05 + 0.04) * alive
	_plume.rotation.z = sin(_time * 2.3) * 0.06 * alive
	if eyes_closed:
		for eye in _eyes:
			eye.scale.y = 0.12
	else:
		_blink(delta, false)


func _voice_level() -> float:
	if Audio.is_voice_playing() and Settings.voice_enabled:
		return Audio.voice_level()
	return clampf(0.55 + sin(_talk_phase * 13.0) * 0.35 + sin(_talk_phase * 5.3) * 0.2, 0.0, 1.0)

