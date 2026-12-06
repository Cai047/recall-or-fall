extends Node

const Preferences = preload("res://scripts/player_preferences.gd")
const Graphics = preload("res://scripts/visual/graphics_settings.gd")
const GAME = preload("res://scenes/enhanced_main.tscn")
const TUTORIAL = preload("res://scenes/tutorial.tscn")
const ACTION_NAMES := {"move_forward": "Forward", "move_backward": "Backward", "move_left": "Left", "move_right": "Right", "sprint": "Sprint", "reset_player": "Continue after round"}

@export var settings_path := "user://player_settings.cfg"
@export var save_enabled := true
@export var apply_display := true
@onready var menu: Control = $Menu/Root
@onready var content: VBoxContainer = $Menu/Root/Margin/Scroll/Center/Content
@onready var body: VBoxContainer = content.get_node("Body")
@onready var message: Label = content.get_node("Message")
@onready var debug: Label = $DebugLayer/Debug

var preferences := Preferences.new()
var game: Node3D
var player: RecallPlayer
var round_controller: RoundController
var audio: Node
var page := "main"
var return_page := "main"
var in_tutorial := false
var session_active := false
var cleared := 0
var failures := 0
var streak := 0
var elapsed := 0.0
var quality := 1
var awaiting_binding := ""
var _seen_result: RoundController.Result
var _checkpoint_cleared := 0
var _switching := false

func _ready() -> void:
	preferences.load_data(settings_path)
	preferences.apply_input()
	if apply_display and DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	quality = Graphics.load_quality()
	_load_content(false)
	show_menu("main")

func _load_content(tutorial: bool) -> void:
	_switching = true
	get_tree().paused = false
	if is_instance_valid(game):
		remove_child(game)
		game.free()
	in_tutorial = tutorial
	game = (TUTORIAL if tutorial else GAME).instantiate()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.ui_managed = true
	player = game.get_node("Player")
	player.ui_managed = true
	game.get_node("VisualManager").ui_managed = true
	round_controller = game.get_node_or_null("RoundController")
	if round_controller != null:
		round_controller.ui_managed = true
	audio = game.get_node_or_null("RoundAudio")
	if audio != null:
		audio.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(game)
	player.mouse_capture_changed.connect(_capture_changed)
	if tutorial:
		game.exit_requested.connect(_leave_tutorial, CONNECT_DEFERRED)
	else:
		round_controller.round_finished.connect(_record_round)
		round_controller.checkpoint_reached.connect(_record_checkpoint)
		round_controller.state_changed.connect(_round_state_changed)
	apply_preferences()
	_switching = false

func new_game() -> void:
	cleared = 0
	failures = 0
	streak = 0
	elapsed = 0.0
	_seen_result = null
	_checkpoint_cleared = 0
	session_active = true
	_load_content(false)
	resume_game()

func open_tutorial() -> void:
	session_active = false
	_load_content(true)
	resume_game()

func _leave_tutorial(start_game: bool = false) -> void:
	if start_game:
		new_game()
	else:
		_load_content(false)
		show_menu("main")

func resume_game() -> void:
	page = "play"
	menu.hide()
	get_tree().paused = false
	if game.has_node("HUD"):
		game.get_node("HUD").show()
	player.set_mouse_captured(true)

func show_menu(next_page: String) -> void:
	page = next_page
	awaiting_binding = ""
	get_tree().paused = true
	player.set_mouse_captured(false)
	if game.has_node("HUD"):
		game.get_node("HUD").hide()
	menu.show()
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	message.text = ""
	content.get_node("Eyebrow").text = "RECALL OR FALL"
	content.get_node("Subtitle").text = ""
	match page:
		"main":
			content.get_node("Eyebrow").text = ""
			content.get_node("Title").text = "RECALL OR FALL"
			content.get_node("Subtitle").text = ""
			_button("Play", new_game, true)
			_button("How to play", open_tutorial)
			_button("Settings", open_settings.bind("main"))
			_button("Quit", get_tree().quit)
		"pause":
			content.get_node("Title").text = "PAUSED"
			content.get_node("Subtitle").text = "Your tutorial is paused." if in_tutorial else _stats_text()
			_button("Resume", resume_game, true)
			if in_tutorial:
				_button("Retry step", retry_round)
			_button("Settings", open_settings.bind("pause"))
			_button("Exit tutorial" if in_tutorial else "End run", _leave_tutorial if in_tutorial else show_menu.bind("results"))
		"results":
			session_active = false
			content.get_node("Title").text = "RUN SUMMARY"
			content.get_node("Subtitle").text = _stats_text()
			var final_score := Label.new()
			final_score.name = "FinalScore"
			final_score.text = "Score  %d" % round_controller.score
			final_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			final_score.add_theme_font_size_override("font_size", 64)
			body.add_child(final_score)
			var can_continue := round_controller.can_continue_from_checkpoint()
			if can_continue:
				_button("Continue from Level %d" % round_controller.checkpoint_level, _continue_from_checkpoint, true)
				message.text = "Continue with %d lives and %d points." % [RoundController.STARTING_LIVES, round_controller.checkpoint_score]
			_button("Play again", new_game, not can_continue)
			_button("Main menu", show_menu.bind("main"))
		"settings":
			_build_settings()
	_focus_menu.call_deferred()

func _focus_menu() -> void:
	if not menu.visible:
		return
	for child in body.find_children("*", "Control", true, false):
		if child.focus_mode == Control.FOCUS_ALL:
			child.grab_focus()
			break

func open_settings(from_page: String) -> void:
	return_page = from_page
	show_menu("settings")

func retry_round() -> void:
	if in_tutorial:
		game.retry_step()
	else:
		round_controller._on_reset_requested()
	resume_game()

func _button(text: String, callback: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 44
	if primary:
		button.theme_type_variation = &"PrimaryButton"
	button.pressed.connect(callback)
	body.add_child(button)
	return button

func _build_settings() -> void:
	content.get_node("Title").text = "MAKE IT YOURS"
	content.get_node("Subtitle").text = "Esc returns. Changes apply immediately."
	_slider("Mouse sensitivity", "sensitivity", 0.0005, 0.01, 0.0001)
	_slider("Music", "music_volume", 0.0, 1.0, 0.01)
	_slider("Effects", "effects_volume", 0.0, 1.0, 0.01)
	if audio != null:
		_button("Preview countdown", audio.preview_countdown)
	var preset := OptionButton.new()
	for title in Graphics.QUALITY_NAMES:
		preset.add_item("Graphics: " + title)
	preset.select(quality)
	preset.item_selected.connect(func(value: int) -> void:
		quality = value
		Graphics.apply(game.get_node("Arena"), quality))
	body.add_child(preset)
	for action: String in ACTION_NAMES:
		_button("%s   ·   %s" % [ACTION_NAMES[action], preferences.key_label(action)], _begin_binding.bind(action))
	_button("Restore defaults", _restore_defaults)
	_button("Save & back", _save_and_back, true)

func _slider(title: String, property: String, minimum: float, maximum: float, step: float) -> void:
	var row := VBoxContainer.new()
	var label := Label.new()
	var slider := HSlider.new()
	slider.name = property
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = preferences.get(property)
	slider.custom_minimum_size.y = 26
	slider.accessibility_name = title
	var update := func(value: float) -> void:
		preferences.set(property, value)
		label.text = title + ("   %.1fx" % (value / 0.0025) if property == "sensitivity" else "   %d%%" % roundi(value * 100.0))
		apply_preferences()
	slider.value_changed.connect(update)
	row.add_child(label)
	row.add_child(slider)
	body.add_child(row)
	update.call(slider.value)

func _begin_binding(action: String) -> void:
	awaiting_binding = action
	var button := get_viewport().gui_get_focus_owner()
	if button is Button:
		button.text = "%s: press a key (Esc cancels)" % ACTION_NAMES[action]
	message.text = "Press a key for %s. Esc cancels." % ACTION_NAMES[action]

func _restore_defaults() -> void:
	preferences.restore_defaults()
	quality = Graphics.Quality.MEDIUM
	apply_preferences()
	show_menu("settings")

func _save_and_back() -> void:
	if save_enabled and (preferences.save_data(settings_path) != OK or Graphics.save_quality(quality) != OK):
		message.text = "Could not save settings. Check available storage and try again."
		return
	show_menu(return_page)

func apply_preferences() -> void:
	preferences.apply_input()
	if is_instance_valid(player):
		player.camera_rig.mouse_sensitivity = preferences.sensitivity
	if is_instance_valid(audio):
		audio.music_volume = preferences.music_volume
		audio.effects_volume = preferences.effects_volume
	if is_instance_valid(game):
		Graphics.apply(game.get_node("Arena"), quality)
		if in_tutorial:
			game.refresh_controls()

func _record_round(result: RoundController.Result) -> void:
	if not session_active or result == _seen_result:
		return
	_seen_result = result
	if result.passed:
		cleared += 1
		streak += 1
		var replay := Array(OS.get_cmdline_user_args()).any(func(arg: String) -> bool: return arg.begins_with("--board="))
		if not replay and preferences.record_best(cleared, streak, round_controller.score) and save_enabled:
			if preferences.save_data(settings_path) != OK:
				push_warning("Best result could not be saved.")
	else:
		failures += 1
		streak = 0

func _record_checkpoint() -> void:
	if session_active:
		_checkpoint_cleared = cleared

func _continue_from_checkpoint() -> void:
	if page != "results" or not round_controller.continue_from_checkpoint():
		return
	cleared = _checkpoint_cleared
	streak = 0
	_seen_result = null
	session_active = true
	resume_game()

func _round_state_changed() -> void:
	if session_active and round_controller.phase == RoundController.Phase.GAME_OVER:
		_finish_run.call_deferred(round_controller)

func _finish_run(finished_controller: RoundController) -> void:
	if is_instance_valid(finished_controller) and round_controller == finished_controller and session_active and finished_controller.phase == RoundController.Phase.GAME_OVER:
		show_menu("results")

func _stats_text() -> String:
	var progress := "Endless · Round %d" % round_controller.endless_round if round_controller.level > RoundController.LAST_LEVEL else "Level %d · Round %d/%d" % [round_controller.level, round_controller.round_in_level, RoundController.ROUNDS_PER_LEVEL]
	var heading := progress if page == "results" else "Score %d  ·  %d lives left\n%s" % [round_controller.score, round_controller.lives, progress]
	return "%s\nCleared  %d     Failed attempts  %d     Time  %d:%02d\nBest score  %d     Best streak  %d" % [heading, cleared, failures, int(elapsed) / 60, int(elapsed) % 60, preferences.best_score, preferences.best_streak]

func _process(delta: float) -> void:
	if page == "play" and session_active and round_controller.phase != RoundController.Phase.INTRO:
		elapsed += delta
	debug.visible = debug.visible and page == "play" and not in_tutorial
	if debug.visible and round_controller != null:
		debug.text = "%s  %.2fs  |  Round %d  |  %dx%d\nBoard %s  |  target %d  |  tile %s\nInput %s  |  mouse %s  |  %.0f FPS" % [RoundController.Phase.keys()[round_controller.phase], round_controller.seconds_remaining, round_controller.level, round_controller.grid_size, round_controller.grid_size, round_controller.get_board_replay_code(), round_controller.target_color_id, str(game.get_node("Arena").get_tile_at_position(player.global_position)), str(player.controls_enabled), str(player.mouse_captured), Engine.get_frames_per_second()]

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode else event.keycode
	if not awaiting_binding.is_empty():
		get_viewport().set_input_as_handled()
		if key == KEY_ESCAPE:
			awaiting_binding = ""
			show_menu("settings")
			message.text = "Binding cancelled."
		elif preferences.set_binding(awaiting_binding, key):
			apply_preferences()
			show_menu("settings")
		else:
			var button := get_viewport().gui_get_focus_owner()
			if button is Button:
				button.text = "Key in use or reserved. Try again."
			message.text = "Space is reserved for starting a level." if key == KEY_SPACE else "That key is reserved or already in use. Choose another, or Esc to cancel."
	elif key == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if page == "play":
			show_menu("pause")
		elif page == "pause":
			resume_game()
		elif page == "settings":
			_save_and_back()
	elif key == KEY_F3 and page == "play" and not in_tutorial:
		debug.visible = not debug.visible
		get_viewport().set_input_as_handled()
	elif page == "play" and not in_tutorial and event.is_action_pressed("reset_player"):
		round_controller._on_reset_requested()
		get_viewport().set_input_as_handled()

func _capture_changed(captured: bool) -> void:
	if not captured and page == "play" and not _switching:
		show_menu("pause")

func _exit_tree() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and page == "play":
		show_menu("pause")
