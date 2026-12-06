class_name MenuBackdrop
extends Node3D

enum Frame { MAIN, SETTINGS, CREDITS, LEAVE, ARRIVE }

const FRAMES := {
	Frame.ARRIVE: [Vector3(-0.6, 3.6, 8.5), Vector3(1.4, 2.6, -6.0), 50.0],
	Frame.MAIN: [Vector3(0.2, 1.5, 5.0), Vector3(0.9, 1.45, -3.0), 44.0],
	Frame.SETTINGS: [Vector3(3.3, 1.6, 4.0), Vector3(0.6, 1.4, -1.6), 40.0],
	Frame.CREDITS: [Vector3(2.4, 2.1, 3.2), Vector3(7.5, 2.6, -12.0), 42.0],
	Frame.LEAVE: [Vector3(1.0, 2.4, -4.0), Vector3(2.0, 4.0, -26.0), 34.0],
}
const HERO_SPOT := Vector3(1.9, 0.0, 0.9)
const KING_SPOT := Vector3(8.2, 0.55, -13.0)
const PARALLAX := Vector2(0.28, 0.12)
const WIDE := 16.0 / 9.0

var _camera: Camera3D
var _frame := Frame.ARRIVE
var _pos := Vector3.ZERO
var _look := Vector3.ZERO
var _fov := 44.0
var _follow := 2.2
var _time := 0.0
var _parallax := Vector2.ZERO
var _hero: CutsceneActor
var _king: CutsceneActor
var _scouts: Array[CutsceneActor] = []
var _next_flourish := 5.0
var _next_scurry := 7.0
var _on_guard := false


func _ready() -> void:
	_build_world()
	_camera = Camera3D.new()
	add_child(_camera)
	_camera.make_current()
	var start: Array = FRAMES[Frame.ARRIVE]
	_pos = start[0]
	_look = start[1]
	_fov = start[2]
	_place_camera()


func frame(which: Frame, speed := 2.2) -> void:
	_frame = which
	_follow = speed


func set_on_guard(on: bool) -> void:
	if on == _on_guard or _hero == null:
		return
	_on_guard = on
	_hero.puppet.set(&"gesture", &"ready" if on else &"none")
	if on:
		_hero.face_point(Vector3(-1.0, 0.0, 6.0))


func salute() -> void:
	if _hero and not _on_guard:
		_flourish(&"salute", 1.8)


func dive() -> void:
	_on_guard = true
	_next_scurry = INF
	frame(Frame.LEAVE, 1.3)
	_hero.puppet.set(&"gesture", &"raise")
	_hero.walk_to(Vector3(2.4, 0.0, -9.0), 3.6)
	for scout in _scouts:
		scout.walk_to(scout.global_position + Vector3(6.0, 0.0, -2.0), 5.5)
	_king.puppet.set(&"gesture", &"point")


func _process(delta: float) -> void:
	_time += delta
	var target: Array = FRAMES[_frame]
	var k := 1.0 - exp(-_follow * delta)
	_pos = _pos.lerp(target[0], k)
	_look = _look.lerp(target[1], k)
	_fov = lerpf(_fov, target[2], k)
	var viewport := get_viewport()
	var mouse := viewport.get_mouse_position() / Vector2(viewport.get_visible_rect().size) - Vector2(0.5, 0.5)
	mouse = mouse.clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
	_parallax = _parallax.lerp(mouse * 2.0, 1.0 - exp(-2.5 * delta))
	_place_camera()
	_direct_actors(delta)


func _place_camera() -> void:
	var breath := Vector3(sin(_time * 0.31) * 0.12, sin(_time * 0.43) * 0.06, sin(_time * 0.23) * 0.1)
	var right := (_look - _pos).cross(Vector3.UP).normalized()
	var lean := right * _parallax.x * PARALLAX.x - Vector3.UP * _parallax.y * PARALLAX.y
	_camera.global_position = _pos + breath + lean
	_camera.look_at(_look + lean * 0.3, Vector3.UP)
	var screen := get_viewport().get_visible_rect().size
	if screen.x / maxf(screen.y, 1.0) < WIDE:
		_camera.keep_aspect = Camera3D.KEEP_WIDTH
		_camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(_fov) * 0.5) * WIDE))
	else:
		_camera.keep_aspect = Camera3D.KEEP_HEIGHT
		_camera.fov = _fov


func _direct_actors(delta: float) -> void:
	_next_flourish -= delta
	if _next_flourish <= 0.0 and not _on_guard:
		_next_flourish = randf_range(6.0, 10.0)
		match randi() % 3:
			0:
				_flourish(&"raise", 2.4)
			1:
				_flourish(&"salute", 2.0)
			2:
				_hero.puppet.set(&"look", Vector2(-0.55, -0.05))
				get_tree().create_timer(2.2).timeout.connect(func() -> void:
					if is_instance_valid(_hero):
						_hero.puppet.set(&"look", Vector2.ZERO))
				_laugh()
	_next_scurry -= delta
	if _next_scurry <= 0.0 and not _scouts.is_empty():
		_next_scurry = randf_range(7.0, 12.0)
		var scout: CutsceneActor = _scouts.pick_random()
		if not scout.is_moving():
			var spots := [Vector3(4.4, 0.0, -1.7), Vector3(6.0, 0.0, -2.8), Vector3(5.2, 0.0, -4.4), Vector3(3.4, 0.0, -3.4)]
			var spot: Vector3 = spots.pick_random()
			if spot.distance_to(scout.global_position) > 0.5:
				scout.walk_to(spot, 3.2)
				scout.arrived.connect(func() -> void: scout.face_point(HERO_SPOT), CONNECT_ONE_SHOT)


func _flourish(gesture: StringName, hold: float) -> void:
	_hero.puppet.set(&"gesture", gesture)
	get_tree().create_timer(hold).timeout.connect(func() -> void:
		if is_instance_valid(_hero) and not _on_guard:
			_hero.puppet.set(&"gesture", &"none"))


func _laugh() -> void:
	_king.puppet.set(&"gesture", &"laugh")
	_king.puppet.set(&"talking", true)
	_king.puppet.set(&"talk_head", [0, -1, 1].pick_random())
	get_tree().create_timer(1.6).timeout.connect(func() -> void:
		if is_instance_valid(_king):
			_king.puppet.set(&"gesture", &"menace")
			_king.puppet.set(&"talking", false))


func _build_world() -> void:
	var environment := WorldEnvironment.new()
	environment.environment = _make_environment()
	add_child(environment)

	var moon_light := DirectionalLight3D.new()
	moon_light.rotation_degrees = Vector3(-38.0, 152.0, 0.0)
	moon_light.light_color = Color(0.62, 0.72, 1.0)
	moon_light.light_energy = 0.55
	moon_light.shadow_enabled = true
	moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon_light.directional_shadow_max_distance = 30.0
	moon_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(moon_light)
	var rim := OmniLight3D.new()
	rim.position = HERO_SPOT + Vector3(0.9, 2.5, -1.6)
	rim.light_color = Color(1.0, 0.75, 0.45)
	rim.light_energy = 1.4
	rim.omni_range = 4.5
	add_child(rim)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(140.0, 140.0)
	plane.subdivide_width = 8
	plane.subdivide_depth = 8
	ground.mesh = plane
	ground.material_override = load("res://src/visual/materials/snow_ground.tres")
	ground.position = Vector3(0.0, 0.0, -30.0)
	add_child(ground)
	for mound: Array in [[Vector3(-6.0, -1.6, -3.0), Vector3(3.6, 2.0, 3.0)], [Vector3(12.0, -2.0, -6.0), Vector3(5.0, 2.6, 4.0)],
			[Vector3(-12.0, -2.5, -16.0), Vector3(7.0, 3.4, 5.0)], [KING_SPOT + Vector3(0.2, -2.9, 0.0), Vector3(4.2, 3.45, 3.6)]]:
		_snow_mound(mound[0], mound[1])

	var ice := SurfaceZone.new()
	ice.profile = load("res://src/physics/surfaces/ice.tres")
	ice.size = Vector2(5.5, 3.6)
	add_child(ice)
	ice.position = Vector3(-2.2, 0.0, -2.6)

	for entry: Array in [[Vector3(5.6, 0.0, -3.8), 1], [Vector3(-4.6, 0.0, -6.5), 2], [Vector3(9.0, 0.0, -8.5), 3],
			[Vector3(-8.5, 0.0, -11.0), 0], [Vector3(2.6, 0.0, -13.0), 2], [Vector3(12.5, 0.0, -17.0), 1],
			[Vector3(-3.5, 0.0, -18.0), 3], [Vector3(-14.0, 0.0, -22.0), 1], [Vector3(15.5, 0.0, -24.0), 0]]:
		_prop(LevelProp.Kind.FIR, entry[0], entry[1], randf() * 360.0)
	_prop(LevelProp.Kind.LAMP, Vector3(-1.3, 0.0, -1.0))
	_prop(LevelProp.Kind.LAMP, Vector3(4.4, 0.0, -6.8))
	_prop(LevelProp.Kind.FENCE, Vector3(-3.4, 0.0, -4.6), 0, 12.0, 4.0)
	_prop(LevelProp.Kind.BRAZIER, KING_SPOT + Vector3(-1.5, -0.05, 0.6))
	for gift: Array in [[Vector3(3.0, 0.0, 0.1), 0, 0.9, 20.0], [Vector3(3.7, 0.0, -0.7), 2, 0.6, -30.0],
			[Vector3(0.6, 0.0, 1.7), 3, 0.5, 40.0], [Vector3(2.6, 0.0, 1.6), 1, 0.55, 10.0]]:
		var box := GiftBox.new()
		box.size = gift[2]
		box.variant = gift[1]
		box.rotation_degrees.y = gift[3]
		add_child(box)
		box.position = gift[0]

	_build_palace(Vector3(3.0, 0.0, -30.0))
	_build_sky()
	_build_snow()
	_build_cast()


func _make_environment() -> Environment:
	var environment := Environment.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.02, 0.03, 0.1)
	sky_material.sky_horizon_color = Color(0.16, 0.2, 0.38)
	sky_material.ground_horizon_color = Color(0.16, 0.2, 0.38)
	sky_material.ground_bottom_color = Color(0.05, 0.06, 0.12)
	sky_material.sky_curve = 0.12
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.42, 0.5, 0.85)
	environment.ambient_light_energy = 0.42
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.85
	environment.glow_bloom = 0.06
	environment.glow_hdr_threshold = 0.9
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.13, 0.17, 0.32)
	environment.fog_density = 0.022
	environment.fog_sky_affect = 0.0
	return environment


func _prop(kind: LevelProp.Kind, at: Vector3, variant := 0, yaw := 0.0, length := 3.0) -> void:
	var prop := LevelProp.new()
	prop.kind = kind
	prop.variant = variant
	prop.length = length
	prop.casts_shadow = at.length() < 12.0
	prop.rotation_degrees.y = yaw
	add_child(prop)
	prop.position = at


func _snow_mound(at: Vector3, radii: Vector3) -> void:
	var mound := MeshInstance3D.new()
	mound.mesh = ModelKit.ellipsoid("menu_mound", Vector3.ONE, 20, 10)
	mound.material_override = ModelKit.paint(Color(0.9, 0.93, 1.0))
	mound.set_meta(&"outline", 0.0)
	mound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mound.scale = radii
	add_child(mound)
	mound.position = at


func _build_palace(at: Vector3) -> void:
	var key := "menu_palace"
	var mesh := ModelKit.cached(key)
	if mesh == null:
		var stone := ModelKit.paint(Color(0.58, 0.6, 0.76))
		var stone_dark := ModelKit.paint(Color(0.42, 0.44, 0.6))
		var roof := ModelKit.paint(Color(0.16, 0.24, 0.6), true)
		var roof_red := ModelKit.paint(Color(0.62, 0.12, 0.18), true)
		var gold := ModelKit.paint(Color(0.96, 0.74, 0.26), true, Color(0.35, 0.22, 0.04))
		var window := ModelKit.paint(Color(1.0, 0.78, 0.4), false, Color(1.6, 1.0, 0.45))
		var gate := ModelKit.paint(Color(0.08, 0.06, 0.1))
		var sketch := ModelKit.Sketch.new()
		var keep := BoxMesh.new()
		keep.size = Vector3(9.0, 6.5, 6.0)
		sketch.add(keep, stone, Vector3(0.0, 3.25, 0.0))
		var keep_roof := ModelKit.lathe("menu_keep_roof", PackedVector2Array([Vector2(5.2, 0.0), Vector2(0.0, 3.2)]), 4)
		sketch.add(keep_roof, roof_red, Vector3(0.0, 6.5, 0.0), Vector3(0.0, 45.0, 0.0), Vector3(1.0, 1.0, 0.7))
		var wall := BoxMesh.new()
		wall.size = Vector3(26.0, 3.2, 1.2)
		sketch.add(wall, stone_dark, Vector3(0.0, 1.6, 5.0))
		var merlon := BoxMesh.new()
		merlon.size = Vector3(0.7, 0.6, 1.3)
		for i in 19:
			sketch.add(merlon, stone_dark, Vector3(-12.6 + i * 1.4, 3.5, 5.0))
		var arch := PackedVector2Array([Vector2(-1.3, 0.0), Vector2(1.3, 0.0)])
		for i in 9:
			var angle := PI * i / 8.0
			arch.append(Vector2(cos(angle) * 1.3, 1.6 + sin(angle) * 1.3))
		sketch.add(ModelKit.extrude("menu_gate", arch, 0.2), gate, Vector3(0.0, 0.0, 5.62))
		var tower := ModelKit.lathe("menu_tower", PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(1.5, 0.0), Vector2(1.4, 1.0), Vector2(1.35, 7.6), Vector2(1.6, 7.8), Vector2(1.6, 8.3),
			Vector2(0.0, 8.3)]), 14)
		var cone := ModelKit.lathe("menu_cone", PackedVector2Array([Vector2(1.9, 0.0), Vector2(1.2, 1.2), Vector2(0.0, 4.2)]), 14)
		var spire := ModelKit.lathe("menu_spire", PackedVector2Array([Vector2(0.14, 0.0), Vector2(0.0, 1.4)]), 6)
		var orb := ModelKit.ellipsoid("menu_orb", Vector3(0.24, 0.24, 0.24), 8, 5)
		var pane := BoxMesh.new()
		pane.size = Vector3(0.45, 0.8, 0.1)
		for entry: Array in [[Vector3(-5.6, 0.0, 2.2), 1.0], [Vector3(5.6, 0.0, 2.2), 1.0], [Vector3(-12.8, 0.0, 5.0), 0.8],
				[Vector3(12.8, 0.0, 5.0), 0.8], [Vector3(0.0, 0.0, -1.0), 1.45]]:
			var base: Vector3 = entry[0]
			var s: float = entry[1]
			sketch.add(tower, stone, base, Vector3.ZERO, Vector3.ONE * s)
			sketch.add(cone, roof if s < 1.4 else roof_red, base + Vector3(0.0, 8.3 * s, 0.0), Vector3.ZERO, Vector3.ONE * s)
			sketch.add(spire, gold, base + Vector3(0.0, 12.5 * s, 0.0), Vector3.ZERO, Vector3.ONE * s)
			sketch.add(orb, gold, base + Vector3(0.0, 12.5 * s, 0.0), Vector3.ZERO, Vector3.ONE * s)
			for level in [3.0, 5.6]:
				sketch.add(pane, window, base + Vector3(0.0, level * s, 1.38 * s), Vector3.ZERO, Vector3.ONE * s)
		for x in [-3.0, -1.0, 1.0, 3.0]:
			for y in [2.2, 4.4]:
				sketch.add(pane, window, Vector3(x, y, 3.02))
		mesh = sketch.build(key)
	var palace := MeshInstance3D.new()
	palace.mesh = mesh
	palace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(palace)
	palace.position = at
	palace.rotation_degrees.y = -8.0


func _build_sky() -> void:
	var moon := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 5.5
	sphere.height = 11.0
	var moon_material := StandardMaterial3D.new()
	moon_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	moon_material.albedo_color = Color(1.0, 0.97, 0.88)
	moon_material.disable_fog = true
	moon_material.emission_enabled = true
	moon_material.emission = Color(1.0, 0.95, 0.8)
	moon_material.emission_energy_multiplier = 1.6
	sphere.material = moon_material
	moon.mesh = sphere
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(moon)
	moon.position = Vector3(17.0, 21.0, -72.0)
	var halo := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(46.0, 46.0)
	halo.mesh = quad
	var halo_material := StandardMaterial3D.new()
	halo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo_material.disable_fog = true
	halo_material.albedo_texture = _soft_dot(Color(0.7, 0.78, 1.0, 0.55))
	halo.material_override = halo_material
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	halo.position = moon.position + Vector3(0.0, 0.0, 2.0)

	var star_mesh := QuadMesh.new()
	star_mesh.size = Vector2(0.35, 0.35)
	var star_material := ShaderMaterial.new()
	star_material.shader = Shader.new()
	star_material.shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
varying float twinkle;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	twinkle = 0.55 + 0.45 * sin(TIME * (1.2 + mod(float(INSTANCE_ID), 5.0) * 0.4) + float(INSTANCE_ID) * 2.3);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float core = exp(-d * d * 9.0) + exp(-d * 5.0) * 0.25;
	ALBEDO = vec3(0.85, 0.9, 1.0) * core * twinkle * 1.6;
	ALPHA = 1.0;
}

"""
	star_mesh.material = star_material
	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	stars.mesh = star_mesh
	stars.instance_count = 260
	var random := RandomNumberGenerator.new()
	random.seed = 1225
	for i in stars.instance_count:
		var yaw := random.randf_range(-1.3, 1.3)
		var pitch := random.randf_range(0.12, 1.1)
		var direction := Vector3(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
		var scale := random.randf_range(0.5, 1.6)
		stars.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * scale), direction * 95.0))
	var star_field := MultiMeshInstance3D.new()
	star_field.multimesh = stars
	star_field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(star_field)


func _build_snow() -> void:
	for layer: Array in [[Vector3(2.0, 7.0, -6.0), Vector3(14.0, 0.5, 12.0), 900, 0.06, 1.0],
			[Vector3(1.0, 4.0, 2.5), Vector3(5.0, 0.3, 2.5), 60, 0.16, 0.7]]:
		var snow := CPUParticles3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * float(layer[3])
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.albedo_texture = _soft_dot(Color(1.0, 1.0, 1.0, float(layer[4])))
		quad.material = material
		snow.mesh = quad
		snow.amount = layer[2]
		snow.lifetime = 9.0
		snow.preprocess = 9.0
		snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		snow.emission_box_extents = layer[1]
		snow.direction = Vector3(0.25, -1.0, 0.1)
		snow.spread = 15.0
		snow.gravity = Vector3(0.15, -0.35, 0.0)
		snow.initial_velocity_min = 0.4
		snow.initial_velocity_max = 0.9
		snow.scale_amount_min = 0.5
		snow.scale_amount_max = 1.5
		add_child(snow)
		snow.position = layer[0]


func _build_cast() -> void:
	var hero_model := NutcrackerPuppet.new()
	_hero = CutsceneActor.create(hero_model, true)
	add_child(_hero)
	_hero.place(HERO_SPOT, Vector3(-0.75, 0.0, 1.0))

	var king_model := MousePuppet.new()
	king_model.variant = MouseModel.Variant.KING
	king_model.gesture = &"menace"
	_king = CutsceneActor.create(king_model)
	add_child(_king)
	_king.place(KING_SPOT, HERO_SPOT - KING_SPOT)

	for spot: Vector3 in [Vector3(4.4, 0.0, -1.7), Vector3(6.0, 0.0, -2.8)]:
		var model := MousePuppet.new()
		model.variant = MouseModel.Variant.SCOUT
		var scout := CutsceneActor.create(model)
		add_child(scout)
		scout.place(spot, HERO_SPOT - spot)
		_scouts.append(scout)


static func _soft_dot(color: Color) -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([color, Color(color, 0.0)])
	texture.gradient = gradient
	return texture

