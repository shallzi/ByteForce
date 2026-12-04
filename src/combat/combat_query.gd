class_name CombatQuery
## Instant overlap checks for melee attacks. Querying the physics space
## directly (instead of keeping an Area3D around) gives results on the same
## frame the swing lands, which keeps hit timing exact.


## Everything hittable inside a sphere.
static func hittables_in_radius(from: Node3D, center: Vector3, radius: float, mask := Layers.ENEMIES) -> Array[Node3D]:
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, center)
	query.collision_mask = mask

	var found: Array[Node3D] = []
	for result in from.get_world_3d().direct_space_state.intersect_shape(query, 32):
		var body := result["collider"] as Node3D
		if body == null or found.has(body) or not body.has_method("take_hit"):
			continue
		if body.has_method("can_be_hit") and not body.can_be_hit():
			continue
		found.append(body)
	return found


## Same, limited to a cone in front of the attacker. Targets right next to
## the attacker always count, so point-blank swings never whiff.
static func hittables_in_arc(from: Node3D, center: Vector3, facing: Vector3, radius: float, arc_degrees: float) -> Array[Node3D]:
	var half_arc := deg_to_rad(arc_degrees) * 0.5
	var found: Array[Node3D] = []
	for body in hittables_in_radius(from, center, radius):
		var to_body := IsoMath.flat(body.global_position - center)
		if to_body.length() < 0.6 or facing.angle_to(to_body) <= half_arc:
			found.append(body)
	return found
