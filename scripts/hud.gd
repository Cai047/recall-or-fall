extends CanvasLayer
## Presents the round state supplied by the controller.

const Controller = preload("res://scripts/round_controller.gd")
const Result = Controller.Result
const MUTED := Color("bdcfd7")
const ACCENT := Color("f5d28c")
const CHECKED := Color("adf0cf")

var _capture_hint: Label
var _controls: Label
var _round_status: PanelContainer
var _stats: Label
var _phase: Label
var _instruction: Label
var _target_row: HBoxContainer
var _target_swatch: ColorRect
var _target_name: Label
var _sequence_row: HBoxContainer
var _sequence_steps: Array[HBoxContainer] = []
var _ready_overlay: CenterContainer
var _ready_heading: Label
var _ready_mode: Label
var _ready_rule: Label
var _wait_overlay: CenterContainer
var _wait_countdown: Label
var _game_over: CenterContainer
var _final_score: Label
var _round_mode := false
var _sprint_unlocked := false


func _ready() -> void:
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 24)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)

	_round_status = _panel()
	column.add_child(_round_status)
	var status := VBoxContainer.new()
	_round_status.add_child(status)
	_stats = _label("", 15, MUTED)
	status.add_child(_stats)
	_phase = _label("", 23, ACCENT)
	status.add_child(_phase)
	_instruction = _label("", 16)
	status.add_child(_instruction)
	_target_row = _color_step()
	status.add_child(_target_row)
	_target_swatch = _target_row.get_child(0)
	_target_name = _target_row.get_child(1)
	_sequence_row = HBoxContainer.new()
	_sequence_row.add_theme_constant_override("separation", 18)
	status.add_child(_sequence_row)
	for step in 3:
		var item := _color_step()
		_sequence_steps.append(item)
		_sequence_row.add_child(item)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)
	var guide_panel := _panel()
	column.add_child(guide_panel)
	var guide := VBoxContainer.new()
	guide_panel.add_child(guide)
	_controls = _label("", 13)
	guide.add_child(_controls)
	_capture_hint = _label("", 13, MUTED)
	guide.add_child(_capture_hint)
	update_sprint_hint(false)

	_ready_overlay = _center_overlay()
	var ready_panel := _panel()
	_ready_overlay.add_child(ready_panel)
	var ready_column := VBoxContainer.new()
	ready_panel.add_child(ready_column)
	_ready_heading = _label("", 19, ACCENT)
	_ready_mode = _label("", 34)
	_ready_rule = _label("", 18, MUTED)
	for label in [_ready_heading, _ready_mode, _ready_rule]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ready_column.add_child(label)

	_wait_overlay = _center_overlay()
	var wait_panel := _panel()
	_wait_overlay.add_child(wait_panel)
	_wait_countdown = _label("", 36, ACCENT)
	_wait_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wait_panel.add_child(_wait_countdown)

	_game_over = _center_overlay()
	var end_panel := _panel()
	_game_over.add_child(end_panel)
	var end_column := VBoxContainer.new()
	end_column.add_theme_constant_override("separation", 9)
	end_panel.add_child(end_column)
	_final_score = _label("", 23)
	for label in [_label("Game over", 30, ACCENT), _final_score, _label("Press R to play again", 16, MUTED)]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		end_column.add_child(label)


func set_round_mode(enabled: bool) -> void:
	_round_mode = enabled
	_round_status.visible = enabled
	update_sprint_hint(_sprint_unlocked)


func update_sprint_hint(unlocked: bool) -> void:
	_sprint_unlocked = unlocked
	_controls.text = "WASD / Arrows   Move     Mouse   Look"
	if unlocked:
		_controls.text += "     Shift   Sprint"
	if not _round_mode:
		_controls.text += "     R   Reset"


func update_capture_hint(captured: bool) -> void:
	_capture_hint.text = "Esc   Release mouse" if captured else "Click inside the game to resume"


func update_round(controller: Controller, target_color: Color, target_color_name: String) -> void:
	var endless := controller.level > Controller.LAST_LEVEL
	var show_ready := endless and controller.phase == Controller.Phase.READY
	var variations := controller.get_active_variations()
	var names := PackedStringArray()
	for variation in variations:
		names.append(_mode_name(variation))
	var mode_name := "Sprint Tutorial" if controller.sprint_tutorial else " + ".join(names)
	var stage: String
	if endless:
		stage = "Endless · Round %d" % controller.endless_round
		if not show_ready:
			stage += " · " + mode_name
	else:
		stage = "Level %d · %s    Round %d/%d" % [
			controller.level, mode_name, controller.round_in_level, Controller.ROUNDS_PER_LEVEL]
	_stats.text = "%s    Lives %d    Score %d" % [stage, controller.lives, controller.score]
	_game_over.visible = controller.phase == Controller.Phase.GAME_OVER
	_round_status.visible = _round_mode and not _game_over.visible
	var waiting := controller.phase == Controller.Phase.WAIT
	_ready_overlay.visible = _round_mode and show_ready
	_wait_overlay.visible = _round_mode and waiting
	_phase.visible = not waiting and not show_ready
	if _game_over.visible:
		_final_score.text = "Final score   %d" % controller.score
		return

	var seconds := ceili(controller.seconds_remaining)
	var sequence_mode := controller.check_variation(Controller.SEQUENCE_LEVEL)
	match controller.phase:
		Controller.Phase.READY:
			_phase.text = "Get ready · %ds" % seconds
			_instruction.text = _ready_hint(controller, variations)
			if show_ready:
				_ready_heading.text = _phase.text
				_ready_mode.text = mode_name
				_ready_rule.text = _instruction.text
		Controller.Phase.MEMORIZE:
			_phase.text = "Memorize · %ds" % seconds
			_instruction.text = _memory_hint(controller)
		Controller.Phase.HIDE:
			_phase.text = "Colors hidden"
			_instruction.text = ""
		Controller.Phase.WAIT:
			_wait_countdown.text = "WAIT   %d" % seconds
			_instruction.text = ""
		Controller.Phase.MOVE, Controller.Phase.CHECK:
			if sequence_mode:
				_phase.text = "%s   ·   %ds" % [target_color_name, seconds]
				var step := controller.completed_steps + 1
				var total := controller.target_sequence.size()
				_instruction.text = "Target %d of %d · Stand on this color when time runs out." % [step, total]
			else:
				_phase.text = "Move · %ds" % seconds
				_instruction.text = "Hold Shift and cross to the far row." if controller.sprint_tutorial else "Stand on this color when time runs out."
		Controller.Phase.RESULT:
			if controller.result.passed:
				_phase.text = "Round clear!" if sequence_mode else "Correct!"
				var next := "Next round"
				if not endless and controller.round_in_level == Controller.ROUNDS_PER_LEVEL:
					next = "Endless mode" if controller.level == Controller.LAST_LEVEL else "Next level"
				_instruction.text = "%s in %ds." % [next, seconds]
			else:
				_phase.text = _failure_message(controller.result.reason)
				if sequence_mode and controller.result.reason == Result.Reason.WRONG_COLOR:
					var landed := controller.get_target_name(controller.color_id_at(controller.result.selected_tile))
					_phase.text = "Step %d · Needed %s, standing on %s" % [controller.completed_steps + 1, target_color_name, landed]
				_instruction.text = "Retrying this round…" if controller.lives > 0 else "Out of lives."
	_instruction.visible = not show_ready and not _instruction.text.is_empty()
	_target_row.visible = not waiting and not sequence_mode and controller.target_color_id >= 0
	if _target_row.visible:
		_target_swatch.color = target_color
		_target_name.text = target_color_name
	_sequence_row.visible = not waiting and sequence_mode and not controller.target_sequence.is_empty()
	if _sequence_row.visible:
		_show_sequence(controller)


func _mode_name(mode: int) -> String:
	match mode:
		Controller.FROZEN_LEVEL: return "Frozen Memory"
		Controller.WAIT_LEVEL: return "Delayed Recall"
		Controller.WARM_LEVEL: return "Close Shades"
		Controller.SEQUENCE_LEVEL: return "Color Sequence"
		Controller.RING_LEVEL: return "Ring Board"
	return "Single Target"


func _ready_hint(controller: Controller, variations: PackedInt32Array) -> String:
	if controller.sprint_tutorial:
		return "Hold Shift to sprint to the far row. The timer starts when you move."
	var hints := PackedStringArray()
	for variation in variations:
		hints.append(_rule_hint(variation, controller))
	return "\n".join(hints)


func _rule_hint(variation: int, controller: Controller) -> String:
	match variation:
		Controller.FROZEN_LEVEL:
			if controller.check_variation(Controller.WAIT_LEVEL):
				return "Memorize from where you stand. Wait 3 seconds."
			return "Memorize from where you stand. Move when the board turns gray."
		Controller.WAIT_LEVEL:
			return "Memorize the board, then wait %ds for your target." % int(Controller.WAIT_SECONDS)
		Controller.WARM_LEVEL:
			return "Look closely at the four shades. Find the one shown."
		Controller.SEQUENCE_LEVEL:
			if controller.level > Controller.LAST_LEVEL:
				return "Find 2 or 3 colors in order."
			return "Find %d colors in order. Stand on each when its timer ends." % controller.sequence_length
		Controller.RING_LEVEL:
			return "Don't fall, plan accordingly."
	return "Move to your starting spot."


func _memory_hint(controller: Controller) -> String:
	if controller.check_variation(Controller.FROZEN_LEVEL):
		if controller.check_variation(Controller.WAIT_LEVEL):
			return "Look around. Stay still until the target prompt appears."
		return "Look around. You can move when the tiles turn gray."
	if controller.check_variation(Controller.WAIT_LEVEL):
		return "Remember the colors. Your target appears after the wait."
	if controller.check_variation(Controller.WARM_LEVEL):
		return "Move around and memorize the four warm shades."
	if controller.check_variation(Controller.SEQUENCE_LEVEL):
		return "Memorize the colors. Your targets appear when the board turns gray."
	return "Remember where each color is."


func _show_sequence(controller: Controller) -> void:
	for index in _sequence_steps.size():
		var item := _sequence_steps[index]
		item.visible = index < controller.target_sequence.size()
		if not item.visible:
			continue
		var color_id := controller.target_sequence[index]
		var swatch := item.get_child(0) as ColorRect
		var label := item.get_child(1) as Label
		swatch.color = controller.get_target_color(color_id)
		var prefix := "%d. " % (index + 1)
		var tint := MUTED
		if index < controller.completed_steps:
			prefix = "✓ "
			tint = CHECKED
		elif index == controller.completed_steps:
			prefix = "▶ " + prefix
			tint = Color.WHITE
		label.text = prefix + controller.get_target_name(color_id)
		label.modulate = tint


func _failure_message(reason: Result.Reason) -> String:
	match reason:
		Result.Reason.WRONG_COLOR: return "Wrong color"
		Result.Reason.NO_TILE: return "Missed the tile"
		Result.Reason.AIRBORNE: return "Still in the air"
		Result.Reason.FELL: return "You fell"
	return "Round lost"


func _color_step() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(19, 19)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(swatch)
	row.add_child(_label("", 18))
	return row


func _center_overlay() -> CenterContainer:
	var overlay := CenterContainer.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.hide()
	return overlay


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.13, 0.20, 0.90)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _label(text: String, size: int, color: Color = Color("edf4fa")) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
