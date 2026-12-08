extends SceneTree

const Preferences = preload("res://scripts/player_preferences.gd")

var checks := 0
var failures := 0
var _path := "user://preferences_test_%d.cfg" % OS.get_process_id()
var _original_events := {}
var _completed := false


func _initialize() -> void:
	for action in Preferences.DEFAULT_KEYS:
		_original_events[action] = InputMap.action_get_events(action)
	_run()
	if not _completed or checks < 64:
		failures += 1
		push_error("FAIL: Preferences test run did not complete.")
	for action in _original_events:
		InputMap.action_erase_events(action)
		for event in _original_events[action]:
			InputMap.action_add_event(action, event)
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)
	print("Preferences: %d checks, %d failures." % [checks, failures])
	quit(1 if failures else 0)


func _run() -> void:
	var preferences := Preferences.new()
	_check(not preferences.load_data(_path), "Missing save uses defaults without creating a file.")
	_check(not FileAccess.file_exists(_path), "Loading settings never creates a save.")
	_check(preferences.bindings == Preferences.DEFAULT_KEYS, "Default controls are available on first launch.")
	_check(preferences.best_score == 0, "A new profile starts with no recorded score.")
	_check(is_equal_approx(preferences.sensitivity, 0.0025), "Default mouse sensitivity is available.")
	_check(preferences.record_best(3, 2), "First completed rounds establish a best record.")
	_check(not preferences.record_best(1, 1), "Weaker results do not replace best records.")
	_check(not preferences.record_best(-10, -2), "Negative results cannot erase a record.")
	_check(preferences.record_best(2, 5) and preferences.best_round == 3, "Streak improves independently of best round.")
	_check(preferences.record_best(2, 3, 130) and preferences.best_score == 130, "The authoritative run score establishes a separate best score.")
	_check(not preferences.record_best(1, 1, 90) and preferences.best_score == 130, "Weaker scores do not replace the best score.")
	preferences.sensitivity = 0.006
	preferences.music_volume = 0.0
	preferences.effects_volume = 1.0
	_check(preferences.set_binding("move_forward", KEY_I), "A free physical key can replace forward.")
	_check(not preferences.set_binding("move_backward", KEY_I), "Duplicate primary bindings are rejected.")
	_check(not preferences.set_binding("sprint", KEY_UP), "Arrow aliases cannot be stolen by another action.")
	_check(not preferences.set_binding("unknown_action", KEY_P), "Unknown actions are rejected.")
	_check(not preferences.bindings.has("reset_player") and not preferences.set_binding("reset_player", KEY_P), "Tutorial retry is independent of rebindable controls.")
	for code in [0, -1, 999999999, KEY_R, KEY_SPACE, KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_TAB, KEY_F1, KEY_F2, KEY_F3]:
		_check(not preferences.set_binding("move_forward", code), "Invalid or reserved key %d is rejected." % code)
	_check(preferences.bindings["move_forward"] == KEY_I, "Rejected changes preserve the previous binding.")
	_check(preferences.key_label("move_forward") == "I", "Control hints reflect the rebound key.")
	var release_events := InputMap.action_get_events("release_mouse")
	preferences.apply_input()
	_check(_matches(KEY_I, "move_forward") and not _matches(KEY_W, "move_forward"), "Applying controls replaces the old primary event.")
	_check(_matches(KEY_UP, "move_forward") and _matches(KEY_DOWN, "move_backward"), "Vertical arrow alternatives remain usable.")
	_check(_matches(KEY_LEFT, "move_left") and _matches(KEY_RIGHT, "move_right"), "Horizontal arrow alternatives remain usable.")
	_check(InputMap.action_get_events("release_mouse") == release_events, "Mouse-release input is unchanged.")
	_check(preferences.set_binding("move_backward", KEY_W), "A freed key can be reassigned.")
	_check(preferences.set_binding("move_forward", KEY_S), "Actions can be swapped through an unused intermediate key.")
	_check(preferences.save_data(_path) == OK, "Configured settings save successfully.")
	var restored := Preferences.new()
	_check(restored.load_data(_path), "Saved settings load successfully.")
	_check(restored.bindings == preferences.bindings, "Swapped bindings survive an atomic load.")
	_check(is_equal_approx(restored.sensitivity, 0.006), "Mouse sensitivity persists.")
	_check(restored.music_volume == 0.0 and restored.effects_volume == 1.0, "Silent music and maximum effects persist.")
	_check(restored.best_round == 3 and restored.best_streak == 5, "Best records survive a restart.")
	_check(restored.best_score == 130, "The best score survives saving and loading.")
	restored.restore_defaults()
	_check(restored.best_round == 3 and restored.best_streak == 5, "Restoring settings preserves earned records.")
	_check(restored.best_score == 130, "Restoring settings preserves the best score.")
	_check(restored.bindings == Preferences.DEFAULT_KEYS, "Restoring defaults resets controls.")
	_check(restored.set_binding("move_forward", KEY_UP), "A movement action may select its own arrow alias.")
	restored.apply_input()
	_check(InputMap.action_get_events("move_forward").size() == 1, "A primary arrow is not registered twice.")
	_test_invalid_data(restored)


func _test_invalid_data(preferences: RefCounted) -> void:
	var config := ConfigFile.new()
	config.set_value("controls", "move_forward", KEY_I)
	config.save(_path)
	preferences.load_data(_path)
	_check(preferences.bindings["move_forward"] == KEY_I, "Older settings preserve custom movement.")
	_check(preferences.best_score == 0, "Older settings without a best score migrate to zero.")
	config.set_value("controls", "move_forward", KEY_SPACE)
	config.save(_path)
	preferences.load_data(_path)
	_check(preferences.bindings["move_forward"] == KEY_W, "An old Space binding migrates to its free default key.")
	config.set_value("controls", "move_backward", KEY_W)
	config.set_value("controls", "sprint", KEY_V)
	config.set_value("settings", "sensitivity", 0.004)
	config.set_value("records", "best_score", 240)
	config.save(_path)
	preferences.load_data(_path)
	_check(preferences.bindings["move_forward"] == KEY_J and preferences.bindings["move_backward"] == KEY_W and preferences.bindings["sprint"] == KEY_V, "Space migration selects a free key without erasing other custom controls.")
	_check(is_equal_approx(preferences.sensitivity, 0.004) and preferences.best_score == 240, "Space migration preserves sensitivity and earned records.")
	preferences.apply_input()
	_check(not _matches(KEY_SPACE, "move_forward") and _matches(KEY_J, "move_forward"), "Migrated input reserves Space without leaving it bound to movement.")
	config.set_value("controls", "move_right", KEY_R)
	config.set_value("controls", "move_left", KEY_D)
	config.set_value("controls", "reset_player", KEY_P)
	config.save(_path)
	preferences.load_data(_path)
	_check(preferences.bindings == {"move_forward": KEY_J, "move_backward": KEY_W, "move_right": KEY_K, "move_left": KEY_D, "sprint": KEY_V}, "Legacy R and Space bindings migrate to separate free keys and preserve the other controls.")
	preferences.apply_input()
	_check(not _matches(KEY_R, "move_right") and _matches(KEY_K, "move_right"), "Applying old bindings keeps R free for tutorial retry.")
	var saved_controls := ConfigFile.new()
	_check(preferences.save_data(_path) == OK and saved_controls.load(_path) == OK and not saved_controls.has_section_key("controls", "reset_player"), "Resaving migrated bindings drops the old retry action.")
	_check(preferences.load_data(_path) and preferences.best_score == 240 and is_equal_approx(preferences.sensitivity, 0.004) and preferences.bindings["move_right"] == KEY_K, "Migrated controls, sensitivity, and score survive another load.")
	config.clear()
	config.set_value("settings", "sensitivity", "fast")
	config.set_value("settings", "music_volume", -5.0)
	config.set_value("settings", "effects_volume", 9.0)
	config.set_value("settings", "fullscreen", false)
	config.set_value("records", "best_round", -10)
	config.set_value("records", "best_streak", "100")
	config.set_value("records", "best_score", "130")
	config.set_value("controls", "move_forward", KEY_ESCAPE)
	config.save(_path)
	_check(preferences.load_data(_path), "A readable save with invalid fields can be recovered.")
	_check(is_equal_approx(preferences.sensitivity, 0.0025), "Nonnumeric sensitivity falls back safely.")
	_check(preferences.music_volume == 0.0 and preferences.effects_volume == 1.0, "Volume outside its range is clamped.")
	preferences.save_data(_path)
	var migrated := ConfigFile.new()
	migrated.load(_path)
	_check(not migrated.has_section_key("settings", "fullscreen"), "Saving settings drops the obsolete windowed preference.")
	_check(preferences.best_round == 0 and preferences.best_streak == 0, "Invalid record fields use zero.")
	_check(preferences.best_score == 0, "A noninteger best score safely defaults to zero.")
	_check(preferences.bindings == Preferences.DEFAULT_KEYS, "An invalid saved binding restores a complete usable map.")
	config.clear()
	config.set_value("controls", "move_forward", KEY_S)
	config.save(_path)
	preferences.load_data(_path)
	_check(preferences.bindings == Preferences.DEFAULT_KEYS, "A saved key collision cannot leave controls unusable.")
	config.clear()
	config.set_value("controls", "move_forward", "I")
	config.save(_path)
	preferences.load_data(_path)
	_check(preferences.bindings == Preferences.DEFAULT_KEYS, "A saved noninteger key is rejected.")
	preferences.sensitivity = NAN
	preferences.music_volume = INF
	preferences.effects_volume = -INF
	_check(preferences.save_data(_path) == OK, "Nonfinite runtime settings are normalized before storage.")
	preferences.load_data(_path)
	_check(is_equal_approx(preferences.sensitivity, 0.0025), "A nonfinite sensitivity reloads with the default.")
	_check(is_equal_approx(preferences.music_volume, 0.25) and is_equal_approx(preferences.effects_volume, 0.65), "Nonfinite audio settings reload with safe defaults.")
	config.clear()
	config.set_value("settings", "sensitivity", 100.0)
	config.set_value("records", "best_round", 9223372036854775807)
	config.save(_path)
	preferences.load_data(_path)
	_check(is_equal_approx(preferences.sensitivity, 0.01), "Excessive sensitivity is limited.")
	_check(preferences.best_round == 1000000, "Oversized records are bounded.")
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string("[settings]\nsensitivity=Vector3(")
	file.close()
	print("Expected malformed-save parser diagnostic follows.")
	_check(not preferences.load_data(_path), "Malformed config is rejected without losing usable defaults.")
	_check(preferences.bindings == Preferences.DEFAULT_KEYS and preferences.best_round == 0, "Malformed save leaves deterministic defaults.")
	_check(preferences.save_data(_path + "/missing/settings.cfg") != OK, "Save failures are returned to the caller.")
	_completed = true


func _matches(code: int, action: StringName) -> bool:
	var event := InputEventKey.new()
	event.physical_keycode = code
	return InputMap.event_is_action(event, action)


func _check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("PASS: " + message)
	else:
		failures += 1
		push_error("FAIL: " + message)
