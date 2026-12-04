class_name ModelKit
## "Modelling in code": smooth stylized meshes from a few numbers.
##
##   lathe()     a turned shape (body, hat, boot, pillar) from a side profile
##   ellipsoid() a smooth egg / sphere / pillow
##   tube()      a tapered tube along a curve (arm, tail, plume, rail)
##   extrude()   a flat outline with thickness (blade, crown tooth, banner)
##   arc_band()  a flat ring segment (saber slash, track)
##
## Every builder takes a cache key: the mesh is made once and shared by all
## instances (ten mice cost one set of meshes). Normals are smooth, which
## suits the toon shader and its outline. Triangles are oriented from the
## intended outward normal, so no builder has to think about winding.

static var _meshes := {}
static var _materials := {}


## Shared plain material; ArtStyle turns it into the toon look at runtime.
static func paint(color: Color, gloss := false, emission := Color.BLACK) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [color.to_html(), gloss, emission.to_html()]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.25 if gloss else 0.9
	material.metallic = 0.5 if gloss else 0.0
	if emission != Color.BLACK:
		material.emission_enabled = true
		material.emission = emission
	_materials[key] = material
	return material


## A MeshInstance3D child with the given mesh and material, placed at `at`.
static func part(parent: Node3D, mesh: Mesh, material: Material, at := Vector3.ZERO,
		rotation_degrees := Vector3.ZERO, scale := Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.rotation_degrees = rotation_degrees
	instance.scale = scale
	parent.add_child(instance)
	return instance


## An empty joint to hang parts on and rotate in animations.
static func joint(parent: Node3D, joint_name: String, at := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.name = joint_name
	node.position = at
	parent.add_child(node)
	return node


static func cached(key: String) -> ArrayMesh:
	return _meshes.get(key)


static func store(key: String, mesh: ArrayMesh) -> ArrayMesh:
	_meshes[key] = mesh
	return mesh


## Bakes many parts into one mesh, one surface per material: a whole prop
## (a fir, a lamp, a fence) is one node and a few draw calls, not dozens.
##
##   var sketch := ModelKit.Sketch.new()
##   sketch.add(ModelKit.lathe(...), ModelKit.paint(GREEN), Vector3(0, 1, 0))
##   ModelKit.part(self, sketch.build("fir_2"), null)
class Sketch:
	var _groups := {}  # Material -> [positions, normals, uvs, indices]
	var _order: Array[Material] = []

	func add(mesh: Mesh, material: Material, at := Vector3.ZERO, rotation_degrees := Vector3.ZERO,
			scale := Vector3.ONE) -> void:
		var basis := Basis.from_euler(rotation_degrees * (PI / 180.0)) * Basis.from_scale(scale)
		add_transformed(mesh, material, Transform3D(basis, at))

	func add_transformed(mesh: Mesh, material: Material, xform: Transform3D) -> void:
		if not _groups.has(material):
			_groups[material] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedInt32Array()]
			_order.append(material)
		var group: Array = _groups[material]
		var normal_basis := xform.basis.inverse().transposed()
		var mirrored := xform.basis.determinant() < 0.0
		for surface in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var uvs = arrays[Mesh.ARRAY_TEX_UV]
			var indices = arrays[Mesh.ARRAY_INDEX]
			var base: int = group[0].size()
			for i in positions.size():
				group[0].append(xform * positions[i])
				group[1].append((normal_basis * normals[i]).normalized())
				group[2].append(uvs[i] if uvs != null else Vector2.ZERO)
			if indices == null:
				indices = PackedInt32Array(range(positions.size()))
			for t in range(0, indices.size(), 3):
				if mirrored:
					group[3].append_array([base + indices[t], base + indices[t + 2], base + indices[t + 1]])
				else:
					group[3].append_array([base + indices[t], base + indices[t + 1], base + indices[t + 2]])

	## Cached under `key` for the next prop of the same kind; an empty key
	## builds a one-off mesh (a room's floor) that is not kept.
	func build(key: String) -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for material in _order:
			var group: Array = _groups[material]
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = group[0]
			arrays[Mesh.ARRAY_NORMAL] = group[1]
			arrays[Mesh.ARRAY_TEX_UV] = group[2]
			arrays[Mesh.ARRAY_INDEX] = group[3]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(mesh.get_surface_count() - 1, material)
		return mesh if key.is_empty() else ModelKit.store(key, mesh)


# --- Builders -----------------------------------------------------------------

## Surface of revolution around +Y. `profile` holds (radius, height) points
## from bottom to top; a radius of 0 closes that end. `squash` scales the
## cross-section (x, z), e.g. (1, 0.7) for a chest that is wider than deep.
static func lathe(key: String, profile: PackedVector2Array, segments := 16, squash := Vector2.ONE) -> ArrayMesh:
	if _meshes.has(key):
		return _meshes[key]
	var builder := _Builder.new()
	var count := profile.size()
	var rings: Array[PackedInt32Array] = []
	for i in count:
		var previous := profile[maxi(i - 1, 0)]
		var next := profile[mini(i + 1, count - 1)]
		var tangent := (next - previous).normalized()
		var normal_2d := Vector2(tangent.y, -tangent.x)  # Outward in (radius, height).
		var ring := PackedInt32Array()
		for j in segments + 1:
			var angle := TAU * j / segments
			var c := cos(angle)
			var s := sin(angle)
			var point := Vector3(c * profile[i].x * squash.x, profile[i].y, s * profile[i].x * squash.y)
			var normal := Vector3(c * normal_2d.x / squash.x, normal_2d.y, s * normal_2d.x / squash.y).normalized()
			ring.append(builder.vertex(point, normal, Vector2(float(j) / segments, float(i) / (count - 1))))
		rings.append(ring)
	for i in count - 1:
		for j in segments:
			builder.quad(rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1])
	if profile[0].x > 0.001:
		builder.cap(profile[0].y, profile[0].x, squash, segments, -1.0)
	if profile[count - 1].x > 0.001:
		builder.cap(profile[count - 1].y, profile[count - 1].x, squash, segments, 1.0)
	_meshes[key] = builder.commit()
	return _meshes[key]


## Smooth ellipsoid centred on the origin.
static func ellipsoid(key: String, radii: Vector3, segments := 14, rings := 9) -> ArrayMesh:
	if _meshes.has(key):
		return _meshes[key]
	var profile := PackedVector2Array()
	for i in rings + 1:
		var t := PI * float(i) / rings
		profile.append(Vector2(sin(t) * radii.x, -cos(t) * radii.y))
	return lathe(key, profile, segments, Vector2(1.0, radii.z / radii.x))


## Tapered tube through `points` (radius per point). Ends with radius 0 come
## to a point; others get flat caps.
static func tube(key: String, points: PackedVector3Array, radii: PackedFloat32Array, segments := 8) -> ArrayMesh:
	if _meshes.has(key):
		return _meshes[key]
	var builder := _Builder.new()
	var count := points.size()
	var tangents: Array[Vector3] = []
	for i in count:
		tangents.append((points[mini(i + 1, count - 1)] - points[maxi(i - 1, 0)]).normalized())
	# Parallel transport keeps the rings from twisting along the curve.
	var side := tangents[0].cross(Vector3.UP if absf(tangents[0].y) < 0.9 else Vector3.RIGHT).normalized()
	var rings: Array[PackedInt32Array] = []
	for i in count:
		side = (side - tangents[i] * side.dot(tangents[i])).normalized()
		var other := side.cross(tangents[i])
		var ring := PackedInt32Array()
		for j in segments + 1:
			var angle := TAU * j / segments
			var normal := (side * cos(angle) + other * sin(angle)).normalized()
			ring.append(builder.vertex(points[i] + normal * radii[i], normal, Vector2(float(j) / segments, float(i) / (count - 1))))
		rings.append(ring)
	for i in count - 1:
		for j in segments:
			builder.quad(rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1])
	for end in [0, count - 1]:
		if radii[end] > 0.001:
			var outward: Vector3 = -tangents[0] if end == 0 else tangents[count - 1]
			var center := builder.vertex(points[end], outward, Vector2(0.5, 0.5))
			var cap := PackedInt32Array()
			for j in segments + 1:
				cap.append(builder.vertex(builder.position(rings[end][j]), outward, Vector2.ZERO))
			for j in segments:
				builder.triangle(center, cap[j], cap[j + 1], outward)
	_meshes[key] = builder.commit()
	return _meshes[key]


## A flat outline (in the XY plane) given `depth` along Z, with soft side normals.
static func extrude(key: String, outline: PackedVector2Array, depth: float) -> ArrayMesh:
	if _meshes.has(key):
		return _meshes[key]
	var builder := _Builder.new()
	var half := depth * 0.5
	var triangles := Geometry2D.triangulate_polygon(outline)
	for face: float in [1.0, -1.0]:
		var normal := Vector3(0.0, 0.0, face)
		var ids := PackedInt32Array()
		for point in outline:
			ids.append(builder.vertex(Vector3(point.x, point.y, half * face), normal, point))
		for t in range(0, triangles.size(), 3):
			builder.triangle(ids[triangles[t]], ids[triangles[t + 1]], ids[triangles[t + 2]], normal)
	var clockwise := Geometry2D.is_polygon_clockwise(outline)
	var count := outline.size()
	for i in count:
		var a := outline[i]
		var b := outline[(i + 1) % count]
		var edge := (b - a).normalized()
		var out_2d := Vector2(edge.y, -edge.x) if not clockwise else Vector2(-edge.y, edge.x)
		var normal := Vector3(out_2d.x, out_2d.y, 0.0)
		var ids := [
			builder.vertex(Vector3(a.x, a.y, half), normal, Vector2.ZERO),
			builder.vertex(Vector3(b.x, b.y, half), normal, Vector2.ZERO),
			builder.vertex(Vector3(b.x, b.y, -half), normal, Vector2.ZERO),
			builder.vertex(Vector3(a.x, a.y, -half), normal, Vector2.ZERO),
		]
		builder.quad(ids[0], ids[1], ids[2], ids[3])
	_meshes[key] = builder.commit()
	return _meshes[key]


## Flat ring segment on the XZ plane facing up, from angle 0 to `angle`
## (radians, counter-clockwise seen from above, starting at -Z). UV.x runs
## along the arc (0..1), UV.y across it (inner 0, outer 1).
static func arc_band(key: String, inner: float, outer: float, angle: float, segments := 24) -> ArrayMesh:
	if _meshes.has(key):
		return _meshes[key]
	var builder := _Builder.new()
	var previous := PackedInt32Array()
	for i in segments + 1:
		var t := float(i) / segments
		var direction := Vector3.FORWARD.rotated(Vector3.UP, angle * t)
		var pair := PackedInt32Array([
			builder.vertex(direction * inner, Vector3.UP, Vector2(t, 0.0)),
			builder.vertex(direction * outer, Vector3.UP, Vector2(t, 1.0)),
		])
		if i > 0:
			builder.quad(previous[0], previous[1], pair[1], pair[0])
		previous = pair
	_meshes[key] = builder.commit()
	return _meshes[key]


## Builds index arrays; every triangle is turned to face its intended normal.
class _Builder:
	var _positions := PackedVector3Array()
	var _normals := PackedVector3Array()
	var _uvs := PackedVector2Array()
	var _indices := PackedInt32Array()

	func vertex(position_: Vector3, normal: Vector3, uv: Vector2) -> int:
		_positions.append(position_)
		_normals.append(normal)
		_uvs.append(uv)
		return _positions.size() - 1

	func position(index: int) -> Vector3:
		return _positions[index]

	## Godot treats clockwise triangles as front faces: with the right-hand
	## rule their normal points into the surface, so flip if it points out.
	func triangle(a: int, b: int, c: int, outward := Vector3.ZERO) -> void:
		var pa := _positions[a]
		var geometric := (_positions[b] - pa).cross(_positions[c] - pa)
		if geometric.length_squared() < 1e-14:
			return
		if outward == Vector3.ZERO:
			outward = _normals[a] + _normals[b] + _normals[c]
		if geometric.dot(outward) > 0.0:
			_indices.append_array([a, c, b])
		else:
			_indices.append_array([a, b, c])

	func quad(a: int, b: int, c: int, d: int) -> void:
		triangle(a, b, c)
		triangle(a, c, d)

	func cap(height: float, radius: float, squash: Vector2, segments: int, side: float) -> void:
		var normal := Vector3(0.0, side, 0.0)
		var center := vertex(Vector3(0.0, height, 0.0), normal, Vector2(0.5, 0.5))
		var ring := PackedInt32Array()
		for j in segments + 1:
			var angle := TAU * j / segments
			ring.append(vertex(Vector3(cos(angle) * radius * squash.x, height, sin(angle) * radius * squash.y), normal, Vector2.ZERO))
		for j in segments:
			triangle(center, ring[j], ring[j + 1], normal)

	func commit() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _positions
		arrays[Mesh.ARRAY_NORMAL] = _normals
		arrays[Mesh.ARRAY_TEX_UV] = _uvs
		arrays[Mesh.ARRAY_INDEX] = _indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh
