@tool
class_name Staircase
extends Node3D

const FADE_TIME := 0.35
const STONE := Color(0.5, 0.48, 0.56)
const STONE_DARK := Color(0.32, 0.3, 0.38)
const GLOW := Color(1.0, 0.85, 0.45)

@export var destination: Node3D
@export var floor_index := 2
@export var title_key := "FLOOR_2"
@export var background := Color(0.18, 0.1, 0.06)
@export var ambient := Color(1.0, 0.75, 0.5)
@export var ambient_energy := 0.45
@export var sun_color := Color(1.0, 0.85, 0.7)
@export var sun_energy := 0.45
@export var width := 4.0

var _busy := false


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		return
	var trigger := Area3D.new()
	trigger.collision_layer = 0
	trigger.collision_mask = Layers.PLAYER
	trigger.monitorable = false
	var box := BoxShape3D.new()
	box.size = Vector3(width, 2.0, 1.2)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = Vector3(0, 1.0, 0.4)
	trigger.add_child(shape)
	add_child(trigger)
	trigger.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	var player := body as Player
	if player == null or _busy or destination == null or not player.is_alive():
		return
	climb(player)


func climb(player: Player) -> void:
	_busy = true
	Audio.play(&"stairs", 0.0)
	var curtain := CanvasLayer.new()
	curtain.layer = 90
	var rect := ColorRect.new()
	rect.color = Color(0.03, 0.03, 0.08, 0.0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.add_child(rect)
	get_tree().current_scene.add_child(curtain)
	var tween := curtain.create_tween()
	tween.tween_property(rect, "color:a", 1.0, FADE_TIME)
	tween.tween_callback(_arrive.bind(player))
	tween.tween_interval(0.15)
	tween.tween_property(rect, "color:a", 0.0, FADE_TIME)
	tween.tween_callback(curtain.queue_free)
	tween.tween_callback(func() -> void: _busy = false)


func _arrive(player: Player) -> void:
	if not is_instance_valid(player):
		return
	player.global_position = destination.global_position
	player.velocity = Vector3.ZERO
	var camera := get_viewport().get_camera_3d() as IsoCamera
	if camera:
		camera.snap()
	apply_mood()
	Bullets.clear_all(get_tree(), false)
	Events.floor_entered.emit(floor_index, title_key)


func apply_mood() -> void:
	var scene := get_tree().current_scene
	var world := scene.get_node_or_null(^"WorldEnvironment") as WorldEnvironment
	if world and world.environment:
		var environment := world.environment.duplicate() as Environment
		world.environment = environment
		environment.background_color = background
		environment.ambient_light_color = ambient
		environment.ambient_light_energy = ambient_energy
	var sun := scene.get_node_or_null(^"Sun") as DirectionalLight3D
	if sun:
		sun.light_color = sun_color
		sun.light_energy = sun_energy


func _build() -> void:
	var old := get_node_or_null(^"Steps")
	if old:
		old.free()
	var steps := Node3D.new()
	steps.name = "Steps"
	add_child(steps)
	var sketch := ModelKit.Sketch.new()
	var stone := ModelKit.paint(STONE)
	var dark := ModelKit.paint(STONE_DARK)
	for i in 6:
		var step := BoxMesh.new()
		step.size = Vector3(width, 0.25 * (i + 1), 0.6)
		sketch.add(step, stone if i % 2 == 0 else dark, Vector3(0, 0.125 * (i + 1), -0.3 - i * 0.6))
	var arch := BoxMesh.new()
	arch.size = Vector3(width + 1.2, 3.6, 0.6)
	sketch.add(arch, dark, Vector3(0, 1.8, -4.0))
	var hole := BoxMesh.new()
	hole.size = Vector3(width - 0.4, 2.6, 0.2)
	sketch.add(hole, ModelKit.paint(Color(0.02, 0.02, 0.05)), Vector3(0, 2.2, -3.65))
	var arrow := ModelKit.extrude("stairs_arrow", PackedVector2Array([
		Vector2(-0.25, 0.0), Vector2(0.25, 0.0), Vector2(0.25, 0.5), Vector2(0.55, 0.5), Vector2(0.0, 1.0), Vector2(-0.55, 0.5), Vector2(-0.25, 0.5)]), 0.08)
	sketch.add(arrow, ModelKit.paint(GLOW, false, Color(0.9, 0.6, 0.15)), Vector3(0, 3.9, -3.6))
	var instance := MeshInstance3D.new()
	instance.mesh = sketch.build("")
	steps.add_child(instance)
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var wall := BoxShape3D.new()
	wall.size = Vector3(width + 1.2, ArenaRoom.COLLISION_HEIGHT, 3.2)
	var shape := CollisionShape3D.new()
	shape.shape = wall
	shape.position = Vector3(0, ArenaRoom.COLLISION_HEIGHT * 0.5, -2.6)
	body.add_child(shape)
	steps.add_child(body)

