extends Node

signal bindings_changed
signal changed

const SETTINGS_PATH := "user://settings.cfg"
const LANGUAGES := ["ru", "kk", "en"]
const DEFAULT_LANGUAGE := "ru"
const FPS_LIMITS := [0, 30, 60, 120, 144]
const RENDER_SCALES := [1.0, 0.85, 0.7]
const GRAPHICS_OPTIONS := ["fullscreen", "vsync", "fps_limit", "shadows", "post_grade", "render_scale", "show_fps"]
const STORY_OPTIONS := ["music_enabled", "voice_enabled", "subtitles_enabled", "cutscenes_enabled", "intro_seen"]
const BUS_NAMES := {&"master": &"Master", &"music": &"Music", &"sfx": &"SFX", &"voice": &"Voice"}
const SKIP_BINDINGS := [{"key": KEY_ESCAPE}, {"key": KEY_ENTER}, {"key": KEY_SPACE},
	{"pad": JOY_BUTTON_START}, {"pad": JOY_BUTTON_B}]

const REBINDABLE: Array[StringName] = [&"attack_saber", &"throw_snowball", &"dash", &"jump", &"lock_on", &"mount", &"taunt"]
const SLOT_KEYBOARD := 0
const SLOT_ALT := 1
const SLOT_PAD := 2
const DEFAULT_BINDINGS := {
	&"attack_saber": [{"mouse": MOUSE_BUTTON_LEFT}, {"key": KEY_J}, {"pad": JOY_BUTTON_X}],
	&"throw_snowball": [{"mouse": MOUSE_BUTTON_RIGHT}, {"key": KEY_K}, {"pad": JOY_BUTTON_Y}],
	&"dash": [{"key": KEY_SHIFT}, {}, {"pad": JOY_BUTTON_B}],
	&"jump": [{"key": KEY_SPACE}, {}, {"pad": JOY_BUTTON_A}],
	&"lock_on": [{"key": KEY_Q}, {"mouse": MOUSE_BUTTON_MIDDLE}, {"pad": JOY_BUTTON_LEFT_SHOULDER}],
	&"mount": [{"key": KEY_E}, {"key": KEY_L}, {"pad": JOY_BUTTON_RIGHT_SHOULDER}],
	&"taunt": [{"key": KEY_T}, {}, {"pad": JOY_BUTTON_DPAD_UP}],
}
const FIXED_BINDINGS := {
	&"move_up": [{"key": KEY_W}, {"key": KEY_UP}, {"axis": JOY_AXIS_LEFT_Y, "dir": -1}],
	&"move_down": [{"key": KEY_S}, {"key": KEY_DOWN}, {"axis": JOY_AXIS_LEFT_Y, "dir": 1}],
	&"move_left": [{"key": KEY_A}, {"key": KEY_LEFT}, {"axis": JOY_AXIS_LEFT_X, "dir": -1}],
	&"move_right": [{"key": KEY_D}, {"key": KEY_RIGHT}, {"axis": JOY_AXIS_LEFT_X, "dir": 1}],
	&"aim_up": [{"axis": JOY_AXIS_RIGHT_Y, "dir": -1}],
	&"aim_down": [{"axis": JOY_AXIS_RIGHT_Y, "dir": 1}],
	&"aim_left": [{"axis": JOY_AXIS_RIGHT_X, "dir": -1}],
	&"aim_right": [{"axis": JOY_AXIS_RIGHT_X, "dir": 1}],
	&"restart": [{"key": KEY_R}, {"pad": JOY_BUTTON_BACK}],
	&"pause": [{"key": KEY_ESCAPE}, {"key": KEY_P}, {"pad": JOY_BUTTON_START}],
	&"toggle_debug": [{"key": KEY_F3}],
	&"cycle_language": [{"key": KEY_F2}],
}

var language := DEFAULT_LANGUAGE
var volumes := {&"Master": 1.0, &"Music": 0.8, &"SFX": 1.0, &"Voice": 1.0}
var music_enabled := true
var voice_enabled := true
var subtitles_enabled := true
var cutscenes_enabled := true
var intro_seen := false
var fullscreen := false
var vsync := true
var fps_limit := 0
var shadows := true
var post_grade := true
var render_scale := 1.0
var show_fps := false
var lock_on_hold := false
var bindings := {}
var persist := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	bindings = DEFAULT_BINDINGS.duplicate(true)
	_load()
	_apply_input()
	_add_pad_accept()
	_apply_audio()
	_apply_graphics()
	get_tree().scene_changed.connect(_on_scene_changed)


func _add_pad_accept() -> void:
	var accept := InputEventJoypadButton.new()
	accept.button_index = JOY_BUTTON_A
	accept.device = -1
	if not InputMap.action_has_event(&"ui_accept", accept):
		InputMap.action_add_event(&"ui_accept", accept)


func _on_scene_changed() -> void:
	apply_shadows(get_tree().current_scene)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cycle_language"):
		cycle_language()


func set_language(code: String) -> void:
	language = code
	TranslationServer.set_locale(code)
	save()


func cycle_language() -> void:
	var index := LANGUAGES.find(language)
	set_language(LANGUAGES[(index + 1) % LANGUAGES.size()])


func set_volume(bus: StringName, linear: float) -> void:
	volumes[BUS_NAMES.get(bus, bus)] = clampf(linear, 0.0, 1.0)
	_apply_audio()
	changed.emit()
	save()


func volume(bus: StringName) -> float:
	return volumes.get(BUS_NAMES.get(bus, bus), 1.0)


static func volume_db(linear: float) -> float:
	return -60.0 if linear <= 0.001 else linear_to_db(linear)


func set_option(option: StringName, value: Variant) -> void:
	set(option, value)
	_apply_graphics()
	_apply_audio()
	changed.emit()
	save()


func set_flag(flag: StringName, value: bool) -> void:
	set_option(flag, value)


func mark_intro_seen() -> void:
	if not intro_seen:
		intro_seen = true
		save()


func show_subtitles() -> bool:
	return subtitles_enabled or not voice_enabled


func supports_fullscreen() -> bool:
	return not (OS.has_feature("web") or OS.has_feature("mobile"))


func _ensure_audio_buses() -> void:
	for bus: StringName in [&"Music", &"SFX", &"Voice"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, &"Master")


func _apply_audio() -> void:
	for bus: StringName in volumes:
		var index := AudioServer.get_bus_index(bus)
		if index < 0:
			continue
		var linear: float = volumes[bus]
		if bus != &"Music":
			AudioServer.set_bus_volume_db(index, volume_db(linear))
		var off := (bus == &"Music" and not music_enabled) or (bus == &"Voice" and not voice_enabled)
		AudioServer.set_bus_mute(index, linear <= 0.001 or off)


func _apply_graphics() -> void:
	Engine.max_fps = fps_limit
	var root := get_tree().root
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	root.scaling_3d_scale = clampf(render_scale, 0.5, 1.0)
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	var mode := DisplayServer.window_get_mode()
	var is_full := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen != is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	apply_shadows(get_tree().current_scene)


func apply_shadows(scene: Node) -> void:
	if scene == null:
		return
	for light in scene.find_children("*", "DirectionalLight3D", true, false):
		(light as DirectionalLight3D).shadow_enabled = shadows


func binding(action: StringName, slot: int) -> Dictionary:
	return bindings.get(action, [{}, {}, {}])[slot]


func rebind(action: StringName, slot: int, event: InputEvent) -> void:
	var new_binding := binding_from_event(event)
	if new_binding.is_empty():
		return
	var old_binding := binding(action, slot)
	for other: StringName in bindings:
		for other_slot in 3:
			if (other != action or other_slot != slot) and bindings[other][other_slot] == new_binding:
				bindings[other][other_slot] = old_binding
	bindings[action][slot] = new_binding
	_apply_input()
	save()


func is_reserved(data: Dictionary) -> bool:
	for action: StringName in FIXED_BINDINGS:
		if FIXED_BINDINGS[action].has(data):
			return true
	return false


func clear_binding(action: StringName, slot: int) -> void:
	bindings[action][slot] = {}
	_apply_input()
	save()


func reset_bindings() -> void:
	bindings = DEFAULT_BINDINGS.duplicate(true)
	_apply_input()
	save()


static func binding_from_event(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key := event as InputEventKey
		var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		return {"key": code}
	if event is InputEventMouseButton:
		return {"mouse": (event as InputEventMouseButton).button_index}
	if event is InputEventJoypadButton:
		return {"pad": (event as InputEventJoypadButton).button_index}
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		return {"axis": motion.axis, "dir": signi(roundi(motion.axis_value))}
	return {}


static func event_from_binding(data: Dictionary) -> InputEvent:
	if data.has("key"):
		var key := InputEventKey.new()
		key.physical_keycode = data["key"]
		return key
	if data.has("mouse"):
		var mouse := InputEventMouseButton.new()
		mouse.button_index = data["mouse"]
		return mouse
	if data.has("pad"):
		var button := InputEventJoypadButton.new()
		button.button_index = data["pad"]
		button.device = -1
		return button
	if data.has("axis"):
		var motion := InputEventJoypadMotion.new()
		motion.axis = data["axis"]
		motion.axis_value = float(data["dir"])
		motion.device = -1
		return motion
	return null


func _apply_input() -> void:
	var all := FIXED_BINDINGS.duplicate()
	all.merge(bindings, true)
	all[&"skip_cutscene"] = SKIP_BINDINGS
	for action: StringName in all:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		InputMap.action_erase_events(action)
		for data: Dictionary in all[action]:
			var event := event_from_binding(data)
			if event:
				InputMap.action_add_event(action, event)
	bindings_changed.emit()


func save() -> void:
	if not persist:
		return
	var config := ConfigFile.new()
	config.set_value("ui", "language", language)
	for bus: StringName in volumes:
		config.set_value("audio", String(bus), volumes[bus])
	for option in GRAPHICS_OPTIONS:
		config.set_value("graphics", option, get(option))
	config.set_value("controls", "lock_on_hold", lock_on_hold)
	for option in STORY_OPTIONS:
		config.set_value("story", option, get(option))
	for action: StringName in bindings:
		config.set_value("bindings", String(action), bindings[action])
	config.save(SETTINGS_PATH)


func _load() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	var saved: String = config.get_value("ui", "language", "")
	language = saved if LANGUAGES.has(saved) else _guess_language()
	TranslationServer.set_locale(language)
	for bus: StringName in volumes:
		volumes[bus] = float(config.get_value("audio", String(bus), volumes[bus]))
	for option in GRAPHICS_OPTIONS:
		set(option, config.get_value("graphics", option, get(option)))
	lock_on_hold = config.get_value("controls", "lock_on_hold", false)
	for option in STORY_OPTIONS:
		set(option, config.get_value("story", option, get(option)))
	for action: StringName in REBINDABLE:
		if not config.has_section_key("bindings", String(action)):
			continue
		var slots: Variant = config.get_value("bindings", String(action))
		if slots is Array and slots.size() == 3:
			bindings[action] = slots


func _guess_language() -> String:
	var system_language := OS.get_locale_language()
	return system_language if LANGUAGES.has(system_language) else DEFAULT_LANGUAGE

