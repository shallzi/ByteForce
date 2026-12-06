class_name Pickup
extends Area3D

enum Kind { RANDOM, MANDARIN, BAURSAK }

const MANDARIN_HEAL := 6
const BAURSAK_HEAL := 8
const LIFETIME := 18.0

var kind := Kind.RANDOM

var _visual: Node3D
var _time := 0.0
var _taken := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	monitorable = false
	var sphere := SphereShape3D.new()
	sphere.radius = 0.7
	var shape := CollisionShape3D.new()
	shape.shape = sphere
	shape.position.y = 0.5
	add_child(shape)
	_visual = Node3D.new()
	add_child(_visual)
	if kind == Kind.RANDOM:
		kind = Kind.MANDARIN if randf() < 0.5 else Kind.BAURSAK
	if kind == Kind.MANDARIN:
		_build_mandarin()
	else:
		_build_baursaks()
	body_entered.connect(_on_body_entered)
	_visual.scale = Vector3.ONE * 0.2
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func spawn(parent: Node, at: Vector3, treat_kind := Kind.RANDOM) -> Pickup:
	if parent == null:
		return null
	var treat := Pickup.new()
	treat.kind = treat_kind
	treat.position = (parent as Node3D).to_local(at) if parent is Node3D else at
	parent.add_child.call_deferred(treat)
	return treat


func _process(delta: float) -> void:
	_time += delta
	_visual.position.y = 0.55 + sin(_time * 3.0) * 0.12
	_visual.rotation.y += delta * 1.8
	if _time > LIFETIME - 3.0:
		_visual.visible = fmod(_time, 0.2) < 0.13
	if _time > LIFETIME:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	var player := body as Player
	if _taken or player == null or not player.is_alive():
		return
	_taken = true
	var amount := MANDARIN_HEAL if kind == Kind.MANDARIN else BAURSAK_HEAL
	player.heal(amount)
	Audio.play(&"pickup", 0.05)
	Fx.callout(global_position + Vector3.UP * 1.6, tr("PICKUP_HEAL") % amount, Color(1.0, 0.75, 0.35), 0.7)
	queue_free()


func _build_mandarin() -> void:
	var sketch := ModelKit.Sketch.new()
	var key := "pickup_mandarin"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		sketch.add(ModelKit.ellipsoid("mandarin", Vector3(0.24, 0.2, 0.24), 12, 8), ModelKit.paint(Color(1.0, 0.55, 0.1)))
		sketch.add(ModelKit.lathe("mandarin_stem", PackedVector2Array([Vector2(0.03, 0.18), Vector2(0.02, 0.26)]), 5), ModelKit.paint(Color(0.3, 0.22, 0.1)))
		sketch.add(ModelKit.extrude("mandarin_leaf", PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.08, 0.05), Vector2(0.2, 0.04), Vector2(0.09, -0.03),
		]), 0.015), ModelKit.paint(Color(0.2, 0.6, 0.25)), Vector3(0.02, 0.24, 0), Vector3(-20, 0, 20))
		mesh = sketch.build(key)
	ModelKit.part(_visual, mesh, null)


func _build_baursaks() -> void:
	var sketch := ModelKit.Sketch.new()
	var key := "pickup_baursak"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var puff := ModelKit.ellipsoid("baursak", Vector3(0.14, 0.11, 0.14), 8, 6)
		var dough := ModelKit.paint(Color(0.88, 0.58, 0.26))
		sketch.add(puff, dough, Vector3(-0.1, 0.0, 0.06), Vector3(0, 30, 10))
		sketch.add(puff, dough, Vector3(0.12, 0.0, 0.02), Vector3(0, -20, -8))
		sketch.add(puff, dough, Vector3(0.0, 0.0, -0.13), Vector3(0, 60, 0))
		sketch.add(puff, dough, Vector3(0.0, 0.17, 0.0), Vector3(15, 10, 0), Vector3(0.9, 0.9, 0.9))
		mesh = sketch.build(key)
	ModelKit.part(_visual, mesh, null)

