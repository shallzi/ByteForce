class_name SlidePhysics
## Shared movement math for everything that moves over snow and ice.
##
## Bodies keep their horizontal velocity between frames; the surface only
## decides how quickly that velocity may change. This one rule gives us
## skidding on ice, sticky snowdrifts and long slides of knocked-down mice.

const DEFAULT_SURFACE: SurfaceProfile = preload("res://src/physics/surfaces/snow.tres")


## For a body that actively moves (walking Nutcracker, chasing mouse):
## velocity bends toward the desired one, limited by acceleration × grip.
## On ice grip is low, so turning and stopping take a while.
static func steer(velocity: Vector3, desired: Vector3, acceleration: float, surface: SurfaceProfile, delta: float) -> Vector3:
	var planar := IsoMath.flat(velocity)
	planar = planar.move_toward(desired * surface.speed_multiplier, acceleration * surface.grip * delta)
	return Vector3(planar.x, velocity.y, planar.z)


## For a passive body (knocked down, staggered, dead): only friction slows it.
static func coast(velocity: Vector3, surface: SurfaceProfile, delta: float) -> Vector3:
	var planar := IsoMath.flat(velocity)
	planar = planar.move_toward(Vector3.ZERO, surface.friction * delta)
	return Vector3(planar.x, velocity.y, planar.z)
