@tool
class_name LevelProp
extends Node3D
## Decorations and obstacles modelled in code (see ModelKit): pick a `kind`
## and the level generator only has to place it. Each prop is baked into a
## single mesh (ModelKit.Sketch), so a garden full of firs stays cheap;
## flames, lights and light pools are added on top where a prop glows.

enum Kind { FIR, LAMP, FENCE, FOUNTAIN, FIREPLACE, CANDY_CANE, RUG, BANNER, BRAZIER, CHEESE, MOUSE_HOLE, THRONE, GARLAND }

const FLAME_SHADER: Shader = preload("res://src/visual/shaders/flame.gdshader")
const POOL_SHADER: Shader = preload("res://src/visual/shaders/light_pool.gdshader")

const IRON := Color(0.13, 0.14, 0.2)
const WOOD := Color(0.5, 0.32, 0.18)
const WOOD_DARK := Color(0.3, 0.18, 0.1)
const FIR_GREEN := Color(0.11, 0.38, 0.33)
const STONE := Color(0.66, 0.68, 0.78)
const STONE_DARK := Color(0.4, 0.4, 0.52)
const ICE := Color(0.62, 0.86, 1.0)
const BRICK := Color(0.64, 0.27, 0.2)
const CREAM := Color(0.94, 0.9, 0.8)
const RED := Color(0.82, 0.1, 0.15)
const WHITE := Color(0.97, 0.96, 0.94)
const GOLD := Color(0.96, 0.74, 0.26)
const ROYAL := Color(0.42, 0.1, 0.45)
const CHEESE := Color(1.0, 0.8, 0.28)
const CHEESE_HOLE := Color(0.82, 0.55, 0.12)
const SOOT := Color(0.05, 0.04, 0.06)
const RUBY := Color(0.9, 0.06, 0.18)
const BULBS := [Color(1.0, 0.25, 0.25), Color(1.0, 0.82, 0.3), Color(0.35, 0.6, 1.0), Color(0.4, 1.0, 0.5)]
const WARM_LIGHT := Color(1.0, 0.7, 0.4)
const FIRE_LIGHT := Color(1.0, 0.55, 0.22)
const KING_FIRE := Color(0.55, 1.0, 0.4)

@export var kind := Kind.FIR:
	set(value):
		kind = value
		_rebuild()
## Small variations of the same prop (size, colours, shape).
@export var variant := 0:
	set(value):
		variant = value
		_rebuild()
## Length along X for fences, garlands and rugs; rugs also use `depth`.
@export var length := 3.0:
	set(value):
		length = value
		_rebuild()
@export var depth := 2.0:
	set(value):
		depth = value
		_rebuild()
## Off for scenery far from the action (the forest outside the walls):
## shadows are the most expensive thing on integrated graphics.
@export var casts_shadow := true

var _generated: Node3D
var _flicker: Array[OmniLight3D] = []
var _time := 0.0


func _ready() -> void:
	_rebuild()


func _process(delta: float) -> void:
	if _flicker.is_empty():
		return
	_time += delta
	for i in _flicker.size():
		var light := _flicker[i]
		var base: float = light.get_meta(&"base_energy")
		light.light_energy = base * (1.0 + sin(_time * 9.0 + i * 2.1) * 0.08 + sin(_time * 23.0 + i) * 0.05)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _generated:
		_generated.free()
	_flicker.clear()
	_generated = Node3D.new()
	_generated.name = "Generated"
	add_child(_generated)
	set_process(false)
	match kind:
		Kind.FIR: _build_fir()
		Kind.LAMP: _build_lamp()
		Kind.FENCE: _build_fence()
		Kind.FOUNTAIN: _build_fountain()
		Kind.FIREPLACE: _build_fireplace()
		Kind.CANDY_CANE: _build_candy_cane()
		Kind.RUG: _build_rug()
		Kind.BANNER: _build_banner()
		Kind.BRAZIER: _build_brazier()
		Kind.CHEESE: _build_cheese()
		Kind.MOUSE_HOLE: _build_mouse_hole()
		Kind.THRONE: _build_throne()
		Kind.GARLAND: _build_garland()
	set_process(not _flicker.is_empty() and not Engine.is_editor_hint())


# --- Outdoors -----------------------------------------------------------------

## Variant 10: the decorated Christmas tree of the hall.
func _build_fir() -> void:
	if variant == 10:
		_build_christmas_tree()
		return
	var size: float = [1.0, 1.25, 0.8, 1.1][variant % 4]
	var key := "fir"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		sketch.add(ModelKit.lathe("fir_trunk", PackedVector2Array([Vector2(0.22, 0.0), Vector2(0.15, 1.0)]), 8), ModelKit.paint(WOOD_DARK))
		for i in 4:
			var bottom := 0.55 + i * 0.72
			var radius := 1.55 - i * 0.33
			var height := 1.35 - i * 0.1
			var tier := ModelKit.lathe("fir_tier_%d" % i, PackedVector2Array([
				Vector2(0.12, bottom + 0.3), Vector2(radius, bottom), Vector2(radius * 0.93, bottom + 0.12),
				Vector2(radius * 0.5, bottom + height * 0.5), Vector2(0.0, bottom + height),
			]), 9)
			sketch.add(tier, ModelKit.paint(FIR_GREEN), Vector3.ZERO, Vector3(0, i * 23.0, 0))
		mesh = sketch.build(key)
	_add_mesh(mesh, Vector3.ZERO, Vector3(0, variant * 37.0, 0), Vector3.ONE * size)
	_solid_cylinder(0.45 * size, 2.6 * size, Vector3(0, 1.3 * size, 0))


func _build_christmas_tree() -> void:
	var key := "christmas_tree"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var tree_scale := 2.1
		sketch.add(ModelKit.lathe("fir_trunk", PackedVector2Array([Vector2(0.22, 0.0), Vector2(0.15, 1.0)]), 8),
			ModelKit.paint(WOOD_DARK), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * tree_scale)
		for i in 4:
			var bottom := 0.55 + i * 0.72
			var radius := 1.55 - i * 0.33
			var height := 1.35 - i * 0.1
			var tier := ModelKit.lathe("fir_tier_%d" % i, PackedVector2Array([
				Vector2(0.12, bottom + 0.3), Vector2(radius, bottom), Vector2(radius * 0.93, bottom + 0.12),
				Vector2(radius * 0.5, bottom + height * 0.5), Vector2(0.0, bottom + height),
			]), 9)
			sketch.add(tier, ModelKit.paint(Color(0.1, 0.42, 0.3)), Vector3.ZERO, Vector3(0, i * 23.0, 0), Vector3.ONE * tree_scale)
		# A golden garland spiralling down, baubles, and a glowing star.
		var spiral := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in 61:
			var t := i / 60.0
			var y := lerpf(6.6, 1.4, t)
			var r := lerpf(0.5, 3.0, t)
			var angle := t * TAU * 3.2
			spiral.append(Vector3(cos(angle) * r, y, sin(angle) * r))
			radii.append(0.07)
		sketch.add(ModelKit.tube("tree_garland", spiral, radii, 6), ModelKit.paint(GOLD, true))
		var bauble := ModelKit.ellipsoid("tree_bauble", Vector3(0.22, 0.22, 0.22), 10, 7)
		var colors := [RED, GOLD, Color(0.25, 0.45, 0.95), Color(0.85, 0.85, 0.95)]
		for i in 22:
			var t := fposmod(i * 0.618, 1.0)
			var y := lerpf(1.6, 6.0, t)
			var r := lerpf(3.0, 0.9, t) + 0.1
			var angle := i * 2.4
			sketch.add(bauble, ModelKit.paint(colors[i % colors.size()], true),
				Vector3(cos(angle) * r, y - 0.15, sin(angle) * r), Vector3.ZERO, Vector3.ONE * (1.0 + 0.3 * (i % 3) - 0.2))
		var star := PackedVector2Array()
		for i in 10:
			var angle := PI * 0.5 + TAU * i / 10.0
			var r := 0.62 if i % 2 == 0 else 0.26
			star.append(Vector2(cos(angle), sin(angle)) * r)
		var star_mesh := ModelKit.extrude("tree_star", star, 0.16)
		var star_paint := ModelKit.paint(Color(1.0, 0.85, 0.3), true, Color(1.0, 0.7, 0.2))
		sketch.add(star_mesh, star_paint, Vector3(0, 7.55, 0))
		sketch.add(star_mesh, star_paint, Vector3(0, 7.55, 0), Vector3(0, 90, 0))
		mesh = sketch.build(key)
	_add_mesh(mesh)
	_solid_cylinder(2.0, 6.0, Vector3(0, 3.0, 0))
	_light(Vector3(0, 7.4, 0), Color(1.0, 0.85, 0.5), 9.0, 1.2, false)
	_pool(4.5, Color(1.0, 0.82, 0.45), 0.25)


func _build_lamp() -> void:
	var key := "lamp"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var iron := ModelKit.paint(IRON)
		sketch.add(ModelKit.lathe("lamp_post", PackedVector2Array([
			Vector2(0.3, 0.0), Vector2(0.3, 0.14), Vector2(0.2, 0.22), Vector2(0.11, 0.5), Vector2(0.075, 0.75),
			Vector2(0.065, 2.55), Vector2(0.12, 2.62), Vector2(0.2, 2.7), Vector2(0.0, 2.72),
		]), 10), iron)
		sketch.add(ModelKit.lathe("lamp_glass", PackedVector2Array([
			Vector2(0.16, 2.72), Vector2(0.23, 3.12), Vector2(0.0, 3.14),
		]), 6), ModelKit.paint(Color(1.0, 0.86, 0.5), false, Color(1.0, 0.62, 0.22)))
		sketch.add(ModelKit.lathe("lamp_roof", PackedVector2Array([
			Vector2(0.0, 3.1), Vector2(0.32, 3.12), Vector2(0.3, 3.18), Vector2(0.06, 3.42), Vector2(0.0, 3.46),
		]), 6), iron)
		for i in 6:
			var angle := TAU * i / 6.0
			var low := Vector3(cos(angle) * 0.17, 2.72, sin(angle) * 0.17)
			var high := Vector3(cos(angle) * 0.24, 3.12, sin(angle) * 0.24)
			sketch.add(ModelKit.tube("lamp_bar_%d" % i, PackedVector3Array([low, high]), PackedFloat32Array([0.018, 0.018]), 4), iron)
		# A curly scroll under the lantern.
		var scroll := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in 9:
			var t := i / 8.0
			scroll.append(Vector3(0.06 + t * 0.32, 2.2 + t * 0.4 - sin(t * PI) * 0.12, 0.0))
			radii.append(0.03 * (1.0 - t * 0.5))
		sketch.add(ModelKit.tube("lamp_scroll", scroll, radii, 5), iron)
		sketch.add(ModelKit.ellipsoid("lamp_finial", Vector3(0.06, 0.08, 0.06), 6, 5), ModelKit.paint(GOLD, true), Vector3(0, 3.5, 0))
		mesh = sketch.build(key)
	_add_mesh(mesh)
	_solid_cylinder(0.22, 3.0, Vector3(0, 1.5, 0))
	_light(Vector3(0, 2.95, 0), WARM_LIGHT, 7.0, 1.3, false)
	_pool(3.2, WARM_LIGHT, 0.32)


func _build_fence() -> void:
	var key := "fence_%.2f" % length
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var wood := ModelKit.paint(WOOD)
		var dark := ModelKit.paint(WOOD_DARK)
		var posts := maxi(ceili(length / 1.5), 1) + 1
		var post := BoxMesh.new()
		post.size = Vector3(0.16, 1.15, 0.16)
		var cap := ModelKit.lathe("fence_cap", PackedVector2Array([Vector2(0.13, 0.0), Vector2(0.0, 0.14)]), 4)
		for i in posts:
			var x := -length * 0.5 + length * i / (posts - 1)
			sketch.add(post, dark, Vector3(x, 0.575, 0))
			sketch.add(cap, dark, Vector3(x, 1.15, 0), Vector3(0, 45, 0))
		var rail := BoxMesh.new()
		rail.size = Vector3(length, 0.09, 0.06)
		sketch.add(rail, dark, Vector3(0, 0.32, 0.08))
		sketch.add(rail, dark, Vector3(0, 0.8, 0.08))
		var picket := ModelKit.extrude("fence_picket", PackedVector2Array([
			Vector2(-0.06, 0.0), Vector2(0.06, 0.0), Vector2(0.06, 0.88), Vector2(0.0, 1.0), Vector2(-0.06, 0.88),
		]), 0.035)
		var count := floori(length / 0.26)
		for i in count:
			var x := -length * 0.5 + (i + 0.5) * length / count
			sketch.add(picket, wood, Vector3(x, 0.02, 0.13))
		mesh = sketch.build(key)
	_add_mesh(mesh)
	_solid_box(Vector3(length, 1.1, 0.3), Vector3(0, 0.55, 0.05))


func _build_fountain() -> void:
	var key := "fountain"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var stone := ModelKit.paint(Color(0.48, 0.5, 0.66))
		var ice := ModelKit.paint(ICE, true)
		sketch.add(ModelKit.lathe("fountain_basin", PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(2.1, 0.0), Vector2(2.2, 0.12), Vector2(2.12, 0.5), Vector2(2.32, 0.58),
			Vector2(2.28, 0.7), Vector2(1.95, 0.72), Vector2(1.88, 0.45), Vector2(0.0, 0.45),
		]), 24), stone)
		sketch.add(ModelKit.lathe("fountain_ice", PackedVector2Array([
			Vector2(1.9, 0.5), Vector2(1.86, 0.57), Vector2(0.0, 0.6),
		]), 24), ice)
		sketch.add(ModelKit.lathe("fountain_column", PackedVector2Array([
			Vector2(0.42, 0.55), Vector2(0.3, 0.75), Vector2(0.22, 1.35), Vector2(0.32, 1.5), Vector2(0.15, 1.55),
		]), 12), stone)
		sketch.add(ModelKit.lathe("fountain_bowl", PackedVector2Array([
			Vector2(0.15, 1.45), Vector2(0.9, 1.55), Vector2(1.05, 1.72), Vector2(0.95, 1.78), Vector2(0.82, 1.7),
			Vector2(0.0, 1.7),
		]), 18), stone)
		sketch.add(ModelKit.lathe("fountain_top", PackedVector2Array([
			Vector2(0.14, 1.7), Vector2(0.1, 2.15), Vector2(0.22, 2.25), Vector2(0.18, 2.32), Vector2(0.0, 2.4),
		]), 10), stone)
		# The water froze mid-splash: jets arching out of the top, icicles
		# hanging from both rims, a crystal on top.
		for i in 8:
			var angle := TAU * i / 8.0 + 0.3
			var out := Vector3(cos(angle), 0.0, sin(angle))
			var jet := PackedVector3Array([
				Vector3(0, 2.4, 0), out * 0.3 + Vector3(0, 2.75, 0), out * 0.62 + Vector3(0, 2.6, 0),
				out * 0.85 + Vector3(0, 2.2, 0), out * 0.96 + Vector3(0, 1.75, 0),
			])
			sketch.add(ModelKit.tube("fountain_jet_%d" % i, jet, PackedFloat32Array([0.16, 0.14, 0.12, 0.11, 0.13]), 7), ice)
		sketch.add(ModelKit.ellipsoid("fountain_splash", Vector3(0.38, 0.3, 0.38), 10, 6), ice, Vector3(0, 2.55, 0))
		var icicle := ModelKit.lathe("icicle", PackedVector2Array([Vector2(0.0, -1.0), Vector2(0.1, 0.0)]), 5)
		for i in 12:
			var angle := TAU * i / 12.0
			var length_y := 0.3 + 0.25 * absf(sin(i * 2.7))
			sketch.add(icicle, ice, Vector3(cos(angle) * 1.0, 1.68, sin(angle) * 1.0), Vector3.ZERO, Vector3(0.8, length_y, 0.8))
		for i in 18:
			var angle := TAU * (i + 0.5) / 18.0
			var length_y := 0.2 + 0.18 * absf(sin(i * 1.9))
			sketch.add(icicle, ice, Vector3(cos(angle) * 2.27, 0.62, sin(angle) * 2.27), Vector3.ZERO, Vector3(0.9, length_y, 0.9))
		sketch.add(ModelKit.lathe("fountain_crystal", PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.2, 0.3), Vector2(0.0, 0.85),
		]), 5), ice, Vector3(0, 2.7, 0))
		mesh = sketch.build(key)
	_add_mesh(mesh)
	var body := _solid_cylinder(2.25, 0.8, Vector3(0, 0.4, 0))
	var column := CylinderShape3D.new()
	column.radius = 0.45
	column.height = 2.6
	var shape := CollisionShape3D.new()
	shape.shape = column
	shape.position.y = 1.3
	body.add_child(shape)


# --- Tree hall ----------------------------------------------------------------

## Faces +Z; its back goes against a wall.
func _build_fireplace() -> void:
	var key := "fireplace"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var brick := ModelKit.paint(BRICK)
		var cream := ModelKit.paint(CREAM)
		var body := BoxMesh.new()
		body.size = Vector3(3.4, 1.75, 0.9)
		sketch.add(body, brick, Vector3(0, 0.875, 0))
		var chimney := BoxMesh.new()
		chimney.size = Vector3(2.3, 1.0, 0.7)
		sketch.add(chimney, brick, Vector3(0, 2.3, -0.1))
		var mantel := BoxMesh.new()
		mantel.size = Vector3(3.9, 0.18, 1.15)
		sketch.add(mantel, cream, Vector3(0, 1.8, 0.05))
		var hearth := BoxMesh.new()
		hearth.size = Vector3(4.0, 0.1, 1.7)
		sketch.add(hearth, ModelKit.paint(STONE_DARK), Vector3(0, 0.05, 0.4))
		var arch := PackedVector2Array([Vector2(-0.85, 0.0), Vector2(0.85, 0.0)])
		for i in 9:
			var angle := PI * i / 8.0
			arch.append(Vector2(cos(angle) * 0.85, 0.75 + sin(angle) * 0.55))
		sketch.add(ModelKit.extrude("fireplace_opening", arch, 0.06), ModelKit.paint(SOOT), Vector3(0, 0.1, 0.44))
		var frame := PackedVector2Array()
		for i in 9:
			var angle := PI * i / 8.0
			frame.append(Vector2(cos(angle) * 1.05, 0.75 + sin(angle) * 0.72))
		for i in range(8, -1, -1):
			var angle := PI * i / 8.0
			frame.append(Vector2(cos(angle) * 0.86, 0.75 + sin(angle) * 0.56))
		sketch.add(ModelKit.extrude("fireplace_frame", frame, 0.1), cream, Vector3(0, 0.1, 0.45))
		for side: float in [-1.0, 1.0]:
			var pillar := BoxMesh.new()
			pillar.size = Vector3(0.22, 0.85, 0.12)
			sketch.add(pillar, cream, Vector3(side * 0.96, 0.52, 0.46))
		var log := ModelKit.tube("fireplace_log", PackedVector3Array([Vector3(-0.55, 0, 0), Vector3(0.55, 0, 0)]), PackedFloat32Array([0.1, 0.1]), 7)
		sketch.add(log, ModelKit.paint(WOOD_DARK), Vector3(0, 0.22, 0.3), Vector3(0, 12, 0))
		sketch.add(log, ModelKit.paint(WOOD_DARK), Vector3(0.05, 0.32, 0.3), Vector3(0, -15, 8))
		# Stockings on the mantel and a garland with berries.
		var sock := ModelKit.tube("stocking", PackedVector3Array([
			Vector3(0, 0, 0), Vector3(0, -0.3, 0), Vector3(0.03, -0.45, 0), Vector3(0.18, -0.5, 0),
		]), PackedFloat32Array([0.09, 0.09, 0.09, 0.08]), 7)
		var cuff := ModelKit.ellipsoid("stocking_cuff", Vector3(0.11, 0.07, 0.1), 8, 5)
		for i in 3:
			var x := -1.1 + i * 1.1
			var colors := [RED, Color(0.15, 0.5, 0.3), RED]
			sketch.add(sock, ModelKit.paint(colors[i]), Vector3(x, 1.68, 0.6))
			sketch.add(cuff, ModelKit.paint(WHITE), Vector3(x, 1.7, 0.6))
		var rope := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in 13:
			var t := i / 12.0
			rope.append(Vector3(-1.8 + t * 3.6, 1.86 - absf(sin(t * PI * 3.0)) * 0.12, 0.6))
			radii.append(0.08)
		sketch.add(ModelKit.tube("mantel_garland", rope, radii, 6), ModelKit.paint(FIR_GREEN))
		var berry := ModelKit.ellipsoid("berry", Vector3(0.05, 0.05, 0.05), 6, 4)
		for i in 9:
			var t := (i + 0.5) / 9.0
			sketch.add(berry, ModelKit.paint(RED, true), Vector3(-1.8 + t * 3.6, 1.83 - absf(sin(t * PI * 3.0)) * 0.12, 0.68))
		mesh = sketch.build(key)
	_add_mesh(mesh)
	_solid_box(Vector3(3.6, 2.4, 1.2), Vector3(0, 1.2, 0))
	for i in 3:
		_flame(Vector3(-0.3 + i * 0.3, 0.62 + (i % 2) * 0.08, 0.38), Vector2(0.55, 0.85 + (i % 2) * 0.25), i * 1.7,
			Color(1.0, 0.92, 0.55), Color(1.0, 0.4, 0.08))
	_light(Vector3(0, 0.9, 1.3), FIRE_LIGHT, 9.0, 2.0, true)
	_pool(3.8, FIRE_LIGHT, 0.3, Vector3(0, 0, 2.0), true)


func _build_candy_cane() -> void:
	var key := "candy_cane"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var points := PackedVector3Array()
		for i in 13:
			points.append(Vector3(0, i * 0.2, 0))
		for i in range(1, 13):
			var angle := PI * i / 12.0
			points.append(Vector3(0.45 - cos(angle) * 0.45, 2.4 + sin(angle) * 0.45, 0))
		points.append(Vector3(0.9, 2.2, 0))
		points.append(Vector3(0.9, 2.05, 0))
		for i in points.size() - 1:
			var segment := ModelKit.tube("cane_%d" % i, PackedVector3Array([points[i], points[i + 1]]), PackedFloat32Array([0.17, 0.17]), 10)
			sketch.add(segment, ModelKit.paint(RED if i % 2 == 0 else WHITE, true))
		sketch.add(ModelKit.lathe("cane_base", PackedVector2Array([
			Vector2(0.42, 0.0), Vector2(0.42, 0.12), Vector2(0.3, 0.2), Vector2(0.22, 0.3), Vector2(0.0, 0.3),
		]), 12), ModelKit.paint(GOLD, true))
		mesh = sketch.build(key)
	_add_mesh(mesh)
	_solid_cylinder(0.35, 3.0, Vector3(0, 1.5, 0))


## An oval (variant 0) or rectangular (1) rug, `length` x `depth`.
func _build_rug() -> void:
	var key := "rug_%d_%.1f_%.1f" % [variant, length, depth]
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var colors := [Color(0.62, 0.1, 0.16), GOLD, Color(0.12, 0.34, 0.3), Color(0.7, 0.14, 0.18)]
		if variant == 2:  # The royal runner: red with a gold border, no medallion.
			colors = [Color(0.45, 0.05, 0.1), GOLD, Color(0.68, 0.08, 0.14), Color.TRANSPARENT]
		var insets := [0.0, 0.14, 0.24, 0.0]
		for i in 4:
			var inset: float = insets[i]
			var y := 0.035 + i * 0.006
			if i == 3:  # The medallion in the middle.
				if variant == 2:
					continue
				var r := minf(length, depth) * 0.18
				sketch.add(_flat_disc("rug_medallion_%.2f" % r, r, 1.0), ModelKit.paint(colors[i]), Vector3(0, y, 0))
				continue
			var a := length * 0.5 - inset
			var b := depth * 0.5 - inset
			if variant == 0:
				sketch.add(_flat_disc("rug_disc_%.2f_%.2f" % [a, b], a, b / a), ModelKit.paint(colors[i]), Vector3(0, y, 0))
			else:
				var box := BoxMesh.new()
				box.size = Vector3(a * 2.0, 0.012, b * 2.0)
				sketch.add(box, ModelKit.paint(colors[i]), Vector3(0, y, 0))
		mesh = sketch.build(key)
	_add_mesh(mesh)


## Hangs along X; y = 0 is where it is pinned (the top of a wall).
func _build_garland() -> void:
	var key := "garland_%.1f" % length
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var rope := PackedVector3Array()
		var radii := PackedFloat32Array()
		var steps := maxi(roundi(length * 4.0), 8)
		var scallop := maxf(roundf(length / 2.5), 1.0)
		for i in steps + 1:
			var t := float(i) / steps
			rope.append(Vector3(-length * 0.5 + t * length, -absf(sin(t * PI * scallop)) * 0.32, 0.0))
			radii.append(0.075)
		sketch.add(ModelKit.tube(key + "_rope", rope, radii, 6), ModelKit.paint(FIR_GREEN))
		var bulb := ModelKit.ellipsoid("garland_bulb", Vector3(0.06, 0.09, 0.06), 6, 5)
		var count := floori(length / 0.45)
		for i in count:
			var t := (i + 0.5) / count
			var color: Color = BULBS[i % BULBS.size()]
			sketch.add(bulb, ModelKit.paint(color, false, color * 0.9),
				Vector3(-length * 0.5 + t * length, -absf(sin(t * PI * scallop)) * 0.32 - 0.1, 0.05))
		mesh = sketch.build(key)
	_add_mesh(mesh)


# --- Throne room --------------------------------------------------------------

func _build_banner() -> void:
	var key := "banner"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var gold := ModelKit.paint(GOLD, true)
		sketch.add(ModelKit.lathe("banner_pole", PackedVector2Array([
			Vector2(0.2, 0.0), Vector2(0.18, 0.1), Vector2(0.08, 0.18), Vector2(0.065, 3.55), Vector2(0.0, 3.6),
		]), 8), ModelKit.paint(WOOD_DARK))
		sketch.add(ModelKit.lathe("banner_tip", PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.09, 0.1), Vector2(0.0, 0.38),
		]), 6), gold, Vector3(0, 3.55, 0))
		sketch.add(ModelKit.tube("banner_bar", PackedVector3Array([Vector3(-0.72, 0, 0), Vector3(0.72, 0, 0)]),
			PackedFloat32Array([0.035, 0.035]), 6), gold, Vector3(0, 3.3, 0.08))
		var cloth := PackedVector2Array([Vector2(-0.72, 0.0), Vector2(0.72, 0.0), Vector2(0.72, -2.3), Vector2(0.0, -1.9), Vector2(-0.72, -2.3)])
		var border := PackedVector2Array([Vector2(-0.78, 0.05), Vector2(0.78, 0.05), Vector2(0.78, -2.4), Vector2(0.0, -1.98), Vector2(-0.78, -2.4)])
		sketch.add(ModelKit.extrude("banner_border", border, 0.03), gold, Vector3(0, 3.28, 0.1))
		sketch.add(ModelKit.extrude("banner_cloth", cloth, 0.04), ModelKit.paint(ROYAL), Vector3(0, 3.28, 0.12))
		sketch.add(ModelKit.extrude("king_crown_emblem", PackedVector2Array([
			Vector2(-0.36, 0.0), Vector2(0.36, 0.0), Vector2(0.42, 0.36), Vector2(0.2, 0.16), Vector2(0.0, 0.44),
			Vector2(-0.2, 0.16), Vector2(-0.42, 0.36),
		]), 0.03), gold, Vector3(0, 2.45, 0.15), Vector3.ZERO, Vector3(0.6, 0.6, 1.0))
		sketch.add(_wedge_mesh(), ModelKit.paint(CHEESE), Vector3(0, 1.55, 0.15), Vector3.ZERO, Vector3(0.55, 0.55, 0.12))
		mesh = sketch.build(key)
	_add_mesh(mesh)
	_solid_cylinder(0.2, 3.6, Vector3(0, 1.8, 0))


func _build_brazier() -> void:
	var key := "brazier"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		sketch.add(ModelKit.lathe("brazier_stand", PackedVector2Array([
			Vector2(0.46, 0.0), Vector2(0.42, 0.1), Vector2(0.13, 0.26), Vector2(0.09, 0.9), Vector2(0.22, 1.0),
			Vector2(0.52, 1.14), Vector2(0.58, 1.26), Vector2(0.48, 1.3), Vector2(0.0, 1.2),
		]), 10), ModelKit.paint(IRON))
		sketch.add(ModelKit.ellipsoid("brazier_coals", Vector3(0.44, 0.12, 0.44), 10, 5),
			ModelKit.paint(Color(0.25, 0.3, 0.1), false, Color(0.25, 0.5, 0.1)), Vector3(0, 1.26, 0))
		mesh = sketch.build(key)
	_add_mesh(mesh)
	_solid_cylinder(0.5, 1.3, Vector3(0, 0.65, 0))
	for i in 3:
		var angle := TAU * i / 3.0
		_flame(Vector3(cos(angle) * 0.14, 1.75 + (i % 2) * 0.1, sin(angle) * 0.14), Vector2(0.75, 1.15 + (i % 2) * 0.3), i * 2.3,
			Color(0.9, 1.0, 0.6), Color(0.3, 0.85, 0.15))
	_light(Vector3(0, 1.9, 0), KING_FIRE, 7.5, 1.6, true)
	_pool(3.0, KING_FIRE, 0.28, Vector3.ZERO, true)


func _build_cheese() -> void:
	var key := "cheese_%d" % (variant % 2)
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var cheese := ModelKit.paint(CHEESE)
		var hole := ModelKit.paint(CHEESE_HOLE)
		var wheel := ModelKit.lathe("cheese_wheel", PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.68, 0.0), Vector2(0.72, 0.05), Vector2(0.72, 0.42), Vector2(0.68, 0.47), Vector2(0.0, 0.47),
		]), 16)
		var dent := ModelKit.ellipsoid("cheese_dent", Vector3(0.09, 0.07, 0.05), 8, 5)
		sketch.add(wheel, cheese)
		for i in 5:
			var angle := TAU * i / 5.0 + 0.4
			sketch.add(dent, hole, Vector3(cos(angle) * 0.71, 0.24 + (i % 2) * 0.08, sin(angle) * 0.71), Vector3(0, -rad_to_deg(angle) + 90, 0))
		if variant % 2 == 0:
			sketch.add(wheel, cheese, Vector3(0.08, 0.47, -0.05), Vector3(0, 30, 0), Vector3(0.8, 1.0, 0.8))
			sketch.add(_wedge_mesh(), cheese, Vector3(0.0, 1.11, 0.0), Vector3(-90, 20, 0))
			sketch.add(dent, hole, Vector3(0.12, 1.28, 0.1), Vector3(-90, 0, 0), Vector3(1, 1, 0.6))
		else:
			sketch.add(_wedge_mesh(), cheese, Vector3(0.95, 0.17, 0.3), Vector3(-90, -50, 0))
			sketch.add(_wedge_mesh(), cheese, Vector3(-0.3, 0.61, 0.1), Vector3(-90, 140, 0), Vector3(0.8, 0.8, 0.8))
		mesh = sketch.build(key)
	_add_mesh(mesh)
	_solid_cylinder(0.8, 1.0, Vector3(0, 0.5, 0))


## Faces +Z, flat against a wall; two eyes glint in the dark.
func _build_mouse_hole() -> void:
	var key := "mouse_hole"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var hole := PackedVector2Array([Vector2(-0.45, 0.0), Vector2(0.45, 0.0)])
		for i in 9:
			var angle := PI * i / 8.0
			hole.append(Vector2(cos(angle) * 0.45, 0.4 + sin(angle) * 0.45))
		sketch.add(ModelKit.extrude("mouse_hole_dark", hole, 0.04), ModelKit.paint(SOOT), Vector3(0, 0.0, 0.0))
		var frame := PackedVector2Array()
		for i in 9:
			var angle := PI * i / 8.0
			frame.append(Vector2(cos(angle) * 0.6, 0.4 + sin(angle) * 0.6))
		frame.append(Vector2(-0.6, 0.0))
		frame.append(Vector2(-0.45, 0.0))
		for i in range(8, -1, -1):
			var angle := PI * (8 - i) / 8.0
			frame.append(Vector2(-cos(angle) * 0.45, 0.4 + sin(angle) * 0.45))
		frame.append(Vector2(0.45, 0.0))
		frame.append(Vector2(0.6, 0.0))
		sketch.add(ModelKit.extrude("mouse_hole_frame", frame, 0.08), ModelKit.paint(WOOD_DARK), Vector3(0, 0, 0.02))
		var eye := ModelKit.ellipsoid("mouse_hole_eye", Vector3(0.05, 0.035, 0.02), 6, 4)
		for side: float in [-1.0, 1.0]:
			sketch.add(eye, ModelKit.paint(Color(1.0, 0.9, 0.3), false, Color(1.0, 0.85, 0.2)), Vector3(side * 0.11, 0.42, 0.03))
		mesh = sketch.build(key)
	_add_mesh(mesh)


## Faces +Z.
func _build_throne() -> void:
	var key := "throne"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var gold := ModelKit.paint(GOLD, true)
		var royal := ModelKit.paint(ROYAL)
		var dais := BoxMesh.new()
		dais.size = Vector3(5.2, 0.3, 4.0)
		sketch.add(dais, ModelKit.paint(STONE_DARK), Vector3(0, 0.15, 0))
		var step := BoxMesh.new()
		step.size = Vector3(4.2, 0.3, 3.2)
		sketch.add(step, ModelKit.paint(Color(0.55, 0.08, 0.14)), Vector3(0, 0.45, -0.2))
		var seat := BoxMesh.new()
		seat.size = Vector3(2.3, 0.7, 1.6)
		sketch.add(seat, gold, Vector3(0, 0.95, -0.3))
		sketch.add(ModelKit.ellipsoid("throne_cushion", Vector3(1.05, 0.2, 0.75), 14, 6), ModelKit.paint(RED), Vector3(0, 1.38, -0.25))
		var back := PackedVector2Array([Vector2(-1.3, 0.0), Vector2(1.3, 0.0), Vector2(1.3, 2.3)])
		for i in range(1, 8):
			var t := i / 8.0
			back.append(Vector2(1.3 - t * 1.3, 2.3 + sin(t * PI * 0.5) * 1.0))
		for i in range(1, 8):
			var t := i / 8.0
			back.append(Vector2(-t * 1.3, 3.3 - (1.0 - cos(t * PI * 0.5)) * 1.0))
		back.append(Vector2(-1.3, 2.3))
		sketch.add(ModelKit.extrude("throne_back", back, 0.3), gold, Vector3(0, 1.25, -1.0))
		var panel := PackedVector2Array()
		for point in back:
			panel.append(Vector2(point.x * 0.8, 0.2 + point.y * 0.82))
		sketch.add(ModelKit.extrude("throne_panel", panel, 0.06), royal, Vector3(0, 1.25, -0.82))
		sketch.add(_wedge_mesh(), ModelKit.paint(CHEESE), Vector3(0, 2.75, -0.76), Vector3.ZERO, Vector3(1.4, 1.4, 0.12))
		for side: float in [-1.0, 1.0]:
			sketch.add(ModelKit.tube("throne_arm", PackedVector3Array([Vector3(0, 0, 0.75), Vector3(0, 0.12, 0.0), Vector3(0, 0.3, -0.75)]),
				PackedFloat32Array([0.12, 0.11, 0.1]), 8), gold, Vector3(side * 1.2, 1.3, -0.3))
			sketch.add(ModelKit.ellipsoid("throne_knob", Vector3(0.17, 0.17, 0.17), 10, 6), gold, Vector3(side * 1.2, 1.32, 0.48))
		var crown := ModelKit.extrude("throne_crown", PackedVector2Array([
			Vector2(-0.6, 0.0), Vector2(0.6, 0.0), Vector2(0.7, 0.6), Vector2(0.35, 0.28), Vector2(0.0, 0.75),
			Vector2(-0.35, 0.28), Vector2(-0.7, 0.6),
		]), 0.2)
		sketch.add(crown, gold, Vector3(0, 4.45, -1.0))
		var gem := ModelKit.ellipsoid("throne_ruby", Vector3(0.12, 0.12, 0.08), 8, 5)
		for x: float in [-0.35, 0.0, 0.35]:
			sketch.add(gem, ModelKit.paint(RUBY, true, Color(0.4, 0.0, 0.05)), Vector3(x, 4.62, -0.88))
		mesh = sketch.build(key)
	_add_mesh(mesh)
	_solid_box(Vector3(4.4, 3.0, 3.4), Vector3(0, 1.5, -0.3))


# --- Helpers ------------------------------------------------------------------

func _add_mesh(mesh: Mesh, at := Vector3.ZERO, rotation_deg := Vector3.ZERO, scale_by := Vector3.ONE) -> MeshInstance3D:
	var instance := ModelKit.part(_generated, mesh, null, at, rotation_deg, scale_by)
	# Flat things on the floor or on a wall would only add shadow draw calls.
	if not casts_shadow or kind in [Kind.RUG, Kind.GARLAND, Kind.MOUSE_HOLE]:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


func _solid_body() -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	_generated.add_child(body)
	return body


func _solid_cylinder(radius: float, height: float, at: Vector3) -> StaticBody3D:
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = height
	var shape := CollisionShape3D.new()
	shape.shape = cylinder
	shape.position = at
	var body := _solid_body()
	body.add_child(shape)
	return body


func _solid_box(size: Vector3, at: Vector3) -> StaticBody3D:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = at
	var body := _solid_body()
	body.add_child(shape)
	return body


func _light(at: Vector3, color: Color, light_range: float, energy: float, flicker: bool) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.omni_range = light_range
	light.light_energy = energy
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	light.set_meta(&"base_energy", energy)
	_generated.add_child(light)
	if flicker:
		_flicker.append(light)


## Tinted light on the ground around a lamp or a fire.
func _pool(radius: float, color: Color, strength: float, at := Vector3.ZERO, flicker := false) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	var material := ShaderMaterial.new()
	material.shader = POOL_SHADER
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"strength", strength)
	material.set_shader_parameter(&"flicker", 1.0 if flicker else 0.0)
	material.set_shader_parameter(&"seed", randf() * 10.0)
	var pool := MeshInstance3D.new()
	pool.mesh = plane
	pool.material_override = material
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.position = at + Vector3(0, 0.07, 0)
	_generated.add_child(pool)


func _flame(at: Vector3, size: Vector2, seed: float, inner: Color, outer: Color) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var material := ShaderMaterial.new()
	material.shader = FLAME_SHADER
	material.set_shader_parameter(&"seed", seed)
	material.set_shader_parameter(&"inner", inner)
	material.set_shader_parameter(&"outer", outer)
	var flame := MeshInstance3D.new()
	flame.mesh = quad
	flame.material_override = material
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.position = at + Vector3(0, size.y * 0.5 - 0.15, 0)
	flame.scale = Vector3(size.x, size.y, 1.0)
	_generated.add_child(flame)


static func _flat_disc(key: String, radius: float, squash: float) -> ArrayMesh:
	return ModelKit.lathe(key, PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(radius, 0.0), Vector2(radius, 0.008), Vector2(0.0, 0.008),
	]), 32, Vector2(1.0, squash))


## A wedge of cheese lying in the XY plane (extruded along Z).
static func _wedge_mesh() -> ArrayMesh:
	var outline := PackedVector2Array([Vector2.ZERO])
	for i in 7:
		var angle := deg_to_rad(-30.0 + 60.0 * i / 6.0) + PI * 0.5
		outline.append(Vector2(cos(angle), sin(angle)) * 0.55)
	return ModelKit.extrude("cheese_wedge", outline, 0.34)
