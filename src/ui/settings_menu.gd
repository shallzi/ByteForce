class_name SettingsMenu
extends CanvasLayer

signal closed

const LANGUAGE_NAMES := {"kk": "Қазақша", "ru": "Русский", "en": "English"}
const TABS := ["SETTINGS_TAB_AUDIO", "SETTINGS_TAB_GRAPHICS", "SETTINGS_TAB_LANGUAGE", "SETTINGS_TAB_CONTROLS"]
const VOLUMES := [[&"Master", "SETTINGS_VOLUME_MASTER"], [&"Music", "SETTINGS_VOLUME_MUSIC"], [&"SFX", "SETTINGS_VOLUME_SFX"],
	[&"Voice", "SETTINGS_VOICE"]]
const AUDIO_SWITCHES := [[&"music_enabled", "SETTINGS_MUSIC_ON"], [&"voice_enabled", "SETTINGS_VOICE_ON"],
	[&"subtitles_enabled", "SETTINGS_SUBTITLES"], [&"cutscenes_enabled", "SETTINGS_CUTSCENES"]]
const SLOT_TITLES := ["SETTINGS_KEYBOARD", "SETTINGS_KEYBOARD_ALT", "SETTINGS_GAMEPAD"]
const FONT_SIZE := 21
const CAPTURE_GRACE := 0.15
const SHADER_CACHE_DIR := "user://shader_cache"

var _tabs: TabContainer
var _slot_buttons := {}
var _capture_action: StringName = &""
var _capture_slot := -1
var _capture_since := 0
var _capture_label: Label
var _language_buttons := {}
var _back: Button
var _fps_option: OptionButton
var _lock_option: OptionButton
var _cache_button: Button
var _cache_cleared := false


static func open(parent: Node) -> SettingsMenu:
	var menu := SettingsMenu.new()
	menu.name = &"SettingsMenu"
	parent.add_child(menu)
	return menu


static func is_open(parent: Node) -> bool:
	return parent.has_node(^"SettingsMenu")


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	Settings.bindings_changed.connect(_refresh_bindings)
	InputDevice.changed.connect(_on_device_changed)
	_refresh_bindings()
	_focus_first.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		for i in TABS.size():
			_tabs.set_tab_title(i, tr(TABS[i]))
		_fps_option.set_item_text(0, tr("SETTINGS_FPS_UNLIMITED"))
		_lock_option.set_item_text(0, tr("SETTINGS_LOCK_TOGGLE"))
		_lock_option.set_item_text(1, tr("SETTINGS_LOCK_HOLD"))
		_refresh_cache_button()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.1, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(1100, 0)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	panel.add_child(column)

	var title := Label.new()
	title.text = "MENU_SETTINGS"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override(&"font_size", 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_tabs.add_theme_font_override(&"font", Typography.font(&"strong"))
	column.add_child(_tabs)
	for page in [_build_audio(), _build_graphics(), _build_language(), _build_controls()]:
		_tabs.add_child(page)
	for i in TABS.size():
		_tabs.set_tab_title(i, tr(TABS[i]))
	_tabs.tab_changed.connect(_on_tab_changed)

	_back = _button("MENU_BACK")
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back.custom_minimum_size = Vector2(260, 0)
	_back.pressed.connect(close)
	column.add_child(_back)


func _page() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 14)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	margin.add_child(page)
	return page


func _row(page: VBoxContainer, caption: String, control: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 18)
	var label := _label(caption)
	label.custom_minimum_size = Vector2(380, 0)
	row.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	page.add_child(row)


func _build_audio() -> Control:
	var page := _page()
	for entry in VOLUMES:
		var bus: StringName = entry[0]
		var holder := HBoxContainer.new()
		holder.add_theme_constant_override(&"separation", 14)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = Settings.volumes[bus]
		slider.custom_minimum_size = Vector2(360, 32)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var percent := _label("")
		percent.custom_minimum_size = Vector2(70, 0)
		percent.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		percent.text = "%d%%" % roundi(slider.value * 100.0)
		slider.value_changed.connect(_on_volume_changed.bind(bus, percent))
		holder.add_child(slider)
		holder.add_child(percent)
		_row(page, entry[1], holder)
	for option in AUDIO_SWITCHES:
		var check := CheckButton.new()
		check.button_pressed = Settings.get(option[0])
		check.toggled.connect(_on_option_toggled.bind(option[0]))
		_row(page, option[1], check)
	return page.get_parent()


func _build_graphics() -> Control:
	var page := _page()
	var desktop_only: Array[Control] = []
	for option in [[&"fullscreen", "SETTINGS_FULLSCREEN"], [&"vsync", "SETTINGS_VSYNC"],
			[&"shadows", "SETTINGS_SHADOWS"], [&"post_grade", "SETTINGS_POST_GRADE"], [&"show_fps", "SETTINGS_SHOW_FPS"]]:
		var check := CheckButton.new()
		check.button_pressed = Settings.get(option[0])
		check.toggled.connect(_on_option_toggled.bind(option[0]))
		_row(page, option[1], check)
		if option[0] == &"vsync" or (option[0] == &"fullscreen" and not Settings.supports_fullscreen()):
			desktop_only.append(check)
	var resolution := OptionButton.new()
	resolution.add_theme_font_size_override(&"font_size", FONT_SIZE)
	for value: float in Settings.RENDER_SCALES:
		resolution.add_item("%d %%" % roundi(value * 100.0))
	resolution.selected = _closest_scale(Settings.render_scale)
	resolution.item_selected.connect(_on_render_scale_selected)
	_row(page, "SETTINGS_RENDER_SCALE", resolution)
	var fps := OptionButton.new()
	fps.add_theme_font_size_override(&"font_size", FONT_SIZE)
	for limit: int in Settings.FPS_LIMITS:
		fps.add_item(tr("SETTINGS_FPS_UNLIMITED") if limit == 0 else str(limit))
	fps.selected = maxi(0, Settings.FPS_LIMITS.find(Settings.fps_limit))
	fps.item_selected.connect(_on_fps_selected)
	_row(page, "SETTINGS_FPS_LIMIT", fps)
	_fps_option = fps
	desktop_only.append(fps)
	_cache_button = _button("")
	_cache_button.pressed.connect(_on_clear_cache_pressed)
	_row(page, "SETTINGS_SHADER_CACHE", _cache_button)
	_refresh_cache_button()
	desktop_only.append(_cache_button)
	if OS.has_feature("web"):
		for control in desktop_only:
			control.get_parent().hide()
	return page.get_parent()


func _build_language() -> Control:
	var page := _page()
	var group := ButtonGroup.new()
	for code: String in Settings.LANGUAGES:
		var button := _button(LANGUAGE_NAMES[code])
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.add_theme_font_override(&"font", Typography.font(&"option"))
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = code == Settings.language
		button.custom_minimum_size = Vector2(320, 0)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(_on_language_pressed.bind(code))
		page.add_child(button)
		_language_buttons[code] = button
	return page.get_parent()


func _build_controls() -> Control:
	var page := _page()
	page.add_theme_constant_override(&"separation", 8)
	var lock := OptionButton.new()
	lock.add_theme_font_size_override(&"font_size", FONT_SIZE)
	lock.add_item(tr("SETTINGS_LOCK_TOGGLE"))
	lock.add_item(tr("SETTINGS_LOCK_HOLD"))
	lock.selected = 1 if Settings.lock_on_hold else 0
	lock.item_selected.connect(_on_lock_mode_selected)
	_row(page, "SETTINGS_LOCK_ON_MODE", lock)
	_lock_option = lock

	_capture_label = _label("SETTINGS_REBIND_HINT")
	_capture_label.add_theme_font_size_override(&"font_size", 17)
	_capture_label.modulate = Color(0.8, 0.86, 1.0)
	page.add_child(_capture_label)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 14)
	grid.add_theme_constant_override(&"v_separation", 4)
	grid.add_child(Control.new())
	for title: String in SLOT_TITLES:
		var header := _label(title)
		header.add_theme_font_size_override(&"font_size", 17)
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(header)
	for action: StringName in Settings.REBINDABLE:
		var caption := _label("ACTION_" + String(action).to_upper())
		caption.custom_minimum_size = Vector2(300, 0)
		grid.add_child(caption)
		var buttons: Array[Button] = []
		for slot in 3:
			var button := Button.new()
			button.custom_minimum_size = Vector2(200, 36)
			button.add_theme_font_size_override(&"font_size", 17)
			button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			button.pressed.connect(_start_capture.bind(action, slot))
			button.gui_input.connect(_on_slot_gui_input.bind(action, slot))
			grid.add_child(button)
			buttons.append(button)
		_slot_buttons[action] = buttons
	page.add_child(grid)

	var reset := _button("SETTINGS_RESET_BINDINGS")
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect(_on_reset_pressed)
	page.add_child(reset)
	return page.get_parent()


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return label


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override(&"font_size", 22)
	return button


func _refresh_bindings() -> void:
	for action: StringName in _slot_buttons:
		for slot in 3:
			_show_binding(_slot_buttons[action][slot], Settings.binding(action, slot), slot)


func _show_binding(button: Button, data: Dictionary, slot: int) -> void:
	for child in button.get_children():
		button.remove_child(child)
		child.queue_free()
	button.text = ""
	var event := Settings.event_from_binding(data)
	if event == null:
		button.text = "—"
		return
	var playstation := InputDevice.current == InputDevice.Device.PLAYSTATION
	if slot == Settings.SLOT_PAD and InputDevice.current == InputDevice.Device.KEYBOARD:
		var pads := Input.get_connected_joypads()
		playstation = not pads.is_empty() and InputDevice.pad_type(pads[0]) == InputDevice.Device.PLAYSTATION
	var icon := InputIcons.icon_for_event(event, playstation)
	if icon == null:
		button.text = "?"
		return
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(icon)
	button.add_child(center)


func _start_capture(action: StringName, slot: int) -> void:
	Audio.play(&"ui_click", 0.0)
	_capture_action = action
	_capture_slot = slot
	_capture_since = Time.get_ticks_msec()
	var button: Button = _slot_buttons[action][slot]
	for child in button.get_children():
		button.remove_child(child)
		child.queue_free()
	button.text = "…"
	_capture_label.text = "SETTINGS_PRESS_BUTTON" if slot == Settings.SLOT_PAD else "SETTINGS_PRESS_KEY"
	_capture_label.modulate = Color(1.0, 0.85, 0.4)


func _end_capture() -> void:
	_capture_action = &""
	_capture_slot = -1
	_capture_label.text = "SETTINGS_REBIND_HINT"
	_capture_label.modulate = Color(0.8, 0.86, 1.0)
	_refresh_bindings()


func is_capturing() -> bool:
	return _capture_slot >= 0


func _input(event: InputEvent) -> void:
	if not is_capturing():
		return
	if not event.is_pressed() or event.is_echo():
		if event is InputEventJoypadMotion:
			pass
		else:
			return
	if Time.get_ticks_msec() - _capture_since < CAPTURE_GRACE * 1000.0:
		return
	var cancel := (event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE) \
		or (event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START)
	var accepted: InputEvent = null
	if not cancel:
		if _capture_slot == Settings.SLOT_PAD:
			if event is InputEventJoypadButton:
				if not Settings.is_reserved(Settings.binding_from_event(event)):
					accepted = event
			elif event is InputEventJoypadMotion:
				var motion := event as InputEventJoypadMotion
				var trigger := motion.axis == JOY_AXIS_TRIGGER_LEFT or motion.axis == JOY_AXIS_TRIGGER_RIGHT
				if trigger and motion.axis_value > 0.6:
					accepted = motion
		elif event is InputEventKey:
			if not Settings.is_reserved(Settings.binding_from_event(event)):
				accepted = event
		elif event is InputEventMouseButton:
			var index := (event as InputEventMouseButton).button_index
			if index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
				accepted = event
	if not cancel and accepted == null:
		if event is InputEventJoypadMotion or event is InputEventMouseMotion:
			return
		get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	var focus: Button = _slot_buttons[_capture_action][_capture_slot]
	if accepted:
		Settings.rebind(_capture_action, _capture_slot, accepted)
		Audio.play(&"step_done", 0.0)
	_end_capture()
	focus.grab_focus()


func _on_slot_gui_input(event: InputEvent, action: StringName, slot: int) -> void:
	if is_capturing() or not event.is_pressed():
		return
	var clear := (event is InputEventKey and (event as InputEventKey).keycode in [KEY_DELETE, KEY_BACKSPACE]) \
		or (event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT)
	if clear:
		Settings.clear_binding(action, slot)
		Audio.play(&"ui_click", 0.0)
		_slot_buttons[action][slot].accept_event()


func _on_device_changed(_device: int) -> void:
	if not is_capturing():
		_refresh_bindings()


func _unhandled_input(event: InputEvent) -> void:
	if is_capturing():
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.is_pressed():
		var button := (event as InputEventJoypadButton).button_index
		if button == JOY_BUTTON_LEFT_SHOULDER or button == JOY_BUTTON_RIGHT_SHOULDER:
			var step := -1 if button == JOY_BUTTON_LEFT_SHOULDER else 1
			_tabs.current_tab = wrapi(_tabs.current_tab + step, 0, _tabs.get_tab_count())
			get_viewport().set_input_as_handled()


func _on_tab_changed(_tab: int) -> void:
	Audio.play(&"ui_click", 0.0)
	_focus_first.call_deferred()


func _focus_first() -> void:
	var page := _tabs.get_current_tab_control()
	for control in page.find_children("*", "BaseButton", true, false) + page.find_children("*", "Range", true, false):
		if (control as Control).is_visible_in_tree() and (control as Control).focus_mode != Control.FOCUS_NONE:
			(control as Control).grab_focus()
			return
	_back.grab_focus()


func close() -> void:
	if is_queued_for_deletion():
		return
	Audio.play(&"ui_click", 0.0)
	closed.emit()
	queue_free()


func _on_volume_changed(value: float, bus: StringName, percent: Label) -> void:
	Settings.set_volume(bus, value)
	percent.text = "%d%%" % roundi(value * 100.0)
	if bus != &"Music" and bus != &"Voice":
		Audio.play(&"ui_click", 0.0)


func _on_option_toggled(on: bool, option: StringName) -> void:
	Audio.play(&"ui_click", 0.0)
	Settings.set_option(option, on)


func _on_fps_selected(index: int) -> void:
	Settings.set_option(&"fps_limit", Settings.FPS_LIMITS[index])


func _on_render_scale_selected(index: int) -> void:
	Settings.set_option(&"render_scale", Settings.RENDER_SCALES[index])


static func _closest_scale(value: float) -> int:
	var best := 0
	for i in Settings.RENDER_SCALES.size():
		if absf(Settings.RENDER_SCALES[i] - value) < absf(Settings.RENDER_SCALES[best] - value):
			best = i
	return best


func _on_lock_mode_selected(index: int) -> void:
	Settings.set_option(&"lock_on_hold", index == 1)


func _on_language_pressed(code: String) -> void:
	Audio.play(&"ui_click", 0.0)
	Settings.set_language(code)


func _on_reset_pressed() -> void:
	Audio.play(&"ui_click", 0.0)
	Settings.reset_bindings()


func _on_clear_cache_pressed() -> void:
	Audio.play(&"ui_click", 0.0)
	clear_folder(SHADER_CACHE_DIR)
	_cache_cleared = true
	_refresh_cache_button()


func _refresh_cache_button() -> void:
	if _cache_button == null:
		return
	if _cache_cleared:
		_cache_button.text = tr("SETTINGS_CACHE_CLEARED")
		return
	_cache_button.text = tr("SETTINGS_CLEAR_CACHE") % ("%.1f" % (folder_size(SHADER_CACHE_DIR) / 1048576.0))


static func folder_size(path: String) -> int:
	var dir := DirAccess.open(path)
	if dir == null:
		return 0
	var total := 0
	for file in dir.get_files():
		var handle := FileAccess.open(path.path_join(file), FileAccess.READ)
		if handle:
			total += handle.get_length()
	for sub in dir.get_directories():
		total += folder_size(path.path_join(sub))
	return total


static func clear_folder(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for file in dir.get_files():
		dir.remove(file)
	for sub in dir.get_directories():
		clear_folder(path.path_join(sub))

