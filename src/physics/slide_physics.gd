class_name SlidePhysics

const DEFAULT_SURFACE: SurfaceProfile = preload("res://src/physics/surfaces/snow.tres")


static func steer(velocity: Vector3, desired: Vector3, acceleration: float, surface: SurfaceProfile, delta: float) -> Vector3:
	var planar := IsoMath.flat(velocity)
	planar = planar.move_toward(desired * surface.speed_multiplier, acceleration * surface.grip * delta)
	return Vector3(planar.x, velocity.y, planar.z)


static func coast(velocity: Vector3, surface: SurfaceProfile, delta: float) -> Vector3:
	var planar := IsoMath.flat(velocity)
	planar = planar.move_toward(Vector3.ZERO, surface.friction * delta)
	return Vector3(planar.x, velocity.y, planar.z)

