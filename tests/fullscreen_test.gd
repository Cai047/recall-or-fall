extends SceneTree

const App = preload("res://scripts/app.gd")
const APP_SCENE = preload("res://scenes/app.tscn")

var app: App
var checks := 0
var failures := 0
var completed := false
var settings_path := "user://fullscreen_test_%d.cfg" % Time.get_ticks_usec()

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Fullscreen tests require a rendered window; omit --headless.")
		quit(1)
		return
	var legacy := ConfigFile.new()
	legacy.set_value("settings", "fullscreen", false)
	legacy.set_value("settings", "music_volume", 0.42)
	if legacy.save(settings_path) != OK:
		push_error("Could not create the isolated legacy settings fixture.")
		quit(1)
		return
	var windowed := await _wait_for_mode(DisplayServer.WINDOW_MODE_WINDOWED, true)
	_check(windowed, "The fixture begins in a stable real windowed mode.")
	app = APP_SCENE.instantiate()
	app.settings_path = settings_path
	app.save_enabled = false
	app.apply_display = true
	root.add_child(app)
	current_scene = app
	var started_fullscreen := await _wait_for_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_check(started_fullscreen and app.page == "main" and is_equal_approx(app.preferences.music_volume, 0.42), "Startup enters fullscreen despite a legacy windowed preference and preserves other settings.")
	_activate("Play")
	await _frames(3)
	_check(_fullscreen() and app.page == "play", "Play starts the run without leaving fullscreen.")
	_check(app.round_controller.phase == RoundController.Phase.INTRO, "Fullscreen play begins with the level introduction.")
	_key(KEY_SPACE)
	await _frames(3)
	_check(_fullscreen() and app.round_controller.phase == RoundController.Phase.READY, "Space confirms the introduction without leaving fullscreen.")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(_fullscreen() and app.page == "pause", "Escape opens the pause menu in fullscreen.")
	_activate("Resume")
	await _frames(3)
	_check(_fullscreen() and app.page == "play", "Resume keeps the game fullscreen.")
	_key(KEY_ESCAPE)
	await _frames(3)
	var free_retry := false
	for control in app.body.get_children():
		if control is Button and control.text.begins_with("Retry"):
			free_retry = true
	_check(_fullscreen() and app.page == "pause" and not free_retry, "Campaign pause keeps fullscreen without a free round retry.")
	_activate("Settings")
	await _frames(3)
	_check(_fullscreen() and app.page == "settings", "Opening settings from pause stays fullscreen.")
	var mode_toggle := false
	for control in app.body.find_children("*", "BaseButton", true, false):
		if control is Button and control.text.to_lower().contains("fullscreen"):
			mode_toggle = true
	_check(not mode_toggle, "Settings exposes no option that switches out of fullscreen.")
	var music := app.body.find_child("music_volume", true, false) as HSlider
	var effects := app.body.find_child("effects_volume", true, false) as HSlider
	var sensitivity := app.body.find_child("sensitivity", true, false) as HSlider
	if music == null or effects == null or sensitivity == null:
		_check(false, "The settings sliders are available.")
		await _finish()
		return
	music.value = 0.31
	effects.value = 0.27
	sensitivity.value = 0.004
	await _frames(3)
	_check(_fullscreen() and is_equal_approx(app.audio.effects_volume, 0.27) and is_equal_approx(app.player.camera_rig.mouse_sensitivity, 0.004), "Changing audio and sensitivity applies the values while remaining fullscreen.")
	var preset: OptionButton
	for control in app.body.get_children():
		if control is OptionButton:
			preset = control
	if preset == null:
		_check(false, "The graphics preset selector is available.")
		await _finish()
		return
	preset.select(2)
	preset.item_selected.emit(2)
	await _frames(3)
	_check(_fullscreen() and app.quality == 2, "Changing graphics quality keeps fullscreen.")
	_activate("Preview countdown")
	await _frames(3)
	_check(_fullscreen(), "The audio preview keeps fullscreen.")
	_activate("Sprint", true)
	_key(KEY_V)
	await _frames(3)
	_check(_fullscreen() and app.preferences.bindings["sprint"] == KEY_V, "Rebinding a control keeps fullscreen.")
	_activate("Restore defaults")
	await _frames(3)
	_check(_fullscreen() and app.preferences.bindings["sprint"] == KEY_SHIFT, "Restoring defaults keeps fullscreen while restoring controls.")
	_activate("Save & back")
	await _frames(3)
	_check(_fullscreen() and app.page == "pause", "Save and back returns to pause without changing window mode.")
	_activate("End run")
	await _frames(3)
	_check(_fullscreen() and app.page == "results", "Ending a run shows its summary in fullscreen.")
	_activate("Restart from Level 1")
	await _frames(3)
	_check(_fullscreen() and app.page == "play", "Restart from Level 1 starts a new run in fullscreen.")
	_key(KEY_ESCAPE)
	await _frames(3)
	_activate("End run")
	await _frames(3)
	_activate("Main menu")
	await _frames(3)
	_check(_fullscreen() and app.page == "main", "Returning to the main menu keeps fullscreen.")
	_activate("Settings")
	await _frames(3)
	_check(_fullscreen() and app.page == "settings", "Settings opened from the main menu also keeps fullscreen.")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(_fullscreen() and app.page == "main", "Escape returns from settings without changing fullscreen.")
	_activate("How to play")
	await _frames(3)
	_check(_fullscreen() and app.in_tutorial and app.page == "play", "Entering the tutorial keeps fullscreen.")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(_fullscreen() and app.page == "pause", "The tutorial pause menu keeps fullscreen.")
	_activate("Settings")
	await _frames(3)
	_check(_fullscreen() and app.page == "settings", "Tutorial settings keep fullscreen.")
	_activate("Save & back")
	await _frames(3)
	_activate("Retry step")
	await _frames(3)
	_check(_fullscreen() and app.in_tutorial and app.page == "play", "Retrying a tutorial step keeps fullscreen.")
	_key(KEY_ESCAPE)
	await _frames(3)
	_activate("Exit tutorial")
	await _frames(3)
	_check(_fullscreen() and not app.in_tutorial and app.page == "main", "Exiting the tutorial keeps the main menu fullscreen.")
	completed = true
	await _finish()

func _activate(label: String, prefix := false) -> void:
	for control in app.body.get_children():
		if control is Button and (control.text.begins_with(label) if prefix else control.text == label):
			control.grab_focus()
			control.pressed.emit()
			return
	_check(false, "Menu button '%s' is available." % label)

func _fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN

func _wait_for_mode(mode: DisplayServer.WindowMode, request_windowed := false) -> bool:
	var deadline := Time.get_ticks_msec() + 5000
	var stable_since := -1
	var next_request := 0
	while Time.get_ticks_msec() < deadline:
		var now := Time.get_ticks_msec()
		if DisplayServer.window_get_mode() == mode:
			if stable_since < 0:
				stable_since = now
			elif now - stable_since >= 250:
				return true
		else:
			stable_since = -1
			if request_windowed and now >= next_request:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				next_request = now + 500
		await process_frame
	return false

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

func _frames(count: int) -> void:
	for frame in count:
		await process_frame

func _check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func _finish() -> void:
	if not completed or checks < 24:
		_check(false, "The fullscreen suite reaches every menu path.")
	if is_instance_valid(app):
		app.preferences.restore_defaults()
		app.preferences.apply_input()
		app.queue_free()
	await process_frame
	for frame in 12:
		OS.delay_msec(12)
		await process_frame
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	print("Fullscreen: %d checks, %d failures." % [checks, failures])
	quit(0 if failures == 0 else 1)
