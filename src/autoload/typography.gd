extends Node
## Fonts by role and language.
##
## The theme (src/ui/theme.tres) points each kind of text at one shared
## FontVariation per role (src/ui/fonts/<role>.tres): body text is the
## default font, buttons use "button", labels pick a role with a theme type
## variation (TitleLabel, BannerLabel, BadgeLabel, StoryLabel, HeaderLabel).
## On a language change this swaps the face inside each role, so every
## Label, Button and Label3D redraws in the right font with no scene edits.
##
## A face is mapped to a language only if it has all its letters: Seymour
## One, Neucha and Pattaya lack the Kazakh ones (Ә Ғ Қ Ң Ө Ү Һ), the English
## display faces have no Cyrillic. The fallbacks only catch stray characters
## (an ellipsis, a Kazakh word in another language), never whole words.

const DIR := "res://assets/fonts/"
const BALSAMIQ := DIR + "balsamiqsans/BalsamiqSans-Regular.ttf"
const BALSAMIQ_BOLD := DIR + "balsamiqsans/BalsamiqSans-Bold.ttf"
const SEYMOUR := DIR + "seymourone/SeymourOne-Regular.ttf"
const RUBIK_BUBBLES := DIR + "rubikbubbles/RubikBubbles-Regular.ttf"
const LOBSTER := DIR + "lobster/Lobster-Regular.ttf"
const PATTAYA := DIR + "pattaya/Pattaya-Regular.ttf"
const NEUCHA := DIR + "neucha/Neucha.ttf"
const MOUNTAINS := DIR + "mountainsofchristmas/MountainsofChristmas-Bold.ttf"
const SNOWBURST := DIR + "snowburstone/SnowburstOne-Regular.ttf"
const HENNY_PENNY := DIR + "hennypenny/HennyPenny-Regular.ttf"
const LUCKIEST_GUY := DIR + "luckiestguy/LuckiestGuy-Regular.ttf"

## role -> language -> face. "" is every other language, and must cover
## them all (it is also the role's fallback).
const FACES := {
	&"body": {"": BALSAMIQ},  # hints, tutorial, stats
	&"strong": {"": BALSAMIQ_BOLD},  # key caps, the road sign
	&"story": {"en": HENNY_PENNY, "ru": NEUCHA, "": BALSAMIQ},  # tagline, zone goals
	&"button": {"en": SEYMOUR, "ru": SEYMOUR, "": BALSAMIQ_BOLD},  # buttons, HUD, headers
	&"badge": {"en": LUCKIEST_GUY, "": RUBIK_BUBBLES},  # style rank, callouts, record
	&"title": {"en": MOUNTAINS, "": LOBSTER},  # game title, pause, results, boss
	&"banner": {"en": SNOWBURST, "ru": PATTAYA, "": LOBSTER},  # zone banners
}

var _faces := FACES.duplicate(true)
var _roles := {}  # role -> the theme's FontVariation
var _pinned := {}  # "role/language" -> a FontVariation that never switches
var _language := ""


func _ready() -> void:
	for role: StringName in _faces:
		_roles[role] = load("res://src/ui/fonts/%s.tres" % role)
	_apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply()


## The font of a role, for text drawn from code (Label3D, overrides). By
## default it follows the current language; pass `language` to pin one
## (a language's own name on its button).
func font(role: StringName, language := "") -> Font:
	if language.is_empty():
		return _roles[role]
	var key := "%s/%s" % [role, language]
	if not _pinned.has(key):
		_pinned[key] = FontVariation.new()
		_configure(_pinned[key], role, language)
	return _pinned[key]


## Makes any Control draw its text in a role, following the language.
func use(control: Control, role: StringName) -> void:
	control.add_theme_font_override(&"font", font(role))


## Remaps a role at runtime, e.g. set_face(&"title", "ru", Typography.PATTAYA)
## to try another face; "" as the language changes the default.
func set_face(role: StringName, language: String, path: String) -> void:
	_faces[role][language] = path
	_apply()
	for key: String in _pinned:
		if key.get_slice("/", 0) == role:
			_configure(_pinned[key], role, key.get_slice("/", 1))


func _apply() -> void:
	_language = TranslationServer.get_locale().get_slice("_", 0)
	for role: StringName in _roles:
		_configure(_roles[role], role, _language)


func _configure(variation: FontVariation, role: StringName, language: String) -> void:
	var faces: Dictionary = _faces[role]
	var path: String = faces.get(language, faces[""])
	var fallbacks: Array[Font] = []
	for other: String in [faces[""], BALSAMIQ]:
		var face: Font = load(other)
		if other != path and not fallbacks.has(face):
			fallbacks.append(face)
	variation.base_font = load(path)
	variation.fallbacks = fallbacks
