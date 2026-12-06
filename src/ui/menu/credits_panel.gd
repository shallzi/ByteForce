class_name CreditsPanel
extends MenuPanel


func _init() -> void:
	super("CREDITS_TITLE")
	custom_minimum_size = Vector2(600, 0)
	var about := Label.new()
	about.text = "ABOUT_TEXT"
	about.theme_type_variation = &"StoryLabel"
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.add_theme_font_size_override(&"font_size", 21)
	about.add_theme_color_override(&"font_color", Color(0.92, 0.94, 1.0))
	_column.add_child(about)
	_add_heading("CREDITS_HEADING")
	var body := Label.new()
	body.text = "CREDITS_BODY"
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override(&"font_size", 18)
	body.add_theme_color_override(&"font_color", Color(0.78, 0.84, 1.0))
	body.add_theme_constant_override(&"line_spacing", 2)
	_column.add_child(body)
	var thanks := Label.new()
	thanks.text = "CREDITS_THANKS"
	thanks.theme_type_variation = &"StoryLabel"
	thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thanks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	thanks.add_theme_font_size_override(&"font_size", 22)
	thanks.add_theme_color_override(&"font_color", GOLD)
	_column.add_child(thanks)

