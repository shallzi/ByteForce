class_name IsoMath


static func screen_to_world(input: Vector2, camera: Camera3D) -> Vector3:
	if input == Vector2.ZERO:
		return Vector3.ZERO
	var yaw := camera.global_rotation.y if camera else 0.0
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)


static func flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)


static func yaw_of(direction: Vector3) -> float:
	return atan2(-direction.x, -direction.z)


static func mouse_on_ground(viewport: Viewport, height: float) -> Variant:
	var camera := viewport.get_camera_3d()
	if camera == null:
		return null
	var mouse := viewport.get_mouse_position()
	var ground := Plane(Vector3.UP, height)
	return ground.intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))

