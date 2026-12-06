extends CanvasLayer

const BANNER_TIME := 2.2
const BANNER_TIME_WITH_GOAL := 3.2

var _player: Player
var _zone: Zone
var _banner_tween: Tween
var _shown := 1.0
var _reveal_tween: Tween

@onready var _health: HealthBar = $TopLeft/Health
@onready var _goal: Label = $Goal
@onready var _mount_prompt: HBoxContainer = $MountPrompt
@onready var _banner: Control = $Banner
@onready var _banner_title: Label = $Banner/Title
@onready var _banner_goal: Label = $Banner/Goal
@onready var _boss_bar: Control = $BossBar
@onready var _boss_health: ProgressBar = $BossBar/Health
@onready var _debug: Label = $Debug
@onready var _prompt_text: Label = $MountPrompt/Text
var _boss: MouseEnemy


func _ready() -> void:
	Events.player_health_changed.connect(_on_health_changed)
	Events.zone_entered.connect(_on_zone_entered)
	Events.zone_cleared.connect(_on_zone_cleared)
	Events.boss_spawned.connect(_on_boss_spawned)
	Events.floor_entered.connect(func(_floor: int, title_key: String) -> void: _show_banner(title_key, title_key + "_HINT"))
	_banner.modulate.a = 0.0
	_boss_bar.hide()
	_mount_prompt.hide()
	var mount_keys := ActionPrompt.create(&"mount")
	_mount_prompt.add_child(mount_keys)
	_mount_prompt.move_child(mount_keys, 0)
	_debug.visible = Settings.show_fps
	Settings.changed.connect(_on_settings_changed)
	$TopLeft.add_child(PlayerGauges.new())
	var counter := ComboCounter.new()
	counter.name = "ComboCounter"
	counter.anchor_left = 1.0
	counter.anchor_right = 1.0
	counter.offset_left = -330.0
	counter.offset_right = -14.0
	counter.offset_top = 228.0
	counter.offset_bottom = 300.0
	add_child(counter)
	Events.player_action.connect(_on_player_action)


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
	var interactable := _player.interactable_now() if _player else null
	var ride_first := _player != null and not is_instance_valid(_player.held_item) and _player.can_mount_now()
	if interactable and not ride_first:
		_prompt_text.text = interactable.prompt_key()
	elif _player and is_instance_valid(_player.held_item):
		_prompt_text.text = "PROMPT_THROW_NUT"
	else:
		_prompt_text.text = "PROMPT_MOUNT"
	_mount_prompt.visible = _player != null and (interactable != null or _player.can_mount_now())
	_update_goal()
	if _debug.visible:
		_update_debug()


func _on_settings_changed() -> void:
	_debug.visible = Settings.show_fps


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_debug"):
		_debug.visible = not _debug.visible


func _on_health_changed(current: int, maximum: int) -> void:
	_health.set_health(current, maximum)


func _update_goal() -> void:
	if _zone == null or not _zone.is_active:
		return
	var progress := _zone.wave_progress()
	var status := tr("HUD_WAVE") % [progress.x, progress.y] if progress.x > 0 else tr("HUD_GET_READY")
	_goal.text = tr(_zone.title_key) + " · " + status


func _on_zone_entered(zone: Node3D) -> void:
	_zone = zone as Zone
	_show_banner(_zone.title_key, _zone.goal_key)


func _on_zone_cleared(cleared_zone: Node3D) -> void:
	_zone = null
	if (cleared_zone as Zone).exit_gate == null:
		return
	_goal.text = "HUD_GOAL_NEXT"
	_show_banner("ZONE_CLEARED")


func _on_boss_spawned(boss: Node3D) -> void:
	var king := boss as MouseEnemy
	_boss = king
	_boss_health.max_value = king.max_health
	_boss_health.value = king.max_health
	king.health_changed.connect(_on_boss_health_changed)
	if king.has_signal(&"phase_changed"):
		king.connect(&"phase_changed", _on_boss_phase_changed)
	_boss_bar.show()
	_show_banner("BOSS_NAME")


func _on_boss_phase_changed(phase: int) -> void:
	_show_banner("BOSS_PHASE_%d" % phase, "BOSS_PHASE_%d_HINT" % phase)


func _on_player_action(action: StringName) -> void:
	if action == &"perfect_dodge":
		var badge := $StyleBadge
		if badge.has_method(&"_flash_edges"):
			badge.call(&"_flash_edges", Color(0.95, 0.98, 1.0, 1.0), 0.85, 0.5)


func _on_boss_health_changed(current: int, maximum: int) -> void:
	_boss_health.max_value = maximum
	var tween := create_tween()
	tween.tween_property(_boss_health, "value", float(current), 0.2)
	if current <= 0:
		tween.tween_interval(0.6)
		tween.tween_callback(_boss_bar.hide)


func conceal() -> void:
	if _reveal_tween:
		_reveal_tween.kill()
	_set_shown(0.0)


func reveal(duration := 0.8) -> void:
	if _reveal_tween:
		_reveal_tween.kill()
	_reveal_tween = create_tween()
	_reveal_tween.tween_method(_set_shown, _shown, 1.0, duration).set_trans(Tween.TRANS_SINE)


func _set_shown(value: float) -> void:
	_shown = value
	for node: CanvasItem in [$TopLeft, _goal, _mount_prompt, get_node_or_null(^"ComboCounter")]:
		if node:
			node.modulate.a = value


func _show_banner(title_key: String, goal_key := "") -> void:
	_banner_title.text = title_key
	_banner_goal.text = goal_key
	_banner_goal.visible = not goal_key.is_empty()
	if _banner_tween:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.25)
	_banner_tween.tween_interval(BANNER_TIME if goal_key.is_empty() else BANNER_TIME_WITH_GOAL)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.6)


func _update_debug() -> void:
	var lines := PackedStringArray()
	lines.append("FPS: %d" % Engine.get_frames_per_second())
	if _player:
		lines.append("%s · %.1f m/s" % [tr(_player.current_surface().display_name), _player.planar_speed()])
	lines.append("Style: %.0f  ×%.1f" % [StyleMeter.value, StyleMeter.reward_multiplier()])
	lines.append("F2 — language: %s" % Settings.language)
	_debug.text = "\n".join(lines)

