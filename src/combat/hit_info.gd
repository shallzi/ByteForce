class_name HitInfo
extends RefCounted

var damage: int
var knockback: Vector3
var stagger_time: float
var knockdown: bool
var source: Node
var freeze := 0.0
var launch := 0.0
var air := false
var slam := false


func _init(p_damage := 1, p_knockback := Vector3.ZERO, p_stagger_time := 0.25, p_knockdown := false, p_source: Node = null) -> void:
	damage = p_damage
	knockback = p_knockback
	stagger_time = p_stagger_time
	knockdown = p_knockdown
	source = p_source

