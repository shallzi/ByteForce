extends Node
## Gives the whole game its hand-painted toon look without touching scenes.
##
## Every MeshInstance3D that enters the tree with plain StandardMaterial3D
## colours gets the toon shader instead: brushed colour variation, cel bands,
## rim light, an ink outline, and snow on top of things outdoors. So scenes
## stay simple placeholder colours in the editor and the style lives in one
## place. ShaderMaterials (ground, ice, drifts), unshaded and transparent
## materials are left alone.

const TOON_SHADER: Shader = preload("res://src/visual/shaders/toon.gdshader")
const OUTLINE_SHADER: Shader = preload("res://src/visual/shaders/outline.gdshader")
const PAINT_NOISE: Texture2D = preload("res://assets/textures/paint_noise.png")

const OUTLINE_COLOR := Color(0.06, 0.07, 0.16)
const CHARACTER_OUTLINE := 0.045
const PROP_OUTLINE := 0.03
## Anything bigger (walls, floors) gets no outline: it would just frame the level.
const OUTLINE_MAX_SIZE := 7.0
## Lower things (floors, ice) get no snow on top.
const SNOW_MIN_HEIGHT := 0.3
## Rim light: warm gold on the hero, cool moonlight on everything else.
const HERO_RIM := Color(1.0, 0.82, 0.5)
const RIM := Color(0.75, 0.88, 1.0)
const INDOORS_GROUP := &"indoors"

var enabled := true

var _materials := {}
var _pending: Array[MeshInstance3D] = []


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if not enabled or not node is MeshInstance3D:
		return
	# Deferred: by then the whole scene is in the tree, owners have run
	# _ready (groups are set) and generated meshes are assigned.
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
	var hero := moving and body.is_in_group(&"player")
	var box := mesh_node.mesh is BoxMesh or mesh_node.mesh is PrismMesh
	var extent := mesh_node.get_aabb().size * mesh_node.global_basis.get_scale()
	var largest := extent[extent.max_axis_index()]
	var outline := 0.0
	if largest < OUTLINE_MAX_SIZE:
		# Thinner lines on small parts; none on buttons and pupils.
		var width := CHARACTER_OUTLINE if moving else PROP_OUTLINE
		outline = snappedf(minf(width, largest * 0.08), 0.005)
		if outline < 0.01:
			outline = 0.0
	if mesh_node.has_meta(&"outline"):
		outline = mesh_node.get_meta(&"outline")
	var snow := not moving and extent.y > SNOW_MIN_HEIGHT and not _is_indoors(mesh_node)

	if mesh_node.material_override:
		var toon := _toon_for(mesh_node.material_override, moving, hero, box, outline, snow)
		if toon:
			mesh_node.material_override = toon
		return
	for surface in mesh_node.mesh.get_surface_count():
		var toon := _toon_for(mesh_node.get_active_material(surface), moving, hero, box, outline, snow)
		if toon:
			mesh_node.set_surface_override_material(surface, toon)


## Same look for the same colour and role: materials are shared, not per mesh.
func _toon_for(source: Material, moving: bool, hero: bool, box: bool, outline: float, snow: bool) -> ShaderMaterial:
	var base := source as BaseMaterial3D
	if base == null or base.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED \
			or base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return null
	var gloss := 0.8 if base.metallic > 0.3 or base.roughness < 0.3 else 0.0
	var emission := base.emission * base.emission_energy_multiplier if base.emission_enabled else Color.BLACK
	var key := "%s|%s|%s|%s|%s|%s|%s|%s|%s" % [base.albedo_color.to_html(), emission.to_html(), gloss,
			moving, hero, box, outline, snow, base.albedo_color.a]
	if _materials.has(key):
		return _materials[key]

	var toon := ShaderMaterial.new()
	toon.shader = TOON_SHADER
	toon.set_shader_parameter(&"albedo", base.albedo_color)
	toon.set_shader_parameter(&"emission", emission)
	toon.set_shader_parameter(&"gloss", gloss)
	toon.set_shader_parameter(&"paint_noise", PAINT_NOISE)
	toon.set_shader_parameter(&"brush_local", moving)
	toon.set_shader_parameter(&"brush_scale", 1.1 if moving else 0.35)
	toon.set_shader_parameter(&"rim_strength", 0.5 if moving else 0.12)
	toon.set_shader_parameter(&"rim_color", HERO_RIM if hero else RIM)
	toon.set_shader_parameter(&"snow_cover", 1.0 if snow else 0.0)
	if outline > 0.0:
		toon.next_pass = outline_material(outline, box)
	_materials[key] = toon
	return toon


## The ink outline on its own, shared per width: RigModel draws a whole
## joint's outline with it in one call instead of one per material.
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


## The outline width ArtStyle gives a character part of this size.
func character_outline_width(largest: float) -> float:
	var width := snappedf(minf(CHARACTER_OUTLINE, largest * 0.08), 0.005)
	return width if width >= 0.01 else 0.0


## Characters and projectiles: their brush follows them and they get the
## stronger rim and outline that keep them readable against the ground.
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
