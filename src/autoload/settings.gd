extends Node
## Player-facing settings: key bindings and interface language (kk / ru / en).

const SETTINGS_PATH := "user://settings.cfg"
## ISO 639-1 codes. Note: Kazakh is "kk", not "kz" (that's the country code).
const LANGUAGES := ["ru", "kk", "en"]
const DEFAULT_LANGUAGE := "ru"

## Physical keys, so WASD works on any keyboard layout (RU and KZ included).
const KEY_BINDINGS := {
	&"move_up": [KEY_W, KEY_UP],
	&"move_down": [KEY_S, KEY_DOWN],
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"attack_saber": [KEY_J],
	&"throw_snowball": [KEY_K],
	&"dash": [KEY_SHIFT, KEY_SPACE],
	&"mount": [KEY_E, KEY_L],
	&"restart": [KEY_R],
	&"pause": [KEY_ESCAPE, KEY_P],
	&"toggle_debug": [KEY_F3],
	&"cycle_language": [KEY_F2],
}
const MOUSE_BINDINGS := {
	&"attack_saber": [MOUSE_BUTTON_LEFT],
	&"throw_snowball": [MOUSE_BUTTON_RIGHT],
}

var language := DEFAULT_LANGUAGE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_input()
	_load()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cycle_language"):
		cycle_language()


func set_language(code: String) -> void:
	language = code
	TranslationServer.set_locale(code)
	_save()


func cycle_language() -> void:
	var index := LANGUAGES.find(language)
	set_language(LANGUAGES[(index + 1) % LANGUAGES.size()])


## Actions are registered in code rather than in project.godot: easier to
## read and review, and the place to plug key rebinding in later. Actions
## already defined in the project settings are extended, not replaced.
func _register_input() -> void:
	for action in KEY_BINDINGS:
		_ensure_action(action)
		for keycode in KEY_BINDINGS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_add_event(action, event)
	for action in MOUSE_BINDINGS:
		_ensure_action(action)
		for button in MOUSE_BINDINGS[action]:
			var event := InputEventMouseButton.new()
			event.button_index = button
			InputMap.action_add_event(action, event)


func _ensure_action(action: StringName) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)


func _load() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)  # A missing file just means defaults.
	var saved: String = config.get_value("ui", "language", "")
	if not LANGUAGES.has(saved):
		saved = _guess_language()
	language = saved
	TranslationServer.set_locale(saved)


func _save() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("ui", "language", language)
	config.save(SETTINGS_PATH)


func _guess_language() -> String:
	var system_language := OS.get_locale_language()
	return system_language if LANGUAGES.has(system_language) else DEFAULT_LANGUAGE
