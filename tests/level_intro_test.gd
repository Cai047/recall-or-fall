extends SceneTree

const App = preload("res://scripts/app.gd")
const APP_SCENE = preload("res://scenes/app.tscn")

var app: App
var checks := 0
var failures: Array[String] = []
var completed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	app = APP_SCENE.instantiate()
	app.settings_path = "user://level_intro_missing_%d.cfg" % Time.get_ticks_usec()
	app.save_enabled = false
	app.apply_display = false
	root.add_child(app)
	current_scene = app
	await _frames(3)
	_check(app.page == "main" and paused, "The introduction test begins at the real main menu.")
	_key(KEY_SPACE)
	await _frames(3)
	_check(app.page == "play" and app.round_controller.phase == RoundController.Phase.INTRO, "Space used on the Play button opens, but does not also dismiss, the level introduction.")
	_check(not paused and not app.player.is_physics_processing() and not app.player.controls_enabled, "Reading an introduction freezes the character without disabling menu input.")
	var elapsed_before := app.elapsed
	var position_before: Vector3 = app.player.global_position
	Input.action_press("move_forward")
	await _frames(180)
	Input.action_release("move_forward")
	_check(app.round_controller.phase == RoundController.Phase.INTRO and is_zero_approx(app.round_controller.seconds_remaining), "An unconfirmed introduction never starts a countdown or advances automatically.")
	_check(app.player.global_position.is_equal_approx(position_before) and app.round_controller.lives == 3, "Held movement cannot move or drop the character while reading.")
	_check(is_equal_approx(app.elapsed, elapsed_before), "Reading time is excluded from active run statistics.")
	app.show_menu("pause")
	await _frames(3)
	_key(KEY_SPACE)
	await _frames(3)
	_check(app.page == "play" and app.round_controller.phase == RoundController.Phase.INTRO, "Space used on Resume leaves the introduction awaiting its own confirmation.")
	_check(not app.player.is_physics_processing() and not app.player.controls_enabled, "Resuming an introduction keeps the character frozen.")
	_key(KEY_ENTER)
	_event(KEY_SPACE, true, true)
	await _frames(3)
	_check(app.round_controller.phase == RoundController.Phase.INTRO, "Enter and key-repeat events cannot dismiss a level introduction.")
	app.show_menu("pause")
	app.open_settings("pause")
	app._begin_binding("move_forward")
	_key(KEY_SPACE)
	await _frames(2)
	_check(app.awaiting_binding == "move_forward" and app.preferences.bindings["move_forward"] == KEY_W, "Space is reserved for starting a level and cannot become a movement binding.")
	_check(app.round_controller.phase == RoundController.Phase.INTRO, "Space in settings cannot start the underlying introduction.")
	_key(KEY_ESCAPE)
	await _frames(2)
	app.show_menu("pause")
	app.resume_game()
	app.round_controller.set_process(false)
	await _test_campaign_introductions()
	await _test_endless_and_replay()
	completed = true
	await _finish()

func _test_campaign_introductions() -> void:
	var controller := app.round_controller
	for level in range(1, RoundController.LAST_LEVEL + 1):
		var hud := app.game.get_node("HUD")
		if level == RoundController.SPRINT_UNLOCK_LEVEL:
			await _test_sprint_entry()
		_check(controller.level == level and controller.round_in_level == 1 and controller.phase == RoundController.Phase.INTRO, "Level %d first round awaits a level introduction." % level)
		_check(hud.intro.visible and hud.start_prompt.visible and hud.start_prompt.text == "Press Space to start", "Level %d displays the explicit Space confirmation prompt." % level)
		_check(hud.get("_ready_heading").text.contains(str(level)) and not hud.get("_ready_mode").text.is_empty() and not hud.get("_ready_rule").text.is_empty(), "Level %d introduction names the level and explains its rule." % level)
		_check(not hud.countdown.visible and not hud.target_row.visible and not hud.get("_sequence_row").visible, "Level %d introduction hides clocks and target answers." % level)
		var code_before := controller.get_board_replay_code()
		var position_before: Vector3 = app.player.global_position
		var spawn_before: Vector3 = app.player.spawn_point
		controller._process(60.0)
		_check(controller.phase == RoundController.Phase.INTRO and app.player.global_position.is_equal_approx(position_before), "Level %d reading can continue indefinitely without consuming game time." % level)
		if level == 1:
			var rule: String = hud.get("_ready_rule").text.to_lower()
			_check(rule.contains("memorize") and rule.contains("gray") and rule.contains("countdown ends") and rule.contains("shown on screen"), "The first introduction explains memorizing, gray tiles, the shown target, and the deadline.")
		_key(KEY_SPACE)
		await _frames(2)
		_check(controller.phase == RoundController.Phase.READY and is_equal_approx(controller.seconds_remaining, controller.ready_seconds), "Level %d confirmation begins the complete original ready timer." % level)
		_check(controller.get_board_replay_code() == code_before and app.player.spawn_point.is_equal_approx(spawn_before), "Level %d confirmation keeps the prepared layout and spawn." % level)
		_check(not hud.start_prompt.visible and not hud.get("_ready_mode").visible and not hud.get("_ready_rule").visible, "Level %d has no second rule card after confirmation." % level)
		_check(not controller.confirm_level_intro() and is_equal_approx(controller.seconds_remaining, controller.ready_seconds), "Level %d cannot confirm twice or consume extra time." % level)
		controller._process(controller.ready_seconds)
		_check(controller.phase == RoundController.Phase.MEMORIZE, "Level %d resumes its original gameplay phase after preparation." % level)
		_check(is_equal_approx(controller.seconds_remaining, controller.memorize_seconds), "Level %d receives its full memorization period." % level)
		if level in [1, 8]:
			controller.lives = 3
			controller._on_player_fell()
			controller._process(controller.fall_retry_seconds)
			_check(controller.phase == RoundController.Phase.READY and controller.round_in_level == 1 and controller.lives == 2, "Level %d first-round failure retries automatically without repeating the introduction." % level)
		for round_index in range(1, 4):
			if round_index > 1:
				_check(controller.round_in_level == round_index and controller.phase == RoundController.Phase.READY and not hud.start_prompt.visible, "Level %d round %d continues automatically." % [level, round_index])
			if level == RoundController.SPRINT_UNLOCK_LEVEL:
				_check(not controller.sprint_tutorial and controller.grid_size == 4 and controller.color_count == 4
					and hud.progress.text == "Level 3 · Round %d/3" % round_index,
					"Level 3 has a numbered four-color round %d after the separate lesson." % round_index)
			controller._finish_round(RoundController.Result.Reason.CORRECT)
			if round_index == 3 and level < RoundController.LAST_LEVEL:
				_event(KEY_SPACE, true)
			controller._process(controller.seconds_remaining)
			if round_index == 3 and level < RoundController.LAST_LEVEL:
				_event(KEY_SPACE, true, true)
				await _frames(1)
				_check(controller.phase == (RoundController.Phase.MOVE if level == 2 else RoundController.Phase.INTRO), "Holding Space preserves the next level entry behavior.")
				_event(KEY_SPACE, false)
				await _frames(1)
				_check(controller.phase == (RoundController.Phase.MOVE if level == 2 else RoundController.Phase.INTRO), "Releasing Space preserves the next level entry behavior.")

func _test_sprint_entry() -> void:
	var controller := app.round_controller
	var player := app.player
	var hud := app.game.get_node("HUD")
	var instruction: Label = hud.get("_instruction")
	var level_title: Label = hud.get("_ready_mode")
	_check(controller.level == 3 and controller.round_in_level == 1 and controller.sprint_tutorial and controller.phase == RoundController.Phase.MOVE, "The sprint lesson enters MOVE directly without introduction or preparation.")
	_check(player.controls_enabled and player.is_physics_processing() and player.sprint_unlocked and controller.colors_visible, "Sprint entry immediately enables movement and shows the board.")
	_check(not hud.intro.visible and not hud.start_prompt.visible and not hud.target_row.visible and not hud.get("_sequence_row").visible, "Sprint entry has no Space prompt, second teaching card or color target.")
	_check(hud.progress.visible and hud.progress.text == "Sprint Tutorial", "The progress HUD identifies the sprint tutorial.")
	_check(hud.phase_label.visible and hud.phase_label.text == "Sprint Unlocked", "Entering the idle lesson announces the sprint unlock.")
	_check(hud.phase_label.get_theme_font_size("font_size") == level_title.get_theme_font_size("font_size")
		and hud.phase_label.get_theme_color("font_color") == level_title.get_theme_color("font_color"),
		"The idle sprint unlock uses the same size and color as the Four Colors level title.")
	_check(instruction.visible and instruction.text == "Hold Shift to sprint to the cyan tiles." and not hud.countdown.visible, "Idle sprint entry explains the Shift key and cyan destination before the timer starts.")
	var time_limit := controller.seconds_remaining
	await _frames(30)
	controller._process(60.0)
	_check(is_equal_approx(controller.seconds_remaining, time_limit) and is_zero_approx(controller.move_elapsed), "Idle sprint entry can wait indefinitely without using the deadline.")
	Input.action_press("sprint")
	await _frames(3)
	controller._process(30.0)
	Input.action_release("sprint")
	_check(is_equal_approx(controller.seconds_remaining, time_limit) and not hud.countdown.visible, "Holding the sprint key without moving does not start or show the countdown.")
	app.show_menu("pause")
	app.open_settings("pause")
	app.preferences.set_binding("sprint", KEY_V)
	app.apply_preferences()
	app.show_menu("pause")
	app.resume_game()
	controller.set_process(false)
	await _frames(2)
	_check(instruction.visible and instruction.text == "Hold V to sprint to the cyan tiles." and not hud.countdown.visible, "Resuming an idle sprint lesson updates its rebound key while retaining the cyan target.")
	_key(KEY_SPACE)
	await _frames(2)
	_check(controller.phase == RoundController.Phase.MOVE and is_equal_approx(controller.seconds_remaining, time_limit) and not controller.confirm_level_intro(), "Space is unnecessary and cannot start the idle sprint clock.")
	var before_move := player.global_position
	controller.set_process(true)
	Input.action_press("move_forward")
	_event(KEY_V, true)
	for frame in 12:
		await physics_frame
	Input.action_release("move_forward")
	_event(KEY_V, false)
	_check(player.global_position.distance_to(before_move) > 0.05 and controller.move_elapsed > 0.0 and controller.seconds_remaining < time_limit, "Actual forward movement starts the sprint deadline immediately.")
	_check(hud.countdown.visible and not hud.target_row.visible and not instruction.visible and hud.phase_label.text == "Hold V to sprint to the cyan tiles.", "After movement, the short sprint instruction stays beside the live countdown.")
	_check(hud.phase_label.get_theme_font_size("font_size") == 25
		and hud.phase_label.get_theme_color("font_color") == hud.ACCENT,
		"The active sprint instruction restores the regular phase cue size and accent color.")
	app.show_menu("pause")
	var paused_remaining := controller.seconds_remaining
	var paused_position := player.global_position
	await _frames(30)
	_check(is_equal_approx(controller.seconds_remaining, paused_remaining) and player.global_position.is_equal_approx(paused_position), "Pausing after sprint movement freezes both position and the live timer.")
	app.resume_game()
	controller.set_process(false)
	controller._process(0.1)
	_check(controller.seconds_remaining < paused_remaining and controller.phase == RoundController.Phase.MOVE and player.controls_enabled, "Resuming the sprint lesson continues its existing deadline and movement.")
	var lives_before := controller.lives
	var score_before := controller.score
	var cleared_before := app.cleared
	var failures_before := app.failures
	var streak_before := app.streak
	controller._on_player_fell()
	controller._process(controller.fall_retry_seconds)
	_check(controller.phase == RoundController.Phase.MOVE and controller.round_in_level == 1 and controller.lives == lives_before and player.controls_enabled and player.is_physics_processing(), "A sprint failure preserves lives and retries directly into movement.")
	controller._process(60.0)
	_check(is_equal_approx(controller.seconds_remaining, time_limit) and is_zero_approx(controller.move_elapsed) and not hud.countdown.visible, "A sprint retry resets and holds the full deadline until new movement.")

	controller._finish_round(RoundController.Result.Reason.CORRECT)
	_check(controller.score == score_before and controller.lives == lives_before
		and app.cleared == cleared_before and app.failures == failures_before and app.streak == streak_before,
		"Retrying and completing sprint practice preserves campaign score, lives and session counters.")
	controller._process(controller.seconds_remaining)
	_check(not controller.sprint_tutorial and controller.level == 3 and controller.round_in_level == 1
		and controller.phase == RoundController.Phase.INTRO, "Sprint practice leads to the regular Level 3 introduction.")

func _test_endless_and_replay() -> void:
	var controller := app.round_controller
	var hud := app.game.get_node("HUD")
	var arena: SkyArena = app.game.get_node("Arena")
	_check(controller.level == RoundController.LAST_LEVEL + 1 and controller.phase == RoundController.Phase.INTRO and controller.endless_round == 1, "Clearing Level 8 brings up the Endless introduction before round one.")
	_check(hud.intro.visible and hud.start_prompt.visible and hud.start_prompt.text == "Press Space to draw"
		and hud.get("_ready_mode").text == "Endless Mode" and hud.get("_ready_heading").text == "Campaign cleared"
		and not hud.countdown.visible and not hud.target_row.visible, "Endless entry displays its own welcome and Space prompt with no live gameplay clues.")
	_check(_board_matches_visibility(arena, PackedInt32Array()), "The Endless welcome hides scenery and all tile surfaces and disables the old board's collisions.")
	var welcome: Label = hud.get("_ready_rule")
	_check(welcome.visible and welcome.text.contains("Levels 4–8"), "The welcome explains which campaign rules can be drawn.")
	for mode_name in ["Frozen Memory", "Delayed Recall", "Close Shades", "Color Sequence", "Ring Board"]:
		_check(welcome.text.contains(mode_name), "The welcome names the eligible %s rule." % mode_name)
	var position_before := app.player.global_position
	var elapsed_before := app.elapsed
	_key(KEY_ENTER)
	_key(KEY_KP_ENTER)
	_event(KEY_SPACE, true, true)
	_event(KEY_SPACE, false)
	Input.action_press("move_forward")
	await _frames(12)
	controller._process(600.0)
	Input.action_release("move_forward")
	_check(controller.phase == RoundController.Phase.INTRO and is_zero_approx(controller.seconds_remaining)
		and is_equal_approx(app.elapsed, elapsed_before), "Reading the Endless card takes no game time; Enter, keypad Enter and held Space cannot confirm it.")
	_check(not app.player.controls_enabled and not app.player.is_physics_processing()
		and app.player.global_position.is_equal_approx(position_before) and not controller.colors_visible, "The player stays in place and the board hides its colors until confirmed.")
	_check(controller.mode_level == 0 and controller.get_board_replay_code().is_empty() and not controller.confirm_level_intro(),
		"The Endless card waits for the first draw and ignores the campaign's introduction confirmation.")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(paused and app.page == "pause" and not app.player.mouse_captured and not controller.confirm_endless_intro(), "Esc pauses the Endless card and prevents a draw while mouse capture is released.")
	_key(KEY_SPACE)
	await _frames(2)
	_check(not paused and app.player.mouse_captured and controller.phase == RoundController.Phase.INTRO and controller.mode_level == 0,
		"Space on the Resume button restores the Endless card without drawing a mode.")
	_check(_board_matches_visibility(arena, PackedInt32Array()), "The board stays invisible when the welcome resumes from pause.")
	controller.set_process(false)
	_key(KEY_SPACE)
	_check(controller.phase == RoundController.Phase.READY and controller.mode_level >= RoundController.FROZEN_LEVEL
		and controller.mode_level <= RoundController.LAST_LEVEL and not controller.get_board_replay_code().is_empty(),
		"A fresh Space draws a playable board and mode for the first Endless rule preview.")
	for round_index in range(1, 7):
		_check(controller.phase == RoundController.Phase.READY and controller.endless_round == round_index and is_equal_approx(controller.seconds_remaining, controller.ready_seconds + RoundController.ENDLESS_HINT_EXTRA_SECONDS), "Endless round %d keeps its automatic four-second rule preview." % round_index)
		_check(not controller.tile_color_ids.is_empty() and _board_matches_visibility(arena, controller.tile_color_ids),
			"The draw restores scenery and every visible, solid tile in the selected layout, leaving its holes empty.")
		_check(not hud.start_prompt.visible and hud.get("_ready_mode").visible and hud.get("_ready_rule").visible, "Every endless round displays its sampled rule without Space confirmation.")
		_key(KEY_SPACE)
		_key(KEY_ENTER)
		_check(controller.phase == RoundController.Phase.READY and is_equal_approx(controller.seconds_remaining, controller.ready_seconds + RoundController.ENDLESS_HINT_EXTRA_SECONDS), "Space and Enter cannot skip the timed Endless rule preview.")
		controller._process(controller.seconds_remaining)
		_check(controller.phase == RoundController.Phase.MEMORIZE, "Endless preparation advances automatically to memorization.")
		if round_index == 1:
			controller._on_player_fell()
			controller._process(controller.fall_retry_seconds)
			_check(controller.endless_round == 1 and controller.phase == RoundController.Phase.READY
				and not hud.start_prompt.visible, "Retrying the first Endless round goes straight to the rule preview.")
		controller._finish_round(RoundController.Result.Reason.CORRECT)
		controller._process(controller.seconds_remaining)
	app.new_game()
	await _frames(2)
	_check(app.round_controller.phase == RoundController.Phase.INTRO and app.round_controller.level == 1 and app.round_controller.lives == 3 and app.round_controller.score == 0, "Restart from Level 1 resets the campaign and shows the first introduction again.")
	_key(KEY_SPACE)
	await _frames(2)
	controller = app.round_controller
	controller.set_process(false)
	controller.lives = 1
	controller._on_player_fell()
	await _frames(2)
	_check(app.page == "results" and controller.phase == RoundController.Phase.GAME_OVER, "Final-life defeat still opens the run summary.")
	_key(KEY_SPACE)
	await _frames(2)
	_check(app.page == "play" and app.round_controller.phase == RoundController.Phase.INTRO and app.round_controller.lives == 3, "Space used on Restart from Level 1 cannot also dismiss the new run's introduction.")
	controller = app.round_controller
	controller.set_process(false)
	controller.level = RoundController.LAST_LEVEL
	controller.mode_level = controller.level
	controller.round_in_level = RoundController.ROUNDS_PER_LEVEL
	controller._configure_level()
	controller.start_round()
	controller._finish_round(RoundController.Result.Reason.CORRECT)
	controller._process(controller.seconds_remaining)
	_check(controller.phase == RoundController.Phase.INTRO and controller.endless_round == 1, "A fresh run gets its own one-time Endless introduction.")
	_key(KEY_KP_ENTER)
	_check(controller.phase == RoundController.Phase.INTRO, "Keypad Enter leaves the new run's first Endless draw pending.")
	_key(KEY_SPACE)
	_check(controller.phase == RoundController.Phase.READY and controller.endless_round == 1, "Space draws the first rule on a new run.")

func _key(code: int) -> void:
	_event(code, true)
	_event(code, false)

func _board_matches_visibility(arena: SkyArena, layout: PackedInt32Array) -> bool:
	var scenery := arena.get_node("Scenery") as Node3D
	if scenery.is_visible_in_tree() != (not layout.is_empty()):
		return false
	if not layout.is_empty() and layout.size() != arena.grid_size * arena.grid_size:
		return false
	for y in arena.grid_size:
		for x in arena.grid_size:
			var should_show := not layout.is_empty() and layout[y * arena.grid_size + x] >= 0
			var tile := arena.get_tile_body(Vector2i(x, y))
			if tile == null:
				if should_show:
					return false
				continue
			if (tile.collision_layer != 0) != should_show:
				return false
			for surface_name in ["Top", "Frame"]:
				var surface := tile.get_node(surface_name) as MeshInstance3D
				if surface.is_visible_in_tree() != should_show:
					return false
	return true

func _event(code: int, pressed: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _frames(count: int) -> void:
	for frame in count:
		await process_frame

func _check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures.append(description)
		push_error("FAIL: " + description)

func _finish() -> void:
	if not completed or checks < 100:
		_check(false, "All campaign introduction and endless scenarios execute.")
	Input.action_release("move_forward")
	_event(KEY_SPACE, false)
	app.preferences.restore_defaults()
	app.preferences.apply_input()
	app.queue_free()
	await process_frame
	for frame in 12:
		OS.delay_msec(12)
		await process_frame
	print("Level introductions: %d checks, %d failures." % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
