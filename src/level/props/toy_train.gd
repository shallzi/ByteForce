@tool
class_name ToyTrain
extends Node3D
## A wind-up toy train that circles the Christmas tree and runs over
## anything on its track. A hazard for the Nutcracker (dash through it, or
## step aside when it whistles) and a weapon against the mice: knock them
## onto the rails and let the train do the rest.

const RED := Color(0.82, 0.12, 0.16)
const BLUE := Color(0.18, 0.32, 0.75)
const GREEN := Color(0.12, 0.45, 0.3)
const GOLD := Color(0.96, 0.74, 0.26)
const BLACK := Color(0.08, 0.08, 0.1)
const STEEL := Color(0.72, 0.76, 0.84)
const SLEEPER := Color(0.36, 0.22, 0.12)
const HIT_COOLDOWN := 0.9
const WHISTLE_DISTANCE := 7.0
const WHISTLE_COOLDOWN := 6.0
## Distance along the track between the centres of two cars.
const CAR_SPACING := 1.85

@export var radius := 6.5:
	set(value):
		radius = value
		_rebuild()
## Metres per second along the track; negative runs clockwise.
@export var speed := 4.2
@export var wagons := 2:
	set(value):
		wagons = value
		_rebuild()

var _angle := 0.0
var _cars: Array[Node3D] = []
var _hit_boxes: Array[Area3D] = []
var _cooldowns := {}  # instance id -> seconds
var _whistle_left := 0.0
var _callout_left := 0.0
var _generated: Node3D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _generated:
		_generated.free()
	_cars.clear()
	_hit_boxes.clear()
	_generated = Node3D.new()
	add_child(_generated)
	var track := ModelKit.part(_generated, _track_mesh(), null)
	track.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in wagons + 1:
		var car := ModelKit.joint(_generated, "Car%d" % i)
		ModelKit.part(car, _locomotive_mesh() if i == 0 else _wagon_mesh(i), null)
		_cars.append(car)
		if not Engine.is_editor_hint():
			_hit_boxes.append(_add_hit_box(car))
	var smoke := _smoke()
	_cars[0].add_child(smoke)
	smoke.position = Vector3(0, 1.35, -0.55)
	_place_cars()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_angle += speed / radius * delta
	_place_cars()
	_whistle_left -= delta
	_callout_left -= delta
	for id in _cooldowns.keys():
		_cooldowns[id] -= delta
		if _cooldowns[id] <= 0.0:
			_cooldowns.erase(id)
	for i in _hit_boxes.size():
		for body in _hit_boxes[i].get_overlapping_bodies():
			_run_over(body, _cars[i])
	_maybe_whistle()


func _place_cars() -> void:
	for i in _cars.size():
		var angle := _angle - i * CAR_SPACING / radius * signf(speed)
		var on_track := Vector3(cos(angle), 0.0, sin(angle)) * radius
		_cars[i].position = on_track
		# Tangent of the circle in the direction of travel.
		var heading := Vector3(-sin(angle), 0.0, cos(angle)) * signf(speed)
		_cars[i].rotation.y = IsoMath.yaw_of(heading)


func _run_over(body: Node3D, car: Node3D) -> void:
	var id := body.get_instance_id()
	if _cooldowns.has(id) or not body.has_method("take_hit"):
		return
	if body.has_method("can_be_hit") and not body.can_be_hit():
		return
	_cooldowns[id] = HIT_COOLDOWN
	var forward := -car.global_basis.z
	var outward := IsoMath.flat(body.global_position - global_position).normalized()
	var direction := (forward * 0.7 + outward * 0.7).normalized()
	if body is Player:
		body.take_hit(HitInfo.new(1, direction * 9.0, 0.3, false, self))
	else:
		body.take_hit(HitInfo.new(2, direction * 15.0, 0.4, true, self))
		if body is MouseEnemy:
			StyleMeter.register(&"train_hit")
			if _callout_left <= 0.0:
				_callout_left = 2.5
				Fx.callout(body.global_position + Vector3.UP * 2.0, "CALLOUT_TRAIN", Color(1.0, 0.85, 0.4), 0.9)
	Fx.snow_burst(body.global_position + Vector3.UP * 0.5, 12)
	Fx.shake(0.25)
	Audio.play(&"bump")


## A warning toot when the engine is about to reach the Nutcracker.
func _maybe_whistle() -> void:
	if _whistle_left > 0.0 or _cars.is_empty():
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var engine := _cars[0]
	var to_player := IsoMath.flat(player.global_position - engine.global_position)
	if to_player.length() < WHISTLE_DISTANCE and to_player.normalized().dot(-engine.global_basis.z) > 0.3:
		_whistle_left = WHISTLE_COOLDOWN
		Audio.play(&"train_whistle", 0.03, -4.0)


func _add_hit_box(car: Node3D) -> Area3D:
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = Layers.PLAYER | Layers.ENEMIES
	area.monitorable = false
	var box := BoxShape3D.new()
	box.size = Vector3(1.1, 1.2, 1.7)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = 0.6
	area.add_child(shape)
	car.add_child(area)
	return area


func _smoke() -> CPUParticles3D:
	var puff := SphereMesh.new()
	puff.radius = 0.14
	puff.height = 0.28
	puff.radial_segments = 8
	puff.rings = 4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.95, 0.96, 1.0)
	puff.material = material
	var particles := CPUParticles3D.new()
	particles.mesh = puff
	particles.amount = 10
	particles.lifetime = 1.0
	particles.direction = Vector3.UP
	particles.spread = 12.0
	particles.gravity = Vector3(0, 0.6, 0)
	particles.initial_velocity_min = 1.0
	particles.initial_velocity_max = 1.6
	particles.scale_amount_min = 0.8
	particles.scale_amount_max = 1.6
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 0.6))
	shrink.add_point(Vector2(0.3, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	particles.scale_amount_curve = shrink
	return particles


# --- Meshes -------------------------------------------------------------------

func _track_mesh() -> ArrayMesh:
	var key := "train_track_%.2f" % radius
	var mesh := ModelKit.cached(key)
	if mesh:
		return mesh
	var sketch := ModelKit.Sketch.new()
	var steel := ModelKit.paint(STEEL, true)
	for offset: float in [-0.3, 0.3]:
		sketch.add(_ring(key + "_rail%.1f" % offset, radius + offset, 0.05), steel, Vector3(0, 0.08, 0))
	var sleeper := BoxMesh.new()
	sleeper.size = Vector3(0.95, 0.06, 0.2)
	var count := roundi(TAU * radius / 0.55)
	for i in count:
		var angle := TAU * i / count
		sketch.add(sleeper, ModelKit.paint(SLEEPER), Vector3(cos(angle), 0, sin(angle)) * radius + Vector3(0, 0.03, 0),
			Vector3(0, -rad_to_deg(angle), 0))
	return sketch.build(key)


## A thin torus lying flat: one rail.
static func _ring(key: String, ring_radius: float, thickness: float) -> ArrayMesh:
	var cached := ModelKit.cached(key)
	if cached:
		return cached
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	var steps := maxi(roundi(ring_radius * 10.0), 24)
	for i in steps + 1:
		var angle := TAU * i / steps
		points.append(Vector3(cos(angle), 0.0, sin(angle)) * ring_radius)
		radii.append(thickness)
	return ModelKit.tube(key, points, radii, 5)


func _locomotive_mesh() -> ArrayMesh:
	var key := "train_engine"
	var mesh := ModelKit.cached(key)
	if mesh:
		return mesh
	var sketch := ModelKit.Sketch.new()
	var red := ModelKit.paint(RED)
	var gold := ModelKit.paint(GOLD, true)
	var black := ModelKit.paint(BLACK)
	_chassis(sketch, 1.7)
	# Boiler along -Z (the front), gold bands, chimney, dome, cab behind.
	var boiler := ModelKit.lathe("train_boiler", PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.33, 0.0), Vector2(0.34, 0.05), Vector2(0.34, 1.0), Vector2(0.28, 1.04), Vector2(0.0, 1.05),
	]), 14)
	sketch.add(boiler, red, Vector3(0, 0.72, 0.25), Vector3(-90, 0, 0))
	var band := ModelKit.lathe("train_band", PackedVector2Array([Vector2(0.355, 0.0), Vector2(0.355, 0.07)]), 14)
	for z: float in [0.1, -0.25, -0.6]:
		sketch.add(band, gold, Vector3(0, 0.72, z), Vector3(-90, 0, 0))
	sketch.add(ModelKit.lathe("train_chimney", PackedVector2Array([
		Vector2(0.1, 0.0), Vector2(0.09, 0.3), Vector2(0.18, 0.45), Vector2(0.16, 0.5), Vector2(0.0, 0.48),
	]), 10), black, Vector3(0, 0.98, -0.55))
	sketch.add(ModelKit.ellipsoid("train_dome", Vector3(0.14, 0.12, 0.14), 10, 6), gold, Vector3(0, 1.08, -0.1))
	sketch.add(ModelKit.ellipsoid("train_lamp", Vector3(0.1, 0.1, 0.06), 8, 5),
		ModelKit.paint(Color(1.0, 0.9, 0.5), false, Color(1.0, 0.8, 0.3)), Vector3(0, 0.95, -0.82))
	var cab := BoxMesh.new()
	cab.size = Vector3(0.82, 0.7, 0.62)
	sketch.add(cab, ModelKit.paint(BLUE), Vector3(0, 0.95, 0.5))
	var roof := BoxMesh.new()
	roof.size = Vector3(0.98, 0.08, 0.8)
	sketch.add(roof, red, Vector3(0, 1.34, 0.5))
	var window := BoxMesh.new()
	window.size = Vector3(0.84, 0.22, 0.3)
	sketch.add(window, ModelKit.paint(Color(1.0, 0.85, 0.45), false, Color(0.6, 0.4, 0.1)), Vector3(0, 1.05, 0.48))
	sketch.add(ModelKit.extrude("train_cowcatcher", PackedVector2Array([
		Vector2(-0.38, 0.0), Vector2(0.38, 0.0), Vector2(0.0, 0.32),
	]), 0.25), gold, Vector3(0, 0.25, -0.88), Vector3(-90, 0, 0))
	return sketch.build(key)


func _wagon_mesh(index: int) -> ArrayMesh:
	var key := "train_wagon_%d" % (index % 2)
	var mesh := ModelKit.cached(key)
	if mesh:
		return mesh
	var sketch := ModelKit.Sketch.new()
	_chassis(sketch, 1.5)
	var tub := BoxMesh.new()
	tub.size = Vector3(0.86, 0.38, 1.3)
	sketch.add(tub, ModelKit.paint(GREEN if index % 2 else BLUE), Vector3(0, 0.62, 0))
	var trim := BoxMesh.new()
	trim.size = Vector3(0.92, 0.07, 1.36)
	sketch.add(trim, ModelKit.paint(GOLD, true), Vector3(0, 0.83, 0))
	# The cargo: presents, of course.
	var colors := [[RED, GOLD], [Color(0.97, 0.96, 0.94), RED], [GOLD, GREEN]]
	for i in 2:
		var pair: Array = colors[(index + i) % colors.size()]
		var gift := BoxMesh.new()
		gift.size = Vector3.ONE * (0.42 - i * 0.06)
		var at := Vector3(0.12 - i * 0.24, 0.85 + gift.size.y * 0.5, 0.28 - i * 0.55)
		sketch.add(gift, ModelKit.paint(pair[0]), at, Vector3(0, 20 + i * 30, 0))
		var band := BoxMesh.new()
		band.size = Vector3(gift.size.x * 0.22, gift.size.y * 1.04, gift.size.z * 1.05)
		sketch.add(band, ModelKit.paint(pair[1], true), at, Vector3(0, 20 + i * 30, 0))
	return sketch.build(key)


func _chassis(sketch: ModelKit.Sketch, car_length: float) -> void:
	var base := BoxMesh.new()
	base.size = Vector3(0.9, 0.16, car_length)
	sketch.add(base, ModelKit.paint(BLACK), Vector3(0, 0.36, 0))
	var wheel := ModelKit.lathe("train_wheel", PackedVector2Array([
		Vector2(0.0, -0.05), Vector2(0.2, -0.05), Vector2(0.22, 0.0), Vector2(0.2, 0.05), Vector2(0.0, 0.05),
	]), 12)
	var hub := ModelKit.ellipsoid("train_hub", Vector3(0.08, 0.04, 0.08), 8, 4)
	var count := 3 if car_length > 1.6 else 2
	for i in count:
		var z := lerpf(-car_length * 0.33, car_length * 0.33, float(i) / (count - 1))
		for side: float in [-1.0, 1.0]:
			sketch.add(wheel, ModelKit.paint(RED), Vector3(side * 0.47, 0.24, z), Vector3(0, 0, 90))
			sketch.add(hub, ModelKit.paint(GOLD, true), Vector3(side * 0.53, 0.24, z), Vector3(0, 0, 90))
