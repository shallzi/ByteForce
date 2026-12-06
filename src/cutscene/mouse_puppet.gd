class_name MousePuppet
extends MouseModel

var gesture := &"none"
var talking := false
var talk_head := 0
var move_speed := 0.0

var _side_heads: Array[Node3D] = []
var _side_rest: Array[Vector3] = []
var _gesture_time := 0.0
var _shown_gesture := &"none"
var _talk_phase := 0.0


func _build() -> void:
	super._build()
	_side_heads.clear()
	_side_rest.clear()
	for child in _torso.get_children():
		if child is Node3D and not child is MeshInstance3D and child != _head and child != _arm_l and child != _arm_r:
			_side_heads.append(child)
			_side_rest.append(child.rotation)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_tick_flash(delta)
	_time += delta
	if gesture != _shown_gesture:
		_shown_gesture = gesture
		_gesture_time = 0.0
	_gesture_time += delta

	var body_y := 0.0
	var torso := Vector3.ZERO
	var head := Vector3(sin(_time * 0.9) * 0.05, sin(_time * 0.6) * 0.12, 0.0)
	var arm_l := Vector3(-0.25, -1.0, -0.1)
	var arm_r := Vector3(0.25, -1.0, -0.2)
	var grip := _rest_grip
	var swing_l := 0.0
	var swing_r := 0.0
	var ears := sin(_time * 4.0) * 0.05
	var tail_lift := -0.25
	var tail_wave := sin(_time * 3.0) * 0.25
	var limb_speed := 12.0
	var t := _gesture_time

	if move_speed > 0.3:
		var stride := clampf(move_speed / 5.0, 0.0, 1.3)
		_phase += delta * move_speed / 0.42 * PI
		swing_l = sin(_phase) * 0.75 * stride
		swing_r = -swing_l
		body_y = absf(sin(_phase)) * 0.05 * stride
		torso.x = -0.28 * stride
		head = Vector3(0.18 * stride + sin(_phase * 2.0) * 0.05, 0.0, 0.0)
		arm_l = Vector3(-0.2, -1.0, sin(_phase) * 0.7 * stride - 0.2)
		arm_r = Vector3(0.2, -1.0, -sin(_phase) * 0.5 * stride - 0.3)
		ears = 0.35 * stride
		tail_wave = sin(_time * 9.0) * 0.35
		tail_lift = -0.1
		limb_speed = 16.0

	match gesture:
		&"cheer":
			body_y += absf(sin(t * 8.5)) * 0.14
			arm_l = Vector3(-0.5, 0.85, sin(t * 11.0) * 0.3)
			arm_r = Vector3(0.45, 0.9, -0.1)
			grip = -PI * 0.5
			head.x = -0.25
			ears = 0.5
			tail_wave = sin(_time * 14.0) * 0.5
			limb_speed = 18.0
		&"bow":
			torso.x = 0.6
			head.x = 0.3
			arm_l = Vector3(-0.2, -0.9, -0.5)
			arm_r = Vector3(0.2, -0.9, -0.5)
			ears = -0.3
			limb_speed = 6.0
		&"menace":
			torso.x = 0.12
			torso.z = sin(_time * 1.3) * 0.1
			head.x = -0.08
			arm_l = Vector3(-0.55, -0.35, -0.75)
			ears = -0.35
			tail_lift = -0.6
			tail_wave = sin(_time * 5.0) * 0.4
		&"laugh":
			torso.x = -0.28 + sin(t * 24.0) * 0.06
			head.x = -0.35 + sin(t * 24.0) * 0.08
			arm_l = Vector3(-0.35, -0.6, -0.55)
			ears = 0.4
		&"point":
			arm_r = Vector3(0.12, 0.25, -1.0)
			grip = -PI * 0.5
			torso.x = -0.1
			arm_l = Vector3(-0.6, -0.5, 0.2)
			limb_speed = 16.0
		&"raise":
			arm_r = Vector3(0.18, 1.0, -0.12)
			grip = -PI * 0.5
			torso.x = -0.15
			head.x = -0.2
			arm_l = Vector3(-0.7, -0.2, -0.3)
			limb_speed = 10.0
		&"charge":
			arm_r = Vector3(0.3, -0.2, -0.9) if variant == Variant.SCOUT else Vector3(0.2, 0.9, 0.35)
			grip = 1.36 if variant == Variant.SCOUT else -PI * 0.5
			ears = 0.6

	var nods := [0.0, 0.0]
	if talking:
		_talk_phase += delta
		var level := _voice_level()
		var nod := sin(_talk_phase * 9.0) * 0.12 * level
		ears += level * 0.2
		match talk_head:
			-1:
				nods[0] = nod + 0.08
			1:
				nods[1] = nod + 0.08
			_:
				head.x += nod
				torso.y += sin(_talk_phase * 2.0) * 0.08

	var b := blend(14.0, delta)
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
	for i in _side_heads.size():
		var rest := _side_rest[i]
		var side := 0 if _side_heads[i].position.x < 0.0 else 1
		var target := rest + Vector3(nods[side] - 0.05 + sin(_time * 1.1 + i) * 0.05, sin(_time * 0.7 + i * 2.0) * 0.1, 0.0)
		_side_heads[i].rotation = _side_heads[i].rotation.lerp(target, b)


func _voice_level() -> float:
	if Audio.is_voice_playing() and Settings.voice_enabled:
		return Audio.voice_level()
	return clampf(0.55 + sin(_talk_phase * 14.0) * 0.35 + sin(_talk_phase * 6.1) * 0.2, 0.0, 1.0)

