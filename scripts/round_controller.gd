class_name RoundController
extends Node

const BoardGenerator = preload("res://scripts/board_generator.gd")
const BoardReplay = preload("res://scripts/board_replay.gd")
const SequenceRoute = preload("res://scripts/sequence_route.gd")
const ROUNDS_PER_LEVEL := 3
const STARTING_LIVES := 3
const SPRINT_UNLOCK_LEVEL := BoardReplay.SPRINT_LEVEL
const FROZEN_LEVEL := 4
const WAIT_LEVEL := 5
const WARM_LEVEL := 6
const SEQUENCE_LEVEL := 7
const RING_LEVEL := BoardReplay.RING_LEVEL
const LAST_LEVEL := RING_LEVEL
const FAILURE_FALL_TIMEOUT := 2.5
const DEFAULT_FALL_RETRY_SECONDS := 0.75
const ENDLESS_HINT_EXTRA_SECONDS := 2.0
const AWAITING_ENDLESS_DRAW := 0
const STANDARD_WAIT_SECONDS := 2.0
const DELAYED_RECALL_WAIT_SECONDS := 4.0
const RING_SHIFT_SECONDS := 1.6
const RING_LANDING_HOLD := 0.25
const EXTRA_SLOT_SECONDS := 0.42
const MAX_RING_SHIFT_SLOTS := 4
const RING_SPRINT_RANGE := 4 # Perimeter tiles comfortably reachable in three seconds.
const POINTS_PER_ROUND := [30, 30, 40]
const HEAL_AFTER_LEVELS := [2, 4, 6]
const CHECKPOINT_LEVELS := [4, 7]

class Result:
	extends RefCounted

	enum Reason { CORRECT, WRONG_COLOR, NO_TILE, AIRBORNE, FELL }

	var target_color_id: int
	var selected_tile: Vector2i
	var reason: Reason
	var memorize_elapsed: float
	var move_elapsed: float
	var life_restored := false

	var passed: bool:
		get:
			return reason == Reason.CORRECT

	var active_elapsed: float:
		get:
			return memorize_elapsed + move_elapsed


enum Phase { READY, MEMORIZE, MOVE = 3, CHECK, RESULT, GAME_OVER, WAIT, INTRO, SHIFT }

signal state_changed
signal sequence_step_completed
signal round_finished(result: Result)
signal checkpoint_reached
signal restart_countdown_changed(seconds_left: float)

@export_group("Round settings")
@export var rounds_enabled: bool = true
## Set a nonnegative seed to replay a board with the same size and palette.
@export_range(-1, 4294967295, 1) var replay_layout_seed: int = -1
@export var ready_seconds: float = 2.0
@export_range(0.0, 3.0, 0.05) var fall_retry_seconds: float = DEFAULT_FALL_RETRY_SECONDS

var grid_size := 3
var color_count := 3
var memorize_seconds := 5.0
var move_seconds := 5.0
var phase: Phase = Phase.READY
var level := 1
var round_in_level := 1
var mode_level := 1
var wait_seconds: float:
	get:
		return DELAYED_RECALL_WAIT_SECONDS if mode_level == WAIT_LEVEL else STANDARD_WAIT_SECONDS
var endless_round: int:
	get:
		return maxi(0, (level - LAST_LEVEL - 1) * ROUNDS_PER_LEVEL + round_in_level)
var sequence_length: int:
	get:
		if mode_level != SEQUENCE_LEVEL:
			return 0
		if level > LAST_LEVEL:
			return _endless_sequence_length
		return 3 if round_in_level == ROUNDS_PER_LEVEL else 2
var lives := STARTING_LIVES
var score := 0
var checkpoint_level := 0
var checkpoint_score := 0
var just_reached_checkpoint := false
var seconds_remaining := 0.0
var target_color_id := -1
var target_sequence := PackedInt32Array()
var completed_steps := 0
var memorize_elapsed := 0.0
var move_elapsed := 0.0
var movement_allowed := false
var result: Result
var tile_color_ids := PackedInt32Array()
var last_layout_seed: int
var sprint_tutorial := false
var ui_managed := false
var ring_only: bool:
	get:
		return _ring_only

var colors_visible: bool:
	get:
		if phase == Phase.INTRO:
			return false
		if sprint_tutorial:
			return true
		return phase in [Phase.MEMORIZE, Phase.RESULT]

var auto_retry_pending: bool:
	get:
		return _fall_retry_remaining >= 0.0

var _layout_seeds := RandomNumberGenerator.new()
var _initial_replay: BoardReplay
var _endless_sequence_length := 0
var _fall_retry_remaining := -1.0
var _failure_fall_remaining := -1.0
var _ring_only := false
var ring_decoy_id := -1
var shifting_ring := false
var variable_ring_shift := false
var physical_ring_shift := false
var ring_shift_slots: int:
	get:
		if variable_ring_shift:
			return 1 + last_layout_seed % MAX_RING_SHIFT_SLOTS
		return 1 if shifting_ring else 0
var ring_shift_tile_steps: int:
	get:
		# Older replays counted only colored slots, skipping the white tile between them.
		return ring_shift_slots if physical_ring_shift else ring_shift_slots * 2
var _routes_by_start := {}
var _introduced_levels := {}
var _arena: SkyArena
var _player: RecallPlayer
var _hud: CanvasLayer


func initialize(arena: SkyArena, player: RecallPlayer, hud: CanvasLayer) -> void:
	_arena = arena
	_player = player
	_hud = hud
	_hud.set_round_mode(rounds_enabled)
	if not rounds_enabled:
		set_process(false)
		return
	_player.reset_managed_externally = true
	_player.next_round_requested.connect(next_round)
	_player.fell.connect(_on_player_fell)
	_player.mouse_capture_changed.connect(_on_capture_changed)
	_initial_replay = BoardReplay.from_arguments(OS.get_cmdline_user_args(), arena.get_color_ids().size())
	if _initial_replay != null:
		level = _initial_replay.level
		mode_level = _initial_replay.mode_level
		round_in_level = _initial_replay.round_in_level
		sprint_tutorial = _initial_replay.sprint_tutorial
		_endless_sequence_length = _initial_replay.sequence_length
	if endless_round == 1:
		mode_level = AWAITING_ENDLESS_DRAW
	else:
		_configure_level()
	_on_capture_changed(_player.mouse_captured)
	start_round()


func _configure_level() -> void:
	grid_size = 3 if mode_level == 1 else 4
	_ring_only = mode_level == RING_LEVEL
	if _ring_only:
		grid_size = BoardGenerator.MAX_SIDE
	color_count = 3 if mode_level <= 2 else 4
	match mode_level:
		1:
			memorize_seconds = 5.0
			move_seconds = 5.0
		2:
			memorize_seconds = 2.0
			move_seconds = 3.0
		SEQUENCE_LEVEL:
			memorize_seconds = 4.0
			move_seconds = 3.0
		_:
			memorize_seconds = 3.0
			move_seconds = 3.0


func start_round() -> void:
	_fall_retry_remaining = -1.0
	_failure_fall_remaining = -1.0
	result = null
	target_color_id = -1
	target_sequence.clear()
	completed_steps = 0
	memorize_elapsed = 0.0
	move_elapsed = 0.0
	just_reached_checkpoint = round_in_level == 1 and level in CHECKPOINT_LEVELS and level > checkpoint_level
	if just_reached_checkpoint:
		checkpoint_level = level
		checkpoint_score = score
	if mode_level == AWAITING_ENDLESS_DRAW:
		# Finish the transition fade while the player reads the introduction.
		_arena.hide_for_endless_intro()
		_player.reset_to_spawn()
		_change_phase(Phase.INTRO)
		return
	_generate_layout()
	var center := floori(grid_size * 0.5)
	_arena.apply_layout(grid_size, tile_color_ids, ring_decoy_id)
	var spawn_row := grid_size - 1 if sprint_tutorial or _ring_only else center
	var spawn_tile := _arena.get_tile_body(Vector2i(center, spawn_row))
	_player.spawn_point = spawn_tile.global_position + Vector3.UP * 0.12
	_player.reset_to_spawn()
	if sprint_tutorial:
		_change_phase(Phase.MOVE)
		return
	var needs_intro := level <= LAST_LEVEL and round_in_level == 1 and not _introduced_levels.has(level)
	_change_phase(Phase.INTRO if needs_intro else Phase.READY)
	if just_reached_checkpoint:
		checkpoint_reached.emit()


func confirm_level_intro() -> bool:
	if level > LAST_LEVEL or phase != Phase.INTRO or not _player.mouse_captured or get_tree().paused:
		return false
	_introduced_levels[level] = true
	_change_phase(Phase.READY)
	return true


func confirm_endless_intro() -> bool:
	if mode_level != AWAITING_ENDLESS_DRAW or phase != Phase.INTRO or not _player.mouse_captured or get_tree().paused:
		return false
	_select_endless_rule()
	start_round()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if key == KEY_SPACE and (confirm_level_intro() or confirm_endless_intro()):
			get_viewport().set_input_as_handled()


func can_continue_from_checkpoint() -> bool:
	return phase == Phase.GAME_OVER and lives == 0 and checkpoint_level > 0 and level <= LAST_LEVEL


func continue_from_checkpoint() -> bool:
	if not can_continue_from_checkpoint():
		return false
	level = checkpoint_level
	mode_level = level
	round_in_level = 1
	sprint_tutorial = false
	lives = STARTING_LIVES
	score = checkpoint_score
	for replay_level in range(checkpoint_level, LAST_LEVEL + 1):
		_introduced_levels.erase(replay_level)
	_configure_level()
	start_round()
	return true


func restart_round() -> void:
	if phase == Phase.GAME_OVER:
		level = 1
		round_in_level = 1
		mode_level = 1
		lives = STARTING_LIVES
		score = 0
		checkpoint_level = 0
		checkpoint_score = 0
		sprint_tutorial = false
		_ring_only = false
		_endless_sequence_length = 0
		_introduced_levels.clear()
		_configure_level()
	elif result != null and result.passed:
		_advance_round()
	start_round()


func next_round() -> void:
	if mode_level == AWAITING_ENDLESS_DRAW:
		return
	if "--debug-gameplay" not in OS.get_cmdline_user_args() or not rounds_enabled or lives <= 0 or phase == Phase.GAME_OVER:
		return
	_advance_round()
	start_round()


func _advance_round() -> void:
	if sprint_tutorial:
		# Practice uses its own board. Resume at the first scored round of level 3.
		sprint_tutorial = false
		_configure_level()
		return
	if _ring_only and mode_level != RING_LEVEL:
		_configure_level()
	if round_in_level < ROUNDS_PER_LEVEL:
		round_in_level += 1
	else:
		level += 1
		round_in_level = 1
		sprint_tutorial = level == SPRINT_UNLOCK_LEVEL
	if endless_round == 1:
		mode_level = AWAITING_ENDLESS_DRAW
	elif level > LAST_LEVEL:
		_select_endless_rule()
	elif round_in_level == 1:
		mode_level = level
		_configure_level()


func _select_endless_rule() -> void:
	if _initial_replay != null:
		mode_level = _initial_replay.mode_level
		_endless_sequence_length = _initial_replay.sequence_length
	else:
		mode_level = randi_range(FROZEN_LEVEL, LAST_LEVEL)
		_endless_sequence_length = randi_range(2, 3) if mode_level == SEQUENCE_LEVEL else 0
	_configure_level()


func _process(delta: float) -> void:
	if phase == Phase.INTRO:
		return
	if auto_retry_pending:
		_fall_retry_remaining = _tick_restart_countdown(_fall_retry_remaining, delta)
		if _fall_retry_remaining <= 0.0:
			restart_round()
		return
	match phase:
		Phase.READY:
			seconds_remaining = maxf(0.0, seconds_remaining - delta)
			if seconds_remaining == 0.0:
				_change_phase(Phase.MOVE if sprint_tutorial else Phase.MEMORIZE)
				return
		Phase.MEMORIZE:
			seconds_remaining = maxf(0.0, seconds_remaining - delta)
			memorize_elapsed = memorize_seconds - seconds_remaining
			if seconds_remaining == 0.0:
				_change_phase(Phase.SHIFT if shifting_ring else Phase.WAIT)
				return
		Phase.SHIFT:
			seconds_remaining = maxf(0.0, seconds_remaining - delta)
			var duration := ring_shift_duration()
			var progress := minf(1.0, (duration - seconds_remaining) / (duration - RING_LANDING_HOLD))
			_arena.show_ring_shift(progress, ring_shift_slots, ring_shift_tile_steps)
			if seconds_remaining == 0.0:
				tile_color_ids = _arena.shift_ring_colors(tile_color_ids, ring_decoy_id, ring_shift_tile_steps)
				_change_phase(Phase.WAIT)
				return
		Phase.WAIT:
			seconds_remaining = maxf(0.0, seconds_remaining - delta)
			if seconds_remaining == 0.0:
				_change_phase(Phase.MOVE)
				return
		Phase.MOVE:
			if sprint_tutorial:
				var tile := _arena.get_tile_at_position(_player.global_position)
				if _player.is_on_floor() and color_id_at(tile) == target_color_id:
					_finish_round(Result.Reason.CORRECT, tile)
					return
				if move_elapsed == 0.0 and Vector2(_player.velocity.x, _player.velocity.z).is_zero_approx():
					return
			move_elapsed += minf(delta, seconds_remaining)
			seconds_remaining = maxf(0.0, seconds_remaining - delta)
			if seconds_remaining == 0.0:
				if mode_level == SEQUENCE_LEVEL:
					_check_standing_tile()
				else:
					_change_phase(Phase.CHECK)
				return
		Phase.RESULT:
			if result.passed:
				seconds_remaining = _tick_restart_countdown(seconds_remaining, delta)
				if seconds_remaining == 0.0:
					restart_round()
					return
			elif _failure_fall_remaining >= 0.0:
				_failure_fall_remaining = maxf(0.0, _failure_fall_remaining - delta)
				if _failure_fall_remaining == 0.0:
					_on_player_fell()
				return
		Phase.GAME_OVER:
			return
	_publish_state()


func _change_phase(next_phase: Phase) -> void:
	if phase == Phase.SHIFT:
		_arena.hide_ring_shift()
	phase = next_phase
	seconds_remaining = 0.0
	match phase:
		Phase.INTRO:
			_set_movement_allowed(false)
			_player.velocity = Vector3.ZERO
			_player.set_physics_process(false)
			_arena.set_colors_visible(false)
		Phase.READY:
			seconds_remaining = ready_seconds
			if level > LAST_LEVEL:
				seconds_remaining += ENDLESS_HINT_EXTRA_SECONDS
			_set_movement_allowed(not sprint_tutorial)
			_arena.set_colors_visible(sprint_tutorial)
			_player.set_physics_process(_player.mouse_captured)
		Phase.MEMORIZE:
			_set_movement_allowed(mode_level != FROZEN_LEVEL)
			seconds_remaining = memorize_seconds
			_arena.set_colors_visible(true)
		Phase.SHIFT:
			_set_movement_allowed(false)
			_arena.set_colors_visible(false)
			seconds_remaining = ring_shift_duration()
			_arena.show_ring_shift(0.0, ring_shift_slots, ring_shift_tile_steps)
		Phase.WAIT:
			_set_movement_allowed(false)
			_arena.set_colors_visible(false)
			seconds_remaining = wait_seconds
		Phase.MOVE:
			_set_movement_allowed(true)
			seconds_remaining = move_seconds
			if sprint_tutorial:
				_arena.set_colors_visible(true)
				_player.set_physics_process(_player.mouse_captured)
				seconds_remaining = _sprint_tutorial_time()
				target_color_id = tile_color_ids[0]
			elif mode_level == SEQUENCE_LEVEL:
				var start_tile := _arena.get_nearest_tile(_player.global_position)
				target_sequence = _routes_by_start[start_tile]
				target_color_id = target_sequence[0]
			else:
				var colors := _arena.get_active_color_ids()
				if variable_ring_shift and ring_shift_slots == MAX_RING_SHIFT_SLOTS:
					colors = _reachable_ring_colors()
				target_color_id = colors[randi_range(0, colors.size() - 1)]
		Phase.CHECK:
			_set_movement_allowed(false)
			_publish_state()
			_check_standing_tile()
			return
		Phase.RESULT:
			_set_movement_allowed(false)
			seconds_remaining = 2.0 if result.passed else 0.0
			_failure_fall_remaining = -1.0 if result.passed else FAILURE_FALL_TIMEOUT
			_arena.set_colors_visible(true)
			if (shifting_ring or mode_level == SEQUENCE_LEVEL) and result.reason == Result.Reason.WRONG_COLOR:
				_arena.keep_matching_tiles(target_color_id, _player)
			else:
				_arena.keep_matching_tiles(target_color_id if result.passed else -1)
			_publish_state()
			round_finished.emit(result)
			return
		Phase.GAME_OVER:
			_set_movement_allowed(false)
	_publish_state()


func _check_standing_tile() -> void:
	var tile := _arena.get_standing_ring_tile(_player, target_color_id) if shifting_ring else _arena.get_tile_at_position(_player.global_position)
	var color_id := color_id_at(tile)
	var reason := Result.Reason.CORRECT
	if color_id == -1:
		reason = Result.Reason.NO_TILE
	elif not _player.is_on_floor():
		reason = Result.Reason.AIRBORNE
	elif color_id != target_color_id:
		reason = Result.Reason.WRONG_COLOR
	if reason != Result.Reason.CORRECT or mode_level != SEQUENCE_LEVEL:
		_finish_round(reason, tile)
		return
	completed_steps += 1
	if completed_steps == target_sequence.size():
		_finish_round(Result.Reason.CORRECT, tile)
		return
	target_color_id = target_sequence[completed_steps]
	seconds_remaining = move_seconds
	_publish_state()
	sequence_step_completed.emit()


func ring_shift_duration() -> float:
	return RING_SHIFT_SECONDS + EXTRA_SLOT_SECONDS * (ring_shift_slots - 1)


func _reachable_ring_colors() -> PackedInt32Array:
	var ring := BoardGenerator.ring_cells(grid_size)
	var start := ring.find(_arena.get_nearest_tile(_player.global_position))
	if start < 0:
		return _arena.get_active_color_ids()
	var choices := PackedInt32Array()
	for offset in range(-RING_SPRINT_RANGE, RING_SPRINT_RANGE + 1):
		var cell := ring[posmod(start + offset, ring.size())]
		var color_id := color_id_at(cell)
		if color_id != ring_decoy_id and not choices.has(color_id):
			choices.append(color_id)
	return choices


func _tick_restart_countdown(remaining: float, delta: float) -> float:
	var seconds_left := maxf(remaining - delta, 0.0)
	if remaining > 0.0:
		restart_countdown_changed.emit(seconds_left)
	return seconds_left


func _generate_layout() -> void:
	grid_size = clampi(grid_size, BoardGenerator.MIN_SIDE, BoardGenerator.MAX_SIDE)
	var palette := _arena.get_color_ids()
	color_count = clampi(color_count, 1, palette.size())
	last_layout_seed = replay_layout_seed if replay_layout_seed >= 0 else _layout_seeds.randi()
	ring_decoy_id = SkyArena.WHITE_TILE_ID if mode_level == RING_LEVEL else -1
	shifting_ring = mode_level == RING_LEVEL
	variable_ring_shift = shifting_ring
	physical_ring_shift = shifting_ring
	if _initial_replay != null:
		grid_size = _initial_replay.side
		color_count = _initial_replay.color_count
		last_layout_seed = _initial_replay.layout_seed
		_ring_only = _initial_replay.ring_only
		ring_decoy_id = SkyArena.WHITE_TILE_ID if _initial_replay.white_ring else -1
		shifting_ring = _initial_replay.shifting_ring
		variable_ring_shift = _initial_replay.variable_ring_shift
		physical_ring_shift = _initial_replay.physical_ring_shift
		_initial_replay = null
	_arena.warm_palette = mode_level == WARM_LEVEL
	if sprint_tutorial:
		grid_size = BoardGenerator.MAX_SIDE
		color_count = maxi(color_count, 3)
		tile_color_ids = BoardGenerator.generate(grid_size, palette, color_count - 1, last_layout_seed)
		for column in grid_size:
			tile_color_ids[column] = palette[color_count - 1]
	elif mode_level == SEQUENCE_LEVEL:
		var route := SequenceRoute.build(grid_size, palette.slice(0, color_count), last_layout_seed, sequence_length, _ring_only)
		tile_color_ids = route["layout"]
		_routes_by_start = route["routes"]
	else:
		tile_color_ids = BoardGenerator.generate(grid_size, palette, color_count, last_layout_seed,
				_ring_only, ring_decoy_id, ring_shift_slots)


func get_board_replay_code() -> String:
	if mode_level == AWAITING_ENDLESS_DRAW:
		return ""
	var replay := BoardReplay.new(grid_size, color_count, last_layout_seed, sprint_tutorial)
	replay.level = level
	replay.round_in_level = round_in_level
	replay.mode_level = mode_level
	replay.ring_only = _ring_only
	replay.white_ring = ring_decoy_id >= 0
	replay.shifting_ring = shifting_ring
	replay.variable_ring_shift = variable_ring_shift
	replay.physical_ring_shift = physical_ring_shift
	if level > LAST_LEVEL and mode_level == SEQUENCE_LEVEL:
		replay.sequence_length = sequence_length
	return replay.code()


func _sprint_tutorial_time() -> float:
	# Measure from the starting tile's center to the far row's near edge.
	var distance := (grid_size - 1) * (_arena.tile_size + _arena.tile_gap) - _arena.tile_size * 0.5
	var run_time := distance / _player.run_speed + _player.run_speed / (2.0 * _player.acceleration)
	var sprint_time := distance / _player.sprint_speed + _player.sprint_speed / (2.0 * _player.acceleration)
	return lerpf(sprint_time, run_time, 0.65)


func _finish_round(reason: Result.Reason, tile: Vector2i = Vector2i(-1, -1)) -> void:
	if result != null:
		return
	result = Result.new()
	result.target_color_id = target_color_id
	result.selected_tile = tile
	result.reason = reason
	result.memorize_elapsed = memorize_elapsed
	result.move_elapsed = move_elapsed
	if not sprint_tutorial:
		if result.passed:
			score += POINTS_PER_ROUND[round_in_level - 1]
			if round_in_level == ROUNDS_PER_LEVEL and level in HEAL_AFTER_LEVELS and lives < STARTING_LIVES:
				lives += 1
				result.life_restored = true
		else:
			lives -= 1
	_change_phase(Phase.RESULT)


func color_id_at(tile: Vector2i) -> int:
	return _arena.get_tile_color_id(tile)


func get_target_name(color_id: int) -> String:
	return _arena.get_color_name(color_id)


func get_target_color(color_id: int) -> Color:
	return _arena.get_color(color_id)


func _publish_state() -> void:
	_hud.update_round(self, get_target_color(target_color_id), get_target_name(target_color_id))
	state_changed.emit()


func _set_movement_allowed(allowed: bool) -> void:
	movement_allowed = allowed
	_player.controls_enabled = allowed and _player.mouse_captured
	if not _player.controls_enabled and (not ui_managed or not allowed):
		_player.velocity.x = 0.0
		_player.velocity.z = 0.0


func _on_player_fell() -> void:
	if phase in [Phase.INTRO, Phase.GAME_OVER] or auto_retry_pending:
		return
	_failure_fall_remaining = -1.0
	if result == null:
		_finish_round(Result.Reason.FELL)
	_failure_fall_remaining = -1.0
	_player.velocity = Vector3.ZERO
	_player.set_physics_process(false)
	if lives <= 0:
		_change_phase(Phase.GAME_OVER)
	elif not result.passed:
		_fall_retry_remaining = fall_retry_seconds
		_publish_state()


func _on_capture_changed(captured: bool) -> void:
	set_process(captured)
	_player.set_physics_process(captured and not auto_retry_pending and phase not in [Phase.INTRO, Phase.GAME_OVER])
	_set_movement_allowed(movement_allowed)
	if phase == Phase.INTRO or sprint_tutorial:
		_publish_state()
