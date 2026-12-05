extends SceneTree
## Run with --headless --fixed-fps 60 --script res://tests/campaign_test.gd.

const NO_CELL := Vector2i(-1, -1)
const POINTS := [30, 30, 40]

var controller: RoundController
var wait_overlay: CenterContainer
var wait_countdown: Label
var target_row: HBoxContainer
var arena: SkyArena
var player: RecallPlayer
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(301)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	controller = game.get_node("RoundController")
	controller.replay_layout_seed = 317
	arena = game.get_node("Arena")
	player = game.get_node("Player")
	root.add_child(game)
	current_scene = game
	wait_overlay = game.get_node("HUD").get("_wait_overlay")
	wait_countdown = game.get_node("HUD").get("_wait_countdown")
	target_row = game.get_node("HUD").get("_target_row")
	controller.set_process(false)
	_check(controller.lives == 3 and controller.score == 0, "a new run starts with three lives and zero points")
	var expected_score := 0
	for level in range(1, 7):
		for round_number in range(1, 4):
			var mode := controller.mode_level
			_check(mode == level, "mode for level %d" % level)
			_check(controller.level == level and controller.round_in_level == round_number,
				"level %d, round %d" % [level, round_number])
			_enter_move(mode)
			await _stand_on(_find_tile(controller.target_color_id, true))
			controller._process(controller.move_seconds)
			expected_score += POINTS[round_number - 1]
			_check(controller.result != null and controller.result.passed and controller.score == expected_score,
				"a win brings the total to %d" % expected_score)
			controller._process(0.05)
			_check(controller.score == expected_score, "the result can be displayed repeatedly without scoring again")
			controller._process(controller.seconds_remaining)
	_check(controller.score == 600, "all six levels award one hundred points each")
	_check(controller.level == 6 and controller.round_in_level == 1 and controller.phase == RoundController.Phase.READY,
		"clearing the last round returns to the final level for practice")
	for remaining_lives in [2, 1, 0]:
		_enter_move(6)
		await _stand_on(_find_tile(controller.target_color_id, false))
		controller._process(controller.move_seconds)
		await _wait_for_fall_and_retry()
		_check(controller.lives == remaining_lives and controller.score == 600, "failure spends one life and preserves the score")
	_check(controller.phase == RoundController.Phase.GAME_OVER, "third failure ends the run")
	controller._process(10.0)
	_check(controller.phase == RoundController.Phase.GAME_OVER, "the final score stays on screen")
	var replay_key := InputEventKey.new()
	replay_key.physical_keycode = KEY_R
	replay_key.pressed = true
	root.push_input(replay_key)
	_check(controller.phase == RoundController.Phase.READY and controller.level == 1 and controller.round_in_level == 1
		and controller.lives == 3 and controller.score == 0, "replay starts a fresh campaign")
	# A miss in the new mode must give the player another full memory and wait period.
	controller.level = 5
	controller.mode_level = 5
	controller._configure_level()
	controller.start_round()
	_enter_move(5)
	await _stand_on(_find_tile(controller.target_color_id, false))
	controller._process(controller.move_seconds)
	await _wait_for_fall_and_retry()
	_check(controller.phase == RoundController.Phase.READY and controller.level == 5 and controller.round_in_level == 1
		and controller.lives == 2 and controller.score == 0, "a missed delayed target retries the same round")
	controller._process(controller.ready_seconds)
	controller._process(controller.memorize_seconds)
	_check_wait(3)
	controller._process(0.5)
	player.set_mouse_captured(false)
	for frame in 5:
		await process_frame
	_check(not controller.is_processing() and controller.seconds_remaining == 2.5, "releasing the mouse pauses WAIT")
	player.set_mouse_captured(true)
	_check(controller.is_processing() and not player.controls_enabled, "resuming WAIT keeps the player still")
	controller.set_process(false)
	controller._process(controller.seconds_remaining)
	_check(controller.phase == RoundController.Phase.MOVE and controller.seconds_remaining == 3.0
		and player.controls_enabled, "resuming a retry gives a fresh three seconds to move")
	game.queue_free()
	await process_frame
	for frame in 12:
		OS.delay_msec(12)
		await process_frame
	print("Campaign: %d checks, %d failures." % [checks, failures])
	quit(1 if failures else 0)


func _enter_move(mode: int) -> void:
	_check(player.sprint_unlocked == (controller.level >= 3), "sprint unlocks at level three on the four-by-four board")
	var timers := Vector2(3, 3)
	if mode == 1:
		timers = Vector2(5, 5)
	elif mode == 2:
		timers = Vector2(2, 3)
	_check(arena.grid_size == (3 if mode == 1 else 4)
		and arena.get_active_color_ids().size() == (3 if mode <= 2 else 4), "board size and number of colors")
	_check(controller.movement_allowed and player.controls_enabled, "the player can move during get-ready")
	_check(_surface_color(Vector2i.ZERO).is_equal_approx(arena.HIDDEN_COLOR), "get-ready time does not extend the memory clock")
	_check_target_hidden()
	_check(controller.seconds_remaining == 2.0, "campaign rounds start with two seconds of Get Ready")
	controller._process(controller.seconds_remaining)
	_check(controller.phase == RoundController.Phase.MEMORIZE and controller.seconds_remaining == timers.x
		and controller.movement_allowed == (mode != 4) and player.controls_enabled == (mode != 4),
		"only level four locks movement during memory")
	if mode == 6:
		var warm_names := {}
		for id in arena.get_active_color_ids():
			var color := controller.get_target_color(id)
			warm_names[controller.get_target_name(id)] = true
			_check(color.r > color.b and color.r >= color.g, "warm target swatch")
			_check(color.is_equal_approx(_surface_color(_find_tile(id, true))), "the visible tile matches its target swatch")
		_check(warm_names.size() == 4, "four named warm colors")
	_check_target_hidden()
	controller._process(timers.x)
	if mode == 5:
		for displayed in [3, 2, 1]:
			_check_wait(displayed)
			if displayed > 1:
				controller._process(1.0)
		controller._process(0.99)
		_check_wait(1)
		controller._process(controller.seconds_remaining)
	else:
		_check(controller.phase == RoundController.Phase.HIDE, "a hidden-board frame precedes the target prompt")
		_check_target_hidden()
		controller._process(0.0)
	_check(controller.phase == RoundController.Phase.MOVE and controller.seconds_remaining == timers.y
		and controller.movement_allowed and player.controls_enabled, "movement starts with the configured time")
	if mode == 5:
		_check(not wait_overlay.is_visible_in_tree() and target_row.is_visible_in_tree() and controller.target_color_id >= 0,
			"the single target replaces the countdown when WAIT expires")
	_check(_surface_color(Vector2i.ZERO).is_equal_approx(arena.HIDDEN_COLOR), "movement starts on a gray board")


func _check_wait(displayed: int) -> void:
	_check(wait_overlay.is_visible_in_tree() and wait_countdown.text.split(" ", false) == PackedStringArray(["WAIT", str(displayed)]),
		"the center overlay shows WAIT and the current second")
	_check(controller.phase == RoundController.Phase.WAIT and ceili(controller.seconds_remaining) == displayed
		and not controller.movement_allowed and not player.controls_enabled and _full_gray_board(),
		"WAIT keeps the entire board gray and solid and the player still at %d" % displayed)
	_check_target_hidden()


func _check_target_hidden() -> void:
	_check(controller.target_color_id == -1 and not target_row.is_visible_in_tree(), "no target is revealed early")


func _full_gray_board() -> bool:
	for row in arena.grid_size:
		for col in arena.grid_size:
			var cell := Vector2i(col, row)
			var tile := arena.get_tile_body(cell)
			if tile.collision_layer != 1 or not tile.is_visible_in_tree() or not _surface_color(cell).is_equal_approx(arena.HIDDEN_COLOR):
				return false
	return true


func _find_tile(target: int, matching: bool) -> Vector2i:
	for row in arena.grid_size:
		for column in arena.grid_size:
			var cell := Vector2i(column, row)
			if (arena.get_tile_color_id(cell) == target) == matching:
				return cell
	return NO_CELL


func _surface_color(cell: Vector2i) -> Color:
	var top := arena.get_tile_body(cell).get_node("Top") as MeshInstance3D
	return (top.material_override as StandardMaterial3D).albedo_color


func _stand_on(cell: Vector2i) -> void:
	player.global_position = arena.get_tile_body(cell).global_position + Vector3.UP * 0.08
	player.velocity = Vector3.ZERO
	for frame in 10:
		await physics_frame


func _wait_for_fall_and_retry() -> void:
	# Leave the game in control of gravity, the player fell signal, and the retry transition.
	for frame in 220:
		if controller.phase in [RoundController.Phase.READY, RoundController.Phase.GAME_OVER]:
			return
		await physics_frame
		controller._process(1.0 / 60.0)
	_check(false, "the failed tile dropped the player and reached retry or game over")


func _check(ok: bool, description: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)
	return ok
