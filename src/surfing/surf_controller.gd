class_name SurfController
extends Node
## Enemy surfing: hop onto a knocked-down mouse and ride it like a snowboard.
##
## Riding speed only drains through surface friction (scaled down: a mouse on
## its belly is slicker than boots), so a ride across ice lasts long while
## snow and drifts brake it hard. Steering turns the heading but never adds
## speed. Bowling over other mice on the way is the big style payoff; the
## ride ends with a dismount slash (attack) or a simple jump off.

@export var mount_radius := 2.2
## Speed right after hopping on: even a resting mouse gives a short ride.
@export var mount_speed := 12.0
@export var turn_rate_degrees := 200.0
@export var friction_scale := 0.35
@export var max_ride_time := 4.0
@export var min_speed := 2.0
@export var ride_height := 0.55
@export var style_per_second := 12.0

@export_group("Dismount slash")
@export var slash_radius := 2.8
@export var slash_damage := 2
@export var slash_knockback := 13.0

var board: MouseEnemy

var _heading := Vector3.FORWARD
var _speed := 0.0
var _ride_time := 0.0

@onready var _player: Player = get_parent()


func is_riding() -> bool:
	return board != null


## Closest mouse within reach that can be ridden, or null.
func find_board() -> MouseEnemy:
	var best: MouseEnemy = null
	var best_distance := mount_radius
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as MouseEnemy
		if enemy == null or not enemy.can_be_mounted():
			continue
		var distance := _player.global_position.distance_to(enemy.global_position)
		if distance <= best_distance:
			best = enemy
			best_distance = distance
	return best


func try_mount() -> bool:
	var target := find_board()
	if target == null:
		return false
	board = target
	board.start_ride()
	board.board_crashed.connect(_on_board_crashed)
	_player.add_collision_exception_with(board)
	board.add_collision_exception_with(_player)

	var board_velocity := IsoMath.flat(board.velocity)
	_heading = board_velocity.normalized() if board_velocity.length() > 1.0 else _player.get_aim_direction()
	_speed = maxf(board_velocity.length(), mount_speed)
	_ride_time = 0.0
	board.drive(_heading * _speed)

	StyleMeter.register(&"surf_mount")
	Fx.shake(0.2)
	Audio.play(&"surf_mount")
	return true


func update_ride(delta: float, steer_input: Vector3) -> void:
	if not is_instance_valid(board):
		_finish(Vector3.ZERO)
		return
	_ride_time += delta
	# Bumps and walls slow the board down: respect what its physics did.
	_speed = minf(_speed, board.planar_speed())
	if steer_input != Vector3.ZERO:
		var max_turn := deg_to_rad(turn_rate_degrees) * delta
		var angle := _heading.signed_angle_to(steer_input, Vector3.UP)
		_heading = _heading.rotated(Vector3.UP, clampf(angle, -max_turn, max_turn))
	_speed = move_toward(_speed, 0.0, board.get_surface().friction * friction_scale * delta)
	board.drive(_heading * _speed)

	_player.ride_follow(board.global_position + Vector3.UP * ride_height, _heading, board.velocity)
	StyleMeter.add_flow(style_per_second * delta)
	if _speed < min_speed or _ride_time >= max_ride_time:
		dismount(false)


func dismount(with_slash: bool) -> void:
	if board == null:
		return
	_release(board)
	if with_slash:
		_dismount_slash()
		_finish(_heading * _speed * 0.4)
	else:
		_finish(_heading * _speed * 0.6)


func _on_board_crashed() -> void:
	if board == null:
		return
	_release(board)
	Fx.shake(0.5)
	# Thrown backwards off a board that hit a wall.
	_finish(-_heading * 3.0)


## Spin slash on the way down: everything around gets knocked flying,
## the former board included.
func _dismount_slash() -> void:
	var center := _player.global_position
	for target in CombatQuery.hittables_in_radius(_player, center, slash_radius):
		var away := IsoMath.flat(target.global_position - center)
		var direction := away.normalized() if away.length() > 0.2 else _heading
		target.take_hit(HitInfo.new(slash_damage, direction * slash_knockback, 0.4, true, _player))
	StyleMeter.register(&"surf_dismount_slash")
	Fx.hitstop(0.1)
	Fx.shake(0.7)
	Fx.snow_burst(center, 26)
	Audio.play(&"saber_hit")


func _release(old_board: MouseEnemy) -> void:
	if old_board.board_crashed.is_connected(_on_board_crashed):
		old_board.board_crashed.disconnect(_on_board_crashed)
	old_board.end_ride()
	# Keep ignoring each other for a moment, so the Nutcracker does not get
	# stuck inside the mouse it has just jumped off.
	get_tree().create_timer(0.35).timeout.connect(_restore_collision.bind(old_board))


func _finish(launch_velocity: Vector3) -> void:
	board = null
	_player.on_dismounted(launch_velocity)


func _restore_collision(old_board) -> void:
	if not is_instance_valid(old_board) or not is_instance_valid(_player):
		return
	if old_board == board:
		return  # Re-mounted the same mouse in the meantime.
	_player.remove_collision_exception_with(old_board)
	old_board.remove_collision_exception_with(_player)
