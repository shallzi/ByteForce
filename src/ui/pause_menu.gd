extends CanvasLayer
## Esc pauses the run: continue, restart or back to the title screen, with
## the full list of controls beside the buttons. Also pauses by itself when
## the window loses focus.

## Action → caption, shown as key icons from the real bindings.
const CONTROLS := [
	[&"move", "CONTROL_MOVE"],
	[&"attack_saber", "CONTROL_SABER"],
	[&"throw_snowball", "CONTROL_SNOWBALL"],
	[&"dash", "CONTROL_DASH"],
	[&"mount", "CONTROL_MOUNT"],
	[&"attack_saber", "CONTROL_DISMOUNT_SLASH"],
	[&"attack_saber", "CONTROL_WALTZ"],
	[&"move", "CONTROL_FIGURE"],
	[&"restart", "MENU_RESTART"],
	[&"cycle_language", "CONTROL_LANGUAGE"],
]

@onready var _continue: Button = %Continue
@onready var _restart: Button = %Restart
@onready var _menu: Button = %Menu
@onready var _controls: VBoxContainer = %Controls


func _ready() -> void:
	hide()
	_continue.pressed.connect(_resume)
	_restart.pressed.connect(_on_restart_pressed)
	_menu.pressed.connect(_on_menu_pressed)
	for entry in CONTROLS:
		_controls.add_child(InputIcons.hint(entry[0], entry[1], 19))


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause"):
		return
	if visible:
		_resume()
	elif GameState.is_running:
		_pause()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and GameState.is_running and not visible:
		_pause()


func _pause() -> void:
	show()
	get_tree().paused = true
	Audio.play(&"ui_click", 0.0)
	_continue.grab_focus()


func _resume() -> void:
	hide()
	get_tree().paused = false
	Audio.play(&"ui_click", 0.0)


func _on_restart_pressed() -> void:
	Audio.play(&"ui_click", 0.0)
	GameState.restart()


func _on_menu_pressed() -> void:
	Audio.play(&"ui_click", 0.0)
	GameState.go_to_menu()
