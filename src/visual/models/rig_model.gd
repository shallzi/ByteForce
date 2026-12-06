@tool
class_name RigModel
extends Node3D

const FLASH_COLOR := Color(1.0, 1.0, 1.0, 0.85)
const SMALL_PART := 0.125
const SKINNED := true
const POSE_MARGIN := 1.5

var _flash_left := 0.0
static var _ghost_materials := {}

var _flash_material: StandardMaterial3D
var _tint_material: StandardMaterial3D
var _meshes: Array[MeshInstance3D] = []
var _skeleton: Skeleton3D
var _bones: Array[Node3D] = []
var _ghost_parts: Array = []
var _skin_nodes: Array[Node] = []


func _ready() -> void:
	_build()
	_merge_parts()
	_collect_meshes()
	if not Engine.is_editor_hint():
		add_child(ContactShade.make_blob(self, _shade_radius()))


func _shade_radius() -> float:
	return 0.55


func _collect_meshes() -> void:
	_meshes.clear()
	for node in find_children("*", "MeshInstance3D", true, false):
		if not node.has_meta(&"ink_shell") and not node is ContactBlob:
			_meshes.append(node)


func _build() -> void:
	pass


func _cache_key() -> String:
	return get_script().resource_path


func _merge_parts() -> void:
	if SKINNED:
		_skin_parts()
		return
	var joints: Array[Node3D] = [self]
	for node in find_children("*", "Node3D", true, false):
		if not node is MeshInstance3D:
			joints.append(node)
	for joint in joints:
		var big: Array[MeshInstance3D] = []
		var small: Array[MeshInstance3D] = []
		for child in joint.get_children():
			var part := child as MeshInstance3D
			if part == null or part.get_child_count() > 0 or not part.material_override is BaseMaterial3D:
				continue
			var extent := part.get_aabb().size * part.scale.abs()
			if extent[extent.max_axis_index()] >= SMALL_PART:
				big.append(part)
			else:
				small.append(part)
		var path := "%s|%s" % [_cache_key(), get_path_to(joint)]
		if big.size() > 1:
			_bake(joint, big, path + "|big", false)
		if not small.is_empty():
			_bake(joint, small, path + "|small", true)


func _bake(joint: Node3D, parts: Array[MeshInstance3D], key: String, small: bool) -> void:
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		for part in parts:
			sketch.add_transformed(part.mesh, part.material_override, part.transform)
		mesh = sketch.build(key)
	for part in parts:
		joint.remove_child(part)
		part.free()
	var baked := MeshInstance3D.new()
	baked.name = "BakedSmall" if small else "Baked"
	baked.mesh = mesh
	if small:
		baked.set_meta(&"outline", 0.0)
		baked.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif not Engine.is_editor_hint():
		_add_ink_shell(joint, baked, key)
	joint.add_child(baked)


func _skin_parts() -> void:
	for node in _skin_nodes:
		if is_instance_valid(node):
			node.free()
	_skin_nodes.clear()
	_bones.clear()
	_ghost_parts.clear()
	var key := _cache_key()
	var body_mesh := ModelKit.cached(key + "|skin")
	var ink_mesh := ModelKit.cached(key + "|skin_ink")
	var build := body_mesh == null
	var body := ModelKit.Sketch.new()
	var ink := ModelKit.Sketch.new()
	var joints: Array[Node3D] = [self]
	for node in find_children("*", "Node3D", true, false):
		if not node is MeshInstance3D:
			joints.append(node)
	var rests: Array[Transform3D] = []
	for joint in joints:
		var parts: Array[MeshInstance3D] = []
		for child in joint.get_children():
			var part := child as MeshInstance3D
			if part and part.get_child_count() == 0 and part.material_override is BaseMaterial3D:
				parts.append(part)
		if parts.is_empty():
			continue
		var rest := _relative(joint)
		var path := "%s|%s" % [key, get_path_to(joint)]
		var ghost_mesh := ModelKit.cached(path + "|ghost")
		if ghost_mesh == null:
			var ghost := ModelKit.Sketch.new()
			for part in parts:
				ghost.add_transformed(part.mesh, part.material_override, part.transform)
			ghost_mesh = ghost.build(path + "|ghost")
		_ghost_parts.append([joint, ghost_mesh])
		if build:
			body.bone = _bones.size()
			ink.bone = _bones.size()
			var big := AABB()
			var has_big := false
			for part in parts:
				body.add_transformed(part.mesh, part.material_override, rest * part.transform)
				var box := part.transform * part.mesh.get_aabb()
				var extent := part.get_aabb().size * part.scale.abs()
				if extent[extent.max_axis_index()] >= SMALL_PART:
					big = big.merge(box) if has_big else box
					has_big = true
			if has_big:
				var size := big.size * joint.global_basis.get_scale()
				var width := ArtStyle.character_outline_width(size[size.max_axis_index()])
				if width > 0.0:
					ink.vertex_data = Vector4(width, 0.0, 0.0, 0.0)
					for part in parts:
						var extent := part.get_aabb().size * part.scale.abs()
						if extent[extent.max_axis_index()] >= SMALL_PART:
							ink.add_transformed(part.mesh, ArtStyle.skin_outline_material(), rest * part.transform)
		for part in parts:
			joint.remove_child(part)
			part.free()
		_bones.append(joint)
		rests.append(rest)
	if _bones.is_empty():
		return
	if build:
		body_mesh = body.build(key + "|skin")
		ink_mesh = ink.build(key + "|skin_ink")
	_skeleton = Skeleton3D.new()
	_skeleton.name = &"Skeleton"
	for i in _bones.size():
		_skeleton.add_bone("joint_%d" % i)
		_skeleton.set_bone_rest(i, rests[i])
		_skeleton.set_bone_pose(i, rests[i])
	add_child(_skeleton)
	_skin_nodes.append(_skeleton)
	for mesh: ArrayMesh in [body_mesh, ink_mesh]:
		if mesh.get_surface_count() == 0:
			continue
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.custom_aabb = mesh.get_aabb().grow(POSE_MARGIN)
		add_child(instance)
		instance.skeleton = instance.get_path_to(_skeleton)
		if mesh == ink_mesh:
			instance.name = &"Ink"
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			instance.set_meta(&"ink_shell", true)
		else:
			instance.name = &"Body"
			instance.set_meta(&"skinned", true)
			instance.set_meta(&"outline", 0.0)
			instance.set_meta(&"brush_rest", true)
		_skin_nodes.append(instance)
	var sync := _PoseSync.new()
	sync.model = self
	sync.process_priority = 1000
	add_child(sync)
	_skin_nodes.append(sync)


func _relative(node: Node3D) -> Transform3D:
	var xform := Transform3D.IDENTITY
	while node != self and node != null:
		xform = node.transform * xform
		node = node.get_parent() as Node3D
	return xform


func _sync_pose() -> void:
	var inverse := global_transform.affine_inverse()
	for i in _bones.size():
		_skeleton.set_bone_pose(i, inverse * _bones[i].global_transform)


class _PoseSync extends Node:
	var model: RigModel

	func _process(_delta: float) -> void:
		model._sync_pose()


func _add_ink_shell(joint: Node3D, baked: MeshInstance3D, key: String) -> void:
	var size := baked.mesh.get_aabb().size * joint.global_basis.get_scale()
	var width: float = ArtStyle.character_outline_width(size[size.max_axis_index()])
	baked.set_meta(&"outline", 0.0)
	if width <= 0.0:
		return
	var shell_key := key + "|ink"
	var shell_mesh := ModelKit.cached(shell_key)
	if shell_mesh == null:
		var sketch := ModelKit.Sketch.new()
		sketch.add_transformed(baked.mesh, ModelKit.paint(Color.BLACK), Transform3D.IDENTITY)
		shell_mesh = sketch.build(shell_key)
	var shell := MeshInstance3D.new()
	shell.name = "Ink"
	shell.mesh = shell_mesh
	shell.material_override = ArtStyle.outline_material(width)
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.set_meta(&"ink_shell", true)
	joint.add_child(shell)


static func blend(speed: float, delta: float) -> float:
	return 1.0 - exp(-speed * delta)


static func aim_limb(limb: Node3D, direction: Vector3, weight: float, twist := 0.0) -> void:
	var target := Quaternion(Vector3.DOWN, direction.normalized())
	if twist != 0.0:
		target = Quaternion(direction.normalized(), twist) * target
	limb.quaternion = limb.quaternion.slerp(target, clampf(weight, 0.0, 1.0))


func flash(duration := 0.08, color := FLASH_COLOR) -> void:
	if _flash_material == null:
		_flash_material = StandardMaterial3D.new()
		_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_material.no_depth_test = false
	_flash_material.albedo_color = color
	_flash_left = duration
	for mesh in _meshes:
		mesh.material_overlay = _flash_material


func _tick_flash(delta: float) -> void:
	if _flash_left <= 0.0:
		return
	_flash_left -= delta
	if _flash_left <= 0.0:
		_set_overlay(_tint_material)


func tint(color: Color) -> void:
	if _tint_material == null:
		_tint_material = StandardMaterial3D.new()
		_tint_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tint_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tint_material.albedo_color = color
	if _flash_left <= 0.0:
		_set_overlay(_tint_material)


func clear_tint() -> void:
	_tint_material = null
	if _flash_left <= 0.0:
		_set_overlay(null)


func _set_overlay(material: Material) -> void:
	for mesh in _meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = material


func spawn_ghost(color: Color, lifetime := 0.3) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var material: StandardMaterial3D = _ghost_materials.get(color)
	if material == null:
		material = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = color
		_ghost_materials[color] = material
	var ghost := Node3D.new()
	scene.add_child(ghost)
	var copies: Array[MeshInstance3D] = []
	var poses: Array = []
	for mesh in _meshes:
		if mesh.is_visible_in_tree() and not mesh.has_meta(&"skinned"):
			poses.append([mesh.mesh, mesh.global_transform])
	if is_visible_in_tree():
		for entry: Array in _ghost_parts:
			poses.append([entry[1], (entry[0] as Node3D).global_transform])
	for entry: Array in poses:
		var copy := MeshInstance3D.new()
		copy.mesh = entry[0]
		copy.material_override = material
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.add_child(copy)
		copy.global_transform = entry[1]
		copies.append(copy)
	var tween := ghost.create_tween()
	tween.tween_method(_fade_ghost.bind(copies), 0.0, 1.0, lifetime)
	tween.tween_callback(ghost.queue_free)


static func _fade_ghost(amount: float, copies: Array[MeshInstance3D]) -> void:
	for copy in copies:
		copy.transparency = amount

