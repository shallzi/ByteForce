class_name NutBomb
extends Node3D

const FUSE := 3.0
const RADIUS := 3.4
const ENEMY_DAMAGE := 4
const PLAYER_DAMAGE := 12
const THROW_SPEED := 11.0
const THROW_LIFT := 6.0
const SHELL := Color(0.6, 0.4, 0.2)
const SHELL_DARK := Color(0.4, 0.25, 0.12)

var _fuse_left := FUSE
var _carrier: Player
var _velocity := Vector3.ZERO
var _thrown := false
var _visual: Node3D
var _spark: OmniLight3D
var _hiss_in := 0.0
var _exploded := false
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


static func give(player: Player) -> NutBomb:
	var bomb := NutBomb.new()
	player.get_tree().current_scene.add_child(bomb)
	bomb._carrier = player
	bomb.global_position = player.global_position + Vector3.UP * 2.2
	player.hold_item(bomb)
	return bomb


func _ready() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var mesh := ModelKit.cached("nut_bomb")
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var shell := ModelKit.paint(SHELL)
		sketch.add(ModelKit.ellipsoid("walnut_half", Vector3(0.3, 0.27, 0.32), 12, 8), shell)
		sketch.add(ModelKit.tube("walnut_seam", PackedVector3Array([Vector3(0, 0.27, -0.3), Vector3(0, 0.33, 0), Vector3(0, 0.27, 0.3)]),
			PackedFloat32Array([0.035, 0.04, 0.035]), 6), ModelKit.paint(SHELL_DARK))
		for i in 4:
			var angle := TAU * i / 4.0 + 0.4
			sketch.add(ModelKit.tube("walnut_ridge_%d" % i, PackedVector3Array([
				Vector3(cos(angle) * 0.2, 0.18, sin(angle) * 0.22), Vector3(cos(angle) * 0.29, 0.0, sin(angle) * 0.31),
				Vector3(cos(angle) * 0.2, -0.18, sin(angle) * 0.22)]), PackedFloat32Array([0.02, 0.025, 0.02]), 5), ModelKit.paint(SHELL_DARK))
		sketch.add(ModelKit.tube("bomb_fuse", PackedVector3Array([Vector3(0, 0.3, 0), Vector3(0.05, 0.42, 0.02), Vector3(0.02, 0.5, 0.06)]),
			PackedFloat32Array([0.025, 0.022, 0.02]), 5), ModelKit.paint(Color(0.85, 0.8, 0.7)))
		mesh = sketch.build("nut_bomb")
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(instance)
	_spark = OmniLight3D.new()
	_spark.light_color = Color(1.0, 0.6, 0.2)
	_spark.omni_range = 2.5
	_spark.light_energy = 1.2
	_spark.position = Vector3(0.02, 0.55, 0.06)
	add_child(_spark)
	Audio.play(&"fuse", 0.05, -4.0)


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	_fuse_left -= delta
	_hiss_in -= delta
	var urgency := 1.0 - _fuse_left / FUSE
	_spark.light_energy = 0.8 + 0.8 * absf(sin(Time.get_ticks_msec() * 0.001 * (8.0 + 30.0 * urgency)))
	_visual.scale = Vector3.ONE * (1.0 + 0.12 * urgency * absf(sin(Time.get_ticks_msec() * 0.02)))
	if _hiss_in <= 0.0:
		_hiss_in = maxf(0.5 - 0.4 * urgency, 0.1)
		Fx.sparks(global_position + Vector3.UP * 0.5, Color(1.0, 0.75, 0.3), 3, 2.0, 0.25)
	if _fuse_left <= 0.0:
		explode()
		return
	if not _thrown:
		if not is_instance_valid(_carrier) or not _carrier.is_alive():
			drop()
			return
		global_position = global_position.lerp(_carrier.global_position + Vector3.UP * 2.25, 1.0 - exp(-25.0 * delta))
		_visual.rotation.y += delta * 2.0
		return
	_velocity.y -= _gravity * 1.6 * delta
	var step := _velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + step, Layers.WORLD | Layers.ENEMIES)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider: Object = hit["collider"]
		global_position = hit["position"] - step.normalized() * 0.15
		if collider is MouseEnemy or collider is CrackedWall:
			explode()
			return
		var normal: Vector3 = hit["normal"]
		_velocity = _velocity.bounce(normal) * 0.45
		if normal.y > 0.7 and absf(_velocity.y) < 1.0:
			_velocity.y = 0.0
		return
	global_position += step
	if global_position.y < 0.3:
		global_position.y = 0.3
		_velocity = Vector3(_velocity.x * 0.6, absf(_velocity.y) * 0.3, _velocity.z * 0.6)
	_visual.rotation.x += delta * 8.0


func throw_from(player: Player, aim: Vector3) -> void:
	_thrown = true
	_carrier = null
	global_position = player.global_position + Vector3.UP * 1.8 + aim * 0.5
	_velocity = aim * THROW_SPEED + Vector3.UP * THROW_LIFT
	Audio.play(&"snowball_throw", 0.05, 2.0)


func drop() -> void:
	if _thrown:
		return
	_thrown = true
	_carrier = null
	_velocity = Vector3(randf_range(-1.0, 1.0), 2.0, randf_range(-1.0, 1.0))


func explode() -> void:
	if _exploded:
		return
	_exploded = true
	var center := Vector3(global_position.x, 0.0, global_position.z)
	Fx.explosion(center, RADIUS)
	Audio.play(&"explosion", 0.08, 2.0)
	var caught := 0
	for target in CombatQuery.hittables_in_radius(self, center + Vector3.UP * 0.5, RADIUS):
		var away := IsoMath.flat(target.global_position - center)
		var direction := away.normalized() if away.length() > 0.2 else Vector3.FORWARD
		var hit := HitInfo.new(ENEMY_DAMAGE, direction * 13.0, 0.5, true, get_tree().get_first_node_in_group(&"player"))
		hit.launch = 6.0
		target.take_hit(hit)
		caught += 1
	if caught > 0:
		StyleMeter.register(&"nut_bomb", 1.0, {"targets": caught})
		Fx.callout(center + Vector3.UP * 2.4, "CALLOUT_NUT_BOMB", Color(1.0, 0.65, 0.3), 1.1)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player and IsoMath.flat(player.global_position - center).length() <= RADIUS * 0.8:
		var away := IsoMath.flat(player.global_position - center)
		player.take_hit(HitInfo.new(PLAYER_DAMAGE, (away.normalized() if away.length() > 0.2 else Vector3.BACK) * 9.0, 0.3, false, self))
	for node in get_tree().get_nodes_in_group(&"cracked_walls"):
		var wall := node as CrackedWall
		if wall.distance_to(center) <= RADIUS + 1.0:
			wall.blow_up()
	if player and player.held_item == self:
		player.held_item = null
	Events.player_action.emit(&"nut_bomb")
	queue_free()

