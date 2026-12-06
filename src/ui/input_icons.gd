class_name InputIcons

const MOVE_ACTIONS: Array[StringName] = [&"move_up", &"move_left", &"move_down", &"move_right"]


static func hint(action: StringName, text_key: String, font_size := 20) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(for_action(action))
	var caption := Label.new()
	caption.text = text_key
	caption.add_theme_font_size_override(&"font_size", font_size)
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(caption)
	return row


static func for_action(action: StringName) -> Control:
	if action == &"back_attack" or action == &"back_snowball":
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 4)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(BackArrow.new())
		row.add_child(_plus())
		row.add_child(ActionPrompt.create(&"attack_saber"))
		return row
	return ActionPrompt.create(action)


static func icons_for(action: StringName, device: int) -> Array[Control]:
	var icons: Array[Control] = []
	var pad := device != InputDevice.Device.KEYBOARD
	var playstation := device == InputDevice.Device.PLAYSTATION
	if action == &"move":
		icons.append(PadIcon.stick(false, playstation) if pad else _movement_cluster())
		return icons
	if not InputMap.has_action(action):
		return icons
	for event in InputMap.action_get_events(action):
		var icon := icon_for_event(event, playstation)
		if icon == null:
			continue
		var is_pad_event := event is InputEventJoypadButton or event is InputEventJoypadMotion
		if is_pad_event == pad:
			icons.append(icon)
		else:
			icon.free()
	return icons


static func icon_for_event(event: InputEvent, playstation := false) -> Control:
	if event is InputEventKey:
		return key_cap(key_name(event as InputEventKey))
	if event is InputEventMouseButton:
		var index := (event as InputEventMouseButton).button_index
		if index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			return MouseIcon.create(index)
		return key_cap("M%d" % index)
	if event is InputEventJoypadButton:
		return PadIcon.create((event as InputEventJoypadButton).button_index, playstation)
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		return PadIcon.from_axis(motion.axis, motion.axis_value, playstation)
	return null


static func key_name(event: InputEventKey) -> String:
	var code := event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	return OS.get_keycode_string(code)


static func key_cap(text: String) -> Label:
	var cap := Label.new()
	cap.text = text
	cap.theme_type_variation = &"KeyCap"
	cap.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap.custom_minimum_size = Vector2(30, 30)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return cap


static func slash() -> Label:
	var label := Label.new()
	label.text = "/"
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.modulate = Color(1, 1, 1, 0.6)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return label


static func _plus() -> Label:
	var label := slash()
	label.text = "+"
	return label


static func _movement_cluster() -> Control:
	var keys: Array[Label] = []
	for action in MOVE_ACTIONS:
		var text := "?"
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				text = key_name(event as InputEventKey)
				break
		keys.append(key_cap(text))
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(keys[0])
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override(&"separation", 3)
	for key in keys.slice(1):
		bottom.add_child(key)
	var cluster := VBoxContainer.new()
	cluster.add_theme_constant_override(&"separation", 3)
	cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cluster.add_child(top)
	cluster.add_child(bottom)
	return cluster

