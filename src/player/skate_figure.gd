class_name SkateFigure
extends Node3D
## The figure-skating trick: the Nutcracker leaves a frosty line behind him,
## and when it crosses itself the loop it closes freezes every mouse inside.
## Circling a group at full speed is a real skating move: risky, readable,
## and very different from hacking at them with the saber.

## Slower than this the line fades out instead of growing.
const MIN_SPEED := 4.5
const POINT_SPACING := 0.4
## The line is only this many seconds long, so a loop has to be skated briskly.
const MAX_AGE := 2.4
const MIN_AREA := 3.0
const FREEZE_TIME := 3.5
const COOLDOWN := 1.2
const WIDTH := 0.16
const SHADER: Shader = preload("res://src/visual/shaders/frost_trail.gdshader")

## (position, time) of every point of the line, oldest first.
var _points: Array[Vector3] = []
var _times: Array[float] = []
var _clock := 0.0
var _cooldown_left := 0.0
var _player: Player
var _mesh := ImmediateMesh.new()
var _line := MeshInstance3D.new()
var _material := ShaderMaterial.new()


func _ready() -> void:
	_player = get_parent() as Player
	top_level = true
	global_transform = Transform3D.IDENTITY
	_material.shader = SHADER
	_line.mesh = _mesh
	_line.material_override = _material
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)


func _physics_process(delta: float) -> void:
	_clock += delta
	_cooldown_left -= delta
	while not _times.is_empty() and _clock - _times[0] > MAX_AGE:
		_points.pop_front()
		_times.pop_front()
	if _player == null or not _is_skating():
		if not _points.is_empty() and _clock - _times[-1] > 0.25:
			_points.clear()
			_times.clear()
	else:
		var here := _player.global_position + Vector3.UP * 0.06
		if _points.is_empty() or IsoMath.flat(here - _points[-1]).length() >= POINT_SPACING:
			_add_point(here)
	_draw()


func _is_skating() -> bool:
	return _player.is_alive() and _player.state != Player.State.RIDE \
		and _player.state != Player.State.HURT and _player.planar_speed() >= MIN_SPEED


func _add_point(point: Vector3) -> void:
	_points.append(point)
	_times.append(_clock)
	var count := _points.size()
	if count < 5 or _cooldown_left > 0.0:
		return
	var a := _flat(_points[count - 2])
	var b := _flat(_points[count - 1])
	# Newest segment against older ones, newest first: the smallest loop wins.
	for i in range(count - 4, -1, -1):
		var hit = Geometry2D.segment_intersects_segment(a, b, _flat(_points[i]), _flat(_points[i + 1]))
		if hit == null:
			continue
		var polygon := PackedVector2Array([hit])
		for j in range(i + 1, count - 1):
			polygon.append(_flat(_points[j]))
		if absf(_area(polygon)) >= MIN_AREA:
			_close_loop(polygon, i + 1)
		return


func _close_loop(polygon: PackedVector2Array, first: int) -> void:
	var frozen := 0
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		var mouse := enemy as MouseEnemy
		if mouse and mouse.can_be_hit() and Geometry2D.is_point_in_polygon(_flat(mouse.global_position), polygon):
			mouse.freeze(FREEZE_TIME)
			frozen += 1
	var height := 0.0
	for j in range(first, _points.size()):
		height += _points[j].y
	_flash(polygon, height / maxf(_points.size() - first, 1))
	_cooldown_left = COOLDOWN
	_points.clear()
	_times.clear()
	Events.player_action.emit(&"figure")
	if frozen > 0:
		StyleMeter.register(&"figure_skate", 1.0 + 0.5 * (frozen - 1))
		Fx.callout(_player.global_position + Vector3.UP * 2.6, "CALLOUT_FIGURE", Color(0.7, 0.92, 1.0))
		Fx.shake(0.2)
	else:
		Audio.play(&"freeze", 0.05, -10.0)


## The closed loop lights up on the ice for a moment.
func _flash(polygon: PackedVector2Array, height: float) -> void:
	var center := Vector2.ZERO
	for point in polygon:
		center += point / polygon.size()
	# A fan from the middle: UV.y is 0 there and 1 on the line, so the rim
	# glows brightest. Skated loops are round enough for a fan.
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in polygon.size():
		for point: Vector2 in [center, polygon[i], polygon[(i + 1) % polygon.size()]]:
			mesh.surface_set_uv(Vector2(0.0, 0.0 if point == center else 1.0))
			mesh.surface_add_vertex(Vector3(point.x, height, point.y))
	mesh.surface_end()
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"fill", 1.0)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(instance)
	var tween := instance.create_tween()
	tween.tween_method(func(v: float) -> void: material.set_shader_parameter(&"fade", v), 1.0, 0.0, 0.6) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(instance.queue_free)


func _draw() -> void:
	_mesh.clear_surfaces()
	var count := _points.size()
	if count < 2:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in count:
		var point := _points[i]
		var along := (_points[mini(i + 1, count - 1)] - _points[maxi(i - 1, 0)])
		along.y = 0.0
		var side := Vector3(-along.z, 0.0, along.x).normalized() * WIDTH * 0.5
		var age := clampf((_clock - _times[i]) / MAX_AGE, 0.0, 1.0)
		_mesh.surface_set_uv(Vector2(age, 0.0))
		_mesh.surface_add_vertex(point - side)
		_mesh.surface_set_uv(Vector2(age, 1.0))
		_mesh.surface_add_vertex(point + side)
	_mesh.surface_end()


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


static func _area(polygon: PackedVector2Array) -> float:
	var sum := 0.0
	for i in polygon.size():
		var a := polygon[i]
		var b := polygon[(i + 1) % polygon.size()]
		sum += a.x * b.y - b.x * a.y
	return sum * 0.5
