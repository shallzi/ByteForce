@tool
class_name SurfaceProfile
extends Resource

@export var display_name := "SURFACE_SNOW"
@export_range(0.05, 1.0) var grip := 1.0
@export var friction := 18.0
@export var speed_multiplier := 1.0

@export_group("Visual")
@export var material: ShaderMaterial
@export var mound_height := 0.0
@export var color := Color(0.8, 0.84, 0.92)
@export var visual_height := 0.04

