extends CanvasLayer
## A small control guide for the movement prototype.

var _capture_hint: Label


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 28)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(margin)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	var title := _label("RECALL OR FALL", 27)
	title.add_theme_color_override("font_color", Color("17344b"))
	column.add_child(title)
	var subtitle := _label("A LITTLE MEMORY. A LONG WAY DOWN.", 12)
	subtitle.add_theme_color_override("font_color", Color("36556c"))
	column.add_child(subtitle)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.13, 0.20, 0.88)
	style.set_corner_radius_all(12)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", style)
	column.add_child(panel)
	var guide := VBoxContainer.new()
	guide.add_theme_constant_override("separation", 5)
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(guide)
	var controls := _label("W A S D  /  ARROWS    Walk       MOUSE    Look       R    Reset", 15)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide.add_child(controls)
	_capture_hint = _label("", 12)
	_capture_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_capture_hint.add_theme_color_override("font_color", Color("b9cddd"))
	guide.add_child(_capture_hint)
	var badge := Label.new()
	badge.text = "MOVEMENT PROTOTYPE  /  01"
	badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	badge.position = Vector2(-285, 34)
	badge.add_theme_font_size_override("font_size", 12)
	badge.add_theme_color_override("font_color", Color("36556c"))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(badge)


func update_capture_hint(captured: bool) -> void:
	_capture_hint.text = "ESC    Release mouse   ·   Walk off the edge to return to the center" if captured else "Click inside the game to control the camera"


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("edf4fa"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
