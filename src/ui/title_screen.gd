extends Control

enum Section { MAIN, SETTINGS, CREDITS }

const CONTROLS := [
	[&"move", "CONTROL_MOVE"],
	[&"attack_saber", "CONTROL_SABER"],
	[&"throw_snowball", "CONTROL_SNOWBALL"],
	[&"dash", "CONTROL_DASH"],
]
const ZONE_KEYS := ["ZONE_COURTYARD", "ZONE_TREE_HALL", "ZONE_PANTRY", "ZONE_GALLERY", "ZONE_THRONE"]
const ENTRANCE_FADE := 1.4
const LEAVE_TIME := 1.25

var _section := Section.MAIN
var _busy := false
var _opener: Control
var _settings_menu: SettingsMenu
var _credits: CreditsPanel
var _shade_tween: Tween
var _main_tween: Tween

@onready var _backdrop: MenuBackdrop = $Backdrop
@onready var _shade: ColorRect = $Shade
@onready var _main: Control = $Main
@onready var _panels: Control = $Panels
@onready var _fade: ColorRect = $Fade
@onready var _logo_top: Label = %LogoTop
@onready var _logo_bottom: Label = %LogoBottom
@onready var _tagline: Label = %Tagline
@onready var _play: GlowButton = %Play
@onready var _continue_row: Control = %ContinueRow
@onready var _continue: GlowButton = %Continue
@onready var _continue_info: Label = %ContinueInfo
@onready var _settings_button: GlowButton = %Settings
@onready var _intro: GlowButton = %Intro
@onready var _presentation: GlowButton = %Presentation
@onready var _credits_button: GlowButton = %Credits
@onready var _quit: GlowButton = %Quit
@onready var _best: Label = %Best
@onready var _footer: Control = %Footer
@onready var _controls: HFlowContainer = %Controls


func _ready() -> void:
	Audio.play_music(Audio.THEME_MUSIC, 1.5)
	Audio.play_ambience(&"wind_loop", -17.0, 2.5)
	_play.pressed.connect(_on_play_pressed)
	_continue.pressed.connect(_on_continue_pressed)
	_settings_button.pressed.connect(_open.bind(Section.SETTINGS, _settings_button))
	_intro.pressed.connect(_on_intro_pressed)
	_presentation.pressed.connect(_on_presentation_pressed)
	_credits_button.pressed.connect(_open.bind(Section.CREDITS, _credits_button))
	_quit.pressed.connect(_on_quit_pressed)
	_quit.visible = not (OS.has_feature("web") or OS.has_feature("ios"))
	_continue_row.visible = GameState.has_checkpoint()
	_play.focus_entered.connect(_backdrop.set_on_guard.bind(true))
	_play.focus_exited.connect(_backdrop.set_on_guard.bind(false))

	for entry in CONTROLS:
		_controls.add_child(InputIcons.hint(entry[0], entry[1], 16))
	_credits = CreditsPanel.new()
	_credits.hide()
	_credits.back_requested.connect(_close)
	_panels.add_child(_credits)
	_refresh_texts()
	_logo_top.resized.connect(_fit_logo)
	_logo_bottom.resized.connect(_fit_logo)
	get_viewport().size_changed.connect(_on_resized)
	_on_resized()
	_play.grab_focus()
	_entrance()
	if GameState.wants_launch_presentation():
		_on_presentation_pressed()
		return
	get_tree().create_timer(0.6).timeout.connect(GameState.preload_level)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_texts()


func _unhandled_input(event: InputEvent) -> void:
	if _busy:
		return
	if event.is_action_pressed(&"ui_cancel") and _section == Section.CREDITS:
		_close()
		get_viewport().set_input_as_handled()


func _open(section: Section, opener: Control) -> void:
	if _busy or _section == section:
		return
	_section = section
	_opener = opener
	Audio.play(&"whoosh", 0.05, -14.0)
	_slide_main(false)
	_backdrop.frame(MenuBackdrop.Frame.SETTINGS if section == Section.SETTINGS else MenuBackdrop.Frame.CREDITS)
	_backdrop.salute()
	_shade_to(0.25, 1.0)
	if section == Section.SETTINGS:
		_settings_menu = SettingsMenu.open(self)
		_settings_menu.closed.connect(_close)
		return
	if not _credits.visible:
		_credits.modulate.a = 0.0
		_credits.show()
		await get_tree().process_frame
		if _section != Section.CREDITS:
			_credits.hide()
			return
	_place_panel(_credits)
	_credits.present(1.0)


func _close() -> void:
	if _section == Section.MAIN:
		return
	Audio.play(&"whoosh", 0.05, -16.0)
	if _section == Section.CREDITS:
		_credits.dismiss(1.0)
	else:
		_settings_menu = null
	_section = Section.MAIN
	_slide_main(true)
	_backdrop.frame(MenuBackdrop.Frame.MAIN)
	_shade_to(1.0, 0.0)
	if _opener:
		_opener.grab_focus()


func _place_panel(panel: MenuPanel) -> void:
	panel.reset_size()
	var margin := clampf(_panels.size.x * 0.06, 32.0, 96.0)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, int(margin))
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH


func _slide_main(come_in: bool) -> void:
	if _main_tween:
		_main_tween.kill()
	_main_tween = create_tween().set_parallel()
	if come_in:
		_main.show()
		_main_tween.tween_property(_main, "modulate:a", 1.0, 0.35).set_delay(0.12)
		_main_tween.tween_property(_main, "position:x", 0.0, 0.45).set_delay(0.12) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_main_tween.tween_property(_main, "modulate:a", 0.0, 0.22)
		_main_tween.tween_property(_main, "position:x", -60.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_main_tween.chain().tween_callback(_main.hide)


func _shade_to(left: float, right: float) -> void:
	if _shade_tween:
		_shade_tween.kill()
	var material := _shade.material as ShaderMaterial
	_shade_tween = create_tween().set_parallel()
	_shade_tween.tween_method(func(v: float) -> void: material.set_shader_parameter(&"left_amount", v),
		float(material.get_shader_parameter(&"left_amount")), left, 0.6).set_trans(Tween.TRANS_SINE)
	_shade_tween.tween_method(func(v: float) -> void: material.set_shader_parameter(&"right_amount", v),
		float(material.get_shader_parameter(&"right_amount")), right, 0.6).set_trans(Tween.TRANS_SINE)


func _entrance() -> void:
	_fade.show()
	_fade.modulate.a = 1.0
	_backdrop.frame(MenuBackdrop.Frame.MAIN, 0.9)
	var staged: Array[Control] = [_logo_top, _logo_bottom, _tagline, _play, _continue_row, _settings_button, _intro,
		_presentation, _credits_button, _quit, _best, _footer]
	for item in staged:
		item.modulate.a = 0.0
	for button: GlowButton in [_play, _continue, _settings_button, _intro, _presentation, _credits_button, _quit]:
		button.set_appear(0.0)
	await get_tree().process_frame
	var tween := create_tween().set_parallel()
	tween.tween_property(_fade, "modulate:a", 0.0, ENTRANCE_FADE).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_fade.hide).set_delay(ENTRANCE_FADE)

	_logo_top.scale = Vector2.ONE * 1.35
	tween.tween_property(_logo_top, "modulate:a", 1.0, 0.5).set_delay(0.5)
	tween.tween_property(_logo_top, "scale", Vector2.ONE, 0.8).set_delay(0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(Audio.play.bind(&"magic_sparkle", 0.0, -10.0)).set_delay(0.55)
	_rise(tween, _logo_bottom, 0.8, 24.0)
	_rise(tween, _tagline, 1.0, 16.0)
	var delay := 1.15
	for item: Control in [_play, _continue_row, _settings_button, _intro, _presentation, _credits_button, _quit]:
		if not item.visible:
			continue
		tween.tween_property(item, "modulate:a", 1.0, 0.35).set_delay(delay)
		tween.tween_method(_slide_in.bind(item), -70.0, 0.0, 0.5).set_delay(delay) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for button in _buttons_in(item):
			tween.tween_method(button.set_appear, 0.0, 1.0, 0.4).set_delay(delay)
		delay += 0.08
	for item: Control in [_best, _footer]:
		tween.tween_property(item, "modulate:a", 1.0, 0.6).set_delay(delay + 0.1)


func _slide_in(offset: float, item: Control) -> void:
	item.position.x = offset


func _rise(tween: Tween, item: Control, delay: float, distance: float) -> void:
	tween.tween_property(item, "modulate:a", 1.0, 0.5).set_delay(delay)
	tween.tween_property(item, "position:y", item.position.y, 0.6).from(item.position.y + distance).set_delay(delay) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func _buttons_in(item: Control) -> Array[GlowButton]:
	var found: Array[GlowButton] = []
	if item is GlowButton:
		found.append(item)
	for child in item.get_children():
		if child is GlowButton:
			found.append(child)
	return found


func _on_play_pressed() -> void:
	var intro_next := Settings.cutscenes_enabled and not Settings.intro_seen
	_leave(GameState.start_game, intro_next)


func _on_continue_pressed() -> void:
	_leave(GameState.continue_game, false)


func _on_intro_pressed() -> void:
	_leave(GameState.start_game.bind(true), true)


func _on_presentation_pressed() -> void:
	_leave(GameState.start_presentation, false)


func _on_quit_pressed() -> void:
	if _busy:
		return
	_busy = true
	Audio.stop_music(0.5)
	var tween := create_tween()
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	_fade.show()
	tween.tween_property(_fade, "modulate:a", 1.0, 0.45)
	tween.tween_callback(GameState.quit_game)


func _leave(start: Callable, intro_next: bool) -> void:
	if _busy:
		return
	_busy = true
	get_viewport().gui_release_focus()
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	if _credits.visible:
		_credits.dismiss(1.0)
	_backdrop.dive()
	if intro_next:
		Audio.stop_music(LEAVE_TIME)
	Audio.play(&"whoosh", 0.0, -5.0)
	Audio.play_ambience(&"", 0.0, LEAVE_TIME)
	var tween := create_tween().set_parallel()
	tween.tween_property(_main, "modulate:a", 0.0, 0.45)
	_fade.show()
	tween.tween_property(_fade, "modulate:a", 1.0, LEAVE_TIME - 0.4).set_delay(0.4).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(start)


func _refresh_texts() -> void:
	var title := tr("GAME_TITLE")
	var parts := title.split(":", false, 1)
	_logo_top.text = parts[0].strip_edges()
	_logo_bottom.text = parts[1].strip_edges() if parts.size() > 1 else ""
	_logo_bottom.visible = parts.size() > 1
	if GameState.record_rank > 0 or GameState.best_time > 0.0:
		_best.text = tr("MENU_BEST_STYLE") % StyleMeter.rank_letter(GameState.record_rank)
		if GameState.best_time > 0.0:
			_best.text += tr("MENU_BEST_TIME") % GameState.time_text(GameState.best_time)
	else:
		_best.text = tr("MENU_NO_RECORD")
	var checkpoint := GameState.load_checkpoint()
	if not checkpoint.is_empty():
		var zone := clampi(int(checkpoint.get("zone", 0)), 0, ZONE_KEYS.size() - 1)
		_continue_info.text = tr("MENU_CONTINUE_INFO") % [tr(ZONE_KEYS[zone]), GameState.time_text(float(checkpoint.get("elapsed", 0.0)))]


func _fit_logo() -> void:
	for label: Label in [_logo_top, _logo_bottom]:
		label.pivot_offset = label.size * 0.5
		(label.material as ShaderMaterial).set_shader_parameter(&"box_size", label.size)


func _on_resized() -> void:
	var screen := get_viewport_rect().size
	(_shade.material as ShaderMaterial).set_shader_parameter(&"aspect", screen.x / maxf(screen.y, 1.0))
	if _credits.visible:
		_place_panel(_credits)

