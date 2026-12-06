extends SceneTree
## Run with --headless --fixed-fps 60 --script res://tests/campaign_test.gd.

const NO_CELL := Vector2i(-1, -1)
const DIRECTIONS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const POINTS := [30, 30, 40]

var controller: RoundController
var stats: Label
var ready_overlay: CenterContainer
var start_prompt: Label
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
	start_prompt = game.get_node("HUD").get("start_prompt")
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
	var saved_levels: Array[int] = []
	controller.checkpoint_reached.connect(func() -> void: saved_levels.append(controller.checkpoint_level))
	_spend_remaining_lives()
	_check(controller.phase == RoundController.Phase.GAME_OVER and not controller.continue_from_checkpoint(),
		"using the last life before level four offers only a fresh run")
	controller.restart_round()
	var expected_score := 0
	for level in range(1, 10):
		if level == RoundController.SPRINT_UNLOCK_LEVEL:
			await _play_sprint_tutorial()
		for round_number in range(1, 4):
			if level == RoundController.LAST_LEVEL + 1 and round_number == 1:
				_check(controller.score == expected_score and expected_score == 800, "the campaign score carries into the endless overview")
				_confirm_endless_overview()
			var mode := controller.mode_level
			_check(mode == level if level <= 8 else mode in range(4, 9), "mode for level %d" % level)
			_check(controller.level == level and controller.round_in_level == round_number,
				"level %d, round %d" % [level, round_number])
			if round_number == 1 and level <= RoundController.LAST_LEVEL:
				_check(controller.phase == RoundController.Phase.INTRO and start_prompt.is_visible_in_tree(),
					"entering campaign level %d shows its introduction, even after revisiting it from a checkpoint" % level)
			if level in [4, 7] and round_number == 1:
				_check(controller.checkpoint_level == level and controller.checkpoint_score == expected_score,
					"entering level %d saves its first round and the incoming score" % level)
				_check_checkpoint_rollback(expected_score)
			if level in [2, 4, 6] and round_number == 3:
				var before_loss := controller.lives
				controller._on_player_fell()
				_check(controller.lives == before_loss - 1 and controller.score == expected_score,
					"failing a recovery round costs one life and no points")
				controller._process(controller.fall_retry_seconds)
			var expected_lives := controller.lives
			_enter_move(mode)
			if level == 7 and round_number in [1, 3]:
				# Miss target two in both the two-step round and the three-step round.
				await _play_sequence(1)
				expected_lives -= 1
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
			if round_number == 3 and level in [2, 4, 6]:
				expected_lives = mini(3, expected_lives + 1)
			_check(controller.result != null and controller.result.passed and controller.score == expected_score,
				"a win brings the total to %d" % expected_score)
			_check(controller.phase == RoundController.Phase.RESULT and controller.lives == expected_lives,
				"level %d round %d awards the correct lives at the win screen" % [level, round_number])
			controller._finish_round(RoundController.Result.Reason.CORRECT)
			controller._process(0.05)
			_check(controller.score == expected_score and controller.lives == expected_lives,
				"repeated win resolution cannot add another life or score")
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
	_check(saved_levels == [4, 7] and not controller.can_continue_from_checkpoint() and not controller.continue_from_checkpoint(),
		"only levels four and seven checkpoint once each and endless defeat ends the run")
	controller._process(10.0)
	_check(controller.phase == RoundController.Phase.GAME_OVER, "the final score stays on screen")
	var replay_key := InputEventKey.new()
	replay_key.physical_keycode = KEY_R
	replay_key.pressed = true
	root.push_input(replay_key)
	replay_key.pressed = false
	root.push_input(replay_key)
	_check(controller.phase == RoundController.Phase.GAME_OVER and controller.lives == 0 and controller.score == 900,
		"R leaves the completed run at game over with its final score")
	controller.restart_round()
	_check(controller.phase == RoundController.Phase.INTRO and controller.level == 1 and controller.round_in_level == 1
		and controller.lives == 3 and controller.score == 0, "replay starts a fresh campaign with its introduction")
	_check(controller.checkpoint_level == 0 and controller.checkpoint_score == 0, "a new run forgets the previous checkpoints")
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
	_check_wait(4)
	controller._process(0.5)
	player.set_mouse_captured(false)
	for frame in 5:
		await process_frame
	_check(not controller.is_processing() and controller.seconds_remaining == 3.5, "releasing the mouse pauses WAIT")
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
	_check_ring_replays()
	await _check_variable_ring_outcomes()
	await _check_ring_landings()
	_check_first_endless_replays()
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


func _spend_remaining_lives() -> void:
	controller.confirm_level_intro()
	for life in controller.lives:
		controller._on_player_fell()
		if controller.lives > 0:
			controller._process(controller.fall_retry_seconds)


func _check_checkpoint_rollback(saved_score: int) -> void:
	var saved_level := controller.level
	for attempt in 2:
		_check(controller.confirm_level_intro(), "the introduction for level %d accepts confirmation" % saved_level)
		_check(not controller.can_continue_from_checkpoint(), "an active round cannot refill lives by loading")
		if attempt == 1:
			controller._on_player_fell()
			controller._process(controller.fall_retry_seconds)
			_check(controller.round_in_level == 1 and controller.checkpoint_score == saved_score and controller.lives == 2,
				"retrying the checkpoint's first round keeps its snapshot and costs a life")
			_check(controller.phase == RoundController.Phase.READY and controller.seconds_remaining == controller.ready_seconds
				and not start_prompt.is_visible_in_tree(), "a normal first-round retry after confirmation goes directly to Get Ready")
		controller._finish_round(RoundController.Result.Reason.CORRECT)
		controller._process(controller.seconds_remaining)
		_check(controller.round_in_level == 2 and controller.score == saved_score + 30,
			"the first round after a checkpoint pays once")
		if attempt == 0:
			for remaining_round in [2, 3]:
				controller._finish_round(RoundController.Result.Reason.CORRECT)
				_check(controller.lives == 3, "finishing a checkpoint level at full lives never adds a fourth")
				controller._process(controller.seconds_remaining)
			_check(controller.level == saved_level + 1 and controller.score == saved_score + 100,
				"a full level of progress can be rolled back on defeat")
		_spend_remaining_lives()
		_check(controller.phase == RoundController.Phase.GAME_OVER and controller.can_continue_from_checkpoint(),
			"campaign defeat offers the most recent checkpoint")
		if not _check(controller.continue_from_checkpoint(), "checkpoint continue succeeds"):
			return
		_check(controller.level == saved_level and controller.mode_level == saved_level and controller.round_in_level == 1
			and controller.phase == RoundController.Phase.INTRO and controller.lives == 3 and controller.score == saved_score,
			"continuing restores level %d and its introduction, score and three lives" % saved_level)
		if controller.phase == RoundController.Phase.INTRO:
			controller._process(10.0)
		_check(controller.phase == RoundController.Phase.INTRO and start_prompt.is_visible_in_tree()
			and ready_heading.text == "Level %d" % saved_level and not player.controls_enabled,
			"the restored introduction waits for Space and does not announce saving the checkpoint again")
		_check(controller.result == null and not controller.auto_retry_pending and not controller.continue_from_checkpoint(),
			"the new board clears the previous result and cannot consume a second continue click")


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
	var original := controller.tile_color_ids.duplicate()
	_enter_move(8)
	var target := controller.target_color_id
	var old_cell := NO_CELL
	for cell in RoundController.BoardGenerator.ring_cells(arena.grid_size):
		if original[cell.y * arena.grid_size + cell.x] == target and arena.get_tile_color_id(cell) != target:
			old_cell = cell
			break
	if not _check(old_cell != NO_CELL, "the target has an old location that becomes unsafe"):
		return
	await _stand_on(old_cell)
	controller._process(controller.seconds_remaining - 0.01)
	_check(controller.result == null and _full_gray_board(), "an old target still supports the player up to the deadline")
	controller._process(controller.seconds_remaining)
	_check(controller.result != null and controller.result.reason == RoundController.Result.Reason.WRONG_COLOR
		and controller.score == 100 and controller.lives == 1, "staying at the memorized location misses the shifted target")
	_check(_matches_result_collisions(target) and _surface_color(old_cell).is_equal_approx(arena.get_tile_color(old_cell)),
		"the ring reveal uses the shifted colors and only shifted target tiles keep their collisions")
	await _wait_for_tile_animation()
	_check(_visible_matches(target) and not player.is_on_floor(), "the shifted target tiles remain visible while the old target drops")


func _check_ring_replays() -> void:
	var legacy_white_layout := PackedInt32Array([0, 8, 3, 8, 2, 8, -1, -1, -1, 8, 1, -1, -1, -1, 1, 8, -1, -1, -1, 8, 2, 8, 3, 8, 0])
	for version in ["v5", "v6", "v7", "v8", "v9"]:
		var code := "%s-5-4-317-8-1-8-0-1" % version
		controller._initial_replay = RoundController.BoardReplay.parse(code, arena.get_color_ids().size())
		controller.round_in_level = 1
		controller.start_round()
		controller.confirm_level_intro()
		_check(controller.get_board_replay_code() == code, "ring replay round trip for " + version)
		var original := controller.tile_color_ids.duplicate()
		_check(original.count(SkyArena.WHITE_TILE_ID) == (0 if version == "v5" else 8), "white decoys for " + version)
		if version in ["v6", "v7"]:
			_check(original == legacy_white_layout, "the recorded 317 board for " + version + " still matches the original")
		_check(controller.variable_ring_shift == (version in ["v8", "v9"]), "v8 and v9 choose a shift distance")
		_check(controller.physical_ring_shift == (version == "v9"), "v9 counts each perimeter tile as a step")
		if version in ["v7", "v8", "v9"]:
			if version == "v7":
				_check(controller.ring_shift_slots == 1, "the v7 replay preserves its single clockwise slot")
			_enter_move(8)
		else:
			_check(controller.ring_shift_slots == 0, "a legacy stationary board has zero shift distance")
			controller._process(controller.seconds_remaining)
			controller._process(controller.seconds_remaining)
			_finish_wait(2)
			_check(controller.phase == RoundController.Phase.MOVE and controller.seconds_remaining == controller.move_seconds
				and controller.tile_color_ids == original,
				"legacy ring targets keep their positions in " + version)


func _check_variable_ring_outcomes() -> void:
	var original_seed := controller.replay_layout_seed
	var tested_slots := {}
	controller.lives = 9
	var cells := RoundController.BoardGenerator.ring_cells(5)
	for layout_seed in range(128):
		controller.replay_layout_seed = layout_seed
		controller.start_round()
		var slots := controller.ring_shift_slots
		if not _check(controller.physical_ring_shift and slots in range(1, 5), "campaign rings advance by one to four floor tiles"):
			break
		if tested_slots.has(slots):
			continue
		var original := controller.tile_color_ids.duplicate()
		var code := controller.get_board_replay_code()
		_check(code.begins_with("v9-"), "the current board exports a v9 replay")
		for stay_at_old in [false, true]:
			if stay_at_old:
				controller._initial_replay = RoundController.BoardReplay.parse(code, arena.get_color_ids().size())
				controller.start_round()
				_check(controller.tile_color_ids == original and controller.ring_shift_slots == slots,
					"replaying the board restores the same memory layout and the same distance")
			var score_before := controller.score
			var lives_before := controller.lives
			_enter_move(8)
			var target := controller.target_color_id
			var old_index := -1
			for i in cells.size():
				var cell := cells[i]
				if original[cell.y * arena.grid_size + cell.x] == target:
					old_index = i
					break
			if not _check(old_index >= 0, "the revealed target was present before the shift"):
				break
			var dest_index := (old_index + slots) % cells.size()
			await _stand_on(cells[old_index if stay_at_old else dest_index])
			controller._process(controller.seconds_remaining)
			_check(controller.result != null and controller.result.passed == (not stay_at_old)
				and controller.score == score_before + (0 if stay_at_old else 30)
				and controller.lives == lives_before - int(stay_at_old),
				"only the shifted location wins and earns points at a distance of %d" % slots)
			_check(_matches_result_collisions(target) and _surface_color(cells[dest_index]).is_equal_approx(arena.get_color(target)),
				"the revealed safe tile and collision agree after a %d-slot shift" % slots)
			await _wait_for_tile_animation()
			_check(_visible_matches(target) and player.is_on_floor() == (not stay_at_old),
				"the old location drops and the shifted target supports the player at a distance of %d" % slots)
		tested_slots[slots] = true
		if slots == 4:
			for cell in cells:
				controller.start_round()
				controller._process(controller.seconds_remaining)
				player.global_position = arena.get_tile_body(cell).global_position + Vector3.UP * 0.05
				_check_ring_shift()
		controller._initial_replay = RoundController.BoardReplay.parse(code.replace("v9-", "v8-"), arena.get_color_ids().size())
		controller.start_round()
		_check(controller.tile_color_ids == original and controller.ring_shift_slots == slots and not controller.physical_ring_shift,
			"the same v8 seed keeps its memory layout and uses colored-slot distances")
		_enter_move(8)
		controller.level = RoundController.LAST_LEVEL + 1
		controller.start_round()
		_check(controller.physical_ring_shift and controller.ring_shift_slots == slots,
			"an endless ring counts the same physical tile distance as a campaign ring")
		_enter_move(8)
		controller.level = RoundController.RING_LEVEL
		if tested_slots.size() == 4:
			break
	_check(tested_slots.size() == 4, "all four distances occur and support correct and incorrect placements")
	controller.replay_layout_seed = original_seed


func _check_ring_landings() -> void:
	var old_seed := controller.replay_layout_seed
	controller.replay_layout_seed = 200887
	controller.lives = 10
	controller.start_round()
	var corner := Vector2i(4, 0)
	var inner := Vector2i(0, 2)
	var white := Vector2i(4, 1)
	var corner_center := arena.get_tile_body(corner).global_position
	var seam := corner_center + Vector3.BACK * arena.tile_size * 0.5
	var hole_edge := arena.get_tile_body(inner).global_position + Vector3.RIGHT * arena.tile_size * 0.5
	var old_red := Vector2i(4, 2)
	var old_red_center := arena.get_tile_body(old_red).global_position
	var new_red := Vector2i(2, 4)
	var new_red_center := arena.get_tile_body(new_red).global_position
	var hit := RoundController.Result.Reason.CORRECT
	var miss := RoundController.Result.Reason.WRONG_COLOR
	await _check_ring_landing("red center", corner_center, true, corner, hit)
	await _check_ring_landing("red side of seam", seam + Vector3.BACK * 0.004, true, corner, hit)
	await _check_ring_landing("shared seam", seam + Vector3.BACK * arena.tile_gap * 0.5, true, corner, hit)
	await _check_ring_landing("white side of seam", seam + Vector3.BACK * (arena.tile_gap - 0.004), true, white, miss)
	await _check_ring_landing("inside white", seam + Vector3.BACK * (arena.tile_gap + 0.015), true, white, miss)
	await _check_ring_landing("supported red edge above hole", hole_edge + Vector3.RIGHT * 0.08, true, inner, hit)
	await _check_ring_landing("center of former red tile", old_red_center, true, old_red, miss)
	await _check_ring_landing("airborne above red", corner_center + Vector3.UP * 2.0,
		false, corner, RoundController.Result.Reason.AIRBORNE)
	await _check_ring_landing("empty center hole", arena.to_global(Vector3.ZERO), false, NO_CELL, RoundController.Result.Reason.NO_TILE)
	await _check_ring_landing("v9 four-tile landing at inner lip", new_red_center + Vector3.FORWARD * (arena.tile_size * 0.5 + 0.08),
		true, new_red, hit, "v9")
	await _check_ring_landing("v9 four-tile landing at shared seam", new_red_center + Vector3.RIGHT * ((arena.tile_size + arena.tile_gap) * 0.5),
		true, new_red, hit, "v9")
	await _check_ring_landing("v8 destination is wrong in v9", corner_center, true, corner, miss, "v9")
	controller.replay_layout_seed = old_seed


func _check_ring_landing(description: String, position: Vector3, grounded: bool, expected_cell: Vector2i,
		expected_reason: int, version := "v8") -> void:
	controller._initial_replay = RoundController.BoardReplay.parse(version + "-5-4-200887-8-1-8-0-1", arena.get_color_ids().size())
	controller.start_round()
	controller._process(controller.seconds_remaining)
	controller._process(controller.seconds_remaining)
	controller._process(controller.seconds_remaining)
	seed(2 if version == "v9" else 0) # Draw Red naturally in this replay at the default spawn.
	_finish_wait(2)
	if not _check(controller.target_color_id == 0, "Red prompt for the landing regression"):
		return
	controller._process(controller.seconds_remaining - 0.2)
	player.global_position = position + Vector3.UP * 0.08
	player.velocity = Vector3.ZERO
	for frame in 12:
		await physics_frame
	_check(player.is_on_floor() == grounded, "physics contact at the deadline: " + description)
	controller._process(controller.seconds_remaining)
	_check(controller.result != null and controller.result.reason == expected_reason
		and controller.result.selected_tile == expected_cell, "deadline selects the supporting tile: " + description)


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


func _check_first_endless_replays() -> void:
	for code in ["v5-4-4-402-9-1-7-3-0", "v6-5-4-317-9-1-8-0-1"]:
		var replay: RoundController.BoardReplay = RoundController.BoardReplay.parse(code, arena.get_color_ids().size())
		controller._initial_replay = replay
		controller.level = replay.level
		controller.round_in_level = replay.round_in_level
		controller.mode_level = RoundController.AWAITING_ENDLESS_DRAW
		controller.start_round()
		_confirm_endless_overview()
		_check(controller.get_board_replay_code() == code and controller.mode_level == replay.mode_level
			and controller.sequence_length == replay.sequence_length and controller.tile_color_ids.size() == replay.side * replay.side,
			"the overview preserves the saved first board, seed, mode and sequence length for " + code)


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
		if number == 1:
			_confirm_endless_overview()
		_check(controller.phase == RoundController.Phase.READY, "later endless draws go straight to Get Ready")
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
		if number == 1:
			controller.lives = 3
			var drawn_length := controller.sequence_length
			var original_score := controller.score
			controller._on_player_fell()
			controller._process(controller.fall_retry_seconds)
			_check(controller.phase == RoundController.Phase.READY and controller.endless_round == 1
				and controller.mode_level == mode and controller.sequence_length == drawn_length
				and controller.lives == 2 and controller.score == original_score,
				"retrying endless round one keeps the drawn rule and skips the overview")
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
			_enter_move(mode, false)
		if seen_modes_by_position.size() == 15 and seen_lengths_by_position.size() == 6 and changes_by_position.size() == 3 and repeated:
			break
	_check(seen_modes_by_position.size() == 15 and changes_by_position.size() == 3 and repeated,
		"every round position can draw any mode, switch modes, or repeat a mode")
	_check(seen_lengths_by_position.size() == 6 and retried_lengths.size() == 2,
		"two- and three-target routes both appear at every scoring position")


func _confirm_endless_overview() -> void:
	var score := controller.score
	var lives := controller.lives
	_check(controller.phase == RoundController.Phase.INTRO and controller.endless_round == 1
		and controller.mode_level == RoundController.AWAITING_ENDLESS_DRAW and not player.controls_enabled,
		"clearing the campaign opens the endless overview before the first rule is drawn")
	_check(ready_heading.text == "Campaign cleared" and ready_mode.text == "Endless Mode"
		and start_prompt.is_visible_in_tree() and start_prompt.text == "Press Space to draw",
		"the overview explains the transition and asks for Space")
	_check(not controller.confirm_level_intro(), "the normal campaign confirmation cannot dismiss the endless overview")
	controller._process(30.0)
	_check(controller.phase == RoundController.Phase.INTRO and controller.seconds_remaining == 0.0 and controller.mode_level == RoundController.AWAITING_ENDLESS_DRAW,
		"the overview waits indefinitely for confirmation")
	_check_sequence_hidden()
	_check(controller.confirm_endless_intro(), "confirming the overview selects the first endless rule")
	var mode := controller.mode_level
	var length := controller.sequence_length
	_check(controller.phase == RoundController.Phase.READY and controller.seconds_remaining == 4.0
		and mode in range(4, 9) and controller.score == score and controller.lives == lives,
		"the first rule starts with a full reading period and keeps the score and lives")
	_check(not controller.confirm_endless_intro() and controller.mode_level == mode and controller.sequence_length == length,
		"a second confirmation cannot reroll the first draw")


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
	_check(initial_score == 200, "sprint practice starts after all six rounds of levels one and two")
	for use_sprint: bool in [false, true]:
		if not _check(controller.sprint_tutorial and controller.phase == RoundController.Phase.MOVE
				and arena.grid_size == 5, "the sprint interlude starts and retries on its five-by-five board"):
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
			_check(controller.result.passed and controller.result.selected_tile.y == 0
				and controller.result.move_elapsed > 0.0 and controller.result.move_elapsed < time_limit,
				"holding Shift completes practice upon reaching cyan before the deadline")
			_check(controller.score == initial_score and controller.lives == initial_lives, "completing sprint practice leaves campaign score and lives intact")
		else:
			_check(controller.result.reason == RoundController.Result.Reason.WRONG_COLOR
				and controller.result.selected_tile.y > 0 and controller.lives == initial_lives
				and controller.score == initial_score, "falling short of cyan gives a free practice retry")
			await _wait_for_fall_and_retry()
			for attempt in initial_lives:
				controller._on_player_fell()
				controller._process(controller.fall_retry_seconds)
			_check(controller.sprint_tutorial and controller.phase == RoundController.Phase.MOVE
				and controller.score == initial_score and controller.lives == initial_lives,
				"repeated practice falls never cause a game over, advance a round, or reduce score")
	controller._process(controller.seconds_remaining)
	_check(not controller.sprint_tutorial and controller.phase == RoundController.Phase.INTRO
		and controller.level == 3 and controller.round_in_level == 1 and player.sprint_unlocked,
		"clearing practice introduces the first of three real level-three memory rounds with sprint unlocked")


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
	if mode == RoundController.RING_LEVEL:
		_check_ring_shift()
	else:
		controller._process(timers.x)
		_finish_wait(4 if mode == RoundController.WAIT_LEVEL else 2)
	_check(controller.phase == RoundController.Phase.MOVE and controller.seconds_remaining == timers.y
		and controller.movement_allowed and player.controls_enabled, "movement starts with the configured time")
	_check(not wait_overlay.is_visible_in_tree(), "the wait overlay is dismissed when movement begins")
	if mode != RoundController.SEQUENCE_LEVEL:
		_check(target_row.is_visible_in_tree() and controller.target_color_id >= 0, "the single target appears when WAIT expires")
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


func _check_ring_shift() -> void:
	var cells := RoundController.BoardGenerator.ring_cells(arena.grid_size)
	var original := controller.tile_color_ids.duplicate()
	var slots := controller.ring_shift_slots
	if not _check(slots in range(1, 5), "the hidden ring advances by the announced distance"):
		return
	var duration := controller.ring_shift_duration()
	_check(is_equal_approx(duration, [1.6, 2.02, 2.44, 2.86][slots - 1]),
		"the animation grants the expected time for %d slots" % slots)
	var bodies: Array[StaticBody3D] = []
	for cell in cells:
		bodies.append(arena.get_tile_body(cell))
	var start := player.global_position
	controller._process(controller.seconds_remaining)
	for tick in 2:
		_check(controller.phase == RoundController.Phase.SHIFT and not controller.movement_allowed
			and not player.controls_enabled and _full_gray_board(), "the ring stays hidden, solid and locked during the shift")
		_check(is_equal_approx(controller.seconds_remaining, duration * (1.0 - tick * 0.5)),
			"the ring shift has its own clock")
		_check_sequence_hidden()
		controller._process(duration * 0.5)
	var correct := true
	var tiles_to_move := slots if controller.physical_ring_shift else slots * 2
	for i in cells.size():
		var source := cells[i]
		var destination := cells[(i + tiles_to_move) % cells.size()]
		var id := original[source.y * arena.grid_size + source.x]
		if arena.get_tile_color_id(destination) != id or arena.get_tile_body(source) != bodies[i]:
			correct = false
		if id == SkyArena.WHITE_TILE_ID and (arena.get_tile_color_id(source) == id) != (tiles_to_move % 2 == 0):
			correct = false
		if controller.variable_ring_shift and id != SkyArena.WHITE_TILE_ID and arena.get_tile_color_id(source) == id:
			correct = false
	_check(correct and player.global_position.is_equal_approx(start),
		"each color leaves its former tile and moves %d slots clockwise without moving the floor or player" % slots)
	_finish_wait(2)
	_check(target_row.is_visible_in_tree() and arena.get_active_color_ids().has(controller.target_color_id)
		and controller.target_color_id != SkyArena.WHITE_TILE_ID, "the nonwhite ring target appears after the post-shift wait")
	if slots == 4:
		var current := cells.find(arena.get_tile_at_position(player.global_position))
		var reachable := false
		for offset in range(-4, 5):
			if arena.get_tile_color_id(cells[posmod(current + offset, cells.size())]) == controller.target_color_id:
				reachable = true
		_check(current >= 0 and reachable, "the four-slot shift offers a target within four perimeter tiles of the player's position")


func _finish_wait(duration: int) -> void:
	_check(controller.seconds_remaining == duration, "WAIT starts with a fresh %d-second clock" % duration)
	for displayed in range(duration, 0, -1):
		_check_wait(displayed)
		if displayed > 1:
			controller._process(1.0)
	controller._process(0.99)
	_check_wait(1)
	controller._process(controller.seconds_remaining)
	_check(controller.phase == RoundController.Phase.MOVE and controller.seconds_remaining == controller.move_seconds
		and controller.move_elapsed == 0.0, "WAIT expires before any movement time is spent")


func _check_wait(displayed: int) -> void:
	_check(wait_overlay.is_visible_in_tree() and wait_countdown.text.split(" ", false) == PackedStringArray(["WAIT", str(displayed)]),
		"the center overlay shows WAIT and the current second")
	_check(controller.phase == RoundController.Phase.WAIT and ceili(controller.seconds_remaining) == displayed
		and not controller.movement_allowed and not player.controls_enabled and controller.move_elapsed == 0.0 and _full_gray_board(),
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
