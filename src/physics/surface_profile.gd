@tool
class_name SurfaceProfile
extends Resource
## How a kind of ground feels under boots (and under sliding mice).
##
## grip     — share of a body's acceleration available for changing velocity.
##            1.0 = full control (packed snow); ~0.2 = ice, momentum wins.
## friction — deceleration in m/s² for bodies that slide freely, e.g. a mouse
##            launched by the saber finisher. Low friction = long slides.

## Translation key shown in the debug overlay.
@export var display_name := "SURFACE_SNOW"
@export_range(0.05, 1.0) var grip := 1.0
@export var friction := 18.0
## Scales top walking speed (deep drifts slow everyone down).
@export var speed_multiplier := 1.0

@export_group("Visual")
## Shader material for the patch (ice, drift); each zone gets its own copy.
## Without one the patch is drawn as a plain box of `color`.
@export var material: ShaderMaterial
## > 0: the patch is a rounded mound this high (snowdrifts) instead of a slab.
@export var mound_height := 0.0
@export var color := Color(0.8, 0.84, 0.92)
@export var visual_height := 0.04
