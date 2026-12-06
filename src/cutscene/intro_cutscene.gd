class_name IntroCutscene
extends Node

signal finished

const ORTHO_SIZE := 14.0
const HANDOFF_TIME := 3.4
const SUBTITLE_CHUNK := 72
const LINE_GAP := 0.35

const BASE_ROOM := Vector3(0.0, 0.0, -76.0)
const BASE_HOLE := Vector3(-6.0, 0.0, -14.95)
const KING_SPOT := Vector3(0.0, 0.6, -87.1)
const THRONE_LOOK := Vector3(0.0, 2.4, -87.1)
const HOLES := [
	[Vector3(-6.0, 0.0, -90.3), Vector3.BACK], [Vector3(6.0, 0.0, -90.3), Vector3.BACK],
	[Vector3(-14.3, 0.0, -84.0), Vector3.RIGHT], [Vector3(14.3, 0.0, -84.0), Vector3.LEFT],
	[Vector3(-14.3, 0.0, -72.0), Vector3.RIGHT], [Vector3(14.3, 0.0, -72.0), Vector3.LEFT],
]
const SCOUTS := [
	[0, [Vector3(-6.0, 0.0, -86.0)], Vector3(-5.5, 0.0, -81.5)],
	[0, [Vector3(-6.0, 0.0, -86.0)], Vector3(-2.8, 0.0, -80.2)],
	[1, [Vector3(6.0, 0.0, -86.0)], Vector3(5.5, 0.0, -81.5)],
	[1, [Vector3(6.0, 0.0, -86.0)], Vector3(2.8, 0.0, -80.2)],
	[2, [Vector3(-10.5, 0.0, -84.5)], Vector3(-4.2, 0.0, -77.0)],
	[3, [Vector3(10.5, 0.0, -84.5)], Vector3(4.2, 0.0, -77.0)],
	[4, [], Vector3(0.0, 0.0, -79.4)],
	[5, [], Vector3(0.0, 0.0, -76.0)],
]
const NIGHT := {
	"background": Color(0.04, 0.06, 0.15), "ambient": Color(0.42, 0.52, 0.95), "ambient_energy": 0.3,
	"fog_color": Color(0.1, 0.13, 0.26), "fog_density": 0.012, "glow": 0.9,
	"sun_color": Color(0.62, 0.72, 1.0), "sun_energy": 0.42,
}

signal _never

var _level: Node3D
var _player: Node3D
var _iso: Camera3D
var _hud: Node
var _camera: CinematicCamera
var _ui: CutsceneUI
var _snow: CPUParticles3D
var _world_env: WorldEnvironment
var _level_env: Environment
var _env: Environment
var _sun: DirectionalLight3D
var _sun_color := Color.WHITE
var _sun_energy := 1.0
var _sun_shadow_distance := 55.0
var _nut: CutsceneActor
var _king: CutsceneActor
var _guards: Array[CutsceneActor] = []
var _scouts: Array[CutsceneActor] = []
var _streams := {}
var _skipping := false
var _handing_off := false
var _done := false
var _room := BASE_ROOM
var _room_scale := 1.0


func _ready() -> void:
	_level = get_parent() as Node3D
	_player = _level.get_node("Player")
	_iso = _level.get_node("Camera")
	_hud = _level.get_node_or_null("HUD")
	GameState.begin_cutscene()
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_player.visible = false
	if _hud and _hud.has_method(&"conceal"):
		_hud.conceal()

	_camera = CinematicCamera.new()
	_level.add_child(_camera)
	_camera.make_current()
	_ui = CutsceneUI.new()
	add_child(_ui)
	_ui.skip_requested.connect(skip)
	_setup_grade()
	_locate_throne_room()
	_spawn_actors()
	_spawn_snow()
	_run()


func _exit_tree() -> void:
	if not _done and is_instance_valid(_world_env):
		_world_env.environment = _level_env


func is_playing() -> bool:
	return not _done


func subtitle_text() -> String:
	return _ui.subtitle_text()


func _run() -> void:
	_ui.set_black()
	_ui.letterbox(true, 0.0)
	_music("intro_calm", 0.0)
	Audio.play_ambience(&"wind_loop", -10.0, 2.5)
	await _palace()
	await _tree_hall()
	await _invasion()
	await _the_king()
	await _awakening()
	await _the_order()
	await _into_the_game()


func _palace() -> void:
	var length := _time_of(["eve"]) + 5.8
	_camera.move(Vector3(15.0, 27.0, 50.0), Vector3(0.0, 0.0, -26.0), Vector3(4.0, 11.0, 29.0), Vector3(0.0, 2.0, -8.0),
		length, 50.0, 44.0)
	_snow_on(true)
	_ui.fade_from_black(2.6)
	await _wait(1.4)
	await _say("eve")
	_ui.title_card(2.4)
	await _wait(4.4)


func _tree_hall() -> void:
	_cut(0.9)
	_snow_on(false)
	Audio.play_ambience(&"fire_loop", -13.0, 1.5)
	var center := Vector3(0.0, 0.0, -38.0)
	_camera.orbit(center, 8.5, -38.0, 22.0, 2.0, 3.4, 3.2, _time_of(["hall"]) + 2.4, 48.0)
	await _wait(0.8)
	await _say("hall")
	await _wait(0.6)
	_camera.move(_camera.global_position, center + Vector3(0.0, 3.2, 0.0), Vector3(2.4, 1.6, -30.5),
		center + Vector3(0.0, 7.4, 0.0), 4.2, 48.0, 38.0)
	Audio.stop_music(1.2)
	for i in 3:
		Audio.play(&"clock_chime", 0.0, -2.0)
		await _wait(1.15)
	await _wait(0.4)


func _invasion() -> void:
	await _ui.fade_to_black(0.25)
	_music("intro_mice", 0.0)
	Audio.play_ambience(&"fire_loop", -16.0, 0.8)
	_camera.move(_t(Vector3(-2.1, 0.55, -82.8)), _t(Vector3(-6.0, 0.5, -90.3)), _t(Vector3(-2.9, 0.5, -84.3)),
		_t(Vector3(-6.0, 0.45, -90.3)), 4.0, 44.0, 40.0)
	_ui.fade_from_black(0.5)
	_release_scouts()
	Audio.play(&"mice_horde", 0.0, -3.0)
	await _say("midnight")
	_camera.move(_t(Vector3(0.0, 5.6, -63.0)), _t(Vector3(0.0, 1.0, -82.0)), _t(Vector3(0.0, 4.3, -67.5)),
		_t(Vector3(0.0, 1.3, -84.0)), _time_of(["scout_cheer"]) + 2.0, 50.0, 48.0)
	_cut(0.5)
	await _wait(0.6)
	for scout in _scouts:
		scout.puppet.set(&"gesture", &"cheer")
	await _say("scout_cheer", _scouts[6])
	await _wait(0.4)


func _the_king() -> void:
	_flare_braziers()
	Audio.play(&"boom", 0.0, -1.0)
	_camera.shake(0.6)
	_king.visible = true
	_puff(_t(KING_SPOT) + Vector3.UP * 0.8, Color(0.45, 1.0, 0.4))
	for guard in _guards:
		guard.visible = true
		_puff(guard.global_position + Vector3.UP * 0.8, Color(0.45, 1.0, 0.4))
	for scout in _scouts:
		scout.puppet.set(&"gesture", &"bow")
	await _wait(0.9)
	_cut(0.45)
	var lines := ["king_arrive", "king_left", "king_right"]
	_camera.move(_t(Vector3(0.0, 0.85, -80.2)), _t(THRONE_LOOK), _t(Vector3(0.0, 1.05, -81.7)), _t(THRONE_LOOK) + Vector3(0.0, 0.1, 0.0),
		_time_of(lines) + 1.0, 40.0, 33.0)
	_king.puppet.set(&"gesture", &"raise")
	await _say("king_arrive", _king, 0)
	_king.puppet.set(&"gesture", &"menace")
	await _say("king_left", _king, -1)
	_king.puppet.set(&"gesture", &"laugh")
	for scout in _scouts:
		scout.puppet.set(&"gesture", &"cheer")
	await _say("king_right", _king, 1)
	_king.puppet.set(&"gesture", &"menace")
	_cut(0.35)
	var guard := _guards[0]
	_camera.move(_t(Vector3(-1.4, 1.35, -82.3)), guard.global_position + Vector3(0.0, 1.3, 0.0),
		_t(Vector3(-1.7, 1.25, -82.9)), guard.global_position + Vector3(0.0, 1.35, 0.0), _time_of(["heavy_dare"]) + 1.0, 40.0, 36.0)
	guard.puppet.set(&"gesture", &"raise")
	await _say("heavy_dare", guard)
	await _wait(0.5)


func _awakening() -> void:
	_cut(1.0)
	_music("intro_hero", 1.5)
	Audio.play_ambience(&"wind_loop", -11.0, 1.2)
	_snow_on(true)
	var nut_at := _nut.global_position
	var face := nut_at + Vector3(0.0, 1.5, 0.0)
	_camera.move(nut_at + Vector3(1.15, 1.8, -2.9), face, nut_at + Vector3(0.7, 1.62, -2.15), face,
		_time_of(["awaken", "nut_wake"]) + 3.6, 40.0, 36.0)
	await _wait(0.6)
	await _say("awaken")
	Audio.play(&"magic_sparkle", 0.0, -2.0)
	_sparkles(nut_at + Vector3.UP * 1.0)
	_nut.puppet.call(&"awaken")
	await _wait(0.5)
	Audio.play(&"wood_knock", 0.05, -4.0)
	await _wait(0.3)
	Audio.play(&"wood_knock", 0.05, -4.0)
	Fx.snow_burst(nut_at + Vector3.UP * 1.2, 22)
	await _wait(2.0)
	_nut.puppet.set(&"gesture", &"surprised")
	await _say("nut_wake", _nut)
	_nut.puppet.set(&"gesture", &"none")
	_cut(0.4)
	var hero_look := nut_at + Vector3(0.0, 1.85, 0.0)
	_camera.move(nut_at + Vector3(-1.35, 0.55, -2.45), hero_look, nut_at + Vector3(-1.0, 0.62, -2.05), hero_look,
		_time_of(["nut_vow"]) + 1.4, 42.0, 40.0)
	await _wait(0.3)
	Audio.play(&"saber_draw", 0.0, -2.0)
	_nut.puppet.set(&"gesture", &"raise")
	await _say("nut_vow", _nut)
	await _wait(0.4)


func _the_order() -> void:
	_cut(0.45)
	_snow_on(false)
	Audio.play_ambience(&"fire_loop", -15.0, 0.6)
	_king.puppet.set(&"gesture", &"point")
	for scout in _scouts:
		scout.puppet.set(&"gesture", &"none")
		scout.face_point(_t(KING_SPOT))
	_camera.move(_t(Vector3(2.7, 2.0, -80.6)), _t(THRONE_LOOK) + Vector3(0.0, -0.4, 0.0), _t(Vector3(2.0, 1.8, -81.6)),
		_t(THRONE_LOOK) + Vector3(0.0, -0.3, 0.0), _time_of(["king_order"]) + 0.8, 42.0, 36.0)
	await _wait(0.3)
	_say_line_start("king_order", _king, 0)
	await _wait(minf(_time_of(["king_order"]) * 0.55, 2.6))
	Audio.play(&"boom", 0.0, -4.0)
	_camera.shake(0.7)
	await _wait_line_end()
	_camera.move(_t(Vector3(1.6, 1.4, -71.0)), _t(Vector3(-1.0, 0.8, -78.0)), _t(Vector3(0.6, 1.5, -68.5)), _t(Vector3(0.0, 0.9, -60.0)),
		_time_of(["mice_charge"]) + 1.2, 50.0, 46.0, false)
	Audio.play(&"mice_horde", 0.05, -2.0)
	_charge()
	await _say("mice_charge", _scouts[6])
	await _wait(0.6)


func _into_the_game() -> void:
	_cut(0.6)
	_snow_on(true)
	Audio.play_ambience(&"wind_loop", -12.0, 0.8)
	for actor in _cast():
		if actor != _nut:
			actor.visible = false
	var nut_at := _nut.global_position
	_nut.puppet.set(&"gesture", &"ready")
	_camera.move(nut_at + Vector3(0.95, 1.9, 3.2), nut_at + Vector3(0.0, 1.3, -14.0), nut_at + Vector3(0.6, 3.1, 4.6),
		nut_at + Vector3(0.0, 1.0, -16.0), _time_of(["guide", "nut_go"]) + 1.6, 46.0, 50.0)
	await _wait(0.4)
	await _say("guide")
	_nut.puppet.set(&"look", Vector2(0.35, 0.0))
	await _say("nut_go", _nut)
	_nut.puppet.set(&"look", Vector2.ZERO)
	_handing_off = true
	_ui.disable_skip()
	_ui.hide_subtitle()
	_ui.letterbox(false, 1.8)
	_ui.set_vignette(0.0, HANDOFF_TIME)
	Audio.play(&"whoosh", 0.0, -6.0)
	Audio.play_music(Audio.THEME_MUSIC, 2.6)
	Audio.play_ambience(&"", 0.0, HANDOFF_TIME)
	_sun.directional_shadow_max_distance = 110.0
	_camera.to_iso(_iso.global_basis, _player.global_position, _iso.size if _iso.size > 0.0 else ORTHO_SIZE, HANDOFF_TIME)
	var tween := create_tween()
	tween.tween_method(_set_grade, 1.0, 0.0, HANDOFF_TIME * 0.6).set_trans(Tween.TRANS_SINE)
	_nut.puppet.set(&"gesture", &"none")
	await _wait(HANDOFF_TIME)
	_ui.dissolve(0.4)
	_hand_over()


func skip() -> void:
	if _skipping or _handing_off or _done:
		return
	_skipping = true
	_ui.disable_skip()
	Audio.stop_voice()
	_ui.hide_subtitle(0.15)
	Audio.play(&"whoosh", 0.0, -8.0)
	await _ui.fade_to_black(0.35)
	_ui.letterbox(false, 0.0)
	_ui.set_vignette(0.0)
	Audio.play_music(Audio.THEME_MUSIC, 0.8)
	Audio.play_ambience(&"", 0.0, 0.5)
	_hand_over()
	_ui.fade_from_black(0.6)


func _hand_over() -> void:
	if _done:
		return
	_done = true
	_set_grade(0.0)
	_world_env.environment = _level_env
	_sun.directional_shadow_max_distance = _sun_shadow_distance
	_iso.make_current()
	if _iso.has_method(&"snap"):
		_iso.snap()
	for actor in _cast():
		actor.queue_free()
	_snow.queue_free()
	_camera.queue_free()
	_player.visible = true
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	if _hud and _hud.has_method(&"reveal"):
		_hud.reveal(0.9)
	finished.emit()
	GameState.end_cutscene()
	get_tree().create_timer(1.2).timeout.connect(queue_free)


func _say(line: String, actor: CutsceneActor = null, head := 0) -> void:
	_say_line_start(line, actor, head)
	await _wait_line_end()


var _line_pieces: Array = []
var _line_actor: CutsceneActor


func _say_line_start(line: String, actor: CutsceneActor = null, head := 0) -> void:
	var speaker := IntroLines.speaker(line)
	var text := tr(IntroLines.text_key(line))
	var stream := _voice(line)
	var length := stream.get_length() if stream else VoiceBank.reading_time(text)
	Audio.play_voice(stream)
	_line_actor = actor
	if actor:
		actor.puppet.set(&"talking", true)
		if actor.puppet is MousePuppet:
			actor.puppet.set(&"talk_head", head)
	_line_pieces = []
	var pieces := _split(text)
	var total := 0
	for piece: String in pieces:
		total += piece.length()
	for piece: String in pieces:
		_line_pieces.append([piece, length * piece.length() / maxf(total, 1.0)])
	_line_pieces[0].append(speaker)


func _wait_line_end() -> void:
	var speaker: StringName = _line_pieces[0][2]
	for piece: Array in _line_pieces:
		_ui.show_subtitle(IntroLines.speaker_name_key(speaker), IntroLines.speaker_color(speaker), piece[0],
			speaker == &"narrator")
		await _wait(piece[1])
	if _line_actor:
		_line_actor.puppet.set(&"talking", false)
	_ui.hide_subtitle()
	await _wait(LINE_GAP)


func _time_of(lines: Array) -> float:
	var total := 0.0
	for line: String in lines:
		var stream := _voice(line)
		total += (stream.get_length() if stream else VoiceBank.reading_time(tr(IntroLines.text_key(line)))) + LINE_GAP
	return total


func _voice(line: String) -> AudioStream:
	if not Settings.voice_enabled:
		return null
	if not _streams.has(line):
		_streams[line] = VoiceBank.stream(line)
	return _streams[line]


func _split(text: String) -> PackedStringArray:
	if text.length() <= SUBTITLE_CHUNK:
		return PackedStringArray([text])
	var sentences := PackedStringArray()
	var regex := RegEx.create_from_string("[^.!?…]+[.!?…]+[»\"]?\\s*|[^.!?…]+$")
	for found in regex.search_all(text):
		sentences.append(found.get_string().strip_edges())
	var pieces := PackedStringArray()
	for sentence in sentences:
		if not pieces.is_empty() and pieces[-1].length() + sentence.length() < SUBTITLE_CHUNK:
			pieces[-1] += " " + sentence
		else:
			pieces.append(sentence)
	return pieces if not pieces.is_empty() else PackedStringArray([text])


func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		await get_tree().process_frame
		if _skipping:
			await _never
		left -= get_process_delta_time()


func _spawn_actors() -> void:
	var nut_model := NutcrackerPuppet.new()
	nut_model.toy = true
	_nut = CutsceneActor.create(nut_model, true)
	_level.add_child(_nut)
	_nut.place(_player.global_position, Vector3.FORWARD)

	_king = CutsceneActor.create(_mouse(MouseModel.Variant.KING))
	_level.add_child(_king)
	_king.place(_t(KING_SPOT), Vector3.BACK)
	_king.visible = false

	for side: float in [-1.0, 1.0]:
		var guard := CutsceneActor.create(_mouse(MouseModel.Variant.HEAVY))
		_level.add_child(guard)
		guard.place(_t(Vector3(3.4 * side, 0.0, -85.3)), Vector3(-0.25 * side, 0.0, 1.0))
		guard.visible = false
		_guards.append(guard)

	for entry: Array in SCOUTS:
		var scout := CutsceneActor.create(_mouse(MouseModel.Variant.SCOUT))
		_level.add_child(scout)
		var hole: Array = HOLES[entry[0]]
		scout.place(_t(hole[0]), hole[1])
		scout.visible = false
		_scouts.append(scout)


func _locate_throne_room() -> void:
	var room := _level.get_node_or_null("ThroneRoom") as Node3D
	if room == null:
		return
	_room = room.global_position
	var hole := room.get_node_or_null("MouseHole1") as Node3D
	if hole:
		_room_scale = absf(hole.position.z / BASE_HOLE.z)


func _t(point: Vector3) -> Vector3:
	var local := point - BASE_ROOM
	return _room + Vector3(local.x * _room_scale, local.y, local.z * _room_scale)


func _cast() -> Array[CutsceneActor]:
	var cast: Array[CutsceneActor] = [_nut, _king]
	cast.append_array(_guards)
	cast.append_array(_scouts)
	return cast


func _mouse(variant: MouseModel.Variant) -> MousePuppet:
	var model := MousePuppet.new()
	model.variant = variant
	return model


func _release_scouts() -> void:
	for i in _scouts.size():
		_emerge(_scouts[i], SCOUTS[i][1], SCOUTS[i][2], 0.25 + i * 0.32)


func _emerge(scout: CutsceneActor, path: Array, spot: Vector3, delay: float) -> void:
	await _wait(delay)
	scout.visible = true
	Audio.play(&"mouse_squeak", 0.2, -10.0)
	for point: Vector3 in path:
		scout.walk_to(_t(point), 4.6)
		await scout.arrived
	scout.walk_to(_t(spot), 4.6)
	await scout.arrived
	scout.face_point(_t(KING_SPOT))


func _charge() -> void:
	for i in _scouts.size():
		_run_off(_scouts[i], i * 0.12)
	for guard in _guards:
		guard.puppet.set(&"gesture", &"charge")


func _run_off(scout: CutsceneActor, delay: float) -> void:
	await _wait(delay)
	scout.puppet.set(&"gesture", &"charge")
	var lane := (scout.global_position.x - _room.x) / _room_scale * 0.25
	scout.walk_to(_t(Vector3(lane, 0.0, -66.0)), 7.0)
	await scout.arrived
	scout.walk_to(_t(Vector3(lane * 0.5, 0.0, -56.0)), 7.0)
	await scout.arrived
	scout.visible = false


func _flare_braziers() -> void:
	var room := _level.get_node_or_null("ThroneRoom")
	if room == null:
		return
	for node in room.get_children():
		if not String(node.name).begins_with("Brazier"):
			continue
		var light := OmniLight3D.new()
		light.light_color = Color(0.4, 1.0, 0.35)
		light.omni_range = 7.0
		light.light_energy = 0.0
		node.add_child(light)
		light.position = Vector3.UP * 1.6
		var tween := light.create_tween()
		tween.tween_property(light, "light_energy", 5.0, 0.12)
		tween.tween_property(light, "light_energy", 1.2, 1.6).set_trans(Tween.TRANS_SINE)
		tween.tween_interval(30.0)
		tween.tween_callback(light.queue_free)
		_puff(node.global_position + Vector3.UP * 1.4, Color(0.45, 1.0, 0.4), 18)


func _puff(at: Vector3, color: Color, amount := 40) -> void:
	var particles := CPUParticles3D.new()
	particles.mesh = _glow_quad(color, 0.22)
	particles.amount = amount
	particles.lifetime = 1.4
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.6
	particles.direction = Vector3.UP
	particles.spread = 70.0
	particles.gravity = Vector3(0.0, 1.5, 0.0)
	particles.initial_velocity_min = 0.8
	particles.initial_velocity_max = 2.6
	particles.damping_min = 1.5
	particles.damping_max = 3.0
	particles.scale_amount_min = 0.6
	particles.scale_amount_max = 2.2
	particles.color_ramp = _fade_ramp(color)
	_level.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	get_tree().create_timer(2.0).timeout.connect(particles.queue_free)


func _sparkles(at: Vector3) -> void:
	var particles := CPUParticles3D.new()
	particles.mesh = _glow_quad(Color(1.0, 0.85, 0.4), 0.07)
	particles.amount = 70
	particles.lifetime = 1.6
	particles.one_shot = true
	particles.explosiveness = 0.6
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.9
	particles.direction = Vector3.UP
	particles.spread = 40.0
	particles.gravity = Vector3(0.0, 0.6, 0.0)
	particles.initial_velocity_min = 0.4
	particles.initial_velocity_max = 1.6
	particles.orbit_velocity_min = 0.4
	particles.orbit_velocity_max = 0.8
	particles.scale_amount_min = 0.5
	particles.scale_amount_max = 1.5
	particles.color_ramp = _fade_ramp(Color(1.0, 0.9, 0.5))
	_level.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	get_tree().create_timer(2.4).timeout.connect(particles.queue_free)


func _glow_quad(color: Color, size: float) -> QuadMesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_color = color
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = material
	return quad


func _fade_ramp(color: Color) -> Gradient:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	ramp.colors = PackedColorArray([Color(color, 0.0), Color(color, 1.0), Color(color, 0.0)])
	return ramp


func _spawn_snow() -> void:
	_snow = CPUParticles3D.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.albedo_color = Color(1.0, 1.0, 1.0, 0.85)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.07
	quad.material = material
	_snow.mesh = quad
	_snow.amount = 700
	_snow.lifetime = 6.0
	_snow.preprocess = 6.0
	_snow.local_coords = false
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(16.0, 0.5, 16.0)
	_snow.direction = Vector3(0.2, -1.0, 0.1)
	_snow.spread = 12.0
	_snow.gravity = Vector3(0.3, -0.6, 0.0)
	_snow.initial_velocity_min = 0.8
	_snow.initial_velocity_max = 1.6
	_snow.scale_amount_min = 0.6
	_snow.scale_amount_max = 1.6
	_camera.add_child(_snow)
	_snow.position = Vector3(0.0, 6.0, -8.0)


func _snow_on(on: bool) -> void:
	_snow.emitting = on
	if on:
		_snow.restart()
	_snow.visible = on


func _cut(dissolve_time: float) -> void:
	_ui.dissolve(dissolve_time)


func _music(track: String, fade: float) -> void:
	var path := Audio.music_path(track)
	if not path.is_empty() and Settings.music_enabled:
		Audio.play_music(path, fade)


func _setup_grade() -> void:
	_world_env = _level.get_node("WorldEnvironment")
	_level_env = _world_env.environment
	_env = _level_env.duplicate()
	_world_env.environment = _env
	_sun = _level.get_node("Sun")
	_sun_color = _sun.light_color
	_sun_energy = _sun.light_energy
	_sun_shadow_distance = _sun.directional_shadow_max_distance
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	_env.glow_hdr_threshold = 0.85
	_env.glow_bloom = 0.04
	_set_grade(1.0)


func _set_grade(k: float) -> void:
	_env.background_color = _level_env.background_color.lerp(NIGHT["background"], k)
	_env.ambient_light_color = _level_env.ambient_light_color.lerp(NIGHT["ambient"], k)
	_env.ambient_light_energy = lerpf(_level_env.ambient_light_energy, NIGHT["ambient_energy"], k)
	_env.fog_enabled = k > 0.01
	_env.fog_light_color = NIGHT["fog_color"]
	_env.fog_density = NIGHT["fog_density"] * k
	_env.glow_enabled = k > 0.01 or _level_env.glow_enabled
	_env.glow_intensity = lerpf(_level_env.glow_intensity, NIGHT["glow"], k)
	_sun.light_color = _sun_color.lerp(NIGHT["sun_color"], k)
	_sun.light_energy = lerpf(_sun_energy, NIGHT["sun_energy"], k)

