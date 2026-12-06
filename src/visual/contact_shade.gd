class_name ContactShade

const SHADE := Color(0.03, 0.04, 0.14)

static var _band_material: StandardMaterial3D
static var _blob_material: StandardMaterial3D
static var _blob_mesh: QuadMesh


static func band_material() -> StandardMaterial3D:
	if _band_material == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.42, 0.58, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill_from = Vector2(0.0, 0.0)
		texture.fill_to = Vector2(0.0, 1.0)
		texture.width = 4
		texture.height = 64
		_band_material = _shade_material(texture, 0.5)
	return _band_material


static func add_wall_band(sketch: ModelKit.Sketch, center: Vector3, box_size: Vector3, reach := 1.1) -> void:
	var along_x := box_size.x >= box_size.z
	var plane := PlaneMesh.new()
	if along_x:
		plane.size = Vector2(box_size.x, box_size.z + reach * 2.0)
		sketch.add(plane, band_material(), center + Vector3(0.0, 0.025, 0.0))
	else:
		plane.size = Vector2(box_size.z, box_size.x + reach * 2.0)
		sketch.add(plane, band_material(), center + Vector3(0.0, 0.025, 0.0), Vector3(0.0, 90.0, 0.0))


static func make_blob(target: Node3D, radius: float) -> ContactBlob:
	if _blob_material == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(0.5, 0.0)
		texture.width = 64
		texture.height = 64
		_blob_material = _shade_material(texture, 0.55)
		_blob_mesh = QuadMesh.new()
		_blob_mesh.size = Vector2.ONE * 2.0
		_blob_mesh.orientation = PlaneMesh.FACE_Y
		_blob_mesh.material = _blob_material
	var blob := ContactBlob.new()
	blob.name = &"ContactBlob"
	blob.mesh = _blob_mesh
	blob.target = target
	blob.radius = radius
	blob.scale = Vector3.ONE * radius
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blob.top_level = true
	return blob


static func _shade_material(texture: Texture2D, alpha: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(SHADE, alpha)
	material.albedo_texture = texture
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_receive_shadows = true
	return material

