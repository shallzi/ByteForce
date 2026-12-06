@tool
class_name LevelProp
extends Node3D

enum Kind { FIR, LAMP, FENCE, FOUNTAIN, FIREPLACE, CANDY_CANE, RUG, BANNER, BRAZIER, CHEESE, MOUSE_HOLE, THRONE, GARLAND,
	MINER_STATUE, BARREL, SACK, SHELF, CLOCK, PATH, WINDOW, CANDELABRA, WREATH }

const FLAME_SHADER: Shader = preload("res://src/visual/shaders/flame.gdshader")
const POOL_SHADER: Shader = preload("res://src/visual/shaders/light_pool.gdshader")
const COBBLE_SHADER: Shader = preload("res://src/visual/shaders/cobble.gdshader")
const PAINT_NOISE: Texture2D = preload("res://assets/textures/paint_noise.png")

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
const BRONZE := Color(0.55, 0.42, 0.28)
const BRONZE_DARK := Color(0.36, 0.27, 0.18)
const GRANITE := Color(0.42, 0.4, 0.44)
const COAL := Color(0.08, 0.08, 0.1)
const LAMP_GLOW := Color(1.0, 0.9, 0.55)
const BURLAP := Color(0.72, 0.6, 0.42)
const JAR_COLORS := [Color(0.85, 0.25, 0.2), Color(0.95, 0.7, 0.2), Color(0.4, 0.2, 0.5), Color(0.3, 0.6, 0.3)]
const CLOCK_WOOD := Color(0.36, 0.2, 0.12)
const MOON_LIGHT := Color(0.55, 0.7, 1.0)
const NIGHT_GLASS := Color(0.15, 0.23, 0.5)
const CANDLE_WAX := Color(0.98, 0.95, 0.86)
const BRASS := Color(0.86, 0.65, 0.3)
const SILVER := Color(0.78, 0.84, 0.95)
const NAVY := Color(0.12, 0.16, 0.38)
const CHILI := Color(0.86, 0.12, 0.08)
const GARLIC := Color(0.95, 0.92, 0.84)
const RAG_STRIPES := [Color(0.93, 0.88, 0.76), Color(0.72, 0.2, 0.18), Color(0.26, 0.38, 0.6), Color(0.86, 0.62, 0.24),
	Color(0.36, 0.52, 0.34)]

@export var kind := Kind.FIR:
	set(value):
		kind = value
		_rebuild()
@export var variant := 0:
	set(value):
		variant = value
		_rebuild()
@export var length := 3.0:
	set(value):
		length = value
		_rebuild()
@export var depth := 2.0:
	set(value):
		depth = value
		_rebuild()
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
		Kind.MINER_STATUE: _build_miner_statue()
		Kind.BARREL: _build_barrel()
		Kind.SACK: _build_sack()
		Kind.SHELF: _build_shelf()
		Kind.CLOCK: _build_clock()
		Kind.PATH: _build_path()
		Kind.WINDOW: _build_window()
		Kind.CANDELABRA: _build_candelabra()
		Kind.WREATH: _build_wreath()
	set_process(not _flicker.is_empty() and not Engine.is_editor_hint())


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


func _build_rug() -> void:
	if variant >= 3:
		_build_fancy_rug()
		return
	var key := "rug_%d_%.1f_%.1f" % [variant, length, depth]
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var colors := [Color(0.62, 0.1, 0.16), GOLD, Color(0.12, 0.34, 0.3), Color(0.7, 0.14, 0.18)]
		if variant == 2:
			colors = [Color(0.45, 0.05, 0.1), GOLD, Color(0.68, 0.08, 0.14), Color.TRANSPARENT]
		var insets := [0.0, 0.14, 0.24, 0.0]
		for i in 4:
			var inset: float = insets[i]
			var y := 0.035 + i * 0.006
			if i == 3:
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


func _build_garland() -> void:
	if variant > 0:
		_build_fancy_garland()
		return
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


func _build_miner_statue() -> void:
	var key := "miner_statue"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var granite := ModelKit.paint(GRANITE)
		var bronze := ModelKit.paint(BRONZE, true)
		var bronze_dark := ModelKit.paint(BRONZE_DARK, true)
		var plinth := BoxMesh.new()
		plinth.size = Vector3(1.6, 1.3, 1.6)
		sketch.add(plinth, granite, Vector3(0, 0.65, 0))
		var cap := BoxMesh.new()
		cap.size = Vector3(1.8, 0.15, 1.8)
		sketch.add(cap, granite, Vector3(0, 1.37, 0))
		var plaque := BoxMesh.new()
		plaque.size = Vector3(1.1, 0.4, 0.04)
		sketch.add(plaque, bronze_dark, Vector3(0, 0.8, 0.82))
		for side: float in [-1.0, 1.0]:
			sketch.add(ModelKit.tube("miner_leg_%d" % side, PackedVector3Array([Vector3(0.18 * side, 1.45, 0), Vector3(0.22 * side, 2.2, 0)]),
				PackedFloat32Array([0.13, 0.15]), 8), bronze_dark)
			sketch.add(ModelKit.ellipsoid("miner_boot", Vector3(0.14, 0.1, 0.22), 8, 5), bronze_dark, Vector3(0.18 * side, 1.5, -0.05))
		sketch.add(ModelKit.lathe("miner_coat", PackedVector2Array([
			Vector2(0.38, 2.0), Vector2(0.36, 2.5), Vector2(0.4, 2.95), Vector2(0.28, 3.12), Vector2(0.0, 3.15)]), 12), bronze)
		sketch.add(ModelKit.ellipsoid("miner_head", Vector3(0.2, 0.23, 0.2), 10, 7), bronze, Vector3(0, 3.38, 0))
		sketch.add(ModelKit.lathe("miner_helmet", PackedVector2Array([
			Vector2(0.27, 0.0), Vector2(0.28, 0.03), Vector2(0.22, 0.05), Vector2(0.2, 0.17), Vector2(0.0, 0.24)]), 12), bronze_dark, Vector3(0, 3.45, 0))
		sketch.add(ModelKit.tube("miner_arm_l", PackedVector3Array([Vector3(-0.38, 3.0, 0), Vector3(-0.5, 2.6, -0.05), Vector3(-0.48, 2.25, -0.15)]),
			PackedFloat32Array([0.11, 0.1, 0.09]), 8), bronze)
		sketch.add(ModelKit.tube("miner_pick", PackedVector3Array([Vector3(-0.48, 2.25, -0.15), Vector3(-0.45, 1.55, -0.2)]),
			PackedFloat32Array([0.04, 0.04]), 6), bronze_dark)
		sketch.add(ModelKit.tube("miner_pick_head", PackedVector3Array([Vector3(-0.45, 1.6, -0.55), Vector3(-0.45, 1.55, -0.2), Vector3(-0.45, 1.65, 0.15)]),
			PackedFloat32Array([0.02, 0.06, 0.02]), 6), bronze_dark)
		sketch.add(ModelKit.tube("miner_arm_r", PackedVector3Array([Vector3(0.38, 3.0, 0), Vector3(0.48, 3.45, -0.05), Vector3(0.45, 3.95, -0.05)]),
			PackedFloat32Array([0.11, 0.1, 0.09]), 8), bronze)
		sketch.add(ModelKit.ellipsoid("miner_coal", Vector3(0.2, 0.17, 0.18), 7, 5), ModelKit.paint(COAL), Vector3(0.45, 4.15, -0.05), Vector3(20, 30, 10))
		mesh = sketch.build(key)
	_add_mesh(mesh)
	var lamp := MeshInstance3D.new()
	var bulb := SphereMesh.new()
	bulb.radius = 0.07
	bulb.height = 0.14
	lamp.mesh = bulb
	lamp.material_override = ModelKit.paint(LAMP_GLOW, false, LAMP_GLOW)
	lamp.position = Vector3(0, 3.58, -0.24)
	_generated.add_child(lamp)
	_light(Vector3(0, 3.6, -0.6), LAMP_GLOW, 3.5, 0.6, false)
	_pool(1.6, Color(1.0, 0.85, 0.5), 0.35)
	var plaque_text := Label3D.new()
	plaque_text.text = "STATUE_PLAQUE"
	plaque_text.font = Typography.font(&"strong")
	plaque_text.font_size = 30
	plaque_text.outline_size = 6
	plaque_text.pixel_size = 0.0045
	plaque_text.modulate = Color(1.0, 0.9, 0.65)
	plaque_text.position = Vector3(0, 0.8, 0.85)
	plaque_text.width = 240.0
	plaque_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_generated.add_child(plaque_text)
	_solid_box(Vector3(1.8, 4.4, 1.8), Vector3(0, 2.2, 0))


func _build_barrel() -> void:
	var key := "barrel_%d" % (variant % 2)
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		sketch.add(ModelKit.lathe("barrel_body", PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.42, 0.0), Vector2(0.5, 0.5), Vector2(0.42, 1.0), Vector2(0.0, 1.0)]), 14), ModelKit.paint(WOOD))
		for y: float in [0.15, 0.85]:
			sketch.add(ModelKit.lathe("barrel_hoop_%d" % int(y * 100), PackedVector2Array([
				Vector2(0.46 if y < 0.5 else 0.46, y - 0.04), Vector2(0.48, y), Vector2(0.46, y + 0.04)]), 14), ModelKit.paint(IRON, true))
		if variant % 2 == 1:
			sketch.add(ModelKit.lathe("barrel_body", PackedVector2Array([
				Vector2(0.0, 0.0), Vector2(0.42, 0.0), Vector2(0.5, 0.5), Vector2(0.42, 1.0), Vector2(0.0, 1.0)]), 14),
				ModelKit.paint(WOOD_DARK), Vector3(0.6, 0.45, 0.6), Vector3(90, 0, 30))
		mesh = sketch.build(key)
	_add_mesh(mesh, Vector3.ZERO, Vector3(0, variant * 41.0, 0))
	_solid_cylinder(0.55 if variant % 2 == 0 else 0.95, 1.0, Vector3(0, 0.5, 0))


func _build_sack() -> void:
	var key := "sack"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var burlap := ModelKit.paint(BURLAP)
		sketch.add(ModelKit.lathe("sack_body", PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.4, 0.02), Vector2(0.45, 0.35), Vector2(0.3, 0.7), Vector2(0.12, 0.8), Vector2(0.0, 0.85)]), 12), burlap)
		sketch.add(ModelKit.lathe("sack_tie", PackedVector2Array([Vector2(0.14, 0.72), Vector2(0.15, 0.76), Vector2(0.13, 0.8)]), 10), ModelKit.paint(WOOD_DARK))
		sketch.add(ModelKit.lathe("sack_body", PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.4, 0.02), Vector2(0.45, 0.35), Vector2(0.3, 0.7), Vector2(0.12, 0.8), Vector2(0.0, 0.85)]), 12),
			burlap, Vector3(0.55, 0.0, 0.3), Vector3(0, 40, 8), Vector3(0.85, 0.8, 0.85))
		mesh = sketch.build(key)
	_add_mesh(mesh, Vector3.ZERO, Vector3(0, variant * 57.0, 0))
	_solid_cylinder(0.7, 0.9, Vector3(0.25, 0.45, 0.15))


func _build_shelf() -> void:
	var sketch := ModelKit.Sketch.new()
	var wood := ModelKit.paint(WOOD)
	var dark := ModelKit.paint(WOOD_DARK)
	var back := BoxMesh.new()
	back.size = Vector3(length, 2.2, 0.08)
	sketch.add(back, dark, Vector3(0, 1.1, -0.3))
	for y: float in [0.05, 0.75, 1.45, 2.15]:
		var board := BoxMesh.new()
		board.size = Vector3(length, 0.07, 0.62)
		sketch.add(board, wood, Vector3(0, y, 0))
	for side: float in [-1.0, 1.0]:
		var post := BoxMesh.new()
		post.size = Vector3(0.08, 2.2, 0.62)
		sketch.add(post, wood, Vector3(side * length * 0.5, 1.1, 0))
	var jar := ModelKit.lathe("jar", PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.15, 0.2), Vector2(0.1, 0.3), Vector2(0.11, 0.34), Vector2(0.0, 0.34)]), 10)
	var count := int(length / 0.4)
	for shelf in 3:
		for i in count:
			if (i * 3 + shelf + variant) % 4 == 0:
				continue
			var x := -length * 0.5 + 0.25 + i * 0.4
			sketch.add(jar, ModelKit.paint(JAR_COLORS[(i + shelf * 2 + variant) % JAR_COLORS.size()], true), Vector3(x, 0.09 + shelf * 0.7, 0.0))
	_add_mesh(sketch.build(""))
	_solid_box(Vector3(length, 2.3, 0.7), Vector3(0, 1.15, 0))


func _build_clock() -> void:
	var key := "grandfather_clock"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var wood := ModelKit.paint(CLOCK_WOOD)
		var case_box := BoxMesh.new()
		case_box.size = Vector3(0.9, 2.4, 0.55)
		sketch.add(case_box, wood, Vector3(0, 1.2, 0))
		var hood := BoxMesh.new()
		hood.size = Vector3(1.1, 0.9, 0.65)
		sketch.add(hood, wood, Vector3(0, 2.85, 0))
		sketch.add(ModelKit.lathe("clock_face", PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.36, 0.0), Vector2(0.36, 0.03), Vector2(0.0, 0.03)]), 20),
			ModelKit.paint(CREAM), Vector3(0, 2.85, 0.33), Vector3(90, 0, 0))
		for i in 12:
			var angle := TAU * i / 12.0
			var tick := BoxMesh.new()
			tick.size = Vector3(0.03, 0.08, 0.02)
			sketch.add(tick, ModelKit.paint(SOOT), Vector3(sin(angle) * 0.3, 2.85 + cos(angle) * 0.3, 0.37), Vector3(0, 0, -rad_to_deg(angle)))
		var hand := BoxMesh.new()
		hand.size = Vector3(0.03, 0.26, 0.02)
		sketch.add(hand, ModelKit.paint(SOOT), Vector3(0.06, 2.95, 0.38), Vector3(0, 0, -30))
		sketch.add(hand, ModelKit.paint(SOOT), Vector3(-0.08, 2.8, 0.38), Vector3(0, 0, 120), Vector3(1, 0.7, 1))
		var glass := BoxMesh.new()
		glass.size = Vector3(0.6, 1.5, 0.02)
		sketch.add(glass, ModelKit.paint(Color(0.1, 0.08, 0.1)), Vector3(0, 1.3, 0.28))
		sketch.add(ModelKit.lathe("clock_bob", PackedVector2Array([Vector2(0.0, -0.03), Vector2(0.16, 0.0), Vector2(0.0, 0.03)]), 14),
			ModelKit.paint(GOLD, true), Vector3(0, 0.85, 0.3), Vector3(90, 0, 0))
		sketch.add(ModelKit.lathe("clock_crest", PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.0, 0.25)]), 8),
			ModelKit.paint(GOLD, true), Vector3(0, 3.3, 0))
		mesh = sketch.build(key)
	_add_mesh(mesh)
	_solid_box(Vector3(1.1, 3.4, 0.7), Vector3(0, 1.7, 0))


func _add_mesh(mesh: Mesh, at := Vector3.ZERO, rotation_deg := Vector3.ZERO, scale_by := Vector3.ONE) -> MeshInstance3D:
	var instance := ModelKit.part(_generated, mesh, null, at, rotation_deg, scale_by)
	if not casts_shadow or kind in [Kind.RUG, Kind.GARLAND, Kind.MOUSE_HOLE, Kind.WINDOW, Kind.WREATH]:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		instance.set_meta(&"see_through", true)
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


static func _wedge_mesh() -> ArrayMesh:
	var outline := PackedVector2Array([Vector2.ZERO])
	for i in 7:
		var angle := deg_to_rad(-30.0 + 60.0 * i / 6.0) + PI * 0.5
		outline.append(Vector2(cos(angle), sin(angle)) * 0.55)
	return ModelKit.extrude("cheese_wedge", outline, 0.34)


func _build_fancy_rug() -> void:
	var key := "rug_%d_%.1f_%.1f" % [variant, length, depth]
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var a := length * 0.5
		var b := depth * 0.5
		var flat := func(w: float, d: float) -> BoxMesh:
			var box := BoxMesh.new()
			box.size = Vector3(w, 0.012, d)
			return box
		if variant == 3:
			var count := maxi(roundi(length / 0.32), 5)
			var stripe := length / count
			for i in count:
				var color: Color = RAG_STRIPES[(i * 3 + i / 2) % RAG_STRIPES.size()]
				sketch.add(flat.call(stripe + 0.002, depth), ModelKit.paint(color), Vector3(-a + (i + 0.5) * stripe, 0.035, 0))
			sketch.add(flat.call(length, 0.07), ModelKit.paint(RAG_STRIPES[1]), Vector3(0, 0.041, b - 0.12))
			sketch.add(flat.call(length, 0.07), ModelKit.paint(RAG_STRIPES[1]), Vector3(0, 0.041, -b + 0.12))
		else:
			var field := Color(0.6, 0.08, 0.13) if variant == 4 else Color(0.14, 0.2, 0.46)
			var inner := NAVY if variant == 4 else Color(0.62, 0.1, 0.16)
			var trim := GOLD if variant == 4 else SILVER
			sketch.add(flat.call(length, depth), ModelKit.paint(field.darkened(0.25)), Vector3(0, 0.033, 0))
			sketch.add(flat.call(length - 0.16, depth - 0.16), ModelKit.paint(trim), Vector3(0, 0.038, 0))
			sketch.add(flat.call(length - 0.3, depth - 0.3), ModelKit.paint(inner), Vector3(0, 0.043, 0))
			sketch.add(flat.call(length - 0.5, depth - 0.5), ModelKit.paint(field), Vector3(0, 0.048, 0))
			var diamond := BoxMesh.new()
			diamond.size = Vector3(0.22, 0.01, 0.22)
			var step := 0.75
			var nx := floori((length - 1.0) / step)
			var nz := floori((depth - 1.0) / step)
			for i in nx + 1:
				for j in nz + 1:
					var at := Vector3(-nx * step * 0.5 + i * step, 0.054, -nz * step * 0.5 + j * step)
					if absf(at.x) < minf(length, depth) * 0.3 and absf(at.z) < minf(length, depth) * 0.3:
						continue
					sketch.add(diamond, ModelKit.paint(trim if (i + j) % 2 == 0 else inner), at, Vector3(0, 45, 0))
			var r := minf(length, depth) * 0.3
			var medallion := BoxMesh.new()
			medallion.size = Vector3(r * 1.4, 0.01, r * 1.4)
			sketch.add(medallion, ModelKit.paint(trim), Vector3(0, 0.054, 0), Vector3(0, 45, 0))
			medallion = BoxMesh.new()
			medallion.size = Vector3(r * 1.1, 0.01, r * 1.1)
			sketch.add(medallion, ModelKit.paint(inner), Vector3(0, 0.06, 0), Vector3(0, 45, 0))
			sketch.add(_flat_disc("rug_core_%.2f" % (r * 0.32), r * 0.32, 1.0), ModelKit.paint(trim), Vector3(0, 0.066, 0))
		var tassel := BoxMesh.new()
		tassel.size = Vector3(0.035, 0.008, 0.16)
		var tassels := floori(length / 0.12)
		for side: float in [-1.0, 1.0]:
			for i in tassels:
				sketch.add(tassel, ModelKit.paint(CREAM), Vector3(-a + (i + 0.5) * length / tassels, 0.031, side * (b + 0.07)))
		mesh = sketch.build(key)
	_add_mesh(mesh)


func _build_fancy_garland() -> void:
	var key := "garland_%d_%.1f" % [variant, length]
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var rope := PackedVector3Array()
		var radii := PackedFloat32Array()
		var steps := maxi(roundi(length * 4.0), 8)
		var scallop := maxf(roundf(length / 2.5), 1.0)
		var sag := func(t: float) -> float: return -absf(sin(t * PI * scallop)) * 0.3
		for i in steps + 1:
			var t := float(i) / steps
			rope.append(Vector3(-length * 0.5 + t * length, sag.call(t), 0.0))
			radii.append(0.03 if variant == 1 else 0.07)
		sketch.add(ModelKit.tube(key + "_rope", rope, radii, 6), ModelKit.paint(BURLAP.darkened(0.2) if variant == 1 else SILVER, variant == 2))
		var count := floori(length / (0.28 if variant == 1 else 0.5))
		var chili := ModelKit.ellipsoid("garland_chili", Vector3(0.035, 0.11, 0.035), 6, 5)
		var garlic := ModelKit.ellipsoid("garland_garlic", Vector3(0.075, 0.065, 0.075), 7, 5)
		var star := ModelKit.ellipsoid("garland_light", Vector3(0.05, 0.05, 0.05), 6, 4)
		for i in count:
			var t := (i + 0.5) / count
			var at := Vector3(-length * 0.5 + t * length, sag.call(t) - 0.08, 0.04)
			if variant == 1:
				if i % 3 == 2:
					sketch.add(garlic, ModelKit.paint(GARLIC), at + Vector3(0, -0.02, 0))
				else:
					sketch.add(chili, ModelKit.paint(CHILI, true), at + Vector3(0, -0.06, 0), Vector3(0, 0, (i % 2) * 24.0 - 12.0))
			else:
				var glow := Color(1.0, 0.97, 0.88)
				sketch.add(star, ModelKit.paint(glow, false, glow * 0.95), at)
		mesh = sketch.build(key)
	_add_mesh(mesh)


func _build_path() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(length, depth)
	var material := ShaderMaterial.new()
	material.shader = COBBLE_SHADER
	material.set_shader_parameter(&"zone_size", Vector2(length, depth))
	material.set_shader_parameter(&"paint_noise", PAINT_NOISE)
	var path := MeshInstance3D.new()
	path.mesh = plane
	path.material_override = material
	path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	path.position.y = 0.012
	_generated.add_child(path)


func _build_window() -> void:
	var key := "window_%d" % variant
	var mesh := ModelKit.cached(key)
	var tall := variant == 0
	var width := 0.9 if tall else 0.95
	var base := 0.35 if tall else 0.62
	var height := 1.05 if tall else 0.8
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var frame_color := CREAM if tall else WOOD
		var shape := func(w: float, h: float, grow: float) -> PackedVector2Array:
			var points := PackedVector2Array()
			var half := w * 0.5 + grow
			points.append(Vector2(-half, -grow))
			points.append(Vector2(half, -grow))
			var top := h - w * 0.5
			if tall:
				for i in 13:
					var angle := PI * i / 12.0
					points.append(Vector2(cos(angle) * half, top + sin(angle) * half))
			else:
				points.append(Vector2(half, h + grow))
				points.append(Vector2(-half, h + grow))
			return points
		sketch.add(ModelKit.extrude(key + "_frame", shape.call(width, height, 0.1), 0.06), ModelKit.paint(frame_color), Vector3(0, base, 0.03))
		var glass := NIGHT_GLASS
		sketch.add(ModelKit.extrude(key + "_glass", shape.call(width, height, 0.0), 0.02), ModelKit.paint(glass, false, glass * 0.9),
			Vector3(0, base, 0.065))
		var snow := BoxMesh.new()
		snow.size = Vector3(width - 0.02, height * 0.22, 0.02)
		var snow_glow := Color(0.62, 0.7, 0.95)
		sketch.add(snow, ModelKit.paint(snow_glow, false, snow_glow * 0.75), Vector3(0, base + height * 0.11, 0.07))
		if tall:
			var moon := ModelKit.lathe("window_moon", PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.11, 0.01), Vector2(0.0, 0.01)]), 14)
			var moon_color := Color(1.0, 0.96, 0.78)
			sketch.add(moon, ModelKit.paint(moon_color, false, moon_color), Vector3(0.2, base + height - 0.3, 0.08), Vector3(90, 0, 0))
		var star := BoxMesh.new()
		star.size = Vector3(0.025, 0.025, 0.01)
		for i in 5:
			var sx := -width * 0.38 + fposmod(i * 0.37, 0.76) * width
			var sy := base + height * (0.45 + fposmod(i * 0.29, 0.45))
			sketch.add(star, ModelKit.paint(Color.WHITE, false, Color.WHITE), Vector3(sx, sy, 0.078), Vector3(0, 0, 45))
		var bar := BoxMesh.new()
		bar.size = Vector3(0.05, height + (width * 0.5 if tall else 0.0) - 0.05, 0.03)
		sketch.add(bar, ModelKit.paint(frame_color), Vector3(0, base + bar.size.y * 0.5, 0.085))
		var cross := BoxMesh.new()
		cross.size = Vector3(width, 0.05, 0.03)
		sketch.add(cross, ModelKit.paint(frame_color), Vector3(0, base + height * 0.55, 0.085))
		var sill := BoxMesh.new()
		sill.size = Vector3(width + 0.36, 0.07, 0.22)
		sketch.add(sill, ModelKit.paint(frame_color.darkened(0.15)), Vector3(0, base - 0.12, 0.11))
		var frost := ModelKit.extrude("window_frost", PackedVector2Array([Vector2(0, 0), Vector2(0.2, 0), Vector2(0, 0.16)]), 0.01)
		var frost_color := Color(0.88, 0.94, 1.0)
		for side: float in [-1.0, 1.0]:
			sketch.add(frost, ModelKit.paint(frost_color, false, frost_color * 0.35), Vector3(side * (width * 0.5 - 0.005), base + 0.005, 0.082),
				Vector3(0, 0 if side < 0 else 180, 0))
		if not tall:
			for side: float in [-1.0, 1.0]:
				for k in 3:
					var fold := BoxMesh.new()
					fold.size = Vector3(0.12, height + 0.12, 0.04)
					var tone := RED if k % 2 == 0 else RED.darkened(0.2)
					sketch.add(fold, ModelKit.paint(tone), Vector3(side * (width * 0.5 + 0.02 - k * 0.1), base + height * 0.5, 0.12 + k * 0.01))
			var valance := BoxMesh.new()
			valance.size = Vector3(width + 0.4, 0.16, 0.06)
			sketch.add(valance, ModelKit.paint(RED), Vector3(0, base + height + 0.06, 0.13))
		mesh = sketch.build(key)
	_add_mesh(mesh)
	_pool(1.7 if tall else 1.1, MOON_LIGHT, 0.24 if tall else 0.14, Vector3(0, -position.y, 1.5))


func _build_candelabra() -> void:
	var key := "candelabra_%d" % variant
	var mesh := ModelKit.cached(key)
	var tips: Array[Vector3] = []
	match variant:
		0:
			tips = [Vector3(-0.32, 1.62, 0), Vector3(0, 1.66, 0), Vector3(0.32, 1.62, 0)]
		1:
			tips = [Vector3(0, 0.3, 0.24)]
		_:
			tips = [Vector3(-0.08, 0.32, 0.02), Vector3(0.07, 0.24, -0.04), Vector3(0.02, 0.4, 0.08)]
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var brass := ModelKit.paint(BRASS, true)
		var wax := ModelKit.paint(CANDLE_WAX)
		match variant:
			0:
				sketch.add(ModelKit.lathe("candelabra_stand", PackedVector2Array([
					Vector2(0.26, 0.0), Vector2(0.26, 0.05), Vector2(0.12, 0.12), Vector2(0.05, 0.3), Vector2(0.04, 1.1),
					Vector2(0.08, 1.16), Vector2(0.04, 1.22), Vector2(0.04, 1.42), Vector2(0.0, 1.44)]), 12), brass)
				var arm := PackedVector3Array()
				var arm_radii := PackedFloat32Array()
				for i in 11:
					var t := i / 10.0
					arm.append(Vector3(-0.32 + t * 0.64, 1.24 + absf(t - 0.5) * 0.32, 0))
					arm_radii.append(0.022)
				sketch.add(ModelKit.tube("candelabra_arm", arm, arm_radii, 6), brass)
			1:
				var plate := BoxMesh.new()
				plate.size = Vector3(0.16, 0.34, 0.03)
				sketch.add(plate, brass, Vector3(0, 0.0, 0.015))
				var bracket := PackedVector3Array([Vector3(0, -0.08, 0.02), Vector3(0, -0.04, 0.14), Vector3(0, 0.07, 0.24)])
				sketch.add(ModelKit.tube("sconce_arm", bracket, PackedFloat32Array([0.018, 0.018, 0.018]), 6), brass)
			_:
				sketch.add(ModelKit.lathe("candle_plate", PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.18, 0.0), Vector2(0.2, 0.03), Vector2(0.0, 0.03)]), 12), brass)
		var cup := ModelKit.lathe("candle_cup", PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.05, -0.02), Vector2(0.06, 0.02), Vector2(0.0, 0.02)]), 8)
		for tip in tips:
			var candle_height := 0.22 if variant != 2 else tip.y - 0.03
			var bottom := tip.y - candle_height
			if variant != 2:
				sketch.add(cup, brass, Vector3(tip.x, bottom, tip.z))
			sketch.add(ModelKit.lathe("candle_%.2f" % candle_height, PackedVector2Array([
				Vector2(0.032, 0.0), Vector2(0.032, candle_height), Vector2(0.0, candle_height)]), 8), wax, Vector3(tip.x, bottom, tip.z))
		mesh = sketch.build(key)
	_add_mesh(mesh)
	for i in tips.size():
		_flame(tips[i] + Vector3(0, 0.12, 0), Vector2(0.11, 0.2), position.x * 0.37 + i * 1.3, Color(1.0, 0.95, 0.7), Color(1.0, 0.5, 0.15))
	if variant == 0:
		_solid_cylinder(0.2, 1.6, Vector3(0, 0.8, 0))
		_pool(1.7, WARM_LIGHT, 0.3, Vector3.ZERO, true)
	elif variant == 1:
		_pool(1.2, WARM_LIGHT, 0.22, Vector3(0, -position.y, 0.6), true)


func _build_wreath() -> void:
	var key := "wreath"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var sketch := ModelKit.Sketch.new()
		var ring := PackedVector2Array()
		for i in 13:
			var angle := TAU * i / 12.0
			ring.append(Vector2(0.3 + cos(angle) * 0.09, sin(angle) * 0.09))
		sketch.add(ModelKit.lathe("wreath_ring", ring, 18), ModelKit.paint(FIR_GREEN), Vector3(0, 0, 0.1), Vector3(90, 0, 0))
		var tuft := ModelKit.ellipsoid("wreath_tuft", Vector3(0.09, 0.06, 0.05), 6, 4)
		for i in 14:
			var angle := TAU * i / 14.0
			var tone := FIR_GREEN.lightened(0.12) if i % 2 == 0 else FIR_GREEN.darkened(0.15)
			sketch.add(tuft, ModelKit.paint(tone), Vector3(cos(angle) * 0.3, sin(angle) * 0.3, 0.16), Vector3(0, 0, rad_to_deg(angle) + 90.0))
		var bauble := ModelKit.ellipsoid("wreath_bauble", Vector3(0.045, 0.045, 0.045), 7, 5)
		for i in 6:
			var angle := TAU * (i + 0.5) / 6.0 + 0.3
			var color: Color = [GOLD, RED, GOLD, SILVER, RED, GOLD][i]
			sketch.add(bauble, ModelKit.paint(color, true), Vector3(cos(angle) * 0.33, sin(angle) * 0.33, 0.2))
		var loop := ModelKit.ellipsoid("wreath_bow_loop", Vector3(0.1, 0.06, 0.04), 8, 5)
		for side: float in [-1.0, 1.0]:
			sketch.add(loop, ModelKit.paint(RED), Vector3(side * 0.09, -0.3, 0.22), Vector3(0, 0, side * 20.0))
			sketch.add(ModelKit.tube("wreath_tail_%d" % int(side), PackedVector3Array([Vector3(0, 0, 0), Vector3(side * 0.06, -0.12, 0), Vector3(side * 0.1, -0.24, 0.01)]),
				PackedFloat32Array([0.025, 0.022, 0.02]), 5), ModelKit.paint(RED.darkened(0.1)), Vector3(0, -0.32, 0.22))
		sketch.add(ModelKit.ellipsoid("wreath_knot", Vector3(0.045, 0.045, 0.04), 7, 5), ModelKit.paint(RED.darkened(0.15)), Vector3(0, -0.3, 0.24))
		mesh = sketch.build(key)
	_add_mesh(mesh)

