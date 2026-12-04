class_name IsoMath
## Helpers for the tilted isometric view. Gameplay happens on the XZ plane;
## Y is only used for gravity and visuals.


## Turns screen-space input (x = right, y = down) into a world direction, so
## "up" on the keyboard always means "up on the screen" whatever the camera yaw.
static func screen_to_world(input: Vector2, camera: Camera3D) -> Vector3:
	if input == Vector2.ZERO:
		return Vector3.ZERO
	var yaw := camera.global_rotation.y if camera else 0.0
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)


## Drops the vertical part of a vector.
static func flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)


## Yaw angle that makes a node's -Z axis (its "forward") look along direction.
static func yaw_of(direction: Vector3) -> float:
	return atan2(-direction.x, -direction.z)


## Point under the mouse cursor on a horizontal plane at the given height,
## or null if there is no camera or the ray misses the plane.
static func mouse_on_ground(viewport: Viewport, height: float) -> Variant:
	var camera := viewport.get_camera_3d()
	if camera == null:
		return null
	var mouse := viewport.get_mouse_position()
	var ground := Plane(Vector3.UP, height)
	return ground.intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
