extends VBoxContainer
## Shows the two mix controls while the mouse is released. Each setting
## writes to the same property exposed to the inspector and a future pause UI.

var _audio: Node


func bind(audio: Node, player: RecallPlayer, controller: RoundController) -> void:
	_audio = audio
	name = "AudioSettings"
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_right = -24.0
	offset_bottom = -24.0
	_add_volume("Music", "music_volume")
	_add_volume("Effects", "effects_volume")
	var preview := Button.new()
	preview.text = "Preview countdown"
	preview.pressed.connect(_audio.preview_countdown)
	add_child(preview)
	var replay := Button.new()
	replay.text = "Copy board code"
	replay.tooltip_text = "Copy this layout for a playtest or a bug report."
	replay.pressed.connect(_copy_board.bind(controller, replay))
	add_child(replay)
	visibility_changed.connect(func() -> void: replay.text = "Copy board code")
	player.mouse_capture_changed.connect(_on_capture_changed)
	_on_capture_changed(player.mouse_captured)


func _add_volume(title: String, property: StringName) -> void:
	var row := HBoxContainer.new()
	var caption := Label.new()
	caption.text = title
	caption.custom_minimum_size.x = 65.0
	var control := HSlider.new()
	control.name = title + "Slider"
	control.custom_minimum_size.x = 135.0
	control.max_value = 1.0
	control.step = 0.01
	control.value = _audio.get(property)
	control.tooltip_text = title + " volume"
	control.accessibility_name = title + " volume"
	var amount := Label.new()
	amount.custom_minimum_size.x = 48.0
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(caption)
	row.add_child(control)
	row.add_child(amount)
	add_child(row)
	_update_value(control.value, property, amount)
	control.value_changed.connect(_update_value.bind(property, amount))


func _update_value(value: float, property: StringName, amount: Label) -> void:
	_audio.set(property, value)
	amount.text = "%d%%" % roundi(100.0 * value)


func _on_capture_changed(captured: bool) -> void:
	visible = not captured


func _copy_board(controller: RoundController, button: Button) -> void:
	var code := controller.get_board_replay_code()
	if code.is_empty():
		button.text = "Draw the first round to get its board code."
		return
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(code)
		button.text = "Copied " + code
	else:
		button.text = code
