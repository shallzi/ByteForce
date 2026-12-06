class_name SnowSplat
extends MeshInstance3D

const LIFETIME := 5.0
const FADE_TIME := 1.0
const MAX_SPLATS := 40
const CORE := Color(1.0, 1.0, 1.0)
const RIM := Color(0.55, 0.66, 0.86)

static var _mesh: ArrayMesh
static var _material: StandardMaterial3D
static var _live: Array[SnowSplat] = []

var _age := 0.0


static func stick(parent: Node, at: Vector3, normal: Vector3, radius := 0.35) -> SnowSplat:
	if parent == null or not parent.is_inside_tree():
		return null
	while _live.size() >= MAX_SPLATS:
		var oldest: SnowSplat = _live.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()
	var splat := SnowSplat.new()
	splat.mesh = _splat_mesh()
	splat.material_override = _splat_material()
	splat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(splat)
	var up := normal.normalized() if normal.length() > 0.01 else Vector3.UP
	var side := up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
	var basis := Basis(side, up, side.cross(up).normalized()).orthonormalized()
	basis = basis.rotated(up, randf() * TAU)
	splat.global_transform = Transform3D(basis.scaled(Vector3.ONE * radius), at)
	_live.append(splat)
	return splat


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		_live.erase(self)
		queue_free()
		return
	transparency = clampf((_age - (LIFETIME - FADE_TIME)) / FADE_TIME, 0.0, 1.0)


func _exit_tree() -> void:
	_live.erase(self)


static func _splat_mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var sketch := ModelKit.Sketch.new()
	for layer: Array in [[1.0, RIM, -0.01], [0.82, CORE, 0.01]]:
		var outline := PackedVector2Array()
		var points := 18
		for i in points:
			var angle := TAU * i / points
			var reach: float = layer[0] * (1.0 if i % 3 != 0 else 1.35) * (0.85 + 0.15 * sin(i * 2.7))
			outline.append(Vector2(cos(angle), sin(angle)) * reach)
		var flat := ModelKit.extrude("snow_splat_%s" % layer[0], outline, 0.04)
		sketch.add(flat, ModelKit.paint(layer[1]), Vector3(0.0, layer[2], 0.0), Vector3(-90.0, 0.0, 0.0))
	_mesh = sketch.build("snow_splat")
	return _mesh


static func _splat_material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return _material

