class_name Bullets
extends Node3D

enum Kind { BOLT, ORB, STAR }

const MAX_BULLETS := 700
const PLAYER_RADIUS := 0.45
const GRAZE_RADIUS := 1.0
const RADIUS := [0.18, 0.26, 0.36]
const LIFETIME := [1.6, 7.0, 7.0]
const DEFLECT_SPEED := 17.0
const DEFLECT_DAMAGE := 2
const ORB_COLOR := Color(0.95, 0.25, 0.75)
const STAR_COLOR := Color(1.0, 0.82, 0.25)
const INK := Color(0.06, 0.05, 0.14)
const SHAFT := Color(0.5, 0.32, 0.17)
const BOLT_HEAD := Color(0.78, 0.82, 0.88)
const FLETCH := Color(0.9, 0.2, 0.18)
const FLETCH_LIGHT := Color(0.97, 0.95, 0.9)
const WARM_FRAMES := 3
const GROUP := &"bullets"

var arena := AABB()

var _positions := PackedVector3Array()
var _velocities := PackedVector3Array()
var _kinds := PackedInt32Array()
var _ages := PackedFloat32Array()
var _lifetimes := PackedFloat32Array()
var _damages := PackedInt32Array()
var _owners := PackedInt32Array()
var _turns := PackedFloat32Array()
var _accels := PackedFloat32Array()
var _colors := PackedColorArray()
var _grazed := PackedByteArray()
var _sources: Array = []

var _bolts: MultiMeshInstance3D
var _orbs: MultiMeshInstance3D
var _outlines: MultiMeshInstance3D
var _player: Player
var _warm_frames := 0
var _warm_spot := Vector3.ZERO


static func ensure(scene: Node) -> Bullets:
	if scene == null:
		return null
	var existing := scene.get_tree().get_first_node_in_group(GROUP) as Bullets
	if existing and existing.is_inside_tree():
		return existing
	var bullets := Bullets.new()
	bullets.name = "Bullets"
	scene.add_child(bullets)
	return bullets


static func fire(source: Node3D, from: Vector3, velocity: Vector3, kind: Kind, damage: int,
		turn := 0.0, accel := 0.0, color := Color(0, 0, 0, 0)) -> void:
	var tree := source.get_tree() if source else null
	if tree == null:
		return
	var bullets := ensure(tree.current_scene)
	if bullets:
		bullets.add(source, from, velocity, kind, damage, turn, accel, color)


static func ring(source: Node3D, center: Vector3, count: int, speed: float, kind: Kind, damage: int,
		offset_degrees := 0.0, turn := 0.0, gap_from := -1, gap_size := 0, color := Color(0, 0, 0, 0)) -> void:
	for i in count:
		if gap_from >= 0 and posmod(i - gap_from, count) < gap_size:
			continue
		var angle := deg_to_rad(offset_degrees) + TAU * i / count
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		fire(source, center + direction * 0.8, direction * speed, kind, damage, turn, 0.0, color)


static func clear_all(tree: SceneTree, burst := true) -> void:
	var bullets := tree.get_first_node_in_group(GROUP) as Bullets
	if bullets:
		bullets.clear(burst)


static func slash(tree: SceneTree, center: Vector3, aim: Vector3, reach: float, arc_degrees: float) -> int:
	var bullets := tree.get_first_node_in_group(GROUP) as Bullets
	return bullets.cut(center, aim, reach, arc_degrees) if bullets else 0


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(ShaderWarmup.GROUP)
	_bolts = _make_layer(bolt_mesh(), null, false)
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	_orbs = _make_layer(sphere, glow, true)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = INK
	ink.cull_mode = BaseMaterial3D.CULL_FRONT
	_outlines = _make_layer(sphere, ink, false)


func _make_layer(mesh: Mesh, material: Material, colors: bool) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = colors
	multimesh.mesh = mesh
	multimesh.instance_count = MAX_BULLETS
	multimesh.visible_instance_count = 0
	var layer := MultiMeshInstance3D.new()
	layer.multimesh = multimesh
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if material:
		layer.material_override = material
	layer.custom_aabb = AABB(Vector3(-1000, -50, -1000), Vector3(2000, 100, 2000))
	add_child(layer)
	return layer


static func bolt_mesh() -> Mesh:
	var mesh := ModelKit.cached("bolt")
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		sketch.add(ModelKit.tube("bolt_shaft", PackedVector3Array([Vector3(0, 0, 0.3), Vector3(0, 0, -0.24)]),
			PackedFloat32Array([0.03, 0.03]), 6), ModelKit.paint(SHAFT))
		sketch.add(ModelKit.lathe("bolt_head", PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.075, 0.0), Vector2(0.0, 0.17)]), 8),
			ModelKit.paint(BOLT_HEAD, true), Vector3(0, 0, -0.24), Vector3(-90, 0, 0))
		var fin := ModelKit.extrude("bolt_fin", PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.1, 0.03),
			Vector2(0.1, 0.12), Vector2(0.02, 0.16)]), 0.012)
		for i in 3:
			var spin := Basis(Vector3.BACK, TAU * i / 3.0) * Basis(Vector3.RIGHT, -PI * 0.5)
			sketch.add_transformed(fin, ModelKit.paint(FLETCH if i == 0 else FLETCH_LIGHT), Transform3D(spin, Vector3(0, 0, 0.32)))
		mesh = sketch.build("bolt")
	return mesh


func warm_up(spot: Vector3) -> void:
	_warm_frames = WARM_FRAMES
	_warm_spot = spot + Vector3.UP * 0.8
	_render()


func add(source: Node3D, from: Vector3, velocity: Vector3, kind: Kind, damage: int,
		turn := 0.0, accel := 0.0, color := Color(0, 0, 0, 0)) -> void:
	if _positions.size() >= MAX_BULLETS:
		return
	_positions.append(from)
	_velocities.append(velocity)
	_kinds.append(kind)
	_ages.append(0.0)
	_lifetimes.append(LIFETIME[kind])
	_damages.append(damage)
	_owners.append(0)
	_turns.append(turn)
	_accels.append(accel)
	if color.a <= 0.0:
		color = STAR_COLOR if kind == Kind.STAR else ORB_COLOR
	_colors.append(color)
	_grazed.append(0)
	_sources.append(weakref(source))


func count() -> int:
	return _positions.size()


func clear(burst := true) -> void:
	if burst:
		for i in range(0, _positions.size(), 4):
			Fx.sparks(_positions[i], _colors[i], 3, 3.0, 0.3)
	for i in range(_positions.size() - 1, -1, -1):
		_remove(i)


func cut(center: Vector3, aim: Vector3, reach: float, arc_degrees: float) -> int:
	var touched := 0
	var half := deg_to_rad(arc_degrees) * 0.5
	for i in range(_positions.size() - 1, -1, -1):
		if _owners[i] != 0:
			continue
		var offset := IsoMath.flat(_positions[i] - center)
		var distance := offset.length()
		if distance > reach + RADIUS[_kinds[i]] + 0.3:
			continue
		if arc_degrees < 360.0 and distance > 0.4 and aim.angle_to(offset) > half:
			continue
		touched += 1
		if _kinds[i] == Kind.BOLT:
			_owners[i] = 1
			_velocities[i] = aim * DEFLECT_SPEED
			_ages[i] = 0.0
			_lifetimes[i] = 1.2
			_damages[i] = DEFLECT_DAMAGE
			Fx.sparks(_positions[i], Color(1.0, 0.9, 0.5), 6, 5.0, 0.3)
		else:
			Fx.sparks(_positions[i], _colors[i], 6, 4.0, 0.35)
			_remove(i)
	if touched > 0:
		Audio.play(&"hit_chime", 0.1, -6.0)
	return touched


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
	var space := get_world_3d().direct_space_state
	var i := _positions.size() - 1
	while i >= 0:
		_ages[i] += delta
		if _ages[i] >= _lifetimes[i]:
			_remove(i)
			i -= 1
			continue
		var velocity := _velocities[i]
		if _turns[i] != 0.0:
			velocity = velocity.rotated(Vector3.UP, deg_to_rad(_turns[i]) * delta)
		if _accels[i] != 0.0:
			var speed := maxf(velocity.length() + _accels[i] * delta, 0.5)
			velocity = velocity.normalized() * speed
		_velocities[i] = velocity
		var from := _positions[i]
		var to := from + velocity * delta
		var kind := _kinds[i]
		if kind == Kind.BOLT:
			var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
			if not space.intersect_ray(query).is_empty():
				Fx.snow_burst(from, 4)
				_remove(i)
				i -= 1
				continue
		elif arena.size != Vector3.ZERO and not arena.has_point(Vector3(to.x, arena.position.y + 0.1, to.z)):
			_remove(i)
			i -= 1
			continue
		_positions[i] = to
		if _owners[i] == 0:
			if _check_player(i):
				_remove(i)
		elif _check_enemies(i):
			_remove(i)
		i -= 1
	_render()


func _check_player(i: int) -> bool:
	if _player == null or not _player.is_alive():
		return false
	var offset := IsoMath.flat(_player.global_position - _positions[i])
	var radius: float = RADIUS[_kinds[i]]
	var distance := offset.length()
	if _player.is_dodging():
		if distance <= radius + GRAZE_RADIUS and _grazed[i] == 0:
			_grazed[i] = 1
			_player.take_hit(HitInfo.new(_damages[i], Vector3.ZERO, 0.0, false, _source(i)))
		return false
	if distance > radius + PLAYER_RADIUS:
		return false
	var height := _positions[i].y - _player.global_position.y
	if height < -0.3 or height > 2.0:
		return false
	_player.take_hit(HitInfo.new(_damages[i], _velocities[i].normalized() * 4.0, 0.25, false, _source(i)))
	return true


func _check_enemies(i: int) -> bool:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Node3D
		if IsoMath.flat(enemy.global_position - _positions[i]).length() > 0.75:
			continue
		if enemy.has_method("can_be_hit") and not enemy.can_be_hit():
			continue
		enemy.take_hit(HitInfo.new(_damages[i], _velocities[i].normalized() * 6.0, 0.35, false, _player))
		StyleMeter.register(&"deflect")
		Fx.sparks(_positions[i], Color(1.0, 0.85, 0.4), 8, 5.0, 0.3)
		return true
	return false


func _source(i: int) -> Node:
	var ref: WeakRef = _sources[i]
	return ref.get_ref() as Node if ref else null


func _remove(i: int) -> void:
	var last := _positions.size() - 1
	if i != last:
		_positions[i] = _positions[last]
		_velocities[i] = _velocities[last]
		_kinds[i] = _kinds[last]
		_ages[i] = _ages[last]
		_lifetimes[i] = _lifetimes[last]
		_damages[i] = _damages[last]
		_owners[i] = _owners[last]
		_turns[i] = _turns[last]
		_accels[i] = _accels[last]
		_colors[i] = _colors[last]
		_grazed[i] = _grazed[last]
		_sources[i] = _sources[last]
	_positions.resize(last)
	_velocities.resize(last)
	_kinds.resize(last)
	_ages.resize(last)
	_lifetimes.resize(last)
	_damages.resize(last)
	_owners.resize(last)
	_turns.resize(last)
	_accels.resize(last)
	_colors.resize(last)
	_grazed.resize(last)
	_sources.resize(last)


func _render() -> void:
	var bolt_count := 0
	var orb_count := 0
	var bolt_mm := _bolts.multimesh
	var orb_mm := _orbs.multimesh
	var outline_mm := _outlines.multimesh
	for i in _positions.size():
		var position_i := _positions[i]
		if _kinds[i] == Kind.BOLT:
			var heading := _velocities[i].normalized()
			var basis := Basis.looking_at(heading if heading.length() > 0.1 else Vector3.FORWARD, Vector3.UP)
			basis = basis.rotated(heading, _ages[i] * 6.0)
			bolt_mm.set_instance_transform(bolt_count, Transform3D(basis, position_i))
			bolt_count += 1
		else:
			var radius: float = RADIUS[_kinds[i]] * (1.0 + 0.12 * sin(_ages[i] * 18.0))
			orb_mm.set_instance_transform(orb_count, Transform3D(Basis.from_scale(Vector3.ONE * radius), position_i))
			orb_mm.set_instance_color(orb_count, _colors[i])
			outline_mm.set_instance_transform(orb_count, Transform3D(Basis.from_scale(Vector3.ONE * radius * 1.3), position_i))
			orb_count += 1
	if _warm_frames > 0:
		_warm_frames -= 1
		bolt_mm.set_instance_transform(bolt_count, Transform3D(Basis.IDENTITY, _warm_spot))
		bolt_count += 1
		orb_mm.set_instance_transform(orb_count, Transform3D(Basis.from_scale(Vector3.ONE * 0.2), _warm_spot + Vector3.RIGHT))
		orb_mm.set_instance_color(orb_count, ORB_COLOR)
		outline_mm.set_instance_transform(orb_count, Transform3D(Basis.from_scale(Vector3.ONE * 0.26), _warm_spot + Vector3.RIGHT))
		orb_count += 1
	bolt_mm.visible_instance_count = bolt_count
	orb_mm.visible_instance_count = orb_count
	outline_mm.visible_instance_count = orb_count

