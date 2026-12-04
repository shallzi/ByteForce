extends CanvasLayer
## In-game HUD: style rank, score, mandarins (health), current goal, zone
## banners and the boss health bar.
## Texts are translation keys; Labels translate them automatically.

const BANNER_TIME := 2.2
const BANNER_TIME_WITH_GOAL := 3.2
const MANDARIN_COLOR := Color(1.0, 0.55, 0.1)
const MANDARIN_LEAF_COLOR := Color(0.3, 0.6, 0.2)
const MANDARIN_LOST_MODULATE := Color(0.35, 0.35, 0.4, 0.6)

var _player: Player
var _zone: Zone
var _banner_tween: Tween

@onready var _mandarins: HBoxContainer = $TopLeft/Mandarins
@onready var _score_value: Label = $TopLeft/ScoreRow/Value
@onready var _style_panel: Control = $StylePanel
@onready var _rank_letter: Label = $StylePanel/RankLetter
@onready var _rank_name: Label = $StylePanel/RankName
@onready var _style_bar: ProgressBar = $StylePanel/StyleBar
@onready var _combo_bar: ProgressBar = $StylePanel/ComboBar
@onready var _goal: Label = $Goal
@onready var _mount_prompt: Label = $MountPrompt
@onready var _banner: Control = $Banner
@onready var _banner_title: Label = $Banner/Title
@onready var _banner_goal: Label = $Banner/Goal
@onready var _boss_bar: Control = $BossBar
@onready var _boss_health: ProgressBar = $BossBar/Health
@onready var _debug: Label = $Debug


func _ready() -> void:
	StyleMeter.rank_changed.connect(_on_rank_changed)
	GameState.score_changed.connect(_on_score_changed)
	Events.player_health_changed.connect(_on_health_changed)
	Events.zone_entered.connect(_on_zone_entered)
	Events.zone_cleared.connect(_on_zone_cleared)
	Events.boss_spawned.connect(_on_boss_spawned)
	_banner.modulate.a = 0.0
	_boss_bar.hide()
	_mount_prompt.hide()
	_debug.hide()
	_on_score_changed(GameState.score)
	_refresh_rank()


func _process(delta: float) -> void:
	# The style panel only shows up once the player starts doing something.
	var target_alpha := 1.0 if StyleMeter.value > 0.0 else 0.0
	_style_panel.modulate.a = lerpf(_style_panel.modulate.a, target_alpha, 1.0 - exp(-10.0 * delta))
	_style_bar.value = StyleMeter.rank_progress()
	_combo_bar.value = StyleMeter.combo_ratio()

	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
	_mount_prompt.visible = _player != null and _player.can_mount_now()
	_update_goal()
	if _debug.visible:
		_update_debug()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_debug"):
		_debug.visible = not _debug.visible


func _on_rank_changed(new_rank: int, old_rank: int) -> void:
	_refresh_rank()
	if new_rank > old_rank:
		Audio.play(&"rank_up", 0.0)
		_rank_letter.pivot_offset = _rank_letter.size * 0.5
		_rank_letter.scale = Vector2.ONE * 1.6
		create_tween().tween_property(_rank_letter, "scale", Vector2.ONE, 0.25) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh_rank() -> void:
	_rank_letter.text = StyleMeter.rank_letter()
	_rank_letter.modulate = UiPalette.rank_color(StyleMeter.rank)
	_rank_name.text = StyleMeter.rank_name_key()


func _on_score_changed(score: int) -> void:
	_score_value.text = str(score)


func _on_health_changed(current: int, maximum: int) -> void:
	while _mandarins.get_child_count() < maximum:
		_mandarins.add_child(_make_mandarin())
	for i in _mandarins.get_child_count():
		var icon := _mandarins.get_child(i) as Control
		icon.visible = i < maximum
		icon.modulate = Color.WHITE if i < current else MANDARIN_LOST_MODULATE


## "Tree Hall · Wave 2/3" while a zone is being fought.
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
		return  # The last zone: the results screen takes it from here.
	_goal.text = "HUD_GOAL_NEXT"
	_show_banner("ZONE_CLEARED")


func _on_boss_spawned(boss: Node3D) -> void:
	var king := boss as MouseEnemy
	_boss_health.max_value = king.max_health
	_boss_health.value = king.max_health
	king.health_changed.connect(_on_boss_health_changed)
	_boss_bar.show()
	_show_banner("BOSS_NAME")


func _on_boss_health_changed(current: int, maximum: int) -> void:
	_boss_health.max_value = maximum
	var tween := create_tween()
	tween.tween_property(_boss_health, "value", float(current), 0.2)
	if current <= 0:
		tween.tween_interval(0.6)
		tween.tween_callback(_boss_bar.hide)


## Big text in the middle of the screen that fades in, stays, fades out.
## The optional goal line goes under it.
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


## A round orange icon with a green "leaf" on top. Placeholder until the
## real mandarin sprite is drawn.
func _make_mandarin() -> Panel:
	var style := StyleBoxFlat.new()
	style.bg_color = MANDARIN_COLOR
	style.set_corner_radius_all(13)
	style.border_color = MANDARIN_LEAF_COLOR
	style.border_width_top = 4
	var icon := Panel.new()
	icon.custom_minimum_size = Vector2(26, 26)
	icon.add_theme_stylebox_override(&"panel", style)
	return icon


func _update_debug() -> void:
	var lines := PackedStringArray()
	lines.append("FPS: %d" % Engine.get_frames_per_second())
	if _player:
		lines.append("%s · %.1f m/s" % [tr(_player.current_surface().display_name), _player.planar_speed()])
	lines.append("Style: %.0f  ×%.1f" % [StyleMeter.value, GameState.score_multiplier()])
	lines.append("F2 — language: %s" % Settings.language)
	_debug.text = "\n".join(lines)
