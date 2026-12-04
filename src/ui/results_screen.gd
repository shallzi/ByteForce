extends CanvasLayer
## Shown when a run ends, in victory or defeat: score, best result, style
## rank, kills and time. One key (R) or one click to go again.

## Let the last blow land before the screen covers it.
const VICTORY_DELAY := 1.8
const DEFEAT_DELAY := 1.2

@onready var _root: Control = $Root
@onready var _title: Label = %Title
@onready var _subtitle: Label = %Subtitle
@onready var _rank_letter: Label = %RankLetter
@onready var _rank_name: Label = %RankName
@onready var _score: Label = %Score
@onready var _best: Label = %Best
@onready var _new_record: Label = %NewRecord
@onready var _kills: Label = %Kills
@onready var _time: Label = %Time
@onready var _retry: Button = %Retry
@onready var _menu: Button = %Menu
@onready var _delay: Timer = $Delay


func _ready() -> void:
	hide()
	GameState.session_ended.connect(_on_session_ended)
	_delay.timeout.connect(_show)
	_retry.pressed.connect(_on_retry_pressed)
	_menu.pressed.connect(_on_menu_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"restart"):
		get_viewport().set_input_as_handled()
		GameState.restart()


func _on_session_ended(victory: bool) -> void:
	_delay.start(VICTORY_DELAY if victory else DEFEAT_DELAY)


func _show() -> void:
	var victory := GameState.victory
	_title.text = "RESULTS_VICTORY" if victory else "RESULTS_DEFEAT"
	_title.modulate = UiPalette.GOLD if victory else Color(0.75, 0.82, 1.0)
	_subtitle.text = "RESULTS_VICTORY_TEXT" if victory else "RESULTS_DEFEAT_TEXT"
	_rank_letter.text = StyleMeter.rank_letter(GameState.best_rank)
	_rank_letter.modulate = UiPalette.rank_color(GameState.best_rank)
	_rank_name.text = StyleMeter.rank_name_key(GameState.best_rank)
	_score.text = str(GameState.score)
	_best.text = str(GameState.best_score)
	_new_record.visible = GameState.is_new_record
	_kills.text = str(GameState.kills)
	_time.text = GameState.elapsed_text()

	show()
	get_tree().paused = true
	Audio.play(&"victory" if victory else &"defeat", 0.0)
	_retry.grab_focus()

	_root.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_root, "modulate:a", 1.0, 0.25)
	tween.tween_callback(_punch_rank)


func _punch_rank() -> void:
	_rank_letter.pivot_offset = _rank_letter.size * 0.5
	_rank_letter.scale = Vector2.ONE * 1.8
	create_tween().tween_property(_rank_letter, "scale", Vector2.ONE, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_retry_pressed() -> void:
	Audio.play(&"ui_click", 0.0)
	GameState.restart()


func _on_menu_pressed() -> void:
	Audio.play(&"ui_click", 0.0)
	GameState.go_to_menu()
