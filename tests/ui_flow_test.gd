extends SceneTree

const App = preload("res://scripts/app.gd")
const APP_SCENE = preload("res://scenes/app.tscn")
const Tutorial = preload("res://scripts/tutorial/tutorial_controller.gd")
var app: App
var checks := 0
var failures: Array[String] = []
var completed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	app = APP_SCENE.instantiate()
	app.settings_path = "user://ui_flow_missing_%d.cfg" % Time.get_ticks_usec()
	app.save_enabled = false
	app.apply_display = false
	root.add_child(app)
	current_scene = app
	await _frames(3)
	_check(app.page == "main" and paused and app.menu.visible, "Startup shows a usable main menu with gameplay paused.")
	_check(not app.player.mouse_captured, "Startup leaves the pointer available to the menu.")
	_check(not app.game.has_node("HUD/AudioSettings"), "Managed gameplay has no duplicate legacy audio panel.")
	_check(not InputMap.has_action("jump") and not app.preferences.bindings.has("jump"), "Gameplay and settings expose no jump action.")
	_check(app.game.get_node("VisualManager").get("_status") == null, "Managed gameplay removes persistent graphics shortcut text.")
	app.new_game()
	app.round_controller.confirm_level_intro()
	app.round_controller.set_process(false)
	await _frames(30)
	var hud := app.game.get_node("HUD")
	_check(app.page == "play" and not paused and not app.menu.visible, "Play enters the game and captures controls.")
	_check(app.round_controller.phase == RoundController.Phase.READY and app.player.controls_enabled, "Normal READY keeps gameplay movement available.")
	_check(is_equal_approx(app.round_controller.ready_seconds, 2.0), "Normal rounds preserve their two-second ready phase.")
	var card: Control = hud.get("_card")
	_check(hud.intro.visible and card.get_global_rect().position.y >= hud.progress.get_global_rect().end.y and card.get_global_rect().end.y < root.get_visible_rect().size.y * 0.5, "The READY card stays below progress and within the upper half of the screen.")
	_check(hud.get("_hearts").size() == 3 and hud.score_label.text == "Score 0" and hud.progress.text == "Level 1 · Round 1/3", "HUD starts with three hearts, score, and exact campaign progress.")
	_check(not app.round_controller.colors_visible and not _target_visible(hud), "READY does not reveal the target before memorization.")
	var start: Vector3 = app.player.global_position
	var yaw: float = app.player.camera_rig.yaw_pivot.rotation.y
	Input.action_press("move_right")
	_mouse_motion(Vector2(120, 30))
	await _frames(8)
	Input.action_release("move_right")
	_check(app.player.global_position.distance_to(start) > 0.05, "Real movement input works while the small ready card is visible.")
	_check(not is_equal_approx(app.player.camera_rig.yaw_pivot.rotation.y, yaw), "The ready card permits looking around at the board.")
	await _frames(12)
	_key(KEY_SPACE)
	await _frames(8)
	_check(app.player.is_on_floor() and app.player.velocity.y <= 0.01, "Space does not make the grounded character jump.")
	var code_before := app.round_controller.get_board_replay_code()
	_key(KEY_N)
	_key(KEY_R)
	await _frames(2)
	_check(app.round_controller.level == 1 and app.round_controller.round_in_level == 1 and app.round_controller.get_board_replay_code() == code_before, "Normal N and R input cannot skip or regenerate an active round.")
	app.round_controller.set_process(true)
	var intro_remaining: float = app.round_controller.seconds_remaining
	app.show_menu("pause")
	await _frames(60)
	_check(app.round_controller.phase == RoundController.Phase.READY and is_equal_approx(app.round_controller.seconds_remaining, intro_remaining), "Pausing READY preserves its remaining time.")
	app.resume_game()
	app.round_controller.set_process(false)
	_check(app.player.controls_enabled, "Resuming ordinary READY restores movement.")
	app.round_controller._process(app.round_controller.seconds_remaining)
	_check(app.round_controller.phase == RoundController.Phase.MEMORIZE and app.round_controller.colors_visible, "READY ends before memorization reveals the board.")
	_check(is_equal_approx(app.round_controller.seconds_remaining, app.round_controller.memorize_seconds), "Memorization receives its complete time budget.")
	_check(not _target_visible(hud) and not _sequence_visible(hud), "Memorization hides all upcoming target information.")
	app.round_controller.set_process(true)
	await _test_pause_and_settings()
	await _test_mode_hints()
	await _test_sequence_pause()
	await _test_lives_summary()
	await _test_airborne_fallback()
	await _test_ring_failure_feedback()
	await _test_checkpoint_menu()
	await _test_tutorial()
	completed = true
	await _finish()

func _test_pause_and_settings() -> void:
	var probe := Node3D.new()
	app.game.add_child(probe)
	var tween := probe.create_tween()
	tween.tween_property(probe, "position:y", 5.0, 2.0)
	await _frames(6)
	_key(KEY_ESCAPE)
	await _frames(2)
	_check(app.page == "pause" and paused and app.menu.visible, "Escape opens a real pause menu.")
	var time_before: float = app.round_controller.seconds_remaining
	var elapsed_before: float = app.elapsed
	var position_before: Vector3 = app.player.global_position
	var tween_before: float = probe.position.y
	await _frames(60)
	_check(is_equal_approx(app.round_controller.seconds_remaining, time_before), "Pause freezes the round countdown.")
	_check(is_equal_approx(app.elapsed, elapsed_before), "Pause does not count toward active session time.")
	_check(app.player.global_position.is_equal_approx(position_before), "Pause freezes player physics.")
	_check(is_equal_approx(probe.position.y, tween_before), "Pause freezes gameplay-owned tweens.")
	_click(Vector2(8, 8))
	_key(KEY_R)
	await _frames(3)
	_check(app.page == "pause" and paused and not app.player.mouse_captured, "Background clicks and R leave the pause menu open.")
	_check(is_equal_approx(app.round_controller.seconds_remaining, time_before), "Menu input cannot restart a round behind the overlay.")
	app.open_settings("pause")
	await _frames(2)
	var music := app.body.find_child("music_volume", true, false) as HSlider
	var effects := app.body.find_child("effects_volume", true, false) as HSlider
	var sensitivity := app.body.find_child("sensitivity", true, false) as HSlider
	_check(music != null and effects != null and sensitivity != null, "Settings exposes music, effects, and mouse sensitivity controls.")
	var has_continue_button := false
	for button: Button in app.body.find_children("*", "Button", false, false):
		if button.text.begins_with("Continue after round"):
			has_continue_button = true
	_check(not has_continue_button and not app.preferences.bindings.has("reset_player"), "General settings omit the old Continue after round binding.")
	_check(root.gui_get_focus_owner() == sensitivity, "Opening settings focuses its first adjustable control for keyboard input.")
	if music != null and effects != null and sensitivity != null:
		music.value = 0.37
		effects.value = 0.21
		sensitivity.value = 0.004
		_check(is_equal_approx(app.audio.music_volume, 0.37) and is_equal_approx(app.audio.effects_volume, 0.21), "Volume sliders update the actual audio controller.")
		_check(is_equal_approx(app.player.camera_rig.mouse_sensitivity, 0.004), "Sensitivity slider updates the actual camera.")
	app.audio.preview_countdown()
	await _frames(1)
	var effects_player := app.audio.get_node("Effects") as AudioStreamPlayer
	_check(effects_player.playing and effects_player.stream == app.audio.get("_bank").ticks[2], "Countdown preview starts while gameplay is paused.")
	await _frames(65)
	_check(effects_player.stream == app.audio.get("_bank").ticks[1], "Countdown preview advances independently of the paused game.")
	_check(is_equal_approx(app.round_controller.seconds_remaining, time_before), "Preview and settings leave the game clock unchanged.")
	app._begin_binding("move_forward")
	_key(KEY_J)
	await _frames(2)
	_check(app.preferences.bindings["move_forward"] == KEY_J and _action_has_key("move_forward", KEY_J), "Key capture remaps the actual forward input action.")
	_check(not _action_has_key("move_forward", KEY_W) and _action_has_key("move_forward", KEY_UP), "Rebinding removes the old primary key and retains the arrow alternative.")
	app._begin_binding("move_left")
	_key(KEY_J)
	await _frames(2)
	_check(app.awaiting_binding == "move_left" and app.preferences.bindings["move_left"] == KEY_A, "A duplicate movement binding is rejected without changing controls.")
	_key(KEY_ESCAPE)
	await _frames(2)
	_check(app.page == "settings" and app.awaiting_binding.is_empty() and paused, "Escape cancels key capture without resuming gameplay.")
	_key(KEY_ESCAPE)
	await _frames(2)
	_check(app.page == "pause" and paused, "Escape returns settings to the owning pause menu.")
	_key(KEY_ESCAPE)
	await _frames(2)
	_check(app.page == "play" and not paused and app.player.mouse_captured, "Escape resumes only from the pause menu.")
	_check(not effects_player.playing, "Resume cancels any settings preview.")
	await _frames(10)
	_check(probe.position.y > tween_before, "Gameplay tween resumes from its paused position.")
	probe.queue_free()
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(2)
	_check(app.page == "pause" and paused, "Losing application focus pauses through the same menu flow.")
	app.resume_game()
	app.round_controller.set_process(false)
	var hud := app.game.get_node("HUD")
	var controller := app.round_controller
	controller._process(controller.seconds_remaining)
	_check_wait_hud(hud, 2)
	controller._process(0.75)
	controller.set_process(true)
	app.show_menu("pause")
	await _frames(90)
	_check(controller.phase == RoundController.Phase.WAIT and is_equal_approx(controller.seconds_remaining, 1.25),
		"Pausing the ordinary hidden-board wait freezes its timer.")
	app.resume_game()
	controller.set_process(false)
	controller._process(1.0)
	_check_wait_hud(hud, 1)
	controller._process(0.25)
	_check(_target_visible(hud), "MOVE shows an upper-center target name and color.")
	_check(controller.phase == RoundController.Phase.MOVE and app.player.controls_enabled
		and is_equal_approx(controller.seconds_remaining, controller.move_seconds),
		"The ordinary wait ends with the full movement window.")

func _check_wait_hud(hud: Node, displayed_seconds: int) -> void:
	var controller := app.round_controller
	var overlay: Control = hud.get("_wait_overlay")
	var countdown: Label = hud.get("_wait_countdown")
	_check(controller.phase == RoundController.Phase.WAIT and overlay.is_visible_in_tree()
		and countdown.text.split(" ", false) == PackedStringArray(["WAIT", str(displayed_seconds)]),
		"The WAIT overlay displays WAIT %d." % displayed_seconds)
	_check(not controller.colors_visible and not app.player.controls_enabled
		and controller.target_color_id == -1 and controller.target_sequence.is_empty()
		and not _target_visible(hud) and not _sequence_visible(hud),
		"While the countdown is visible, tiles stay hidden, movement is locked, and no targets appear.")

func _test_mode_hints() -> void:
	await _fixture(RoundController.WAIT_LEVEL)
	var hud := app.game.get_node("HUD")
	app.round_controller._process(app.round_controller.seconds_remaining)
	_check(app.round_controller.phase == RoundController.Phase.MEMORIZE and not _target_visible(hud), "Delayed recall memorization does not expose a target.")
	app.round_controller._process(app.round_controller.seconds_remaining)
	_check(is_equal_approx(app.round_controller.seconds_remaining, 4.0), "Delayed Recall starts a four-second wait.")
	for second in range(4, 0, -1):
		_check_wait_hud(hud, second)
		app.round_controller._process(1.0)
	_check(app.round_controller.phase == RoundController.Phase.MOVE and _target_visible(hud), "Only after WAIT ends does the target appear.")
	_check(is_equal_approx(app.round_controller.seconds_remaining, app.round_controller.move_seconds), "The movement deadline starts with its full independent budget.")
	await _fixture(RoundController.FROZEN_LEVEL)
	app.round_controller._process(app.round_controller.seconds_remaining)
	var start: Vector3 = app.player.global_position
	var yaw: float = app.player.camera_rig.yaw_pivot.rotation.y
	Input.action_press("move_right")
	_mouse_motion(Vector2(150, 0))
	await _frames(12)
	Input.action_release("move_right")
	_check(not app.player.controls_enabled and Vector2(app.player.global_position.x, app.player.global_position.z).distance_to(Vector2(start.x, start.z)) < 0.01, "Frozen Memory prevents horizontal movement.")
	_check(not is_equal_approx(app.player.camera_rig.yaw_pivot.rotation.y, yaw), "Frozen Memory still allows camera inspection.")
	_enter_move()
	_check(app.player.controls_enabled and not app.round_controller.colors_visible, "Frozen movement unlocks for the target after the wait.")
	await _fixture(RoundController.WARM_LEVEL)
	_enter_move()
	var target: Color = app.round_controller.get_target_color(app.round_controller.target_color_id)
	hud = app.game.get_node("HUD")
	_check(hud.target_swatch.color == target and hud.target_swatch.modulate == Color.WHITE, "The close-shade UI swatch uses the actual arena color without tinting.")

func _test_sequence_pause() -> void:
	await _fixture(RoundController.SEQUENCE_LEVEL, 3)
	var hud := app.game.get_node("HUD")
	app.round_controller._process(app.round_controller.seconds_remaining)
	_check(not _sequence_visible(hud) and not _target_visible(hud), "Sequence memorization hides all three ordered targets.")
	app.round_controller._process(app.round_controller.seconds_remaining)
	_check_wait_hud(hud, 2)
	_enter_move()
	_check(app.round_controller.target_sequence.size() == 3 and _sequence_visible(hud), "The third sequence round reveals three targets when MOVE starts.")
	await _stand_on_target()
	_check(app.round_controller.completed_steps == 0 and app.round_controller.score == 0, "Arriving early does not tick a target or award score.")
	_check(not hud.get("_sequence_steps")[0].get_child(1).text.begins_with("✓"), "Arriving early does not draw a premature checkmark.")
	app.round_controller._process(app.round_controller.seconds_remaining)
	_check(app.round_controller.completed_steps == 1 and app.round_controller.phase == RoundController.Phase.MOVE, "The first deadline checks one target and keeps the round active.")
	_check(app.round_controller.score == 0 and app.cleared == 0 and app.round_controller.result == null, "An intermediate sequence success awards no whole-round points.")
	_check(hud.get("_sequence_steps")[0].get_child(1).text.begins_with("✓") and hud.get("_sequence_steps")[1].get_child(1).text.begins_with("NOW") and hud.score_gain.text.is_empty(), "Intermediate success checks the completed target and highlights the next without a score popup.")
	_check(is_equal_approx(app.round_controller.seconds_remaining, 3.0) and not app.round_controller.colors_visible, "The next target gets three seconds while tiles stay gray.")
	await _stand_on_target()
	app.round_controller._process(1.2)
	var target := app.round_controller.target_color_id
	var remaining := app.round_controller.seconds_remaining
	app.player.velocity = Vector3(1.2, 0.0, 0.3)
	var momentum: Vector3 = app.player.velocity
	var position_before: Vector3 = app.player.global_position
	app.show_menu("pause")
	await _frames(90)
	_check(app.round_controller.completed_steps == 1 and app.round_controller.target_color_id == target and is_equal_approx(app.round_controller.seconds_remaining, remaining), "Pausing midway through target two preserves its identity and deadline.")
	_check(app.player.global_position.is_equal_approx(position_before) and app.player.velocity.is_equal_approx(momentum), "Sequence pause preserves the player's position and momentum.")
	app.resume_game()
	app.round_controller.set_process(false)
	_check(app.round_controller.target_color_id == target and is_equal_approx(app.round_controller.seconds_remaining, remaining) and _sequence_visible(hud), "Resume restores the same sequence target and remaining time.")
	app.player.velocity = Vector3.ZERO
	app.round_controller._process(remaining)
	_check(app.round_controller.completed_steps == 2 and app.round_controller.score == 0, "The second deadline checks only the second target.")
	await _stand_on_target()
	app.round_controller._process(app.round_controller.seconds_remaining)
	_check(app.round_controller.result != null and app.round_controller.result.passed and app.round_controller.completed_steps == 3, "The final deadline completes the whole sequence.")
	_check(app.round_controller.score == 40 and app.cleared == 1 and app.streak == 1 and app.preferences.best_score == 40, "Only sequence completion awards the third-round forty points and records them.")
	_check(hud.feedback.text == "Round clear" and hud.score_gain.text == "+40", "The whole sequence ends with Round clear and one score popup.")
	app._record_round(app.round_controller.result)
	_check(app.cleared == 1 and app.streak == 1, "Duplicate result delivery cannot inflate session statistics.")
	app.show_menu("pause")
	var feedback_time := app.round_controller.seconds_remaining
	await _frames(150)
	_check(app.round_controller.phase == RoundController.Phase.RESULT and is_equal_approx(app.round_controller.seconds_remaining, feedback_time), "Pause freezes successful feedback and automatic advancement.")
	app.resume_game()
	app.round_controller.set_process(false)
	_key(KEY_R)
	Input.flush_buffered_events()
	_check(app.round_controller.phase == RoundController.Phase.RESULT and is_equal_approx(app.round_controller.seconds_remaining, feedback_time)
		and app.round_controller.score == 40, "R leaves the win feedback and its full automatic countdown in place.")
	app.round_controller._process(feedback_time)
	_check(app.round_controller.level == RoundController.RING_LEVEL and app.round_controller.round_in_level == 1 and app.round_controller.ring_only, "Finishing level seven advances to the confirmed ring level.")

func _test_lives_summary() -> void:
	app.round_controller.confirm_level_intro()
	for attempt in 3:
		app.round_controller.set_process(true)
		app.player.global_position = Vector3(30, app.player.respawn_height - 1.0, 30)
		app.player.velocity = Vector3.ZERO
		if attempt < 2:
			await _until_phase(RoundController.Phase.RESULT, 15)
			_check(app.round_controller.lives == 2 - attempt and app.round_controller.score == 40, "A fall spends one life and preserves the run score.")
			var hearts: Array = app.game.get_node("HUD").get("_hearts")
			_check(not hearts[2 - attempt].filled and hearts[2 - attempt].flash_remaining > 0.0, "A lost heart becomes empty with immediate flash feedback.")
			_check(app.page == "play" and app.round_controller.auto_retry_pending, "A nonterminal failure stays in play and schedules automatic retry.")
			if attempt == 0:
				app.show_menu("pause")
				var retry_remaining: float = app.round_controller.get("_fall_retry_remaining")
				await _frames(90)
				_check(is_equal_approx(app.round_controller.get("_fall_retry_remaining"), retry_remaining), "Pause also freezes the automatic-retry countdown.")
				app.resume_game()
			await _until_phase(RoundController.Phase.READY, 100)
			_check(app.round_controller.level == RoundController.RING_LEVEL and app.round_controller.round_in_level == 1 and app.round_controller.result == null, "Automatic retry returns to the same ring round.")
		else:
			for frame in 20:
				if app.page == "results":
					break
				await process_frame
	_check(app.page == "results" and paused and not app.session_active and app.round_controller.lives == 0, "The last fall automatically opens Run Summary after the fall event.")
	_check(app.body.get_node("FinalScore").text == "Score  40" and app.content.get_node("Subtitle").text.contains("Level 8"), "The summary emphasizes the correct final score and reached level.")
	_check(app.failures == 3 and app.cleared == 1, "The summary counts each failure once without losing cleared rounds.")
	_key(KEY_R)
	Input.flush_buffered_events()
	_check(app.page == "results" and app.round_controller.phase == RoundController.Phase.GAME_OVER
		and app.round_controller.score == 40, "R leaves the final score and game-over menu in place.")
	_key(KEY_ENTER)
	Input.flush_buffered_events()
	app.round_controller.set_process(false)
	await _frames(3)
	_check(app.round_controller.level == 1 and app.round_controller.round_in_level == 1 and app.round_controller.lives == 3 and app.round_controller.score == 0, "Restart from Level 1 resets Level 1, three lives, and zero score.")
	_check(app.cleared == 0 and app.failures == 0 and app.streak == 0 and app.preferences.best_score == 40, "A fresh run clears session counters but preserves the earned best score.")
	_check(is_equal_approx(app.player.camera_rig.mouse_sensitivity, 0.004) and is_equal_approx(app.audio.effects_volume, 0.21), "A fresh run preserves settings on its new camera and audio controller.")

func _test_airborne_fallback() -> void:
	_enter_move()
	app.player.set_physics_process(false)
	app.round_controller._finish_round(RoundController.Result.Reason.AIRBORNE)
	_check(app.round_controller.result.reason == RoundController.Result.Reason.AIRBORNE and app.round_controller.lives == 2, "An injected airborne deadline failure spends exactly one life.")
	app.round_controller._process(RoundController.FAILURE_FALL_TIMEOUT - 0.1)
	_check(app.round_controller.phase == RoundController.Phase.RESULT and not app.round_controller.auto_retry_pending, "The fallback leaves time for fall feedback before retry.")
	_key(KEY_R)
	Input.flush_buffered_events()
	_check(app.round_controller.phase == RoundController.Phase.RESULT and app.round_controller.lives == 2
		and not app.round_controller.auto_retry_pending, "R cannot skip the fall feedback or spend another life.")
	app.round_controller._process(0.11)
	app.round_controller._process(app.round_controller.fall_retry_seconds)
	_check(app.round_controller.phase == RoundController.Phase.READY and app.round_controller.result == null and app.page == "play", "A failure without a delivered fall event still automatically retries.")

func _fixture(level: int, round_number: int = 1) -> void:
	app.new_game()
	var controller := app.round_controller
	controller.level = level
	controller.mode_level = level
	controller.round_in_level = round_number
	controller._configure_level()
	controller.start_round()
	controller.confirm_level_intro()
	controller.set_process(false)
	await _frames(20)

func _test_ring_failure_feedback() -> void:
	for reason in [RoundController.Result.Reason.WRONG_COLOR, RoundController.Result.Reason.NO_TILE, RoundController.Result.Reason.AIRBORNE]:
		await _fixture(RoundController.RING_LEVEL)
		var controller := app.round_controller
		if reason == RoundController.Result.Reason.WRONG_COLOR:
			controller._process(controller.ready_seconds)
			controller._process(controller.memorize_seconds)
			_check(controller.phase == RoundController.Phase.SHIFT, "The ring shift plays before the wait.")
			controller._process(controller.seconds_remaining)
			_check_wait_hud(app.game.get_node("HUD"), 2)
		_enter_move()
		var arena: SkyArena = app.game.get_node("Arena")
		var white_index := controller.tile_color_ids.find(SkyArena.WHITE_TILE_ID)
		var white_cell := Vector2i(white_index % arena.grid_size, white_index / arena.grid_size)
		var white_tile := arena.get_tile_body(white_cell)
		var detail := ""
		match reason:
			RoundController.Result.Reason.WRONG_COLOR:
				app.player.global_position = white_tile.global_position + Vector3.UP * 0.12
				detail = "Stood on White"
			RoundController.Result.Reason.NO_TILE:
				app.player.global_position = arena.to_global(Vector3.UP)
				detail = "Off the tiles at time-up"
			RoundController.Result.Reason.AIRBORNE:
				app.player.global_position = white_tile.global_position + Vector3.UP * 4.0
				detail = "In the air at time-up"
		app.player.velocity = Vector3.ZERO
		await _frames(12)
		var target := controller.get_target_name(controller.target_color_id)
		controller._process(controller.seconds_remaining)
		var feedback: Label = app.game.get_node("HUD").feedback
		_check(controller.result.reason == reason and feedback.is_visible_in_tree()
			and feedback.text == "Needed %s · %s · 2 lives left" % [target, detail],
			"Ring deadline feedback identifies the target, standing condition, and lives: " + detail)

func _enter_move() -> void:
	app.round_controller.confirm_level_intro()
	for step in 4:
		if app.round_controller.phase == RoundController.Phase.MOVE:
			return
		app.round_controller._process(app.round_controller.seconds_remaining)
	_check(app.round_controller.phase == RoundController.Phase.MOVE, "The fixture reaches the MOVE phase.")

func _test_checkpoint_menu() -> void:
	app.new_game()
	var controller := app.round_controller
	controller.set_process(false)
	# Reach and confirm Level 5 before losing all lives. Both Level 4 and 5 will be replayed.
	for cleared_round in 12:
		if cleared_round == 6:
			_check(controller.sprint_tutorial and app.cleared == 6 and controller.score == 200,
				"Finishing Level 2 opens the sprint interlude after six scored rounds.")
			var elapsed_before := app.elapsed
			await _stand_on_target()
			controller._process(0.01)
			_check(controller.result != null and controller.result.passed
				and is_zero_approx(controller.move_elapsed) and app.elapsed == elapsed_before,
				"Grounded contact with cyan completes practice immediately and excludes practice time from run statistics.")
			controller.restart_round()
			_check(controller.phase == RoundController.Phase.INTRO and controller.round_in_level == 1
				and app.cleared == 6 and app.streak == 6 and controller.score == 200,
				"Level 3 starts at round one with the same score and streak after the interlude.")
		controller.confirm_level_intro()
		controller._finish_round(RoundController.Result.Reason.CORRECT)
		controller.restart_round()
	_check(controller.level == 5 and controller.confirm_level_intro() and controller.checkpoint_score == 300
		and controller.score == 400 and app.cleared == 12, "Reaching Level 5 keeps the original Level 4 checkpoint.")
	for life in controller.lives:
		controller._on_player_fell()
		if controller.lives > 0:
			controller._process(controller.fall_retry_seconds)
	await _frames(3)
	var buttons := app.body.find_children("*", "Button", false, false)
	_check(app.page == "results" and buttons.size() == 3 and buttons[0].text == "Continue from Level 4"
		and buttons[1].text == "Restart from Level 1" and buttons[2].text == "Main menu",
		"Campaign game over offers the latest checkpoint first, alongside a fresh run and the main menu.")
	if buttons.is_empty() or buttons[0].text != "Continue from Level 4":
		return
	var failed_attempts := app.failures
	var active_time := app.elapsed
	_check(root.gui_get_focus_owner() == buttons[0], "Continue is the focused results button.")
	_key(KEY_ENTER)
	Input.flush_buffered_events()
	_check(app.page == "play", "Enter activates the focused checkpoint button.")
	buttons[0].pressed.emit() # A duplicate activation must be harmless.
	_check(app.page == "play" and app.session_active and app.player.mouse_captured and not paused
		and app.round_controller == controller and controller.level == 4 and controller.round_in_level == 1
		and controller.lives == 3 and controller.score == 300 and app.cleared == 9,
		"Continue resumes the same run at Level 4 with saved progress and three lives even after a duplicate activation.")
	_check(app.streak == 0 and app.failures == failed_attempts and app.elapsed == active_time,
		"Continue preserves total failures and elapsed play time and starts a fresh streak.")
	var hud := app.game.get_node("HUD")
	await _frames(3)
	_check(controller.phase == RoundController.Phase.INTRO and hud.start_prompt.is_visible_in_tree()
		and not app.player.controls_enabled, "Enter leaves the restored Level 4 instructions waiting for Space.")
	_key(KEY_SPACE)
	await _frames(2)
	controller.set_process(false)
	_check(controller.phase == RoundController.Phase.READY and not hud.start_prompt.visible,
		"A fresh Space starts the restored Level 4.")
	controller._finish_round(RoundController.Result.Reason.CORRECT)
	_check(controller.score == 330 and app.cleared == 10 and app.preferences.best_round == 12
		and app.preferences.best_score == 400, "Replaying a previously cleared round cannot inflate high scores or cleared rounds.")
	controller.restart_round()
	for round_number in [2, 3]:
		_check(controller.round_in_level == round_number and controller.phase == RoundController.Phase.READY,
			"Replayed Level 4 round %d starts without repeating the introduction." % round_number)
		if round_number == 3:
			_key_event(KEY_SPACE, true)
			Input.flush_buffered_events()
		controller._finish_round(RoundController.Result.Reason.CORRECT)
		controller.restart_round()
	_key_event(KEY_SPACE, true, true)
	_key_event(KEY_SPACE, false)
	await _frames(2)
	_check(controller.level == 5 and controller.round_in_level == 1 and controller.phase == RoundController.Phase.INTRO
		and hud.start_prompt.is_visible_in_tree(), "Holding Space from Level 4 leaves the previously visited Level 5 introduction open.")
	_key(KEY_SPACE)
	await _frames(2)
	_check(controller.phase == RoundController.Phase.READY and not hud.start_prompt.visible,
		"A new Space press confirms the revisited Level 5.")
	app.show_menu("pause")
	app.show_menu("results")
	buttons = app.body.find_children("*", "Button", false, false)
	_check(buttons.size() == 2 and buttons[0].text == "Restart from Level 1", "Ending a run by choice keeps the ordinary results menu.")
	buttons[0].pressed.emit()
	_check(app.round_controller.checkpoint_level == 0 and app.cleared == 0, "Restart from Level 1 starts without the previous run's checkpoint.")

func _stand_on_target() -> void:
	var arena: SkyArena = app.game.get_node("Arena")
	for row in arena.grid_size:
		for column in arena.grid_size:
			var coords := Vector2i(column, row)
			if arena.get_tile_color_id(coords) == app.round_controller.target_color_id:
				app.player.global_position = arena.get_tile_body(coords).global_position + Vector3.UP * 0.12
				app.player.velocity = Vector3.ZERO
				app.player.reset_physics_interpolation()
				await _frames(12)
				_check(app.player.is_on_floor(), "The deadline fixture physically settles on the requested tile.")
				return
	_check(false, "The board contains the announced target color.")

func _target_visible(hud: Node) -> bool:
	var row: Control = hud.get("target_row")
	return row != null and row.visible

func _sequence_visible(hud: Node) -> bool:
	var row: Control = hud.get("_sequence_row")
	return row != null and row.visible

func _test_tutorial() -> void:
	app.open_tutorial()
	await _frames(3)
	_check(app.in_tutorial and not app.session_active and app.round_controller == null, "Tutorial loads separately from a scored run.")
	_check(app.game.step == Tutorial.Step.MOVEMENT and not paused and app.player.controls_enabled,
		"How to play opens with movement immediately available.")
	app.show_menu("pause")
	app.open_settings("pause")
	app._begin_binding("move_forward")
	_key(KEY_K)
	await _frames(2)
	app._save_and_back()
	app.resume_game()
	await _frames(3)
	_check(app.game.get("_hud").get("_description").text.contains("K"), "Tutorial instructions reflect a changed movement binding.")
	app.show_menu("pause")
	var retry_button: Button
	for button: Button in app.body.find_children("*", "Button", false, false):
		if button.text == "Retry step":
			retry_button = button
	_check(retry_button != null, "The How to play pause menu offers Retry step.")
	if retry_button != null:
		retry_button.pressed.emit()
	_check(app.page == "play" and not paused and app.game.step == Tutorial.Step.MOVEMENT, "Retry step resumes movement practice through the tutorial pause menu.")
	var tutorial := app.game as Tutorial
	var spawn := app.player.spawn_point
	var forward_key := InputEventKey.new()
	forward_key.physical_keycode = KEY_K
	forward_key.keycode = KEY_K
	forward_key.pressed = true
	Input.parse_input_event(forward_key)
	await _frames(30)
	var release_key := forward_key.duplicate() as InputEventKey
	release_key.pressed = false
	Input.parse_input_event(release_key)
	await _frames(12)
	var offset := app.player.global_position - spawn
	_check(tutorial.step == Tutorial.Step.MOVEMENT and Vector2(offset.x, offset.z).length() >= 1.0,
		"Walking a meter completes movement practice and waits for the player to look around.")
	_mouse_motion(Vector2(180, 0))
	await _await_tutorial_step(Tutorial.Step.MEMORIZE, 30)
	offset = app.player.global_position - spawn
	_check(tutorial.step == Tutorial.Step.MEMORIZE and Vector2(offset.x, offset.z).length() >= 1.0,
		"Turning the camera after walking starts memorization from the position reached.")
	app.show_menu("pause")
	var memory_time := tutorial.remaining
	var stopped_at := app.player.global_position
	await _frames(12)
	_check(is_equal_approx(memory_time, tutorial.remaining) and stopped_at.is_equal_approx(app.player.global_position),
		"Pausing the tutorial freezes the memorization timer and player.")
	app.resume_game()
	Input.action_press("move_forward")
	await _frames(12)
	Input.action_release("move_forward")
	offset = app.player.global_position - stopped_at
	_check(tutorial.step == Tutorial.Step.MEMORIZE and Vector2(offset.x, offset.z).length() > 0.1
		and tutorial.remaining < memory_time, "Resuming memorization lets the player walk while the timer runs.")
	app.player.global_position.y = app.player.respawn_height - 1.0
	await _frames(3)
	_check(tutorial.step == Tutorial.Step.FAILED and not app.player.controls_enabled,
		"Falling during memorization ends the practice attempt.")
	app.show_menu("pause")
	await _frames(90)
	_check(tutorial.step == Tutorial.Step.FAILED, "Pausing after a fall also holds the pending practice retry.")
	app.resume_game()
	await _await_tutorial_step(Tutorial.Step.MEMORIZE, 240)
	var retry_cell := tutorial.arena.get_tile_at_position(app.player.global_position)
	_check(tutorial.step == Tutorial.Step.MEMORIZE and app.player.controls_enabled and retry_cell == Vector2i(1, 1)
		and is_equal_approx(tutorial.remaining, 6.0), "A memory fall retries automatically at the center with a full memory timer.")
	await _test_tutorial_deadline(tutorial)
	app._leave_tutorial(false)
	await _frames(3)
	_check(not app.in_tutorial and app.page == "main" and paused, "Exiting tutorial returns to the main menu with gameplay paused.")
	app.open_tutorial()
	await _frames(2)
	_check(app.game.step == Tutorial.Step.MOVEMENT, "Reentering tutorial opens movement practice again.")
	app.player.global_position.y = app.player.respawn_height - 1.0
	await _await_tutorial_step(Tutorial.Step.FAILED, 5)
	await _await_tutorial_step(Tutorial.Step.MOVEMENT, 240)
	_check(app.game.step == Tutorial.Step.MOVEMENT and app.player.controls_enabled,
		"Falling during movement practice restarts that lesson automatically.")
	app._leave_tutorial(true)
	await _frames(2)
	_check(app.page == "play" and app.session_active and app.round_controller.level == 1, "Tutorial completion can launch a fresh normal run.")

func _test_tutorial_deadline(tutorial: Tutorial) -> void:
	# The center spawn is blue. Let the actual clocks expire without giving any input.
	await _await_tutorial_step(Tutorial.Step.RECALL, 365)
	_check(tutorial.step == Tutorial.Step.RECALL and is_equal_approx(tutorial.remaining, Tutorial.RECALL_SECONDS),
		"The standalone lesson goes directly from memorization to its full recall timer.")
	await _await_tutorial_step(Tutorial.Step.FAILED, 305)
	if tutorial.step != Tutorial.Step.FAILED:
		_check(false, "Standing on blue at the recall deadline fails the practice round.")
		return
	var center := tutorial.arena.get_tile_body(Vector2i(1, 1))
	var red := tutorial.arena.get_tile_body(Vector2i(1, 0))
	var surface := center.get_node("Top") as MeshInstance3D
	var floor_height := surface.position.y
	var player_height := app.player.global_position.y
	await _frames(12)
	_check(center.collision_layer == 0 and red.collision_layer == 0 and surface.position.y < floor_height,
		"Missing the practice deadline drops every tile, including the red tiles.")
	_check(app.player.global_position.y < player_height - 0.1 and not app.player.is_on_floor()
		and float(app.player.animation_tree.get("parameters/Fall/blend_amount")) > 0.0, "The player physically falls with its falling animation.")
	app.show_menu("pause")
	var paused_height := app.player.global_position.y
	await _frames(180)
	_check(tutorial.step == Tutorial.Step.FAILED and is_equal_approx(paused_height, app.player.global_position.y),
		"Pausing mid-fall holds the player and prevents automatic retry.")
	app.resume_game()
	await _await_tutorial_step(Tutorial.Step.MEMORIZE, 240)
	_check(tutorial.step == Tutorial.Step.MEMORIZE and is_equal_approx(tutorial.remaining, 6.0)
		and tutorial.arena.get_tile_at_position(app.player.global_position) == Vector2i(1, 1)
		and app.player.controls_enabled, "The fall automatically restarts practice at the center with six seconds to memorize.")
	if tutorial.step != Tutorial.Step.MEMORIZE:
		return
	for row in 3:
		for column in 3:
			var tile := tutorial.arena.get_tile_body(Vector2i(column, row))
			_check(tile.visible and tile.collision_layer == 1, "Retry restores tile %d,%d and its collision." % [column, row])
	center = tutorial.arena.get_tile_body(Vector2i(1, 1))
	red = tutorial.arena.get_tile_body(Vector2i(1, 0))
	app.player.global_position = red.global_position + Vector3.UP * 0.12
	await _await_tutorial_step(Tutorial.Step.COMPLETE, 670)
	await _frames(30)
	_check(tutorial.step == Tutorial.Step.COMPLETE and app.player.is_on_floor()
		and red.collision_layer == 1 and center.collision_layer == 0,
		"Standing on red at the deadline keeps the player safe while the other colors collapse.")

func _await_tutorial_step(expected: int, max_frames: int) -> void:
	for frame in max_frames:
		if app.game.step == expected:
			return
		await process_frame

func _until_phase(expected: int, limit: int) -> void:
	for frame in limit:
		if app.round_controller.phase == expected:
			return
		await process_frame
	_check(false, "Phase %s is reached within %d frames." % [RoundController.Phase.find_key(expected), limit])

func _frames(count: int) -> void:
	for frame in count:
		await process_frame

func _key(code: int) -> void:
	_key_event(code, true)
	_key_event(code, false)

func _key_event(code: int, pressed: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)

func _click(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = true
	Input.parse_input_event(event)
	event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	Input.parse_input_event(event)

func _mouse_motion(motion: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = motion
	event.screen_relative = motion
	Input.parse_input_event(event)

func _action_has_key(action: String, code: int) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and event.physical_keycode == code:
			return true
	return false

func _check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures.append(description)
		push_error("FAIL: " + description)

func _finish() -> void:
	if not completed or checks < 90:
		_check(false, "The UI flow suite reaches all regression scenarios.")
	for action in ["move_forward", "move_backward", "move_left", "move_right", "sprint"]:
		Input.action_release(action)
	app.preferences.restore_defaults()
	app.preferences.apply_input()
	app.queue_free()
	await process_frame
	for frame in 12:
		OS.delay_msec(12)
		await process_frame
	print("UI flow: %d checks, %d failures." % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
