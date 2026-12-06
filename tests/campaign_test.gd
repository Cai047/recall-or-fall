extends SceneTree
## Run with --headless --fixed-fps 60 --script res://tests/campaign_test.gd.

const NO_CELL := Vector2i(-1, -1)
const DIRECTIONS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const POINTS := [30, 30, 40]

var controller: RoundController
var stats: Label
var ready_overlay: CenterContainer
var ready_heading: Label
var ready_mode: Label
var ready_rule: Label
var wait_overlay: CenterContainer
var wait_countdown: Label
var target_row: HBoxContainer
var sequence_row: HBoxContainer
var arena: SkyArena
var player: RecallPlayer
var audio: Node
var checks := 0
var failures := 0
var step_cues := 0
var finishes := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(301)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	controller = game.get_node("RoundController")
	controller.replay_layout_seed = 317
	arena = game.get_node("Arena")
	player = game.get_node("Player")
	audio = game.get_node("RoundAudio")
	root.add_child(game)
	current_scene = game
	stats = game.get_node("HUD").get("_stats")
	ready_overlay = game.get_node("HUD").get("_ready_overlay")
	ready_heading = game.get_node("HUD").get("_ready_heading")
	ready_mode = game.get_node("HUD").get("_ready_mode")
	ready_rule = game.get_node("HUD").get("_ready_rule")
	wait_overlay = game.get_node("HUD").get("_wait_overlay")
	wait_countdown = game.get_node("HUD").get("_wait_countdown")
	target_row = game.get_node("HUD").get("_target_row")
	sequence_row = game.get_node("HUD").get("_sequence_row")
	controller.set_process(false)
	controller.sequence_step_completed.connect(func() -> void: step_cues += 1)
	controller.round_finished.connect(func(_result: RoundController.Result) -> void: finishes += 1)
	_check(controller.lives == 3 and controller.score == 0, "a new run starts with three lives and zero points")
	var expected_score := 0
	for level in range(1, 10):
		for round_number in range(1, 4):
			var mode := controller.mode_level
			_check(mode == level if level <= 8 else mode in range(4, 9), "mode for level %d" % level)
			_check(controller.level == level and controller.round_in_level == round_number,
				"level %d, round %d" % [level, round_number])
			if level == 3 and round_number == 1:
				await _play_sprint_tutorial()
			else:
				_enter_move(mode)
				if level == 7 and round_number in [1, 3]:
					# Miss target two in both the two-step round and the three-step round.
					await _play_sequence(1)
					await _wait_for_fall_and_retry()
					_check(controller.lives == (2 if round_number == 1 else 1) and controller.score == expected_score,
						"one life spent and no partial score for an incorrect sequence")
					_check(controller.level == level and controller.round_in_level == round_number, "a loss retries the same round")
					_enter_move(mode)
				if mode == 7:
					await _play_sequence()
				else:
					await _stand_on(_find_tile(controller.target_color_id, true))
					controller._process(controller.move_seconds)
			expected_score += POINTS[round_number - 1]
			_check(controller.result != null and controller.result.passed and controller.score == expected_score,
				"a win brings the total to %d" % expected_score)
			controller._process(0.05)
			_check(controller.score == expected_score, "the result can be displayed repeatedly without scoring again")
			controller._process(controller.seconds_remaining)
	_check(controller.endless_round == 4 and controller.score == 900, "three endless wins earn 100 points and advance to round four")
	_enter_move(controller.mode_level)
	if controller.mode_level == 7:
		await _play_sequence(1)
	else:
		await _stand_on(_find_tile(controller.target_color_id, false))
		controller._process(controller.move_seconds)
	await _wait_for_fall_and_retry()
	_check(controller.phase == RoundController.Phase.GAME_OVER and controller.score == 900 and controller.lives == 0,
		"third failure ends the run and preserves its score")
	controller._process(10.0)
	_check(controller.phase == RoundController.Phase.GAME_OVER, "the final score stays on screen")
	var replay_key := InputEventKey.new()
	replay_key.physical_keycode = KEY_R
	replay_key.pressed = true
	root.push_input(replay_key)
	_check(controller.phase == RoundController.Phase.INTRO and controller.level == 1 and controller.round_in_level == 1
		and controller.lives == 3 and controller.score == 0, "replay starts a fresh campaign with its introduction")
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
	# Isolate each wrong step so early game-over cannot mask later branches.
	controller.level = 7
	controller.mode_level = 7
	controller._configure_level()
	for round_number in range(1, 4):
		controller.round_in_level = round_number
		var count := 3 if round_number == 3 else 2
		for wrong_index in count:
			controller.lives = 3
			controller.start_round()
			_enter_move(7, false)
			await _play_sequence(wrong_index)
	await _check_failure_fallback()
	await _check_ring_failure()
	await _check_endless_draws()
	controller.ready_seconds = 1.5
	controller.start_round()
	_check(controller.seconds_remaining == 3.5, "endless adds two seconds to the configured ready time")
	game.queue_free()
	await process_frame
	for frame in 12:
		OS.delay_msec(12)
		await process_frame
	print("Campaign: %d checks, %d failures." % [checks, failures])
	quit(1 if failures else 0)


func _check_ring_failure() -> void:
	controller.level = 8
	controller.mode_level = 8
	controller.round_in_level = 2
	controller.lives = 3
	controller.score = 100
	controller._configure_level()
	controller.start_round()
	await _stand_on(Vector2i(2, 4))
	player.global_position = arena.to_global(Vector3(0.0, 0.25, 0.0))
	player.velocity = Vector3.ZERO
	for frame in 180:
		await physics_frame
		controller._process(1.0 / 60.0)
		if controller.result != null:
			break
	_check(controller.result != null and controller.result.reason == RoundController.Result.Reason.FELL,
		"the center hole produces the real player fall signal")
	await _wait_for_fall_and_retry()
	_check(controller.phase == RoundController.Phase.READY and controller.lives == 2 and controller.score == 100,
		"falling through the ring center costs one life and retries automatically")
	_check(controller.level == 8 and controller.round_in_level == 2 and controller.ring_only
		and arena.get_tile_at_position(player.global_position) == Vector2i(2, 4),
		"a ring retry keeps its level, round and safe perimeter spawn")


func _check_failure_fallback() -> void:
	controller.level = 1
	controller.mode_level = 1
	controller.round_in_level = 1
	controller._configure_level()
	controller.lives = 2
	controller.score = 90
	controller.start_round()
	controller.confirm_level_intro()
	controller._finish_round(RoundController.Result.Reason.AIRBORNE)
	controller._process(RoundController.FAILURE_FALL_TIMEOUT - 0.01)
	_check(controller.phase == RoundController.Phase.RESULT and controller.lives == 1,
		"a failed result leaves time for the fall feedback and deducts only one life")
	controller._process(0.02)
	_check(controller.auto_retry_pending and not player.is_physics_processing(),
		"a missing fall event still reaches the ordinary retry countdown")
	controller._process(controller.fall_retry_seconds)
	_check(controller.phase == RoundController.Phase.READY and controller.lives == 1 and controller.score == 90,
		"fallback retries the same round without changing the score")
	controller._finish_round(RoundController.Result.Reason.AIRBORNE)
	controller._process(RoundController.FAILURE_FALL_TIMEOUT)
	_check(controller.phase == RoundController.Phase.GAME_OVER and controller.lives == 0 and controller.score == 90,
		"a missing final fall event still opens game over after feedback")
	controller.restart_round()
	controller.next_round()
	_check(controller.level == 1 and controller.round_in_level == 1 and controller.score == 0,
		"normal runs cannot skip levels through the debug shortcut")


func _check_endless_draws() -> void:
	seed(1924)
	controller.level = 8
	controller.round_in_level = 3
	var seen_modes_by_position := {}
	var seen_lengths_by_position := {}
	var changes_by_position := {}
	var retried_lengths := {}
	var previous_mode := -1
	var repeated := false
	for number in range(1, 181):
		# Fast-forward completed rounds through the actual progression and rule draw.
		controller.result = RoundController.Result.new()
		controller.result.reason = RoundController.Result.Reason.CORRECT
		controller.restart_round()
		var position := (number - 1) % 3 + 1
		var mode := controller.mode_level
		_check(controller.endless_round == number and controller.round_in_level == position
			and mode in range(4, 9), "endless advances one round and draws from levels four through eight")
		_check(stats.text == "Endless · Round %d" % number and not stats.text.contains("/3"),
			"the HUD counts endless rounds continuously")
		if previous_mode == mode:
			repeated = true
		elif previous_mode >= 0:
			changes_by_position[position] = true
		previous_mode = mode
		var mode_key := Vector2i(position, mode)
		var first_mode := not seen_modes_by_position.has(mode_key)
		seen_modes_by_position[mode_key] = true
		if mode == 7:
			var count := controller.sequence_length
			var length_key := Vector2i(position, count)
			if not seen_lengths_by_position.has(length_key):
				_check(count in [2, 3], "endless sequence draws two or three targets")
				_enter_move(mode, false)
				seen_lengths_by_position[length_key] = true
				if not retried_lengths.has(count):
					controller.lives = 2
					var score_before := controller.score
					await _play_sequence(0)
					await _wait_for_fall_and_retry()
					_check(controller.endless_round == number and controller.mode_level == mode
						and controller.sequence_length == count and controller.lives == 1 and controller.score == score_before,
						"endless retries preserve the round, mode, sequence length and score")
					_enter_move(mode, false)
					retried_lengths[count] = true
		elif first_mode:
			_check_ready_prompt()
		if seen_modes_by_position.size() == 15 and seen_lengths_by_position.size() == 6 and changes_by_position.size() == 3 and repeated:
			break
	_check(seen_modes_by_position.size() == 15 and changes_by_position.size() == 3 and repeated,
		"every round position can draw any mode, switch modes, or repeat a mode")
	_check(seen_lengths_by_position.size() == 6 and retried_lengths.size() == 2,
		"two- and three-target routes both appear at every scoring position")


func _check_ready_prompt() -> void:
	var mode_names := {4: "Frozen Memory", 5: "Delayed Recall", 6: "Close Shades", 7: "Color Sequence", 8: "Ring Board"}
	_check(ready_overlay.is_visible_in_tree() and ready_heading.is_visible_in_tree()
		and not ready_heading.text.is_empty(), "endless introduces the selected rule during Get Ready")
	_check(ready_mode.is_visible_in_tree() and ready_mode.text == mode_names.get(controller.mode_level, "")
		and ready_rule.is_visible_in_tree() and not ready_rule.text.is_empty(), "Get Ready names the active mode and explains its rule")
	if controller.mode_level == 7:
		_check(ready_rule.text == "Find 2 or 3 colors in order.", "endless introduces the sequence rule without giving away its length")
	_check_sequence_hidden()


func _play_sprint_tutorial() -> void:
	var initial_lives := controller.lives
	var initial_score := controller.score
	for use_sprint: bool in [false, true]:
		if not _check(controller.sprint_tutorial and controller.phase == RoundController.Phase.MOVE
				and controller.level == 3 and controller.round_in_level == 1 and arena.grid_size == 5,
				"the sprint lesson starts and retries on a five-by-five board in level three, round one"):
			return
		var spawn_cell := Vector2i(2, 4)
		var far_color := arena.get_tile_color_id(Vector2i.ZERO)
		var correct_board := arena.get_active_color_ids().size() >= 3
		for row in arena.grid_size:
			for column in arena.grid_size:
				var cell := Vector2i(column, row)
				var color_id := arena.get_tile_color_id(cell)
				correct_board = correct_board and ((color_id == far_color) == (row == 0)) and (
					_surface_color(cell).is_equal_approx(arena.get_color(color_id)))
		_check(correct_board, "only the far row has the target color and the mixed board is visible")
		_check(player.sprint_unlocked and controller.movement_allowed and player.controls_enabled and player.is_physics_processing()
			and arena.get_tile_at_position(player.global_position) == spawn_cell, "the player starts ready to move at the opposite edge with sprint unlocked")
		for frame in 20:
			await physics_frame
		_check(controller.phase == RoundController.Phase.MOVE and controller.target_color_id == far_color
			and controller.colors_visible and player.controls_enabled, "the visible far row is the target immediately on entry")
		var time_limit := controller.seconds_remaining
		controller._process(5.0)
		_check(controller.seconds_remaining == time_limit and controller.move_elapsed == 0.0,
			"the lesson clock waits until the player starts moving")

		Input.action_press("move_forward")
		if use_sprint:
			Input.action_press("sprint")
		for frame in 240:
			await physics_frame
			controller._process(1.0 / 60.0)
			if controller.phase != RoundController.Phase.MOVE:
				break
		Input.action_release("move_forward")
		Input.action_release("sprint")
		if not _check(controller.result != null, "the lesson resolves after physically crossing toward the target"):
			return
		if use_sprint:
			_check(controller.result.passed and controller.result.selected_tile.y == 0,
				"holding Shift reaches the target before the deadline")
		else:
			_check(controller.result.reason == RoundController.Result.Reason.WRONG_COLOR
				and controller.result.selected_tile.y > 0 and controller.lives == initial_lives - 1
				and controller.score == initial_score, "running without Shift falls short, costs one life and gives no points")
			await _wait_for_fall_and_retry()
			# The later sequence and game-over checks exercise all three campaign lives.
			controller.lives = initial_lives


func _enter_move(mode: int, try_new_start := true) -> void:
	controller.confirm_level_intro()
	_check(not controller.sprint_tutorial and player.sprint_unlocked == (controller.level >= 3),
		"regular rounds keep sprint unlocked from level three onward")
	var timers := Vector2(3, 3)
	if mode == 1:
		timers = Vector2(5, 5)
	elif mode == 2:
		timers = Vector2(2, 3)
	elif mode == 7:
		timers = Vector2(4, 3)
	_check(arena.grid_size == (5 if controller.ring_only else (3 if mode == 1 else 4))
		and arena.get_active_color_ids().size() == (3 if mode <= 2 else 4), "board size and number of colors")
	_check(controller.movement_allowed and player.controls_enabled, "the player can move during get-ready")
	if controller.ring_only:
		_check(arena.get_node("ColorTiles").get_child_count() == 16 and arena.get_tile_body(Vector2i(2, 2)) == null
			and arena.get_tile_at_position(arena.to_global(Vector3.ZERO)) == NO_CELL, "the ring has sixteen solid perimeter tiles and an empty three-by-three center")
		_check(arena.get_tile_at_position(player.global_position) == Vector2i(2, 4), "ring rounds spawn safely on the near edge")
	_check(_surface_color(Vector2i.ZERO).is_equal_approx(arena.HIDDEN_COLOR), "get-ready time does not extend the memory clock")
	_check_sequence_hidden()
	if controller.level > RoundController.LAST_LEVEL:
		_check(controller.seconds_remaining == 4.0, "endless rounds start with four seconds to read the rule")
		_check_ready_prompt()
		controller._process(3.9)
		_check(controller.phase == RoundController.Phase.READY and is_equal_approx(controller.seconds_remaining, 0.1),
			"endless still shows Get Ready after 3.9 seconds")
		_check_ready_prompt()
	else:
		_check(controller.seconds_remaining == 2.0, "campaign rounds start with two seconds of Get Ready")
	controller._process(controller.seconds_remaining)
	_check(not ready_overlay.is_visible_in_tree(), "the mode introduction clears when memory begins")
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
	var expected_after_move := PackedInt32Array()
	if mode == 7 and try_new_start and controller.round_in_level == 2:
		var start := arena.get_tile_at_position(player.global_position)
		# Move to a tile with a different route so a cached spawn route cannot pass.
		for cell: Vector2i in controller._routes_by_start:
			if controller._routes_by_start[cell] != controller._routes_by_start[start]:
				player.global_position = arena.get_tile_body(cell).global_position + Vector3.UP * 0.03
				expected_after_move = controller._routes_by_start[cell]
				break
		_check(not expected_after_move.is_empty(), "fixture moved to a new route during memory")
	_check_sequence_hidden()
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
		_check_sequence_hidden()
		controller._process(0.0)
	_check(controller.phase == RoundController.Phase.MOVE and controller.seconds_remaining == timers.y
		and controller.movement_allowed and player.controls_enabled, "movement starts with the configured time")
	if mode == 5:
		_check(not wait_overlay.is_visible_in_tree() and target_row.is_visible_in_tree() and controller.target_color_id >= 0,
			"the single target replaces the countdown when WAIT expires")
	_check(_surface_color(Vector2i.ZERO).is_equal_approx(arena.HIDDEN_COLOR), "movement starts on a gray board")
	if not expected_after_move.is_empty():
		_check(controller.target_sequence == expected_after_move, "the sequence starts where memory ended")
	if mode == 7:
		var count := controller.sequence_length
		if controller.level <= RoundController.LAST_LEVEL:
			_check(count == (3 if controller.round_in_level == 3 else 2), "campaign sequence lengths are two, two, three")
		_check(sequence_row.is_visible_in_tree() and controller.target_sequence.size() == count,
			"the ordered prompt appears on the gray board at MOVE")
		for index in sequence_row.get_child_count():
			var step := sequence_row.get_child(index) as HBoxContainer
			_check(step.is_visible_in_tree() == (index < count), "only this round's steps are shown")
			if index < controller.target_sequence.size():
				var label := step.get_child(1) as Label
				var expected_name := controller.get_target_name(controller.target_sequence[index])
				_check(label.text.ends_with(expected_name) and not label.text.begins_with("✓"), "fresh ordered color label")


func _check_wait(displayed: int) -> void:
	_check(wait_overlay.is_visible_in_tree() and wait_countdown.text.split(" ", false) == PackedStringArray(["WAIT", str(displayed)]),
		"the center overlay shows WAIT and the current second")
	_check(controller.phase == RoundController.Phase.WAIT and ceili(controller.seconds_remaining) == displayed
		and not controller.movement_allowed and not player.controls_enabled and _full_gray_board(),
		"WAIT keeps the entire board gray and solid and the player still at %d" % displayed)
	_check_sequence_hidden()


func _check_sequence_hidden() -> void:
	_check(controller.target_sequence.is_empty() and controller.target_color_id == -1
		and not target_row.is_visible_in_tree() and not sequence_row.is_visible_in_tree(),
		"no current or previous target is revealed early")


func _play_sequence(wrong_index: int = -1) -> void:
	var count := controller.sequence_length
	if not _check(controller.target_sequence.size() == count and controller.completed_steps == 0, "sequence length and fresh checkmarks"):
		return
	var initial_cues := step_cues
	var initial_finishes := finishes
	var cell := arena.get_tile_at_position(player.global_position)
	controller._process(0.05)
	_check(controller.completed_steps == 0 and controller.result == null, "spawn does not submit a tile")
	for index in count:
		var target := controller.target_sequence[index]
		var next := NO_CELL
		for direction: Vector2i in DIRECTIONS:
			var candidate := cell + direction
			if arena.get_tile_color_id(candidate) == target:
				next = candidate
				break
		if not _check(next != NO_CELL, "the next target is reachable by a single step"):
			return
		var wrong := _find_tile(target, false)
		# A miss visits the right tile first; a win visits a wrong one first.
		# Both placements run physics so an entry-triggered check is detectable.
		var miss := index == wrong_index
		var early := next if miss else wrong
		var at_deadline := wrong if miss else next
		await _stand_on(early)
		controller._process(0.5)
		_check(controller.result == null and controller.completed_steps == index
			and controller.target_color_id == target and _full_gray_board(),
			"visiting a tile before the deadline neither submits it nor ends the round")
		await _stand_on(at_deadline)
		controller._process(controller.seconds_remaining - 0.01)
		_check(controller.phase == RoundController.Phase.MOVE and is_equal_approx(controller.seconds_remaining, 0.01)
			and controller.completed_steps == index and _full_gray_board()
			and step_cues == initial_cues + index and finishes == initial_finishes,
			"even the final target stays pending at 2.99 seconds with no cue or collapse")
		controller._process(controller.seconds_remaining)
		if miss:
			_check(controller.result != null and controller.result.reason == RoundController.Result.Reason.WRONG_COLOR
				and arena.get_tile_body(at_deadline).collision_layer == 0, "standing on the wrong tile at zero drops it")
			_check(step_cues == initial_cues + index and finishes == initial_finishes + 1,
				"wrong answers emit one result and no confirmation cue")
			_check(audio._effects.stream == audio._bank.failure, "wrong step plays the existing failure cue")
			_check(_matches_result_collisions(target), "the wrong step immediately drops all nonmatching tiles")
			await _wait_for_tile_animation()
			_check(_visible_matches(target) and not player.is_on_floor() and player.global_position.y < -1.0,
				"wrong-step collapse removes the wrong tiles from view and the player physically falls")
			return
		var final_step := index + 1 == count
		_check(audio._effects.stream == audio._bank.success, "every correct step plays the original success sound")
		_check(step_cues == initial_cues + mini(index + 1, count - 1)
			and finishes == initial_finishes + int(final_step),
			"each intermediate target emits one confirmation and only the last emits a result")
		var checked_label := sequence_row.get_child(index).get_child(1) as Label
		_check(checked_label.is_visible_in_tree() and checked_label.text.begins_with("✓"), "completed tile is checked in the HUD")
		if index + 1 < count:
			_check(controller.completed_steps == index + 1 and controller.seconds_remaining == controller.move_seconds
				and controller.phase == RoundController.Phase.MOVE, "a correct tile at zero checks off one target and immediately starts a full three seconds")
			await _wait_for_tile_animation()
			_check(_full_gray_board() and player.is_on_floor(), "all sixteen tiles stay visible, solid and gray after intermediate success")
			controller._process(0.25)
			_check(is_equal_approx(controller.seconds_remaining, 2.75), "time runs from the new target's first draw")
			_check(controller.completed_steps == index + 1 and controller.result == null, "standing still does not submit twice")
		else:
			_check(_matches_result_collisions(target), "final success immediately drops the nonmatching tiles")
			await _wait_for_tile_animation()
			_check(_visible_matches(target) and player.is_on_floor() and arena.get_tile_at_position(player.global_position) == next,
				"after final success the nonmatching tiles disappear and the player stays standing on the correct tile")
		cell = next


func _full_gray_board() -> bool:
	for row in arena.grid_size:
		for col in arena.grid_size:
			var cell := Vector2i(col, row)
			var tile := arena.get_tile_body(cell)
			if tile == null:
				if arena.get_tile_color_id(cell) != -1:
					return false
				continue
			if tile.collision_layer != 1 or not tile.is_visible_in_tree() or not _surface_color(cell).is_equal_approx(arena.HIDDEN_COLOR):
				return false
	return true


func _matches_result_collisions(target: int) -> bool:
	for row in arena.grid_size:
		for col in arena.grid_size:
			var cell := Vector2i(col, row)
			var tile := arena.get_tile_body(cell)
			if tile == null:
				continue
			var should_stay := arena.get_tile_color_id(cell) == target
			if (tile.collision_layer == 1) != should_stay:
				return false
	return true


func _visible_matches(target: int) -> bool:
	for row in arena.grid_size:
		for col in arena.grid_size:
			var cell := Vector2i(col, row)
			var tile := arena.get_tile_body(cell)
			if tile != null and tile.is_visible_in_tree() != (arena.get_tile_color_id(cell) == target):
				return false
	return true


func _wait_for_tile_animation() -> void:
	for tick in 36:
		await physics_frame


func _find_tile(target: int, matching: bool) -> Vector2i:
	for row in arena.grid_size:
		for column in arena.grid_size:
			var cell := Vector2i(column, row)
			if arena.get_tile_color_id(cell) >= 0 and (arena.get_tile_color_id(cell) == target) == matching:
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
		if controller.phase in [RoundController.Phase.READY, RoundController.Phase.GAME_OVER] or (controller.sprint_tutorial and controller.phase == RoundController.Phase.MOVE and controller.result == null):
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
