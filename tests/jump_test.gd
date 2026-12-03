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
	app.settings_path = "user://jump_test_missing_%d.cfg" % Time.get_ticks_usec()
	app.save_enabled = false
	app.apply_display = false
	root.add_child(app)
	current_scene = app
	await _frames(3)
	_check(_action_has_key("jump", KEY_SPACE), "Space is the default jump binding.")
	_check(app.preferences.bindings.get("jump") == KEY_SPACE, "Jump is included in the saved control model.")
	app.new_game()
	await _frames(2)
	var intro_position: Vector3 = app.player.global_position
	_press(KEY_SPACE)
	await _frames(20)
	_check(app.round_controller.phase == RoundController.Phase.READY and app.player.global_position.is_equal_approx(intro_position), "Space cannot move the player during ROUND introduction.")
	app.round_controller._process(app.round_controller.ready_seconds)
	app.round_controller.set_process(false)
	await _frames(30)
	_check(app.player.is_on_floor() and app.player.velocity.y <= 0.01, "Holding Space through the intro does not queue a jump at unlock.")
	_release(KEY_SPACE)
	await _frames(2)
	await _test_grounded_jump()
	await _test_input_locks()
	await _test_paused_jump()
	await _test_rebinding()
	await _test_reset()
	completed = true
	await _finish()

func _test_grounded_jump() -> void:
	var ground_y: float = app.player.global_position.y
	_press(KEY_SPACE)
	await _frames(2)
	_check(not app.player.is_on_floor() and app.player.velocity.y > 0.0, "A grounded Space press starts an upward jump.")
	_check(app.player.global_position.y > ground_y + 0.05, "Jump input changes the real character position.")
	var peak: float = app.player.global_position.y
	for frame in 70:
		await process_frame
		peak = maxf(peak, app.player.global_position.y)
	_check(peak - ground_y > 0.7 and peak - ground_y < 1.5, "The jump reaches a controlled height near one meter.")
	_check(app.player.is_on_floor() and absf(app.player.global_position.y - ground_y) < 0.03, "Gravity returns the character to the same tile.")
	await _frames(30)
	_check(app.player.is_on_floor() and absf(app.player.global_position.y - ground_y) < 0.03, "Holding Space after landing does not repeatedly jump.")
	_release(KEY_SPACE)
	await _frames(2)
	_press(KEY_SPACE)
	await _frames(5)
	_release(KEY_SPACE)
	var airborne_velocity: float = app.player.velocity.y
	_press(KEY_SPACE)
	await _frames(2)
	_check(app.player.velocity.y < airborne_velocity, "A second airborne press cannot reset the upward velocity.")
	_release(KEY_SPACE)
	await _frames(60)
	_check(app.player.is_on_floor(), "An ignored airborne press does not queue a jump on landing.")

func _test_input_locks() -> void:
	app.player.controls_enabled = false
	_press(KEY_SPACE)
	await _frames(4)
	_check(app.player.is_on_floor() and app.player.velocity.y <= 0.01, "Disabled gameplay controls reject jump input.")
	_release(KEY_SPACE)
	app.player.controls_enabled = true
	app.show_menu("pause")
	await _frames(3)
	var position_before: Vector3 = app.player.global_position
	var focus := root.gui_get_focus_owner()
	_check(focus is Button and focus.text == "Resume", "Pause has keyboard focus on Resume.")
	_press(KEY_SPACE)
	_release(KEY_SPACE)
	await _frames(4)
	_check(app.page == "play" and not paused, "Space can activate the focused Resume menu button.")
	_check(app.player.is_on_floor() and app.player.global_position.is_equal_approx(position_before), "Using Space on Resume does not leak a gameplay jump.")
	app.round_controller.set_process(false)

func _test_paused_jump() -> void:
	_press(KEY_SPACE)
	await _frames(5)
	_release(KEY_SPACE)
	_check(not app.player.is_on_floor() and app.player.velocity.y > 0.0, "A fresh grounded press can jump again after landing.")
	app.player.velocity.x = 1.2
	var jump_position: Vector3 = app.player.global_position
	var jump_velocity: Vector3 = app.player.velocity
	app.show_menu("pause")
	await _frames(3)
	var focus := root.gui_get_focus_owner()
	if focus != null:
		focus.release_focus()
	_press(KEY_SPACE)
	await _frames(60)
	_check(paused and app.player.global_position.is_equal_approx(jump_position), "Pause freezes the character midway through a jump.")
	_check(app.player.velocity.is_equal_approx(jump_velocity), "Pause preserves the full jump momentum.")
	app.resume_game()
	app.round_controller.set_process(false)
	await _frames(2)
	_check(app.player.global_position.y > jump_position.y and app.player.velocity.y < jump_velocity.y, "Resume continues the suspended ascent without a fresh impulse.")
	await _frames(70)
	_check(app.player.is_on_floor(), "Space pressed while paused cannot trigger a deferred jump on landing.")
	_release(KEY_SPACE)

func _test_rebinding() -> void:
	app.show_menu("pause")
	app.open_settings("pause")
	await _frames(3)
	var jump_button := false
	for child in app.body.get_children():
		if child is Button and child.text.begins_with("Jump"):
			jump_button = true
	_check(jump_button, "Settings exposes a Jump control binding.")
	app._begin_binding("jump")
	_press(KEY_J)
	_release(KEY_J)
	await _frames(2)
	_check(app.preferences.bindings.get("jump") == KEY_J and _action_has_key("jump", KEY_J), "Rebinding Jump applies the new physical key.")
	_check(not _action_has_key("jump", KEY_SPACE), "Rebinding removes Space from the gameplay Jump action.")
	app._save_and_back()
	app.resume_game()
	app.round_controller.set_process(false)
	await _frames(2)
	_press(KEY_SPACE)
	_release(KEY_SPACE)
	await _frames(4)
	_check(app.player.is_on_floor(), "The old Space binding no longer jumps during play.")
	_press(KEY_J)
	await _frames(2)
	_release(KEY_J)
	_check(not app.player.is_on_floor() and app.player.velocity.y > 0.0, "The rebound key starts a real grounded jump.")
	await _frames(70)

func _test_reset() -> void:
	_press(KEY_J)
	Input.flush_buffered_events()
	_check(app.player.get("_jump_requested") == true, "The reset fixture delivers a grounded jump request before respawn.")
	app.player.reset_to_spawn()
	_release(KEY_J)
	var reset_peak: float = app.player.global_position.y
	for frame in 20:
		await process_frame
		reset_peak = maxf(reset_peak, app.player.global_position.y)
	_check(reset_peak <= app.player.spawn_point.y + 0.01 and app.player.is_on_floor(), "Respawn clears a jump queued before its next physics frame.")
	app.preferences.restore_defaults()
	app.apply_preferences()
	_check(_action_has_key("jump", KEY_SPACE) and not _action_has_key("jump", KEY_J), "Restore defaults returns Jump to Space.")

func _frames(count: int) -> void:
	for frame in count:
		await process_frame

func _press(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)

func _release(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	Input.parse_input_event(event)

func _action_has_key(action: String, code: int) -> bool:
	if not InputMap.has_action(action):
		return false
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
	_release(KEY_SPACE)
	_release(KEY_J)
	if not completed or checks < 28:
		_check(false, "The complete jump suite reaches every required check.")
	app.preferences.restore_defaults()
	app.preferences.apply_input()
	app.queue_free()
	await process_frame
	for frame in 12:
		OS.delay_msec(12)
		await process_frame
	print("Jump: %d checks, %d failures." % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
