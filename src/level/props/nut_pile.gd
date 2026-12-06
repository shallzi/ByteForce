@tool
class_name NutPile
extends Node3D

const NUT := Color(0.6, 0.4, 0.2)
const NUT_DARK := Color(0.42, 0.27, 0.13)
const BASKET := Color(0.55, 0.38, 0.2)

@export var reach := 2.0


func _ready() -> void:
	var mesh := ModelKit.cached("nut_pile")
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		sketch.add(ModelKit.lathe("nut_basket", PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.6, 0.0), Vector2(0.75, 0.35), Vector2(0.7, 0.38), Vector2(0.55, 0.06), Vector2(0.0, 0.06)]), 14),
			ModelKit.paint(BASKET))
		var nut := ModelKit.ellipsoid("pile_nut", Vector3(0.17, 0.15, 0.18), 9, 6)
		var spots := [Vector3(0, 0.45, 0), Vector3(0.3, 0.3, 0.1), Vector3(-0.28, 0.3, 0.12), Vector3(0.05, 0.3, -0.3),
			Vector3(-0.1, 0.3, 0.32), Vector3(0.15, 0.6, 0.1), Vector3(-0.15, 0.58, -0.08)]
		for i in spots.size():
			sketch.add(nut, ModelKit.paint(NUT if i % 2 == 0 else NUT_DARK), spots[i], Vector3(i * 30, i * 50, 0))
		mesh = sketch.build("nut_pile")
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	add_child(instance)
	if Engine.is_editor_hint():
		return
	add_to_group(&"interactables")
	var label := Label3D.new()
	label.text = "PROMPT_NUT_LABEL"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font = Typography.font(&"strong")
	label.font_size = 40
	label.outline_size = 10
	label.pixel_size = 0.006
	label.modulate = Color(1.0, 0.85, 0.55)
	label.position = Vector3(0, 1.3, 0)
	add_child(label)


func can_interact(player: Player) -> bool:
	return not is_instance_valid(player.held_item)


func prompt_key() -> String:
	return "PROMPT_NUT"


func interact(player: Player) -> void:
	if not can_interact(player):
		return
	player.start_scoop()
	Audio.play(&"nut_crack", 0.1, 2.0)
	Fx.callout(player.global_position + Vector3.UP * 2.6, "CALLOUT_CRACK", Color(1.0, 0.8, 0.45), 0.8)
	NutBomb.give(player)

