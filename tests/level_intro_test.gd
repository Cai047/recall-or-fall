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
		if level == 3:
			app.show_menu("pause")
			app.open_settings("pause")
			app.preferences.set_binding("sprint", KEY_V)
			app.apply_preferences()
			app.show_menu("pause")
			app.resume_game()
			controller.set_process(false)
			await _frames(2)
			_check(hud.get("_ready_rule").text.contains("Hold V") and hud.get("_ready_rule").text.contains("opposite row"), "The sprint introduction updates to the player's rebound sprint key.")
		_key(KEY_SPACE)
		await _frames(2)
		_check(controller.phase == RoundController.Phase.READY and is_equal_approx(controller.seconds_remaining, controller.ready_seconds), "Level %d confirmation begins the complete original ready timer." % level)
		_check(controller.get_board_replay_code() == code_before and app.player.spawn_point.is_equal_approx(spawn_before), "Level %d confirmation keeps the prepared layout and spawn." % level)
		_check(not hud.start_prompt.visible and not hud.get("_ready_mode").visible and not hud.get("_ready_rule").visible, "Level %d has no second rule card after confirmation." % level)
		_check(not controller.confirm_level_intro() and is_equal_approx(controller.seconds_remaining, controller.ready_seconds), "Level %d cannot confirm twice or consume extra time." % level)
		controller._process(controller.ready_seconds)
		_check(controller.phase == (RoundController.Phase.MOVE if level == 3 else RoundController.Phase.MEMORIZE), "Level %d resumes its original gameplay phase after preparation." % level)
		if level == 3:
			var timer := controller.seconds_remaining
			controller._process(30.0)
			_check(is_equal_approx(controller.seconds_remaining, timer) and is_zero_approx(controller.move_elapsed), "The sprint lesson still waits for movement before starting its deadline.")
		else:
			_check(is_equal_approx(controller.seconds_remaining, controller.memorize_seconds), "Level %d receives its full memorization period." % level)
		if level in [1, 3, 8]:
			controller.lives = 3
			controller._on_player_fell()
			controller._process(controller.fall_retry_seconds)
			_check(controller.phase == RoundController.Phase.READY and controller.round_in_level == 1 and controller.lives == 2, "Level %d first-round failure retries automatically without repeating the introduction." % level)
		for round_index in range(1, 4):
			if round_index > 1:
				_check(controller.round_in_level == round_index and controller.phase == RoundController.Phase.READY and not hud.start_prompt.visible, "Level %d round %d continues automatically." % [level, round_index])
			controller._finish_round(RoundController.Result.Reason.CORRECT)
			if round_index == 3 and level < RoundController.LAST_LEVEL:
				_event(KEY_SPACE, true)
			controller._process(controller.seconds_remaining)
			if round_index == 3 and level < RoundController.LAST_LEVEL:
				_event(KEY_SPACE, true, true)
				await _frames(1)
				_check(controller.phase == RoundController.Phase.INTRO, "Holding Space from the previous level cannot accept the next introduction.")
				_event(KEY_SPACE, false)
				await _frames(1)
				_check(controller.phase == RoundController.Phase.INTRO, "Releasing a held Space does not accept the next introduction.")

func _test_endless_and_replay() -> void:
	var controller := app.round_controller
	var hud := app.game.get_node("HUD")
	_check(controller.level == RoundController.LAST_LEVEL + 1 and controller.phase == RoundController.Phase.READY and controller.endless_round == 1, "Completing the last campaign level enters endless preparation directly.")
	for round_index in range(1, 7):
		_check(controller.phase == RoundController.Phase.READY and controller.endless_round == round_index and is_equal_approx(controller.seconds_remaining, controller.ready_seconds + RoundController.ENDLESS_HINT_EXTRA_SECONDS), "Endless round %d keeps its automatic four-second rule preview." % round_index)
		_check(not hud.start_prompt.visible and hud.get("_ready_mode").visible and hud.get("_ready_rule").visible, "Every endless round displays its sampled rule without Space confirmation.")
		_event(KEY_SPACE, true)
		_event(KEY_SPACE, false)
		_check(controller.phase == RoundController.Phase.READY and is_equal_approx(controller.seconds_remaining, controller.ready_seconds + RoundController.ENDLESS_HINT_EXTRA_SECONDS), "Space does not skip the endless preview.")
		controller._process(controller.seconds_remaining)
		_check(controller.phase == RoundController.Phase.MEMORIZE, "Endless preparation advances automatically to memorization.")
		controller._finish_round(RoundController.Result.Reason.CORRECT)
		controller._process(controller.seconds_remaining)
	app.new_game()
	await _frames(2)
	_check(app.round_controller.phase == RoundController.Phase.INTRO and app.round_controller.level == 1 and app.round_controller.lives == 3 and app.round_controller.score == 0, "Play again resets the campaign and shows the first introduction again.")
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
	_check(app.page == "play" and app.round_controller.phase == RoundController.Phase.INTRO and app.round_controller.lives == 3, "Space used on Play again cannot also dismiss the new run's introduction.")

func _key(code: int) -> void:
	_event(code, true)
	_event(code, false)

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
