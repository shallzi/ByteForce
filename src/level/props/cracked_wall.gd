@tool
class_name CrackedWall
extends StaticBody3D

signal broken

const BRICK := Color(0.62, 0.42, 0.3)
const BRICK_DARK := Color(0.45, 0.3, 0.22)
const MORTAR := Color(0.85, 0.8, 0.7)
const CRACK := Color(1.0, 0.6, 0.25)
const HINT_DISTANCE := 7.0

@export var width := 6.0
@export var height := 2.6
@export var thickness := 1.0

var is_broken := false

var _visual: Node3D
var _hint: Label3D
var _shape: CollisionShape3D
var _clank_cooldown := 0.0


func _ready() -> void:
	collision_layer = Layers.WORLD
	collision_mask = 0
	_build()
	if Engine.is_editor_hint():
		return
	add_to_group(&"cracked_walls")
	_hint = Label3D.new()
	_hint.text = "HINT_CRACKED_WALL"
	_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hint.font = Typography.font(&"strong")
	_hint.font_size = 44
	_hint.outline_size = 12
	_hint.pixel_size = 0.006
	_hint.modulate = Color(1.0, 0.8, 0.45, 0.0)
	_hint.outline_modulate = Color(0.06, 0.07, 0.16, 0.0)
	_hint.position = Vector3(0, height + 1.0, 0)
	_hint.no_depth_test = true
	add_child(_hint)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or is_broken:
		return
	_clank_cooldown -= delta
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var near := player != null and distance_to(player.global_position) < HINT_DISTANCE
	var alpha := move_toward(_hint.modulate.a, 1.0 if near else 0.0, delta * 3.0)
	_hint.modulate.a = alpha
	_hint.outline_modulate.a = alpha


func distance_to(point: Vector3) -> float:
	var local := to_local(point)
	var dx := maxf(absf(local.x) - width * 0.5, 0.0)
	var dz := maxf(absf(local.z) - thickness * 0.5, 0.0)
	return Vector2(dx, dz).length()


func can_be_hit() -> bool:
	return false


func take_hit(_hit: HitInfo) -> void:
	if is_broken or _clank_cooldown > 0.0:
		return
	_clank_cooldown = 0.6
	Audio.play(&"bump", 0.1, -2.0)
	Fx.callout(global_position + Vector3.UP * (height + 0.4), "HINT_NEEDS_BOMB", Color(1.0, 0.75, 0.4), 0.7)


func blow_up() -> void:
	if is_broken:
		return
	is_broken = true
	_shape.set_deferred(&"disabled", true)
	Audio.play(&"wall_break", 0.0, 2.0)
	Fx.shake(0.9)
	for i in 5:
		var at := global_position + global_basis.x * lerpf(-width * 0.4, width * 0.4, i / 4.0) + Vector3.UP * 1.2
		Fx.sparks(at, BRICK, 10, 8.0, 0.8)
		Fx.snow_burst(at, 10)
	Fx.callout(global_position + Vector3.UP * (height + 0.6), "CALLOUT_WALL_BROKEN", Color(1.0, 0.8, 0.4), 1.3)
	StyleMeter.register(&"nut_bomb")
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector3(1.05, 0.12, 1.3), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_hint.queue_free()
	broken.emit()
	Events.player_action.emit(&"wall_broken")


func _build() -> void:
	if _visual:
		_visual.free()
	_visual = Node3D.new()
	add_child(_visual)
	var sketch := ModelKit.Sketch.new()
	var brick := ModelKit.paint(BRICK)
	var brick_dark := ModelKit.paint(BRICK_DARK)
	var block := BoxMesh.new()
	block.size = Vector3(0.58, 0.28, thickness)
	var rows := int(height / 0.3)
	for row in rows:
		var shift := 0.3 if row % 2 == 1 else 0.0
		var count := int(width / 0.6) + 1
		for i in count:
			var x := -width * 0.5 + 0.3 + i * 0.6 - shift
			if x < -width * 0.5 + 0.2 or x > width * 0.5 - 0.2:
				continue
			var skew := Vector3(0, 0, sin(i * 3.1 + row * 1.7) * 4.0) if (i + row) % 3 == 0 else Vector3.ZERO
			sketch.add(block, brick_dark if (i * 7 + row * 3) % 5 == 0 else brick, Vector3(x, 0.15 + row * 0.3, 0), skew)
	var mortar := BoxMesh.new()
	mortar.size = Vector3(width, height, thickness * 0.9)
	sketch.add(mortar, ModelKit.paint(MORTAR), Vector3(0, height * 0.5, 0))
	var glow := ModelKit.paint(CRACK, false, Color(0.9, 0.4, 0.1))
	for face: float in [-1.0, 1.0]:
		var points := PackedVector3Array([Vector3(-0.2, 0.3, 0), Vector3(0.15, 0.9, 0), Vector3(-0.1, 1.4, 0), Vector3(0.3, 2.0, 0), Vector3(0.1, height - 0.2, 0)])
		for i in points.size():
			points[i].z = face * (thickness * 0.5 + 0.01)
		sketch.add(ModelKit.tube("wall_crack_%d" % face, points, PackedFloat32Array([0.05, 0.04, 0.05, 0.035, 0.02]), 4), glow)
		var branch := PackedVector3Array([Vector3(0.15, 0.9, face * (thickness * 0.5 + 0.01)), Vector3(0.7, 1.1, face * (thickness * 0.5 + 0.01)), Vector3(1.0, 1.5, face * (thickness * 0.5 + 0.01))])
		sketch.add(ModelKit.tube("wall_crack_b_%d" % face, branch, PackedFloat32Array([0.04, 0.03, 0.015]), 4), glow)
	var instance := MeshInstance3D.new()
	instance.mesh = sketch.build("")
	_visual.add_child(instance)
	if _shape == null:
		_shape = CollisionShape3D.new()
		add_child(_shape)
	var box := BoxShape3D.new()
	box.size = Vector3(width, ArenaRoom.COLLISION_HEIGHT, thickness)
	_shape.shape = box
	_shape.position.y = ArenaRoom.COLLISION_HEIGHT * 0.5

