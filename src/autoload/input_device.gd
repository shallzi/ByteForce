extends Node

signal changed(device: Device)

enum Device { KEYBOARD, PLAYSTATION, XBOX }

const STICK_THRESHOLD := 0.4
const MOUSE_THRESHOLD := 6.0
const PLAYSTATION_NAMES := ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense", "sony", "wireless controller"]

var current := Device.KEYBOARD


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		_set_device(Device.KEYBOARD)
	elif event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.length() > MOUSE_THRESHOLD:
			_set_device(Device.KEYBOARD)
	elif event is InputEventJoypadButton:
		if event.is_pressed():
			_set_device(pad_type(event.device))
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > STICK_THRESHOLD:
			_set_device(pad_type(event.device))


func is_gamepad() -> bool:
	return current != Device.KEYBOARD


func use(device: Device) -> void:
	_set_device(device)


static func pad_type(device_id: int) -> Device:
	var pad_name := Input.get_joy_name(device_id).to_lower()
	for tag: String in PLAYSTATION_NAMES:
		if tag in pad_name:
			return Device.PLAYSTATION
	return Device.XBOX


func _set_device(device: Device) -> void:
	if device == current:
		return
	current = device
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if device == Device.KEYBOARD else Input.MOUSE_MODE_HIDDEN
	changed.emit(device)

