class_name SnowSpray
extends CPUParticles3D
## Kicks up snow from under a body while it slides fast, and leaves a skid
## trail behind it: grooves in snow, white scratches on ice.
## Works under any CharacterBody3D parent (the Nutcracker, mice).

const TRAIL_STEP := 0.3
const SNOW_MARK := Color(0.36, 0.43, 0.72, 0.5)
const ICE_MARK := Color(0.93, 0.97, 1.0, 0.7)
## Mark heights: above room floors (0.02) and above ice slabs (0.045).
const SNOW_MARK_HEIGHT := 0.03
const ICE_MARK_HEIGHT := 0.06

@export var min_speed := 4.5
@export_group("Skid trail")
## Snow only takes a groove at dash speed; ice scratches even when gliding.
@export var trail_min_speed := 7.5
@export var ice_trail_min_speed := 2.5
@export var trail_width := 0.32
## > 0: two parallel lines this far apart (the Nutcracker's skate blades).
@export var trail_gap := 0.0

var _last_mark := Vector3.ZERO
var _marking := false

@onready var _body: CharacterBody3D = get_parent()
@onready var _sensor: SurfaceSensor = _body.get_node_or_null(^"SurfaceSensor")


func _physics_process(_delta: float) -> void:
	var speed := IsoMath.flat(_body.velocity).length()
	var should_emit := speed > min_speed
	if should_emit != emitting:
		emitting = should_emit
	_update_trail(speed)


func _update_trail(speed: float) -> void:
	var surface := _sensor.current if _sensor else null
	var on_ice := surface != null and surface.grip < 0.5
	var in_drift := surface != null and surface.mound_height > 0.0
	var feet := _body.global_position
	var grounded := feet.y < 0.2
	if in_drift or not grounded or speed < (ice_trail_min_speed if on_ice else trail_min_speed):
		_marking = false
		return
	if not _marking:
		_marking = true
		_last_mark = feet
		return
	if feet.distance_to(_last_mark) < TRAIL_STEP:
		return
	var color := ICE_MARK if on_ice else SNOW_MARK
	var height := ICE_MARK_HEIGHT if on_ice else SNOW_MARK_HEIGHT
	if trail_gap > 0.0:
		var side := Vector3.UP.cross(feet - _last_mark).normalized() * trail_gap * 0.5
		Fx.skid_mark(_last_mark + side, feet + side, trail_width, color, height)
		Fx.skid_mark(_last_mark - side, feet - side, trail_width, color, height)
	else:
		Fx.skid_mark(_last_mark, feet, trail_width, color, height)
	_last_mark = feet
