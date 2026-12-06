
extends CanvasLayer
## Author: Yourui Yang
## Onboarding - Tutorial instructions and feedback.

var _title: Label
var _description: Label
var _progress: ProgressBar
var _footer: Label


func _ready() -> void:
	layer = 10

	var root := Control.new()
	add_child(root)

	root.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel := PanelContainer.new()
	root.add_child(panel)

	panel.set_anchors_and_offsets_preset(
		Control.PRESET_CENTER_BOTTOM
	)

	panel.offset_left = -330
	panel.offset_right = 330
	panel.offset_top = -185
	panel.offset_bottom = -24

	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()

	style.bg_color = Color(0.06, 0.13, 0.20, 0.94)
	style.set_corner_radius_all(12)

	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 12
	style.content_margin_bottom = 12

	panel.add_theme_stylebox_override("panel", style)

	var column := VBoxContainer.new()

	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE

	panel.add_child(column)

	_title = _make_label(column, 24)
	_description = _make_label(column, 17)

	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_progress = ProgressBar.new()

	_progress.min_value = 0.0
	_progress.max_value = 100.0
	_progress.show_percentage = false

	_progress.custom_minimum_size = Vector2(0, 8)
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE

	column.add_child(_progress)

	_footer = _make_label(column, 13)
	refresh_controls()
	_footer.add_theme_color_override("font_color", Color("b9cddd"))


func refresh_controls() -> void:
	var retry_key := "R"
	for event in InputMap.action_get_events("reset_player"):
		if event is InputEventKey:
			retry_key = OS.get_keycode_string(event.physical_keycode if event.physical_keycode else event.keycode)
			break
	_footer.text = "Enter: Continue   %s: Retry   Esc: Pause   F1: Exit" % retry_key


func _make_label(parent: Control, font_size: int) -> Label:
	var label := Label.new()

	label.add_theme_font_size_override(
		"font_size",
		font_size
	)

	label.add_theme_color_override(
		"font_color",
		Color("edf4fa")
	)

	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	parent.add_child(label)

	return label


func show_step(
	heading: String,
	description: String,
	progress: float,
	success: bool = false,
	failed: bool = false
) -> void:
	_title.text = heading
	_description.text = description

	_progress.value = clampf(progress, 0.0, 100.0)

	var title_color := Color("edf4fa")

	if success:
		title_color = Color("8de5a1")
	elif failed:
		title_color = Color("ff9999")

	_title.add_theme_color_override(
		"font_color",
		title_color
	)
