extends Control
## Title screen: the game's name, Play, language choice and the best result.

const LANGUAGE_NAMES := {"kk": "Қазақша", "ru": "Русский", "en": "English"}
## The essentials only; the full list is in the pause menu.
const CONTROLS := [
	[&"move", "CONTROL_MOVE"],
	[&"attack_saber", "CONTROL_SABER"],
	[&"throw_snowball", "CONTROL_SNOWBALL"],
	[&"dash", "CONTROL_DASH"],
	[&"mount", "CONTROL_MOUNT"],
]

var _language_buttons := {}  # Language code -> Button

@onready var _play: Button = %Play
@onready var _quit: Button = %Quit
@onready var _languages: HBoxContainer = %Languages
@onready var _best: Label = %Best
@onready var _controls: HFlowContainer = %Controls
@onready var _snow: CPUParticles2D = $Snow


func _ready() -> void:
	Audio.play_music(Audio.THEME_MUSIC)
	_play.pressed.connect(_on_play_pressed)
	_quit.pressed.connect(_on_quit_pressed)
	# A browser tab can't be closed from inside the game.
	_quit.visible = not OS.has_feature("web")
	_build_language_buttons()
	for entry in CONTROLS:
		_controls.add_child(InputIcons.hint(entry[0], entry[1], 18))
	_refresh_best()
	resized.connect(_fit_snow)
	_fit_snow()
	_play.grab_focus()


func _notification(what: int) -> void:
	# Also fires when F2 cycles the language, not only on our buttons.
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_best()
		for code: String in _language_buttons:
			_language_buttons[code].set_pressed_no_signal(code == Settings.language)


func _build_language_buttons() -> void:
	var group := ButtonGroup.new()
	for code: String in Settings.LANGUAGES:
		var button := Button.new()
		button.text = LANGUAGE_NAMES[code]
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = code == Settings.language
		button.add_theme_font_size_override(&"font_size", 20)
		button.add_theme_font_override(&"font", Typography.font(&"button", code))
		button.pressed.connect(_on_language_pressed.bind(code))
		_languages.add_child(button)
		_language_buttons[code] = button


func _refresh_best() -> void:
	if GameState.best_score > 0:
		_best.text = tr("MENU_BEST") % [GameState.best_score, StyleMeter.rank_letter(GameState.record_rank)]
	else:
		_best.text = tr("MENU_NO_RECORD")


## The snow emitter spans the whole width, whatever the window shape.
func _fit_snow() -> void:
	_snow.position.x = size.x * 0.5
	_snow.emission_rect_extents.x = size.x * 0.6


func _on_play_pressed() -> void:
	Audio.play(&"ui_click", 0.0)
	GameState.start_game()


func _on_quit_pressed() -> void:
	GameState.quit_game()


func _on_language_pressed(code: String) -> void:
	Audio.play(&"ui_click", 0.0)
	Settings.set_language(code)
