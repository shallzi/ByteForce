class_name AnimationBridge
extends Node

@export var tree: AnimationTree
@export var player: AnimationPlayer
@export var blend_time := 0.12
@export var fallbacks := {
	&"skate": &"run", &"fall": &"jump", &"ride_attack": &"attack_5",
	&"attack_2": &"attack_1", &"attack_3": &"attack_1", &"attack_4": &"attack_1",
	&"attack_5": &"attack_1", &"pause_1": &"attack_2", &"pause_finisher": &"attack_5",
	&"air_1": &"attack_1", &"air_3": &"attack_5",
	&"launcher": &"attack_1", &"helm_breaker_land": &"helm_breaker", &"helm_breaker": &"fall",
	&"surf_slash": &"ride_attack", &"grand_waltz": &"attack_5", &"throw": &"idle",
	&"taunt": &"idle", &"ride": &"idle", &"hurt": &"idle", &"death": &"idle",
}

@onready var _source: Player = get_parent() as Player


func _ready() -> void:
	if _source == null:
		push_warning("AnimationBridge must be a child of the Player")
		return
	_source.animation_changed.connect(play)
	play(_source.current_animation())


func play(animation: StringName) -> void:
	var name := _resolve(animation)
	if name == &"":
		return
	if tree:
		var playback := tree.get(&"parameters/playback") as AnimationNodeStateMachinePlayback
		if playback:
			playback.travel(name)
	elif player:
		player.play(name, blend_time)


func _resolve(animation: StringName) -> StringName:
	var name := animation
	for i in 4:
		if _has(name):
			return name
		name = fallbacks.get(name, &"")
		if name == &"":
			break
	return &""


func _has(name: StringName) -> bool:
	if tree:
		var machine := tree.tree_root as AnimationNodeStateMachine
		return machine != null and machine.has_node(name)
	return player != null and player.has_animation(name)

