class_name CinematicCamera
extends Camera3D

enum Mode { HOLD, MOVE, ORBIT, TO_ISO }

var handheld := 0.035

var _mode := Mode.HOLD
var _elapsed := 0.0
var _duration := 1.0
var _from_pos := Vector3.ZERO
var _to_pos := Vector3.ZERO
var _from_look := Vector3.ZERO
var _to_look := Vector3.FORWARD
var _from_fov := 50.0
var _to_fov := 50.0
var _ease_in := true
var _orbit := {}
var _iso := {}
var _look := Vector3.FORWARD
var _time := 0.0
var _shake := 0.0


func _ready() -> void:
	projection = PROJECTION_PERSPECTIVE
	near = 0.1
	far = 400.0


func hold(pos: Vector3, look_at_point: Vector3, field_of_view := 50.0) -> void:
	move(pos, look_at_point, pos, look_at_point, 1.0, field_of_view, field_of_view)


func move(from_pos: Vector3, from_look: Vector3, to_pos: Vector3, to_look: Vector3, duration: float,
		from_fov := 50.0, to_fov := -1.0, ease_in := true) -> void:
	_mode = Mode.MOVE
	_elapsed = 0.0
	_duration = maxf(duration, 0.01)
	_from_pos = from_pos
	_to_pos = to_pos
	_from_look = from_look
	_to_look = to_look
	_from_fov = from_fov
	_to_fov = from_fov if to_fov < 0.0 else to_fov
	_ease_in = ease_in
	_apply(0.0)


func orbit(center: Vector3, radius: float, from_angle: float, to_angle: float, from_height: float,
		to_height: float, look_height: float, duration: float, field_of_view := 50.0) -> void:
	_mode = Mode.ORBIT
	_elapsed = 0.0
	_duration = maxf(duration, 0.01)
	_from_fov = field_of_view
	_to_fov = field_of_view
	_orbit = {"center": center, "radius": radius, "from": deg_to_rad(from_angle), "to": deg_to_rad(to_angle),
		"from_h": from_height, "to_h": to_height, "look_h": look_height}
	_apply(0.0)


func to_iso(iso_basis: Basis, focus: Vector3, ortho_size: float, duration: float, end_fov := 12.0) -> void:
	var look_dir := -global_basis.z
	var look_point := global_position + look_dir * maxf(global_position.distance_to(focus), 2.0)
	_mode = Mode.TO_ISO
	_elapsed = 0.0
	_duration = maxf(duration, 0.01)
	var start_distance := global_position.distance_to(look_point)
	_iso = {
		"from_pos": global_position, "from_look": look_point, "focus": focus,
		"from_dir": (global_position - look_point).normalized(), "to_dir": iso_basis.z.normalized(),
		"from_height": 2.0 * start_distance * tan(deg_to_rad(fov) * 0.5), "to_height": ortho_size,
		"from_fov": fov, "to_fov": end_fov,
	}


func shake(strength: float) -> void:
	_shake = maxf(_shake, strength)


func progress() -> float:
	return clampf(_elapsed / _duration, 0.0, 1.0)


func _process(delta: float) -> void:
	_time += delta
	_elapsed += delta
	_shake = maxf(_shake - delta * 2.5, 0.0)
	_apply(progress())


func _apply(t: float) -> void:
	var pos := global_position
	match _mode:
		Mode.HOLD, Mode.MOVE:
			var k := _smooth(t) if _ease_in else _ease_out(t)
			pos = _from_pos.lerp(_to_pos, k)
			_look = _from_look.lerp(_to_look, k)
			fov = lerpf(_from_fov, _to_fov, k)
		Mode.ORBIT:
			var k := _smooth(t)
			var angle := lerpf(_orbit["from"], _orbit["to"], k)
			var center: Vector3 = _orbit["center"]
			pos = center + Vector3(sin(angle), 0.0, cos(angle)) * float(_orbit["radius"])
			pos.y = center.y + lerpf(_orbit["from_h"], _orbit["to_h"], k)
			_look = center + Vector3.UP * float(_orbit["look_h"])
			fov = _from_fov
		Mode.TO_ISO:
			var k := _smooth(t)
			var lens := pow(t, 2.2)
			fov = exp(lerpf(log(float(_iso["from_fov"])), log(float(_iso["to_fov"])), lens))
			var height := lerpf(_iso["from_height"], _iso["to_height"], k)
			var distance := height * 0.5 / tan(deg_to_rad(fov) * 0.5)
			var direction: Vector3 = (_iso["from_dir"] as Vector3).slerp(_iso["to_dir"], k)
			_look = (_iso["from_look"] as Vector3).lerp(_iso["focus"], k)
			pos = _look + direction.normalized() * distance
			near = maxf(0.1, distance - 45.0)
			far = distance + 120.0
	if _mode != Mode.TO_ISO:
		near = 0.1
		far = 400.0
	global_position = pos
	if pos.distance_squared_to(_look) > 0.0001:
		look_at(_look, Vector3.UP)
	var sway := handheld * (1.0 if _mode != Mode.TO_ISO else 1.0 - t)
	var offset := Vector3(sin(_time * 0.71) + sin(_time * 1.37) * 0.4, sin(_time * 0.53 + 1.0) * 0.8, 0.0) * sway
	offset += Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _shake * _shake * 0.25
	global_position += global_basis * offset


static func _smooth(t: float) -> float:
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


static func _ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)

