extends SceneTree

const App = preload("res://scripts/app.gd")
const APP_SCENE = preload("res://scenes/app.tscn")
const Tutorial = preload("res://scripts/tutorial/tutorial_controller.gd")
var app: App
var checks := 0
var failures: Array[String] = []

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
	_check(app.game.get_node("VisualManager").get("_status") == null, "Managed gameplay removes persistent graphics shortcut text.")
	app.new_game()
	await _frames(1)
	var hud := app.game.get_node("HUD")
	_check(app.page == "play" and not paused and not app.menu.visible, "Play enters the game and captures controls.")
	_check(app.round_controller.phase == RoundController.Phase.READY and hud.intro.visible, "Each new game begins with the ROUND intro.")
	_check(hud.round_title.text == "ROUND 01" and is_equal_approx(app.round_controller.ready_seconds, 3.0), "The first round has a three-second ROUND 01 title.")
	_check(not app.round_controller.colors_visible and not hud.target_row.visible, "The intro does not reveal board colors or the target.")
	var start: Vector3 = app.player.global_position
	var yaw: float = app.player.camera_rig.yaw_pivot.rotation.y
	Input.action_press("move_right")
	_mouse_motion(Vector2(120, 30))
	await _frames(90)
	_check(app.player.global_position.is_equal_approx(start), "Held movement cannot move or drop the player during the intro.")
	_check(is_equal_approx(app.player.camera_rig.yaw_pivot.rotation.y, yaw), "Mouse motion cannot rotate the camera during the intro.")
	_check(app.round_controller.phase == RoundController.Phase.READY, "The intro stays visible through its first 1.5 seconds.")
	Input.action_release("move_right")
	var intro_remaining: float = app.round_controller.seconds_remaining
	app.show_menu("pause")
	await _frames(120)
	_check(app.round_controller.phase == RoundController.Phase.READY and is_equal_approx(app.round_controller.seconds_remaining, intro_remaining), "Pausing the intro preserves its remaining time without revealing the board.")
	app.resume_game()
	_check(hud.intro.visible and not app.player.controls_enabled, "Resuming an unfinished intro restores ROUND and keeps movement locked.")
	await _until_phase(RoundController.Phase.MEMORIZE, 150)
	_check(not hud.intro.visible and app.round_controller.colors_visible, "The intro ends before the board is revealed for memorization.")
	_check(app.player.controls_enabled and app.player.is_physics_processing(), "Memorization unlocks player movement and physics.")
	_check(app.round_controller.seconds_remaining >= app.round_controller.memorize_seconds - 0.05, "Memorization receives its full time budget after the intro.")
	_check(not hud.target_row.visible, "Memorization does not leak the upcoming target.")
	var before_move: Vector3 = app.player.global_position
	Input.action_press("move_right")
	await _frames(12)
	Input.action_release("move_right")
	_check(app.player.global_position.x > before_move.x + 0.05, "Real movement input works after the intro unlock.")
	await _test_pause_and_settings()
	await _test_results_and_retry()
	await _test_airborne_fallback()
	await _test_tutorial()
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
	_check(app.page == "pause" and paused and not app.player.mouse_captured, "Background clicks and Retry cannot escape the pause menu.")
	_check(is_equal_approx(app.round_controller.seconds_remaining, time_before), "Menu input cannot restart a round behind the overlay.")
	app.open_settings("pause")
	await _frames(2)
	var music := app.body.find_child("music_volume", true, false) as HSlider
	var effects := app.body.find_child("effects_volume", true, false) as HSlider
	var sensitivity := app.body.find_child("sensitivity", true, false) as HSlider
	_check(music != null and effects != null and sensitivity != null, "Settings exposes music, effects, and mouse sensitivity controls.")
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
	await _until_phase(RoundController.Phase.MOVE, 500)
	var hud := app.game.get_node("HUD")
	_check(hud.target_row.visible and not hud.target_name.text.is_empty(), "MOVE shows an upper-center target name and color.")
	app.player.global_position = Vector3(30, -4, 30)
	app.player.velocity = Vector3(3, -2, -2)
	await _frames(2)
	var momentum_before_pause: Vector3 = app.player.velocity
	app.show_menu("pause")
	_check(app.player.velocity.is_equal_approx(momentum_before_pause), "Opening pause preserves the falling player's horizontal and vertical momentum.")
	var falling_position: Vector3 = app.player.global_position
	var falling_velocity: Vector3 = app.player.velocity
	time_before = app.round_controller.seconds_remaining
	await _frames(90)
	_check(app.player.global_position.is_equal_approx(falling_position) and app.player.velocity.is_equal_approx(falling_velocity), "Pausing mid-fall freezes position and vertical velocity.")
	_check(app.round_controller.result == null and is_equal_approx(app.round_controller.seconds_remaining, time_before), "A paused fall cannot trigger a result or consume answer time.")
	app.resume_game()
	await _frames(2)
	_check(app.player.global_position.y < falling_position.y, "Resuming continues the suspended fall.")
	app.retry_round()
	await _frames(2)
	_check(app.round_controller.phase == RoundController.Phase.READY and app.round_controller.level == 1, "Retry resets the current round and restores its intro.")

func _test_results_and_retry() -> void:
	await _until_phase(RoundController.Phase.MOVE, 650)
	var arena: SkyArena = app.game.get_node("Arena")
	var target := Vector2i(-1, -1)
	for row in arena.grid_size:
		for column in arena.grid_size:
			var coords := Vector2i(column, row)
			if arena.get_tile_color_id(coords) == app.round_controller.target_color_id:
				target = coords
	_check(target.x >= 0, "The generated board contains the announced target color.")
	app.player.global_position = arena.get_tile_body(target).global_position + Vector3.UP * 0.15
	app.player.velocity = Vector3.ZERO
	app.player.reset_physics_interpolation()
	await _until_phase(RoundController.Phase.RESULT, 400)
	var completed: RoundController.Result = app.round_controller.result
	_check(completed != null and completed.passed, "Standing on the correct grounded tile produces a real successful result.")
	if completed == null:
		return
	_check(app.cleared == 1 and app.streak == 1 and app.failures == 0, "A successful round updates session statistics exactly once.")
	app._record_round(completed)
	_check(app.cleared == 1 and app.streak == 1, "Duplicate delivery of the same result cannot inflate statistics.")
	_check(app.preferences.best_round == 1, "Best round records a cleared round rather than the next attempted round.")
	app.show_menu("pause")
	var success_remaining: float = app.round_controller.seconds_remaining
	await _frames(150)
	_check(app.round_controller.phase == RoundController.Phase.RESULT and app.round_controller.level == 1 and is_equal_approx(app.round_controller.seconds_remaining, success_remaining), "Pause freezes successful result feedback and automatic round advancement.")
	app.resume_game()
	await _until_phase(RoundController.Phase.READY, 200)
	_check(app.round_controller.level == 2 and app.game.get_node("HUD").round_title.text == "ROUND 02", "Success automatically starts the next numbered intro.")
	_check(not app.player.controls_enabled and not app.player.is_physics_processing(), "The following round freezes the player again.")
	await _until_phase(RoundController.Phase.MEMORIZE, 240)
	app.player.global_position = Vector3(30, app.player.respawn_height - 1.0, 30)
	await _until_phase(RoundController.Phase.RESULT, 20)
	if app.round_controller.result == null:
		return
	_check(app.round_controller.result.reason == RoundController.Result.Reason.FELL, "Falling during unlocked memorization has an explicit failure result.")
	_check(app.failures == 1 and app.streak == 0 and app.cleared == 1, "Failure records one attempt and resets the streak.")
	app.show_menu("pause")
	var retry_remaining: float = app.round_controller.get("_fall_retry_remaining")
	await _frames(120)
	_check(app.round_controller.phase == RoundController.Phase.RESULT and app.round_controller.auto_retry_pending and is_equal_approx(app.round_controller.get("_fall_retry_remaining"), retry_remaining), "Pause freezes the failed-attempt automatic retry countdown.")
	app.resume_game()
	await _until_phase(RoundController.Phase.READY, 120)
	_check(app.round_controller.level == 2 and app.round_controller.result == null, "Failure automatically retries the same level without a forced results screen.")
	app.show_menu("pause")
	_check(app.content.get_node("Subtitle").text.contains("Failed attempts  1"), "Pause exposes the session statistics without a gameplay corner panel.")
	app.show_menu("results")
	_check(not app.session_active and paused and app.page == "results", "End run presents the summary and ends stat collection.")
	var ignored := RoundController.Result.new()
	ignored.reason = RoundController.Result.Reason.CORRECT
	app._record_round(ignored)
	_check(app.cleared == 1, "Results received after ending a run cannot change its totals.")
	app.new_game()
	_check(app.cleared == 0 and app.failures == 0 and app.streak == 0 and app.round_controller.level == 1, "Play again resets the session and returns to round one.")
	_check(is_equal_approx(app.player.camera_rig.mouse_sensitivity, 0.004) and is_equal_approx(app.audio.effects_volume, 0.21), "New game preserves settings on the newly created camera and audio controller.")

func _test_airborne_fallback() -> void:
	await _until_phase(RoundController.Phase.MOVE, 650)
	app.player.set_physics_process(false)
	app.round_controller._finish_round(RoundController.Result.Reason.AIRBORNE)
	_check(app.round_controller.result.reason == RoundController.Result.Reason.AIRBORNE and app.round_controller.auto_retry_pending and is_equal_approx(app.round_controller.get("_fall_retry_remaining"), 1.75), "An injected AIRBORNE result schedules the 1.75-second fallback without a fall event.")
	await _frames(60)
	_check(app.round_controller.phase == RoundController.Phase.RESULT and app.failures == 1, "The injected failure remains visible for at least one second and records one attempt.")
	await _until_phase(RoundController.Phase.READY, 80)
	_check(app.round_controller.level == 1 and app.round_controller.result == null and app.page == "play", "The injected AIRBORNE failure automatically retries the same level even when physics cannot trigger a fall.")

func _test_tutorial() -> void:
	app.open_tutorial()
	await _frames(3)
	_check(app.in_tutorial and not app.session_active and app.round_controller == null, "Tutorial loads separately from a scored run.")
	_check(app.game.step == Tutorial.Step.WELCOME and not paused, "Tutorial begins at Welcome with active menu ownership.")
	_key(KEY_ENTER)
	await _frames(3)
	_check(app.game.step == Tutorial.Step.MOVEMENT, "Enter advances the real tutorial from Welcome.")
	app.show_menu("pause")
	app.open_settings("pause")
	app._begin_binding("move_forward")
	_key(KEY_K)
	await _frames(2)
	app._save_and_back()
	app.resume_game()
	await _frames(3)
	_check(app.game.get("_hud").get("_description").text.contains("K"), "Tutorial instructions reflect a changed movement binding.")
	app.retry_round()
	_check(app.game.step == Tutorial.Step.MOVEMENT, "Tutorial Retry restarts its current movement step.")
	app._leave_tutorial(false)
	await _frames(3)
	_check(not app.in_tutorial and app.page == "main" and paused, "Exiting tutorial returns to the main menu with gameplay paused.")
	app.open_tutorial()
	await _frames(2)
	_check(app.game.step == Tutorial.Step.WELCOME, "Reentering tutorial resets prior progress.")
	app._leave_tutorial(true)
	await _frames(2)
	_check(app.page == "play" and app.session_active and app.round_controller.level == 1, "Tutorial completion can launch a fresh normal run.")

func _until_phase(expected: int, limit: int) -> void:
	for frame in limit:
		if app.round_controller.phase == expected:
			return
		await process_frame
	_check(false, "Phase %s is reached within %d frames." % [RoundController.Phase.keys()[expected], limit])

func _frames(count: int) -> void:
	for frame in count:
		await process_frame

func _key(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	event = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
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
