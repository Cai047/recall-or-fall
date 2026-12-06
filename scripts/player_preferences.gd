extends RefCounted

const SAVE_PATH := "user://player_settings.cfg"
const DEFAULT_KEYS := {
	"move_forward": KEY_W, "move_backward": KEY_S,
	"move_left": KEY_A, "move_right": KEY_D,
	"sprint": KEY_SHIFT, "reset_player": KEY_R,
}
const ARROW_KEYS := {
	"move_forward": KEY_UP, "move_backward": KEY_DOWN,
	"move_left": KEY_LEFT, "move_right": KEY_RIGHT,
}
const RESERVED_KEYS := [KEY_SPACE, KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_TAB, KEY_F1, KEY_F2, KEY_F3]

var sensitivity := 0.0025
var music_volume := 0.25
var effects_volume := 0.65
var best_round := 0
var best_streak := 0
var best_score := 0
var bindings: Dictionary = DEFAULT_KEYS.duplicate()


func load_data(path: String = SAVE_PATH) -> bool:
	restore_defaults()
	best_round = 0
	best_streak = 0
	best_score = 0
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return false
	sensitivity = _number(config.get_value("settings", "sensitivity", sensitivity), 0.0005, 0.01, sensitivity)
	music_volume = _number(config.get_value("settings", "music_volume", music_volume), 0.0, 1.0, music_volume)
	effects_volume = _number(config.get_value("settings", "effects_volume", effects_volume), 0.0, 1.0, effects_volume)
	best_round = _score(config.get_value("records", "best_round", 0))
	best_streak = _score(config.get_value("records", "best_streak", 0))
	best_score = _score(config.get_value("records", "best_score", 0))
	var saved_bindings := {}
	for action in DEFAULT_KEYS:
		saved_bindings[action] = config.get_value("controls", action, DEFAULT_KEYS[action])
	for action in DEFAULT_KEYS:
		if saved_bindings[action] is int and saved_bindings[action] == KEY_SPACE:
			for candidate in [DEFAULT_KEYS[action], KEY_J, KEY_K, KEY_L, KEY_H, KEY_G, KEY_F]:
				if not saved_bindings.values().has(candidate):
					saved_bindings[action] = candidate
					break
	if _valid_bindings(saved_bindings):
		bindings = saved_bindings
	return true


func save_data(path: String = SAVE_PATH) -> Error:
	var config := ConfigFile.new()
	config.set_value("settings", "sensitivity", _number(sensitivity, 0.0005, 0.01, 0.0025))
	config.set_value("settings", "music_volume", _number(music_volume, 0.0, 1.0, 0.25))
	config.set_value("settings", "effects_volume", _number(effects_volume, 0.0, 1.0, 0.65))
	config.set_value("records", "best_round", _score(best_round))
	config.set_value("records", "best_streak", _score(best_streak))
	config.set_value("records", "best_score", _score(best_score))
	var saved_bindings: Dictionary = bindings if _valid_bindings(bindings) else DEFAULT_KEYS
	for action in DEFAULT_KEYS:
		config.set_value("controls", action, saved_bindings[action])
	return config.save(path)


func apply_input() -> void:
	if not _valid_bindings(bindings):
		bindings = DEFAULT_KEYS.duplicate()
	for action in DEFAULT_KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		Input.action_release(action)
		InputMap.action_erase_events(action)
		var codes: Array = [bindings[action]]
		if ARROW_KEYS.has(action) and not codes.has(ARROW_KEYS[action]):
			codes.append(ARROW_KEYS[action])
		for code in codes:
			var event := InputEventKey.new()
			event.physical_keycode = code
			InputMap.action_add_event(action, event)


func set_binding(action: StringName, keycode: int) -> bool:
	var name := String(action)
	if not DEFAULT_KEYS.has(name):
		return false
	var candidate := bindings.duplicate()
	candidate[name] = keycode
	if not _valid_bindings(candidate):
		return false
	bindings = candidate
	return true


func key_label(action: StringName) -> String:
	return OS.get_keycode_string(int(bindings.get(String(action), 0)))


func restore_defaults() -> void:
	sensitivity = 0.0025
	music_volume = 0.25
	effects_volume = 0.65
	bindings = DEFAULT_KEYS.duplicate()


func record_best(round_completed: int, streak: int, score: int = 0) -> bool:
	var next_round := maxi(best_round, _score(round_completed))
	var next_streak := maxi(best_streak, _score(streak))
	var next_score := maxi(best_score, _score(score))
	var changed := next_round != best_round or next_streak != best_streak or next_score != best_score
	best_round = next_round
	best_streak = next_streak
	best_score = next_score
	return changed


func _valid_bindings(values: Dictionary) -> bool:
	var used := []
	for action in DEFAULT_KEYS:
		var key: Variant = values.get(action)
		if not key is int or key <= 0 or key > 0x00ffffff or RESERVED_KEYS.has(key) or used.has(key):
			return false
		var label := OS.get_keycode_string(key)
		if label.is_empty() or OS.find_keycode_from_string(label) != key:
			return false
		for arrow_action in ARROW_KEYS:
			if arrow_action != action and ARROW_KEYS[arrow_action] == key:
				return false
		used.append(key)
	return true


func _number(value: Variant, minimum: float, maximum: float, fallback: float) -> float:
	if not (value is int or value is float) or not is_finite(float(value)):
		return fallback
	return clampf(float(value), minimum, maximum)


func _score(value: Variant) -> int:
	return clampi(value, 0, 1000000) if value is int else 0
