extends CanvasLayer
## Tutorial in the courtyard: one card at a time with the real keys and a
## few words. A step is done by doing it, not by reading about it. Ends when
## every step is done or the courtyard is cleared, whichever comes first;
## after that a quick restart skips it (GameState.tutorial_done).

## "count" is metres for movement and times for everything else.
const STEPS := [
	{"input": &"move", "action": &"move", "count": 6.0, "text": "TUTORIAL_MOVE"},
	{"input": &"attack_saber", "action": &"saber", "count": 3.0, "text": "TUTORIAL_SABER"},
	{"input": &"throw_snowball", "action": &"snowball", "count": 2.0, "text": "TUTORIAL_SNOWBALL"},
	{"input": &"dash", "action": &"dash", "count": 1.0, "text": "TUTORIAL_DASH"},
	{"input": &"mount", "action": &"mount", "count": 1.0, "text": "TUTORIAL_MOUNT"},
	{"input": &"attack_saber", "action": &"on_beat", "count": 3.0, "text": "TUTORIAL_WALTZ"},
	{"input": &"move", "action": &"figure", "count": 1.0, "text": "TUTORIAL_FIGURE"},
]
## Lets the zone banner read first.
const START_DELAY := 0.8
const DONE_TIME := 3.0
const SLIDE_FROM_X := -480.0

var _step := -1
var _progress := 0.0
var _accepting := false
var _player: Player
var _last_position := Vector3.ZERO
var _card_x := 0.0
var _tween: Tween

@onready var _card: PanelContainer = $Card
@onready var _header: Label = %Header
@onready var _icons: Container = %Icons
@onready var _text: Label = %Text
@onready var _bar: ProgressBar = %Bar


func _ready() -> void:
	if GameState.tutorial_done:
		queue_free()
		return
	Events.player_action.connect(_on_player_action)
	Events.zone_cleared.connect(_on_zone_cleared)
	_card_x = _card.position.x
	_card.hide()
	get_tree().create_timer(START_DELAY, false).timeout.connect(_show_next_step)


func _process(_delta: float) -> void:
	if not _accepting or STEPS[_step]["action"] != &"move" or not is_instance_valid(_player):
		return
	var moved := IsoMath.flat(_player.global_position - _last_position).length()
	_last_position = _player.global_position
	_add_progress(moved)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _accepting:
		_refresh_header()


## The index of the step on screen, -1 before the first one.
func current_step() -> int:
	return _step


func _on_player_action(action: StringName) -> void:
	if _accepting and action == STEPS[_step]["action"]:
		_add_progress(1.0)


func _on_zone_cleared(_zone: Node3D) -> void:
	if not GameState.tutorial_done:
		_finish()


func _add_progress(amount: float) -> void:
	var goal: float = STEPS[_step]["count"]
	_progress = minf(_progress + amount, goal)
	_bar.value = _progress / goal
	if _progress >= goal:
		_complete_step()


func _complete_step() -> void:
	_accepting = false
	Audio.play(&"step_done", 0.0)
	_restart_tween()
	_tween.tween_property(_card, "modulate", Color(0.7, 1.0, 0.75), 0.08)
	_tween.tween_property(_card, "modulate", Color.WHITE, 0.25)
	_tween.tween_interval(0.35)
	_tween.tween_callback(_show_next_step)


func _show_next_step() -> void:
	if GameState.tutorial_done:
		return  # The courtyard was cleared before the first card came up.
	_step += 1
	if _step >= STEPS.size():
		_finish()
		return
	var step: Dictionary = STEPS[_step]
	_refresh_header()
	_text.text = step["text"]
	_set_icons(InputIcons.for_action(step["input"]))
	_progress = 0.0
	_bar.value = 0.0
	_bar.show()
	if step["action"] == &"move":
		_player = get_tree().get_first_node_in_group(&"player") as Player
		if _player:
			_last_position = _player.global_position
	_accepting = true
	_slide_in()


func _finish() -> void:
	_accepting = false
	GameState.tutorial_done = true
	_header.hide()
	_bar.hide()
	_set_icons(null)
	_text.text = "TUTORIAL_DONE"
	_slide_in()
	_tween.tween_interval(DONE_TIME)
	_tween.tween_property(_card, "modulate:a", 0.0, 0.6)
	_tween.tween_callback(queue_free)


func _refresh_header() -> void:
	_header.text = tr("TUTORIAL_HEADER") % [_step + 1, STEPS.size()]


func _set_icons(icons: Control) -> void:
	for child in _icons.get_children():
		child.queue_free()
	_icons.visible = icons != null
	if icons:
		_icons.add_child(icons)
	# The card keeps its largest size otherwise; let it fit the new content.
	_card.reset_size.call_deferred()


func _slide_in() -> void:
	_card.show()
	_card.modulate = Color.WHITE
	_card.position.x = SLIDE_FROM_X
	_restart_tween()
	_tween.tween_property(_card, "position:x", _card_x, 0.3) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _restart_tween() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
