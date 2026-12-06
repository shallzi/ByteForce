class_name LevelDirector
extends Node3D

const ZONES := ["Courtyard", "TreeHall", "Pantry", "Gallery", "ThroneRoom"]
const RESUME_OFFSET := Vector3(0.0, 0.0, 3.0)
const FLOOR_SPACING := 120.0

var _resume: Dictionary = {}


func _ready() -> void:
	Events.enemy_killed.connect(_on_enemy_killed)
	Bullets.ensure(self)
	add_child(PostGrade.new())
	var warmup := ShaderWarmup.run(self)
	LevelNavigation.bake_level.call_deferred(self)
	_resume = GameState.consume_resume()
	if GameState.presentation:
		GameState.consume_intro_request()
		_stage_presentation(warmup)
		_begin()
		return
	if not _resume.is_empty():
		_resume_at(int(_resume.get("zone", 0)))
	if GameState.consume_intro_request():
		GameState.begin_cutscene()
		var player := get_node("Player") as Node3D
		player.process_mode = Node.PROCESS_MODE_DISABLED
		player.visible = false
		warmup.finished.connect(_start_intro)
		return
	_begin()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart") and not GameState.in_cutscene and not GameState.presentation:
		GameState.restart()


func _start_intro() -> void:
	var intro := IntroCutscene.new()
	intro.name = "IntroCutscene"
	intro.finished.connect(_begin)
	add_child(intro)


func _stage_presentation(warmup: ShaderWarmup) -> void:
	for zone_name in ZONES:
		var zone: Zone = get_node(zone_name)
		zone.is_cleared = true
		zone.is_active = false
	GameState.tutorial_done = true
	var tutorial := get_node_or_null("Tutorial")
	if tutorial:
		tutorial.queue_free()
	var show := Presentation.new()
	show.name = "Presentation"
	add_child(show)
	warmup.finished.connect(show.start)


func place_player(zone_name: String, offset: Vector3) -> void:
	var zone: Zone = get_node(zone_name)
	var player := get_node("Player") as CharacterBody3D
	player.global_position = zone.global_position + offset
	player.velocity = Vector3.ZERO
	var stairs := _staircase_to(_floor_of(zone))
	if stairs:
		stairs.apply_mood()
	var camera := get_node("Camera")
	if camera.has_method(&"snap"):
		camera.snap()
	Bullets.clear_all(get_tree(), false)


func _begin() -> void:
	GameState.start_session(_resume)
	Audio.play_music(Audio.THEME_MUSIC, 1.0)


func _resume_at(zone_index: int) -> void:
	zone_index = clampi(zone_index, 0, ZONES.size() - 1)
	for i in zone_index:
		var cleared: Zone = get_node(ZONES[i])
		cleared.is_cleared = true
		if cleared.exit_gate:
			cleared.exit_gate.open_instantly()
	if zone_index == 0:
		return
	var zone: Zone = get_node(ZONES[zone_index])
	var previous: Zone = get_node(ZONES[zone_index - 1])
	var player: Node3D = get_node("Player")
	var floor_index := _floor_of(zone)
	var stairs := _staircase_to(floor_index)
	if stairs:
		stairs.apply_mood()
	if _floor_of(previous) != floor_index and stairs and stairs.destination:
		player.global_position = stairs.destination.global_position
	elif previous.exit_gate:
		player.global_position = previous.exit_gate.global_position + RESUME_OFFSET
	var camera := get_node("Camera")
	if camera.has_method(&"snap"):
		camera.snap()
	GameState.tutorial_done = true
	var tutorial := get_node_or_null("Tutorial")
	if tutorial:
		tutorial.queue_free()


static func _floor_of(node: Node3D) -> int:
	return roundi(node.global_position.x / FLOOR_SPACING) + 1


func _staircase_to(floor_index: int) -> Staircase:
	for node in find_children("*", "Staircase", true, false):
		if (node as Staircase).floor_index == floor_index:
			return node
	return null


func _on_enemy_killed(enemy: Node3D) -> void:
	if not enemy.is_in_group(&"boss"):
		return
	Fx.hitstop(0.3)
	Fx.shake(1.0)
	if GameState.presentation:
		return
	GameState.end_session(true)

