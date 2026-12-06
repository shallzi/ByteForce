class_name Burrow
extends Node3D

enum Kind { FLOOR, WALL }

const CLUSTER_RADIUS := 4.6
const WALL_REACH := 3.7
const WALL_CORNER_MARGIN := 1.8
const DOOR_MARGIN := 1.4
const PROP_CLEARANCE := 1.05
const FLOOR_RADIUS := 0.44
const FLOOR_CLEARANCE := 0.85
const DECK_LIFT := 0.006
const RUMBLE_TIME := 0.38
const RISE_TIME := 0.5
const CRAWL_TIME := 0.42
const QUEUE_GAP := 0.55
const ORDER_GAP := 0.1
const HEAVY_SIZE := 1.45
const SOOT := Color(0.05, 0.035, 0.045)
const EARTH := Color(0.17, 0.11, 0.09)
const SNOW := Color(0.9, 0.93, 1.0)
const DIRT := Color(0.42, 0.29, 0.2)
const EYES := Color(1.0, 0.86, 0.25)
const WATER := Color(0.02, 0.07, 0.15)
const WATER_EDGE := Color(0.1, 0.24, 0.4)
const ICE := Color(0.74, 0.88, 1.0)

var kind := Kind.FLOOR
var outward := Vector3.BACK
var size := 1.0
var indoors := false
var tint := DIRT
var on_ice := false

var _eyes: Node3D
var _rim: Node3D


static func dig(zone: Node3D, waves: Array, is_indoors: bool) -> void:
	var rooms := zone.get_tree().get_nodes_in_group(&"arena_rooms")
	var found: Array[Node3D] = []
	var surfaces: Array[SurfaceZone] = []
	_collect_props(zone, found, surfaces)
	var props: Array[AABB] = []
	var decks: Array[AABB] = []
	for prop in found:
		props.append(_footprint(prop, decks))
	var burrows: Array[Burrow] = []
	for wave: Node in waves:
		for child in wave.get_children():
			var point := child as SpawnPoint
			if point == null or point.enemy_scene == null or point.enemy_scene.resource_path.contains("king"):
				continue
			var spot := point.global_position
			var home: Burrow = null
			for burrow in burrows:
				if IsoMath.flat(burrow.global_position - spot).length() < CLUSTER_RADIUS \
						or IsoMath.flat(burrow.get_meta(&"anchor", burrow.global_position) - spot).length() < CLUSTER_RADIUS:
					home = burrow
					break
			if home == null:
				home = Burrow.new()
				home.name = "Burrow%d" % (burrows.size() + 1)
				home.indoors = is_indoors
				zone.add_child(home)
				home.global_position = Vector3(spot.x, zone.global_position.y, spot.z)
				home.set_meta(&"anchor", spot)
				burrows.append(home)
			if point.enemy_scene.resource_path.contains("heavy"):
				home.size = HEAVY_SIZE
			point.burrow = home
	for burrow in burrows:
		burrow._settle(rooms, props, surfaces, decks)
		burrow._build()


static func _footprint(prop: Node3D, decks: Array[AABB]) -> AABB:
	var box := AABB(prop.global_position, Vector3.ZERO)
	for mesh_node in prop.find_children("*", "MeshInstance3D", true, false):
		var mesh := mesh_node as MeshInstance3D
		var local := mesh.get_aabb()
		if mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and local.size.y < 0.1:
			decks.append(mesh.global_transform * local)
			continue
		box = box.merge(mesh.global_transform * local)
	return box


static func _collect_props(node: Node, into: Array[Node3D], surfaces: Array[SurfaceZone]) -> void:
	for child in node.get_children():
		if child is LevelProp or child is Gate:
			into.append(child)
		elif child is SurfaceZone:
			surfaces.append(child)
		elif not child is ArenaRoom and not child is Wave and not child is Burrow:
			_collect_props(child, into, surfaces)


func start_point() -> Vector3:
	if kind == Kind.WALL:
		return global_position - outward * 0.55
	return global_position + Vector3.DOWN * (1.35 * size)


func exit_point() -> Vector3:
	if kind == Kind.WALL:
		return global_position + outward * (0.7 + 0.45 * size)
	return global_position


func emerge(enemy: Node3D, wait: float) -> void:
	var rise := CRAWL_TIME if kind == Kind.WALL else RISE_TIME
	var end := exit_point()
	enemy.global_position = start_point()
	var facing := outward
	if kind == Kind.FLOOR:
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		facing = IsoMath.flat(player.global_position - end) if player else Vector3.BACK
	if enemy.has_method(&"emerge"):
		enemy.emerge(facing, wait + RUMBLE_TIME + rise)
	var tween := enemy.create_tween()
	tween.tween_interval(wait)
	tween.tween_callback(_rumble)
	tween.tween_interval(RUMBLE_TIME)
	tween.tween_callback(_burst)
	tween.tween_property(enemy, ^"global_position", end, rise) \
		.set_trans(Tween.TRANS_BACK if kind == Kind.FLOOR else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _rumble() -> void:
	Audio.play(&"land", 0.25, -15.0)
	if _eyes:
		_eyes.show()
	if _rim:
		var tween := _rim.create_tween()
		for i in 3:
			tween.tween_property(_rim, ^"scale", Vector3(1.06, 1.25, 1.06), 0.06)
			tween.tween_property(_rim, ^"scale", Vector3.ONE, 0.06)
	Fx.snow_burst(global_position + Vector3.UP * 0.15 + outward * (0.3 if kind == Kind.WALL else 0.0), 6)


func _burst() -> void:
	if _eyes:
		_eyes.hide()
	Audio.play(&"wood_knock" if kind == Kind.WALL else &"land", 0.2, -9.0)
	var at := global_position + Vector3.UP * 0.35
	if kind == Kind.WALL:
		at += outward * 0.5
	Fx.snow_burst(at, int(14 * size) if kind == Kind.WALL else 12)


func _settle(rooms: Array, props: Array[AABB], surfaces: Array[SurfaceZone], decks: Array[AABB]) -> void:
	var spot := global_position
	for room: ArenaRoom in rooms:
		var bounds := room.inner_bounds()
		if spot.x < bounds.position.x or spot.x > bounds.end.x or spot.z < bounds.position.z or spot.z > bounds.end.z:
			continue
		tint = room.floor_color if room.floor_color.a > 0.0 else DIRT
		var walls: Array = []
		var north := spot.z - bounds.position.z
		var west := spot.x - bounds.position.x
		if north < WALL_REACH:
			walls.append([north, Vector3(spot.x, spot.y, bounds.position.z), Vector3.BACK, Vector3.RIGHT])
		if west < WALL_REACH:
			walls.append([west, Vector3(bounds.position.x, spot.y, spot.z), Vector3.RIGHT, Vector3.BACK])
		walls.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for wall: Array in walls:
			for shift: float in [0.0, 1.4, -1.4, 2.8, -2.8]:
				var at: Vector3 = wall[1] + wall[3] * shift
				if _fits_wall(at, wall[2], room, bounds, props):
					kind = Kind.WALL
					outward = wall[2]
					global_position = at
					tint = room.wall_color
					return
		break
	if not _floor_free(spot, props, surfaces):
		var found := false
		for reach: float in [1.6, 2.6]:
			for angle in 8:
				var at := spot + Vector3(cos(TAU * angle / 8.0), 0.0, sin(TAU * angle / 8.0)) * reach
				if _floor_free(at, props, surfaces):
					global_position = at
					found = true
					break
			if found:
				break
	var reach := FLOOR_RADIUS * 1.6
	var top := 0.0
	for surface in surfaces:
		if surface.profile == null or surface.profile.mound_height > 0.0 or not _covers(surface, global_position, reach):
			continue
		top = maxf(top, surface.profile.visual_height + 0.005 * surface.surface_priority + DECK_LIFT)
		if surface.profile.resource_path.contains("ice") and _covers(surface, global_position):
			on_ice = true
	for box in decks:
		if _near_box(global_position, box, reach):
			top = maxf(top, box.end.y - global_position.y + DECK_LIFT)
	global_position.y += top


func _floor_free(at: Vector3, props: Array[AABB], surfaces: Array[SurfaceZone]) -> bool:
	if not _clear_of(at, props, FLOOR_CLEARANCE):
		return false
	for surface in surfaces:
		if surface.profile and surface.profile.mound_height > 0.0 and _covers(surface, at, 0.9):
			return false
	return true


func _covers(surface: SurfaceZone, at: Vector3, margin := 0.0) -> bool:
	var local := surface.to_local(at)
	return absf(local.x) <= surface.size.x * 0.5 + margin and absf(local.z) <= surface.size.y * 0.5 + margin


func _fits_wall(at: Vector3, normal: Vector3, room: ArenaRoom, bounds: AABB, props: Array[AABB]) -> bool:
	var along := Vector3(absf(normal.z), 0.0, absf(normal.x))
	var low := bounds.position.dot(along) + WALL_CORNER_MARGIN * size
	var high := bounds.end.dot(along) - WALL_CORNER_MARGIN * size
	var place := at.dot(along)
	if place < low or place > high:
		return false
	if normal == Vector3.BACK and room.door_north \
			and absf(at.x - room.global_position.x) < room.door_width * 0.5 + DOOR_MARGIN * size:
		return false
	var low_props: Array[AABB] = []
	for box in props:
		if box.position.y < at.y + 1.5 * size:
			low_props.append(box)
	return _clear_of(at + normal * 0.6, low_props, PROP_CLEARANCE * size)


func _clear_of(at: Vector3, props: Array[AABB], radius: float) -> bool:
	for box in props:
		if _near_box(at, box, radius):
			return false
	return true


func _near_box(at: Vector3, box: AABB, radius: float) -> bool:
	var dx := maxf(maxf(box.position.x - at.x, at.x - box.end.x), 0.0)
	var dz := maxf(maxf(box.position.z - at.z, at.z - box.end.z), 0.0)
	return dx * dx + dz * dz < radius * radius


func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(global_position.x * 10.0), roundi(global_position.z * 10.0)))
	if kind == Kind.WALL:
		_build_wall(rng)
	else:
		_build_floor(rng)


func _build_floor(rng: RandomNumberGenerator) -> void:
	var r := FLOOR_RADIUS
	var sketch := ModelKit.Sketch.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.02
	disc.radial_segments = 20
	disc.rings = 1
	sketch.add(disc, ModelKit.paint(WATER_EDGE if on_ice else EARTH), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(r, 1.0, r))
	sketch.add(disc, ModelKit.paint(WATER if on_ice else SOOT), Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(r * 0.72, 1.0, r * 0.72))
	var hole := MeshInstance3D.new()
	hole.mesh = sketch.build("")
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hole.set_meta(&"outline", 0.0)
	add_child(hole)

	var rim := ModelKit.Sketch.new()
	var ring := ModelKit.lathe("burrow_ring", PackedVector2Array([Vector2(1.52, -0.01), Vector2(1.32, 0.1),
			Vector2(1.14, 0.15), Vector2(1.02, 0.1), Vector2(0.96, -0.02)]), 20)
	var lip := ICE if on_ice else (SNOW if not indoors else tint.darkened(0.25))
	rim.add(ring, ModelKit.paint(lip), Vector3.ZERO, Vector3.ZERO, Vector3(r, 0.8, r))
	var lump := ModelKit.ellipsoid("burrow_lump", Vector3(0.2, 0.12, 0.16), 8, 5)
	var shard := BoxMesh.new()
	shard.size = Vector3(0.3, 0.04, 0.1)
	for i in 7:
		var angle := TAU * (i + rng.randf_range(-0.25, 0.25)) / 7.0
		var at := Vector3(cos(angle), 0.0, sin(angle)) * r * rng.randf_range(1.2, 1.45)
		var yaw := -rad_to_deg(angle) + rng.randf_range(-40.0, 40.0)
		if on_ice:
			rim.add(shard, ModelKit.paint(ICE.darkened(rng.randf_range(0.0, 0.15))), at + Vector3(0, 0.06, 0),
					Vector3(rng.randf_range(-35.0, 35.0), yaw, rng.randf_range(15.0, 40.0)), Vector3(0.8, 2.0, 1.6))
		elif indoors and i % 2 == 0:
			rim.add(shard, ModelKit.paint(tint.darkened(rng.randf_range(0.05, 0.3))), at + Vector3(0, 0.07, 0),
					Vector3(rng.randf_range(-35.0, 35.0), yaw, rng.randf_range(20.0, 45.0)))
		else:
			var color := SNOW if not indoors else DIRT.lerp(tint, 0.35)
			rim.add(lump, ModelKit.paint(color), at + Vector3(0, 0.03, 0), Vector3(0, yaw, 0),
					Vector3.ONE * rng.randf_range(0.55, 0.9))
	_rim = MeshInstance3D.new()
	_rim.name = "Rim"
	_rim.mesh = rim.build("")
	add_child(_rim)


func _build_wall(rng: RandomNumberGenerator) -> void:
	basis = Basis.looking_at(-outward, Vector3.UP)
	var s := 1.7 * size
	var arch := PackedVector2Array([Vector2(-0.45, 0.0), Vector2(0.45, 0.0)])
	for i in 9:
		var angle := PI * i / 8.0
		arch.append(Vector2(cos(angle) * 0.45, 0.4 + sin(angle) * 0.45))
	var sketch := ModelKit.Sketch.new()
	sketch.add(ModelKit.extrude("burrow_arch", arch, 0.04), ModelKit.paint(SOOT), Vector3(0, 0, 0.1), Vector3.ZERO,
			Vector3(s, s, 1.0))
	var hole := MeshInstance3D.new()
	hole.mesh = sketch.build("")
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hole.set_meta(&"outline", 0.0)
	add_child(hole)

	var frame := ModelKit.Sketch.new()
	var stone := BoxMesh.new()
	stone.size = Vector3(0.2, 0.15, 0.12)
	var stone_color := tint.darkened(0.3)
	for i in 11:
		var t := float(i) / 10.0
		var at: Vector2
		if t < 0.2:
			at = Vector2(-0.5, t / 0.2 * 0.4)
		elif t > 0.8:
			at = Vector2(0.5, (1.0 - t) / 0.2 * 0.4)
		else:
			var angle := PI * (1.0 - (t - 0.2) / 0.6)
			at = Vector2(cos(angle) * 0.5, 0.4 + sin(angle) * 0.5)
		var spin := rad_to_deg(atan2(at.y - 0.4, at.x)) if at.y > 0.4 else 0.0
		frame.add(stone, ModelKit.paint(stone_color.darkened(rng.randf_range(0.0, 0.2))),
				Vector3(at.x * s, at.y * s + 0.04, 0.13), Vector3(0, 0, spin + rng.randf_range(-12.0, 12.0)),
				Vector3.ONE * size * rng.randf_range(0.85, 1.2))
	var rubble := ModelKit.ellipsoid("burrow_rubble", Vector3(0.14, 0.1, 0.12), 7, 4)
	for i in 6:
		var at := Vector3(rng.randf_range(-0.75, 0.75) * s, 0.05, rng.randf_range(0.2, 0.9) * size)
		frame.add(rubble, ModelKit.paint(stone_color.lerp(tint, rng.randf())), at,
				Vector3(rng.randf_range(0, 40), rng.randf_range(0, 360), 0), Vector3.ONE * size * rng.randf_range(0.6, 1.3))
	var frame_node := MeshInstance3D.new()
	frame_node.mesh = frame.build("")
	add_child(frame_node)

	_eyes = Node3D.new()
	_eyes.name = "Eyes"
	_eyes.visible = false
	add_child(_eyes)
	var eye := ModelKit.ellipsoid("burrow_eye", Vector3(0.06, 0.04, 0.02), 6, 4)
	for side: float in [-1.0, 1.0]:
		ModelKit.part(_eyes, eye, ModelKit.paint(EYES, false, EYES), Vector3(side * 0.13 * s, 0.42 * s, 0.13))
