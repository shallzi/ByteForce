class_name ActionPrompt
extends HBoxContainer

var action: StringName


static func create(input_action: StringName) -> ActionPrompt:
	var prompt := ActionPrompt.new()
	prompt.action = input_action
	return prompt


func _init() -> void:
	add_theme_constant_override(&"separation", 6)
	mouse_filter = MOUSE_FILTER_IGNORE
	size_flags_vertical = SIZE_SHRINK_CENTER


func _ready() -> void:
	InputDevice.changed.connect(_on_input_changed)
	Settings.bindings_changed.connect(_rebuild)
	_rebuild()


func _on_input_changed(_device: int) -> void:
	_rebuild()


func _rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var icons := InputIcons.icons_for(action, InputDevice.current)
	for i in icons.size():
		if i > 0:
			add_child(InputIcons.slash())
		add_child(icons[i])

