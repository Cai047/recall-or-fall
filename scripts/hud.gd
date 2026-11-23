extends CanvasLayer
## Round status and a small control guide; gameplay rules live in RoundController.

const Controller = preload("res://scripts/round_controller.gd")
const Result = Controller.Result

var _capture_hint: Label
var _controls: Label
var _round_status: VBoxContainer
var _phase: Label
var _target_row: HBoxContainer
var _target_swatch: ColorRect
var _target_name: Label
var _feedback: Label
var _round_mode: bool = false
var _sprint_unlocked: bool = false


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
	_round_status = VBoxContainer.new()
	_round_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide.add_child(_round_status)
	_phase = _label("Level 1   Phase: READY", 17)
	_round_status.add_child(_phase)
	_target_row = HBoxContainer.new()
	_target_row.add_theme_constant_override("separation", 8)
	_target_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_round_status.add_child(_target_row)
	_target_swatch = ColorRect.new()
	_target_swatch.custom_minimum_size = Vector2(24, 24)
	_target_swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_row.add_child(_target_swatch)
	_target_name = _label("", 16)
	_target_row.add_child(_target_name)
	_target_row.hide()
	_feedback = _label("", 14)
	_round_status.add_child(_feedback)
	_feedback.hide()
	_controls = _label("", 13)
	guide.add_child(_controls)
	update_sprint_hint(false)
	_capture_hint = _label("", 12)
	_capture_hint.add_theme_color_override("font_color", Color("b9cddd"))
	guide.add_child(_capture_hint)


func update_sprint_hint(unlocked: bool) -> void:
	_sprint_unlocked = unlocked
	var sprint_hint := "Hold Shift   Ninja sprint" if unlocked else ""
	var reset_hint := "Retry / Continue" if _round_mode else "Reset"
	_controls.text = "WASD / Arrows   Move\n" + sprint_hint + ("\n" if unlocked else "") + "Mouse   Look     R   " + reset_hint


func set_round_mode(enabled: bool) -> void:
	_round_mode = enabled
	_round_status.visible = enabled
	update_sprint_hint(_sprint_unlocked)


func update_round(controller: Controller, target_color: Color, target_color_name: String) -> void:
	var countdown := "   %ds" % ceili(controller.seconds_remaining) if controller.seconds_remaining > 0.0 else ""
	_phase.text = "Level %d   Phase: %s%s" % [controller.level, Controller.Phase.keys()[controller.phase], countdown]
	_target_row.visible = controller.target_color_id >= 0
	_target_swatch.color = target_color
	_target_name.text = "Target: " + target_color_name
	_feedback.visible = controller.result != null
	if controller.result != null:
		var messages := {
			Result.Reason.CORRECT: "Correct!",
			Result.Reason.WRONG_COLOR: "Wrong color.",
			Result.Reason.NO_TILE: "No tile underfoot.",
			Result.Reason.AIRBORNE: "You weren't on the ground.",
			Result.Reason.FELL: "You fell.",
		}
		if controller.result.passed:
			_feedback.text = "Correct! Next level in %ds." % ceili(controller.seconds_remaining)
		else:
			var retry_hint := " Retrying..." if controller.auto_retry_pending else " R to retry."
			_feedback.text = messages[controller.result.reason] + retry_hint


func update_capture_hint(captured: bool) -> void:
	_capture_hint.text = "Esc   Release mouse" if captured else "Click inside the game to resume"


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("edf4fa"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
