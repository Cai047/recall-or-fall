extends CanvasLayer
## A small control guide for the movement prototype.

var _capture_hint: Label
var _controls: Label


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
	var title := _label("RECALL OR FALL", 22)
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
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.13, 0.20, 0.88)
	style.set_corner_radius_all(12)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	column.add_child(panel)
	var guide := VBoxContainer.new()
	guide.add_theme_constant_override("separation", 5)
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(guide)
	_controls = _label("", 13)
	guide.add_child(_controls)
	update_sprint_hint(false)
	_capture_hint = _label("", 12)
	_capture_hint.add_theme_color_override("font_color", Color("b9cddd"))
	guide.add_child(_capture_hint)


func update_sprint_hint(unlocked: bool) -> void:
	var sprint_hint := "Hold Shift   Ninja sprint" if unlocked else ""
	_controls.text = "WASD / Arrows   Move\n" + sprint_hint + ("\n" if unlocked else "") + "Mouse   Look     R   Reset"


func update_capture_hint(captured: bool) -> void:
	_capture_hint.text = "Esc   Release mouse" if captured else "Click inside the game to resume"


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("edf4fa"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
