@tool
class_name RigModel
extends Node3D
## Base for the code-built characters: builds the parts once, then poses
## the joints every frame from the owner's state (procedural animation:
## no keyframes to author, every move reacts to the real speed and aim).
## Shared helpers: smooth posing, hit flash, dash afterimages.

const FLASH_COLOR := Color(1.0, 1.0, 1.0, 0.85)
## Parts smaller than this are baked apart from the rest and drawn without
## an ink outline (buttons, pupils), as ArtStyle would treat them anyway.
const SMALL_PART := 0.125

var _flash_left := 0.0
var _flash_material: StandardMaterial3D
var _tint_material: StandardMaterial3D
var _meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	_build()
	_merge_parts()
	_collect_meshes()


## Everything the hit flash, tint and afterimages apply to (not ink shells).
func _collect_meshes() -> void:
	_meshes.clear()
	for node in find_children("*", "MeshInstance3D", true, false):
		if not node.has_meta(&"ink_shell"):
			_meshes.append(node)


## Override: create the parts (ModelKit.part / joint).
func _build() -> void:
	pass


## Override when the parts depend on more than the script (MouseModel's
## variant): the baked meshes are shared by every model with this key.
func _cache_key() -> String:
	return get_script().resource_path


## Bakes the rigid parts on each joint into one mesh per joint, one surface
## per material. A character then costs a few dozen draw calls instead of
## a hundred and more (twice that with shadows); the joints still move.
func _merge_parts() -> void:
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
		# Buttons and pupils: no ink line, and too small to matter in the shadow.
		baked.set_meta(&"outline", 0.0)
		baked.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif not Engine.is_editor_hint():
		_add_ink_shell(joint, baked, key)
	joint.add_child(baked)


## One outline for all the parts on a joint: the same inflated shell the
## toon materials would draw per surface, as a single draw call.
func _add_ink_shell(joint: Node3D, baked: MeshInstance3D, key: String) -> void:
	var size := baked.mesh.get_aabb().size * joint.global_basis.get_scale()
	var width: float = ArtStyle.character_outline_width(size[size.max_axis_index()])
	baked.set_meta(&"outline", 0.0)
	if width <= 0.0:
		return
	var shell_key := key + "|ink"
	var shell_mesh := ModelKit.cached(shell_key)
	if shell_mesh == null:
		# Every surface of the baked mesh, folded into one.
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


## Lerp factor for a frame-rate independent approach at `speed` per second.
static func blend(speed: float, delta: float) -> float:
	return 1.0 - exp(-speed * delta)


## Rotates a limb that hangs along -Y so it points along `direction` (in
## the limb parent's space), then applies a twist around that direction.
static func aim_limb(limb: Node3D, direction: Vector3, weight: float, twist := 0.0) -> void:
	var target := Quaternion(Vector3.DOWN, direction.normalized())
	if twist != 0.0:
		target = Quaternion(direction.normalized(), twist) * target
	limb.quaternion = limb.quaternion.slerp(target, clampf(weight, 0.0, 1.0))


## White flash over the whole model, e.g. when hit.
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


## A lasting colour wash over the whole model (e.g. frozen); clear() removes it.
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


## A see-through copy of the current pose left behind (dash afterimages).
func spawn_ghost(color: Color, lifetime := 0.3) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	var ghost := Node3D.new()
	scene.add_child(ghost)
	for mesh in _meshes:
		if not mesh.is_visible_in_tree():
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = mesh.mesh
		copy.material_override = material
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.add_child(copy)
		copy.global_transform = mesh.global_transform
	var tween := ghost.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, lifetime)
	tween.tween_callback(ghost.queue_free)
