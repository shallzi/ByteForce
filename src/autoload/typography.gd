extends Node

const ROLES: Array[StringName] = [
	&"title", &"subtitle", &"banner", &"story", &"button", &"option", &"badge", &"body", &"strong",
]

var _roles := {}


func _ready() -> void:
	for role: StringName in ROLES:
		_roles[role] = load("res://src/ui/fonts/%s.tres" % role)


func font(role: StringName) -> Font:
	return _roles[role]


func use(control: Control, role: StringName) -> void:
	control.add_theme_font_override(&"font", font(role))

