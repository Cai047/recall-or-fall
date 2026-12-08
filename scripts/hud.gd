extends CanvasLayer

const Controller = preload("res://scripts/round_controller.gd")
const Result = Controller.Result
const INK := Color("edf4fa")
const TITLE_FONT_SIZE := 33
const MUTED := Color("bdcfd7")
const ACCENT := Color("f5d28c")
const CHECKED := Color("adf0cf")
const WAIT_COLOR := Color("b9d9ff")
const FAILURE := Color("ffd0bb")
const ENDLESS_WELCOME := (
	"Each round draws a random rule from Levels 4–8.\n"
	+ "Frozen Memory · Delayed Recall · Close Shades · Color Sequence · Ring Board\n\n"
	+ "Stand on the target at time-up to score. Your score and lives carry over. Losing your last life ends the run."
)

class LifeIcon:
	extends Control
	var filled := true
	var flash_remaining := 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(30, 28)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_filled(value: bool) -> void:
		if filled == value:
			return
		if filled and not value:
			flash_remaining = 0.8
		filled = value
		queue_redraw()

	func _process(delta: float) -> void:
		if flash_remaining > 0.0:
			flash_remaining = maxf(0.0, flash_remaining - delta)
			queue_redraw()

	func _draw() -> void:
		var points := PackedVector2Array([Vector2(15, 25), Vector2(3, 13), Vector2(2, 8), Vector2(5, 3), Vector2(11, 3), Vector2(15, 7), Vector2(19, 3), Vector2(25, 3), Vector2(28, 8), Vector2(27, 13)])
		var tint := Color("f3b4a8") if filled else Color("46515e")
		if flash_remaining > 0.0 and int(flash_remaining * 10.0) % 2 == 0:
			tint = Color.WHITE
		draw_colored_polygon(points, tint)
		points.append(points[0])
		draw_polyline(points, Color("f8e5dd") if filled else Color("a2aeba"), 1.5, true)

class ClockwiseArrow:
	extends Control

	func _draw() -> void:
		var center := size * 0.5
		var tip := center + Vector2(13, 6)
		var head := PackedVector2Array([tip + Vector2(-7, -7), tip, tip + Vector2(6, -8)])
		draw_arc(center, 13, PI * 0.3, TAU, 36, Color("17212b"), 7, true)
		draw_polyline(head, Color("17212b"), 7, true)
		draw_arc(center, 13, PI * 0.3, TAU, 36, ACCENT, 4, true)
		draw_polyline(head, ACCENT, 4, true)

var intro: Control
var round_title: Label
var start_prompt: Label
var status: VBoxContainer
var phase_label: Label
var target_row: HBoxContainer
var target_swatch: ColorRect
var target_name: Label
var countdown: Label
var feedback: Label
var progress: Label
var score_label: Label
var score_gain: Label
var _root: Control
var _card: PanelContainer
var _hearts: Array[LifeIcon] = []
var _score_tween: Tween
var _instruction: Label
var _controls: Label
var _sprint_hint: Label
var _stats: Label
var _ready_overlay: CenterContainer
var _ready_heading: Label
var _ready_mode: Label
var _ready_rule: Label
var _shift_arrow: ClockwiseArrow
var _wait_overlay: CenterContainer
var _wait_countdown: Label
var _target_row: HBoxContainer
var _sequence_row: HBoxContainer
var _sequence_steps: Array[HBoxContainer] = []
var _round_mode := false
var _sprint_unlocked := false
var _previous_lives := -1
var _previous_score := -1
var _previous_phase := -1
var _previous_round := ""
var _endless_announced := false
var _endless_intro := false


func _ready() -> void:
	layer = 10
	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font_path := "res://assets/fonts/interface_font.tres"
	if ResourceLoader.exists(font_path):
		_root.theme = Theme.new()
		_root.theme.default_font = load(font_path)
	var stats_column := VBoxContainer.new()
	stats_column.position = Vector2(28, 23)
	stats_column.add_theme_constant_override("separation", 4)
	stats_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(stats_column)
	var lives_row := HBoxContainer.new()
	lives_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lives_row.add_theme_constant_override("separation", 7)
	stats_column.add_child(lives_row)
	for index in Controller.STARTING_LIVES:
		var heart := LifeIcon.new()
		_hearts.append(heart)
		lives_row.add_child(heart)
	score_label = _label("Score 0", 22)
	stats_column.add_child(score_label)
	score_gain = _label("", 20, CHECKED)
	stats_column.add_child(score_gain)
	progress = _label("", 21)
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(progress)
	progress.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	progress.offset_left = -510
	progress.offset_right = -28
	progress.offset_top = 28
	progress.offset_bottom = 58
	_stats = progress
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", _panel_style())
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_card)
	_card.minimum_size_changed.connect(_fit_card, CONNECT_DEFERRED)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(column)
	_ready_overlay = CenterContainer.new()
	_ready_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_ready_overlay)
	intro = _ready_overlay
	var ready_column := VBoxContainer.new()
	ready_column.add_theme_constant_override("separation", 7)
	ready_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ready_overlay.add_child(ready_column)
	_ready_heading = _label("", 21, ACCENT)
	_ready_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ready_mode = _label("", TITLE_FONT_SIZE)
	_ready_rule = _label("", 21, MUTED)
	_ready_rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for label in [_ready_heading, _ready_mode, _ready_rule]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ready_column.add_child(label)
	start_prompt = _label("Press Space to start", 24, ACCENT)
	start_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ready_column.add_child(start_prompt)
	round_title = _ready_heading
	_wait_overlay = CenterContainer.new()
	_wait_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_wait_overlay)
	var wait_column := VBoxContainer.new()
	wait_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wait_overlay.add_child(wait_column)
	_wait_countdown = _label("", 50, WAIT_COLOR)
	_wait_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wait_column.add_child(_wait_countdown)
	var wait_hint := _label("Hold position. Your target appears after the wait.", 20, WAIT_COLOR)
	wait_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wait_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wait_column.add_child(wait_hint)
	status = VBoxContainer.new()
	status.add_theme_constant_override("separation", 8)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(status)
	var phase_row := HBoxContainer.new()
	phase_row.alignment = BoxContainer.ALIGNMENT_CENTER
	phase_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_child(phase_row)
	_shift_arrow = ClockwiseArrow.new()
	_shift_arrow.custom_minimum_size = Vector2(44, 42)
	_shift_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shift_arrow.hide()
	phase_row.add_child(_shift_arrow)
	phase_label = _label("", 25, ACCENT)
	phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phase_row.add_child(phase_label)
	var action_row := HBoxContainer.new()
	action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	action_row.add_theme_constant_override("separation", 22)
	action_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_child(action_row)
	target_row = HBoxContainer.new()
	target_row.alignment = BoxContainer.ALIGNMENT_CENTER
	target_row.add_theme_constant_override("separation", 13)
	target_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_row.add_child(target_row)
	target_swatch = _swatch(target_row, 61)
	target_name = _label("", 34)
	target_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	target_row.add_child(target_name)
	_target_row = target_row
	_sequence_row = HBoxContainer.new()
	_sequence_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_sequence_row.add_theme_constant_override("separation", 11)
	_sequence_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_row.add_child(_sequence_row)
	for index in 3:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 7)
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sequence_row.add_child(item)
		_sequence_steps.append(item)
		var swatch := _swatch(item, 40)
		item.set_meta("swatch", swatch)
		var label := _label("", 23)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		item.add_child(label)
		var arrow := _label("→", 24, MUTED)
		arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		item.add_child(arrow)
	countdown = _label("", 59)
	countdown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	action_row.add_child(countdown)
	_instruction = _label("", 20, MUTED)
	_instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_child(_instruction)
	feedback = _label("", 26)
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_child(feedback)
	_controls = _label("", 15, MUTED)
	_controls.hide()
	_root.add_child(_controls)
	_sprint_hint = _controls
	_root.resized.connect(_layout)
	_layout()
	set_round_mode(_round_mode)
	update_sprint_hint(_sprint_unlocked)


func set_round_mode(enabled: bool) -> void:
	_round_mode = enabled
	if is_instance_valid(_root):
		_root.visible = enabled


func update_sprint_hint(unlocked: bool) -> void:
	_sprint_unlocked = unlocked
	if is_instance_valid(_controls):
		_controls.text = "Move with your movement keys. Hold %s to sprint." % _sprint_key() if unlocked else "Move with your movement keys."


func update_capture_hint(_captured: bool) -> void:
	pass


func update_round(controller: Controller, color: Color, color_name: String) -> void:
	var endless := controller.level > Controller.LAST_LEVEL
	if controller.sprint_tutorial:
		progress.text = "Sprint Tutorial"
	elif endless:
		progress.text = "Endless · Round %d" % controller.endless_round
	else:
		progress.text = "Level %d · Round %d/%d" % [controller.level, controller.round_in_level, Controller.ROUNDS_PER_LEVEL]
	_update_score_and_lives(controller)
	var ready := controller.phase == Controller.Phase.READY
	var introduction := controller.phase == Controller.Phase.INTRO
	progress.visible = not (endless and introduction)
	var round_key := "%d:%d:%d:%d" % [controller.level, controller.round_in_level, controller.mode_level, controller.last_layout_seed]
	var phase_changed := controller.phase != _previous_phase
	if ready and (phase_changed or round_key != _previous_round):
		_endless_intro = endless and not _endless_announced
		_endless_announced = _endless_announced or endless
	_previous_phase = controller.phase
	_previous_round = round_key
	intro.visible = ready or introduction
	start_prompt.visible = introduction
	_ready_mode.visible = introduction or endless
	_ready_rule.visible = introduction or endless
	_wait_overlay.visible = controller.phase == Controller.Phase.WAIT
	status.visible = not intro.visible and not _wait_overlay.visible
	var seconds := ceili(controller.seconds_remaining)
	var sequence_mode := controller.mode_level == Controller.SEQUENCE_LEVEL
	var target_visible := controller.phase in [Controller.Phase.MOVE, Controller.Phase.CHECK, Controller.Phase.RESULT]
	target_row.visible = target_visible and not sequence_mode and controller.target_color_id >= 0
	_sequence_row.visible = target_visible and sequence_mode and not controller.target_sequence.is_empty()
	countdown.visible = controller.phase in [Controller.Phase.MEMORIZE, Controller.Phase.MOVE, Controller.Phase.CHECK]
	countdown.text = str(seconds)
	countdown.add_theme_color_override("font_color", FAILURE if controller.phase == Controller.Phase.MOVE and seconds <= 1 else INK)
	feedback.hide()
	phase_label.show()
	_shift_arrow.visible = controller.phase == Controller.Phase.SHIFT
	var unlock_title := controller.sprint_tutorial and controller.phase == Controller.Phase.MOVE and controller.move_elapsed == 0.0
	var phase_size := 36 if _shift_arrow.visible else 25
	if unlock_title:
		phase_size = TITLE_FONT_SIZE
	var phase_color := INK if unlock_title else ACCENT
	if phase_label.get_theme_font_size("font_size") != phase_size:
		phase_label.add_theme_font_size_override("font_size", phase_size)
	if phase_label.get_theme_color("font_color") != phase_color:
		phase_label.add_theme_color_override("font_color", phase_color)
	_instruction.text = ""
	if target_row.visible:
		target_swatch.color = color
		target_name.text = color_name
	if _sequence_row.visible:
		_show_sequence(controller)
	match controller.phase:
		Controller.Phase.INTRO:
			if endless:
				_ready_heading.text = "Campaign cleared"
				_ready_mode.text = "Endless Mode"
				_ready_rule.text = ENDLESS_WELCOME
				start_prompt.text = "Press Space to draw"
			else:
				_ready_heading.text = "Level %d" % controller.level
				if controller.just_reached_checkpoint:
					_ready_heading.text += " · Checkpoint saved"
				_ready_mode.text = _level_name(controller.level)
				_ready_rule.text = _intro_rule(controller)
				start_prompt.text = "Press Space to start"
		Controller.Phase.READY:
			var stage := "Endless Mode · Round %d" % controller.endless_round if _endless_intro else progress.text
			if controller.just_reached_checkpoint:
				stage += " · Checkpoint saved"
			_ready_heading.text = "%s\nGet ready · %ds · %s" % [stage, seconds, "Hold position" if controller.sprint_tutorial else "You can move"]
			_ready_mode.text = _mode_name(controller.mode_level) if endless else ""
			_ready_rule.text = _endless_hint(controller) if endless else ""
		Controller.Phase.MEMORIZE:
			phase_label.text = "Memorize"
			_instruction.text = _memory_hint(controller)
		Controller.Phase.SHIFT:
			var unit := "tile" if controller.physical_ring_shift else "color slot"
			phase_label.text = "%d %s%s" % [controller.ring_shift_slots, unit, "" if controller.ring_shift_slots == 1 else "s"]
		Controller.Phase.WAIT:
			_wait_countdown.text = "WAIT   %d" % seconds
		Controller.Phase.MOVE, Controller.Phase.CHECK:
			phase_label.text = "Target %d of %d" % [controller.completed_steps + 1, controller.target_sequence.size()] if sequence_mode else "Find this color"
			_instruction.text = "Stand on the target when its countdown ends."
			if controller.sprint_tutorial:
				countdown.visible = controller.move_elapsed > 0.0
				var sprint_hint := "Hold %s to sprint to the %s tiles." % [_sprint_key(), color_name.to_lower()]
				phase_label.text = sprint_hint if countdown.visible else "Sprint Unlocked"
				_instruction.text = "" if countdown.visible else sprint_hint
				target_row.hide()
			if controller.ring_only:
				_instruction.text += " Center is empty; follow the outer ring."
		Controller.Phase.RESULT:
			feedback.show()
			phase_label.hide()
			if controller.sprint_tutorial:
				target_row.hide()
				feedback.text = "Practice complete" if controller.result.passed else _failure_message(controller.result.reason)
				feedback.add_theme_color_override("font_color", CHECKED if controller.result.passed else FAILURE)
				_instruction.text = "Level 3 starts in %ds" % seconds if controller.result.passed else "Free retry · Starting again…"
			elif controller.result.passed:
				feedback.text = "Round clear · +1 life" if controller.result.life_restored else "Round clear"
				feedback.add_theme_color_override("font_color", CHECKED)
				_instruction.text = "Next round in %ds" % seconds
			else:
				var reason := _failure_message(controller.result.reason)
				if sequence_mode and controller.result.reason == Result.Reason.WRONG_COLOR:
					reason = "Step %d · Needed %s" % [controller.completed_steps + 1, color_name.to_lower()]
				elif controller.shifting_ring:
					var needed := controller.get_target_name(controller.result.target_color_id)
					match controller.result.reason:
						Result.Reason.WRONG_COLOR:
							var stood_on := controller.color_id_at(controller.result.selected_tile)
							reason = "Needed %s · Stood on %s" % [needed, controller.get_target_name(stood_on)]
						Result.Reason.NO_TILE:
							reason = "Needed %s · Off the tiles at time-up" % needed
						Result.Reason.AIRBORNE:
							reason = "Needed %s · In the air at time-up" % needed
				var remaining := "%d %s left" % [controller.lives, "life" if controller.lives == 1 else "lives"] if controller.lives > 0 else "No lives left"
				feedback.text = reason + " · " + remaining
				feedback.add_theme_color_override("font_color", FAILURE)
				_instruction.text = "Retrying automatically…" if controller.lives > 0 else "Run summary follows the fall."
		Controller.Phase.GAME_OVER:
			phase_label.text = "Run complete"
			_instruction.text = "Final score %d" % controller.score
			target_row.hide()
			_sequence_row.hide()
	_instruction.visible = not _instruction.text.is_empty()
	if phase_changed:
		_fit_card.call_deferred()


func _update_score_and_lives(controller: Controller) -> void:
	for index in _hearts.size():
		var filled := index < controller.lives
		if _previous_lives < 0:
			_hearts[index].filled = filled
		_hearts[index].set_filled(filled)
	_previous_lives = controller.lives
	score_label.text = "Score %d" % controller.score
	if _previous_score >= 0 and controller.score > _previous_score:
		if _score_tween != null:
			_score_tween.kill()
		score_gain.text = "+%d" % (controller.score - _previous_score)
		score_gain.modulate.a = 1.0
		_score_tween = create_tween()
		_score_tween.tween_interval(0.7)
		_score_tween.tween_property(score_gain, "modulate:a", 0.0, 0.45)
	elif controller.score < _previous_score:
		score_gain.text = ""
	_previous_score = controller.score


func _mode_name(mode: int) -> String:
	match mode:
		Controller.FROZEN_LEVEL: return "Frozen Memory"
		Controller.WAIT_LEVEL: return "Delayed Recall"
		Controller.WARM_LEVEL: return "Close Shades"
		Controller.SEQUENCE_LEVEL: return "Color Sequence"
		Controller.RING_LEVEL: return "Ring Board"
	return "Single Target"


func _level_name(level: int) -> String:
	match level:
		1: return "Recall or Fall"
		2: return "Think Fast"
		Controller.SPRINT_UNLOCK_LEVEL: return "Four Colors"
	return _mode_name(level)


func _intro_rule(controller: Controller) -> String:
	var wait := int(controller.wait_seconds)
	match controller.level:
		1:
			return "Memorize the colors. When the tiles turn gray, wait %d seconds. Stand on the color shown on screen when the move countdown ends." % wait
		2:
			return "Memorize the 4 × 4 board in 2 seconds. After a %d-second wait, you have 3 seconds to reach the target." % wait
		Controller.SPRINT_UNLOCK_LEVEL:
			return "Memorize four colors in 3 seconds. Wait %d seconds, then move to the target in 3 seconds." % wait
		Controller.FROZEN_LEVEL:
			return "Look around from where you stand for 3 seconds. Stay still through the %d-second wait, then move to the target in 3 seconds." % wait
		Controller.WAIT_LEVEL:
			return "Keep the colors in mind through a %d-second wait on the gray board. When the target appears, you have 3 seconds to reach it." % wait
		Controller.WARM_LEVEL:
			return "Memorize the four warm shades. After the %d-second wait, match the exact shade shown." % wait
		Controller.SEQUENCE_LEVEL:
			return "After one %d-second wait, find 2 or 3 colors in order. Stand on each when its 3-second timer ends. The next timer starts immediately." % wait
		Controller.RING_LEVEL:
			return _ring_hint(controller)
	return "Memorize the colors, then find the target."


func _ring_hint(controller: Controller) -> String:
	var rule: String
	if controller.physical_ring_shift:
		rule = "Follow the shift 1–4 tiles clockwise. Count white tiles too. White is never the target."
	elif controller.variable_ring_shift:
		rule = "Colors shift clockwise by 1–4 color slots. Skip the white tiles."
	elif controller.shifting_ring:
		rule = "Each color shifts clockwise past one white tile."
	elif controller.ring_decoy_id >= 0:
		rule = "Stay on the outer ring. White is never the target."
	else:
		rule = "The center is empty. Follow the outer ring."
	return rule + " Wait %d seconds, then find the target." % int(controller.wait_seconds)


func _endless_hint(controller: Controller) -> String:
	var hint := "Stand on the target color when the countdown ends."
	match controller.mode_level:
		Controller.RING_LEVEL:
			return _ring_hint(controller)
		Controller.FROZEN_LEVEL:
			hint = "Look around from where you stand. Move when the %d-second wait ends." % int(controller.wait_seconds)
		Controller.WAIT_LEVEL:
			hint = "Memorize, wait %d seconds, then find your target." % int(controller.wait_seconds)
		Controller.WARM_LEVEL:
			hint = "Memorize four similar shades. After the wait, match the exact color."
		Controller.SEQUENCE_LEVEL:
			hint = "Find 2 or 3 colors in order."
	if controller.ring_only:
		hint += " Center is empty; follow the outer ring."
	return hint


func _memory_hint(controller: Controller) -> String:
	if controller.mode_level == Controller.FROZEN_LEVEL:
		return "Look around from here. Move when the wait ends."
	if controller.mode_level == Controller.SEQUENCE_LEVEL:
		return "Your targets appear together after the wait."
	if controller.shifting_ring:
		return "Watch for the clockwise shift. The target appears after the wait."
	if controller.ring_only:
		return "Remember the colors around the outer ring."
	return "Remember each color through the %d-second wait." % int(controller.wait_seconds)


func _show_sequence(controller: Controller) -> void:
	for index in _sequence_steps.size():
		var item := _sequence_steps[index]
		item.visible = index < controller.target_sequence.size()
		if not item.visible:
			continue
		var color_id := controller.target_sequence[index]
		var swatch: ColorRect = item.get_meta("swatch")
		var label := item.get_child(1) as Label
		swatch.color = controller.get_target_color(color_id)
		var prefix := "%d. " % (index + 1)
		var tint := MUTED
		if index < controller.completed_steps:
			prefix = "✓ "
			tint = CHECKED
		elif index == controller.completed_steps:
			prefix = "NOW\n"
			tint = INK
		label.text = prefix + controller.get_target_name(color_id)
		label.add_theme_color_override("font_color", tint)
		item.get_child(2).visible = index + 1 < controller.target_sequence.size()


func _failure_message(reason: Result.Reason) -> String:
	match reason:
		Result.Reason.WRONG_COLOR: return "Wrong color"
		Result.Reason.NO_TILE: return "Missed the tile"
		Result.Reason.AIRBORNE: return "Still in the air"
		Result.Reason.FELL: return "You fell"
	return "Round lost"


func _sprint_key() -> String:
	for event in InputMap.action_get_events("sprint"):
		if event is InputEventKey:
			return OS.get_keycode_string(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
	return "Sprint"


func _fit_card() -> void:
	_card.size = Vector2(_card.custom_minimum_size.x, 0.0)


func _layout() -> void:
	var width := maxf(_root.size.x, 320.0)
	var card_width := minf(740.0, width - 40.0)
	_card.position = Vector2((width - card_width) * 0.5, 71)
	_card.custom_minimum_size.x = card_width
	_card.size = Vector2(card_width, 0)
	_ready_overlay.get_child(0).custom_minimum_size.x = card_width - 40.0
	_wait_overlay.get_child(0).custom_minimum_size.x = card_width - 40.0
	_ready_rule.add_theme_font_size_override("font_size", 17 if width < 480.0 else 21)
	var compact := width < 760.0
	progress.add_theme_font_size_override("font_size", 17 if compact else 21)
	score_label.add_theme_font_size_override("font_size", 18 if compact else 22)
	countdown.add_theme_font_size_override("font_size", 45 if compact else 59)
	for item in _sequence_steps:
		item.get_child(1).add_theme_font_size_override("font_size", 18 if compact else 23)
		var border := item.get_child(0) as PanelContainer
		border.custom_minimum_size = Vector2(33, 33) if compact else Vector2(40, 40)


func _swatch(parent: Control, side: float) -> ColorRect:
	var border := PanelContainer.new()
	border.custom_minimum_size = Vector2(side, side)
	border.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var outline := StyleBoxFlat.new()
	outline.bg_color = Color("c5c9cf")
	outline.set_content_margin_all(3)
	border.add_theme_stylebox_override("panel", outline)
	parent.add_child(border)
	var swatch := ColorRect.new()
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.add_child(swatch)
	return swatch


func _panel_style() -> StyleBoxEmpty:
	var style := StyleBoxEmpty.new()
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style


func _label(text: String, font_size: int, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.025, 0.04, 0.07, 0.95))
	label.add_theme_constant_override("outline_size", 2)
	label.add_theme_color_override("font_shadow_color", Color(0.025, 0.04, 0.07, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
