extends Node

const TOON_SHADER: Shader = preload("res://src/visual/shaders/toon.gdshader")
const OUTLINE_SHADER: Shader = preload("res://src/visual/shaders/outline.gdshader")
const PAINT_NOISE: Texture2D = preload("res://assets/textures/paint_noise.png")

const OUTLINE_COLOR := Color(0.06, 0.07, 0.16)
const CHARACTER_OUTLINE := 0.045
const PROP_OUTLINE := 0.03
const OUTLINE_MAX_SIZE := 7.0
const SNOW_MIN_HEIGHT := 0.3
const HERO_RIM := Color(1.0, 0.82, 0.5)
const RIM := Color(0.75, 0.88, 1.0)
const FOE_RIM := Color(0.86, 0.94, 1.0)
const INDOORS_GROUP := &"indoors"

var enabled := true

var _materials := {}
var _pending: Array[MeshInstance3D] = []
var _see_through: Array[ShaderMaterial] = []
var _hero: Node3D


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)


func _process(_delta: float) -> void:
	if _see_through.is_empty():
		return
	if not is_instance_valid(_hero) or not _hero.is_inside_tree():
		_hero = get_tree().get_first_node_in_group(&"player") as Node3D
	var camera := get_viewport().get_camera_3d()
	var center := Vector3(0.0, -1000.0, 0.0)
	if _hero and camera and _hero.is_visible_in_tree():
		center = _hero.global_position + Vector3.UP * 0.9
	var forward := -camera.global_basis.z if camera else Vector3.FORWARD
	for material in _see_through:
		material.set_shader_parameter(&"see_through_center", center)
		material.set_shader_parameter(&"see_through_dir", forward)


func _on_node_added(node: Node) -> void:
	if not enabled or not node is MeshInstance3D:
		return
	if _pending.is_empty():
		_flush.call_deferred()
	_pending.append(node)


func _flush() -> void:
	for mesh_node in _pending:
		if is_instance_valid(mesh_node) and mesh_node.is_inside_tree():
			stylize(mesh_node)
	_pending.clear()


func stylize(mesh_node: MeshInstance3D) -> void:
	if mesh_node.mesh == null:
		return
	var body := _moving_body(mesh_node)
	var moving := body != null
	var hero := moving and (body.is_in_group(&"player") or body.is_in_group(&"hero"))
	var box := mesh_node.mesh is BoxMesh or mesh_node.mesh is PrismMesh
	var extent := mesh_node.get_aabb().size * mesh_node.global_basis.get_scale()
	var largest := extent[extent.max_axis_index()]
	var outline := 0.0
	if largest < OUTLINE_MAX_SIZE:
		var width := CHARACTER_OUTLINE if moving else PROP_OUTLINE
		outline = snappedf(minf(width, largest * 0.08), 0.005)
		if outline < 0.01:
			outline = 0.0
	if mesh_node.has_meta(&"outline"):
		outline = mesh_node.get_meta(&"outline")
	var snow := not moving and extent.y > SNOW_MIN_HEIGHT and not _is_indoors(mesh_node)
	var rest := mesh_node.has_meta(&"brush_rest")
	var see := mesh_node.has_meta(&"see_through")

	if mesh_node.material_override:
		var toon := _toon_for(mesh_node.material_override, moving, hero, box, outline, snow, rest, see)
		if toon:
			mesh_node.material_override = toon
		return
	for surface in mesh_node.mesh.get_surface_count():
		var toon := _toon_for(mesh_node.get_active_material(surface), moving, hero, box, outline, snow, rest, see)
		if toon:
			mesh_node.set_surface_override_material(surface, toon)


func _toon_for(source: Material, moving: bool, hero: bool, box: bool, outline: float, snow: bool, rest := false,
		see := false) -> ShaderMaterial:
	var base := source as BaseMaterial3D
	if base == null or base.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED \
			or base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return null
	var gloss := 0.8 if base.metallic > 0.3 or base.roughness < 0.3 else 0.0
	var emission := base.emission * base.emission_energy_multiplier if base.emission_enabled else Color.BLACK
	var key := "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [base.albedo_color.to_html(), emission.to_html(), gloss,
			moving, hero, box, outline, snow, base.albedo_color.a, base.vertex_color_use_as_albedo, rest,
			base.has_meta(&"vertex_look"), see]
	if _materials.has(key):
		return _materials[key]

	var toon := ShaderMaterial.new()
	toon.shader = TOON_SHADER
	toon.set_shader_parameter(&"albedo", base.albedo_color)
	toon.set_shader_parameter(&"vertex_albedo", base.vertex_color_use_as_albedo)
	toon.set_shader_parameter(&"emission", emission)
	toon.set_shader_parameter(&"gloss", gloss)
	toon.set_shader_parameter(&"paint_noise", PAINT_NOISE)
	toon.set_shader_parameter(&"brush_local", moving)
	toon.set_shader_parameter(&"brush_rest", rest)
	toon.set_shader_parameter(&"vertex_look", base.has_meta(&"vertex_look"))
	toon.set_shader_parameter(&"brush_scale", 1.1 if moving else 0.35)
	toon.set_shader_parameter(&"rim_strength", (0.5 if hero else 0.85) if moving else 0.12)
	toon.set_shader_parameter(&"rim_color", HERO_RIM if hero else (FOE_RIM if moving else RIM))
	toon.set_shader_parameter(&"lacquer", 1.0 if hero else 0.0)
	toon.set_shader_parameter(&"snow_cover", 1.0 if snow else 0.0)
	if see:
		toon.set_shader_parameter(&"see_through", true)
		_see_through.append(toon)
	if outline > 0.0:
		toon.next_pass = outline_material(outline, box)
	_materials[key] = toon
	return toon


func skin_outline_material() -> ShaderMaterial:
	var key := "outline|skin"
	if not _materials.has(key):
		var line := ShaderMaterial.new()
		line.shader = OUTLINE_SHADER
		line.set_shader_parameter(&"outline_color", OUTLINE_COLOR)
		line.set_shader_parameter(&"width_from_vertex", true)
		_materials[key] = line
	return _materials[key]


func outline_material(width: float, box := false) -> ShaderMaterial:
	var key := "outline|%s|%s" % [width, box]
	if _materials.has(key):
		return _materials[key]
	var line := ShaderMaterial.new()
	line.shader = OUTLINE_SHADER
	line.set_shader_parameter(&"outline_color", OUTLINE_COLOR)
	line.set_shader_parameter(&"width", width)
	line.set_shader_parameter(&"box_mode", box)
	_materials[key] = line
	return line


func character_outline_width(largest: float) -> float:
	var width := snappedf(minf(CHARACTER_OUTLINE, largest * 0.08), 0.005)
	return width if width >= 0.01 else 0.0


func _moving_body(node: Node) -> Node:
	var parent := node.get_parent()
	while parent:
		if parent is CharacterBody3D or parent is RigidBody3D or (parent is Area3D and not parent is SurfaceZone):
			return parent
		parent = parent.get_parent()
	return null


func _is_indoors(node: Node) -> bool:
	var parent := node.get_parent()
	while parent:
		if parent.is_in_group(INDOORS_GROUP):
			return true
		parent = parent.get_parent()
	return false

