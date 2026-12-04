class_name InputIcons
## Builds key-cap and mouse icons for input actions straight from the
## bindings in Settings, so the tutorial, the pause menu and the title
## screen always show the real keys.

const MOVE_ACTIONS: Array[StringName] = [&"move_up", &"move_left", &"move_down", &"move_right"]


## Icons plus a short caption: "[LMB] / [J]  Saber".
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


## Icons for one action, alternatives separated by a slash.
## &"move" gives the WASD cluster.
static func for_action(action: StringName) -> Control:
	if action == &"move":
		return _movement_cluster()
	var icons: Array[Control] = []
	for mouse_button: MouseButton in Settings.MOUSE_BINDINGS.get(action, []):
		icons.append(MouseIcon.create(mouse_button))
	for keycode: Key in Settings.KEY_BINDINGS.get(action, []):
		icons.append(key_cap(OS.get_keycode_string(keycode)))

	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in icons.size():
		if i > 0:
			row.add_child(_slash())
		row.add_child(icons[i])
	return row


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


## W on top, A S D below, like on the keyboard.
static func _movement_cluster() -> Control:
	var keys: Array[Label] = []
	for action in MOVE_ACTIONS:
		keys.append(key_cap(OS.get_keycode_string(Settings.KEY_BINDINGS[action][0])))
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


static func _slash() -> Label:
	var slash := Label.new()
	slash.text = "/"
	slash.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	slash.modulate = Color(1, 1, 1, 0.6)
	slash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return slash
