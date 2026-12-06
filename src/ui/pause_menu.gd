extends CanvasLayer

@onready var _continue: Button = %Continue
@onready var _restart: Button = %Restart
@onready var _settings: Button = %Settings
@onready var _menu: Button = %Menu


func _ready() -> void:
	hide()
	_continue.pressed.connect(_resume)
	_restart.pressed.connect(_on_restart_pressed)
	_settings.pressed.connect(_on_settings_pressed)
	_menu.pressed.connect(_on_menu_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause") or SettingsMenu.is_open(self) or GameState.presentation:
		return
	if visible:
		_resume()
	elif GameState.is_running:
		_pause()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and GameState.is_running and not visible and not GameState.presentation:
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


func _on_settings_pressed() -> void:
	Audio.play(&"ui_click", 0.0)
	var menu := SettingsMenu.open(self)
	menu.closed.connect(_settings.grab_focus)


func _on_menu_pressed() -> void:
	Audio.play(&"ui_click", 0.0)
	GameState.go_to_menu()

