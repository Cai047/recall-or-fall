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
const ENDLESS_HINT_EXTRA_SECONDS := 2.0
const WAIT_SECONDS := 3.0
const POINTS_PER_ROUND := [30, 30, 40]

const ENDLESS_VARIATION_SETS := [
	
	[FROZEN_LEVEL], [WAIT_LEVEL], [WARM_LEVEL],
	[SEQUENCE_LEVEL], [RING_LEVEL],
	
	[FROZEN_LEVEL, WAIT_LEVEL],
	[FROZEN_LEVEL, WARM_LEVEL],
	[FROZEN_LEVEL, SEQUENCE_LEVEL],
	[WAIT_LEVEL, WARM_LEVEL],
	[WAIT_LEVEL, SEQUENCE_LEVEL],
	[WARM_LEVEL, SEQUENCE_LEVEL],
	[FROZEN_LEVEL, RING_LEVEL],
	[WAIT_LEVEL, RING_LEVEL],
	[WARM_LEVEL, RING_LEVEL],
	[SEQUENCE_LEVEL, RING_LEVEL],
]

class Result:
	extends RefCounted

	enum Reason { CORRECT, WRONG_COLOR, NO_TILE, AIRBORNE, FELL }

	var target_color_id: int
	var selected_tile: Vector2i
	var reason: Reason
	var memorize_elapsed: float
	var move_elapsed: float

	var passed: bool:
		get:
			return reason == Reason.CORRECT

	var active_elapsed: float:
		get:
			return memorize_elapsed + move_elapsed


enum Phase { READY, MEMORIZE, HIDE, MOVE, CHECK, RESULT, GAME_OVER, WAIT }

signal state_changed
signal sequence_step_completed
signal round_finished(result: Result)
signal restart_countdown_changed(seconds_left: float)

@export_group("Round settings")
@export var rounds_enabled: bool = true
## Set a nonnegative seed to replay a board with the same size and palette.
@export_range(-1, 4294967295, 1) var replay_layout_seed: int = -1
@export var ready_seconds: float = 2.0
@export_range(0.0, 3.0, 0.05) var fall_retry_seconds: float = 0.75

var grid_size := 3
var color_count := 3
var memorize_seconds := 5.0
var move_seconds := 5.0
var phase: Phase = Phase.READY
var level := 1
var round_in_level := 1
var mode_level := 1
var combo_variations := PackedInt32Array()
var endless_round: int:
	get:
		return maxi(0, (level - LAST_LEVEL - 1) * ROUNDS_PER_LEVEL + round_in_level)
var sequence_length: int:
	get:
		if not check_variation(SEQUENCE_LEVEL):
			return 0
		if _endless_sequence_length > 0:
			return _endless_sequence_length
		return 3 if round_in_level == ROUNDS_PER_LEVEL else 2
var _starting_lives := 99 if "--playtest-99-lives" in OS.get_cmdline_user_args() else STARTING_LIVES
var lives := _starting_lives
var score := 0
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

var colors_visible: bool:
	get:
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
var _skip_sprint_tutorial := false
var _ring_only := false
var _ring_layout_version := BoardGenerator.RING_LAYOUT_RANDOM
var _routes_by_start := {}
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
	_player.reset_requested.connect(_on_reset_requested)
	_player.next_round_requested.connect(next_round)
	_player.fell.connect(_on_player_fell)
	_player.mouse_capture_changed.connect(_on_capture_changed)
	_initial_replay = BoardReplay.from_arguments(OS.get_cmdline_user_args(), arena.get_color_ids().size())
	if _initial_replay != null:
		level = _initial_replay.level
		mode_level = _initial_replay.mode_level
		combo_variations = _initial_replay.combo_variations
		round_in_level = _initial_replay.round_in_level
		_endless_sequence_length = _initial_replay.sequence_length
	_configure_level()
	_on_capture_changed(_player.mouse_captured)
	start_round()


func _configure_level() -> void:
	grid_size = 3 if mode_level == 1 else 4
	_ring_only = mode_level == RING_LEVEL or combo_variations.has(RING_LEVEL)
	if _ring_only:
		grid_size = BoardGenerator.WIDE_RING_SIDE if level == RING_LEVEL else BoardGenerator.MAX_SIDE
	color_count = 3 if mode_level <= 2 else 4
	match mode_level:
		1:
			memorize_seconds = 5.0
			move_seconds = 5.0
		2:
			memorize_seconds = 2.0
			move_seconds = 3.0
		_:
			if check_variation(SEQUENCE_LEVEL):
				memorize_seconds = 4.0
			else:
				memorize_seconds = 3.0
			move_seconds = 5.0 if _ring_only else 3.0


func check_variation(variation_level: int) -> bool:
	if variation_level == RING_LEVEL:
		return _ring_only
	return mode_level == variation_level or combo_variations.has(variation_level)


# for HUD
func get_active_variations() -> PackedInt32Array:
	var variations := PackedInt32Array([mode_level])
	variations.append_array(combo_variations)
	if _ring_only and not variations.has(RING_LEVEL):
		variations.append(RING_LEVEL)
	return variations


func start_round() -> void:
	_fall_retry_remaining = -1.0
	result = null
	target_color_id = -1
	target_sequence.clear()
	completed_steps = 0
	memorize_elapsed = 0.0
	move_elapsed = 0.0
	_change_phase(Phase.READY)


func restart_round() -> void:
	if phase == Phase.GAME_OVER:
		level = 1
		round_in_level = 1
		mode_level = 1
		combo_variations.clear()
		_endless_sequence_length = 0
		lives = _starting_lives
		score = 0
		_skip_sprint_tutorial = false
		_configure_level()
	elif result != null and result.passed:
		_advance_round()
	start_round()


func next_round() -> void:
	if not rounds_enabled or lives <= 0 or phase == Phase.GAME_OVER:
		return
	_advance_round()
	start_round()


func _advance_round() -> void:
	_ring_layout_version = BoardGenerator.RING_LAYOUT_RANDOM
	if round_in_level < ROUNDS_PER_LEVEL:
		round_in_level += 1
	else:
		level += 1
		round_in_level = 1
	if level > LAST_LEVEL:
		var variations: Array = ENDLESS_VARIATION_SETS.pick_random()
		mode_level = variations[0]
		combo_variations = PackedInt32Array(variations.slice(1))
		_endless_sequence_length = randi_range(2, 3) if check_variation(SEQUENCE_LEVEL) else 0
		_configure_level()
	elif round_in_level == 1 or sprint_tutorial or mode_level != level or not combo_variations.is_empty():
		mode_level = level
		combo_variations.clear()
		_endless_sequence_length = 0
		_configure_level()


func _on_reset_requested() -> void:
	if phase == Phase.GAME_OVER or (phase == Phase.RESULT and result.passed):
		restart_round()


func _process(delta: float) -> void:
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
				_change_phase(Phase.WAIT if check_variation(WAIT_LEVEL) else Phase.HIDE)
				return
		Phase.WAIT:
			seconds_remaining = maxf(0.0, seconds_remaining - delta)
			if seconds_remaining == 0.0:
				_change_phase(Phase.MOVE)
				return
		Phase.HIDE:
			_change_phase(Phase.MOVE)
			return
		Phase.MOVE:
			if sprint_tutorial and move_elapsed == 0.0:
				var horizontal_velocity := Vector2(_player.velocity.x, _player.velocity.z)
				if horizontal_velocity.is_zero_approx():
					return
			move_elapsed += minf(delta, seconds_remaining)
			seconds_remaining = maxf(0.0, seconds_remaining - delta)
			if seconds_remaining == 0.0:
				if check_variation(SEQUENCE_LEVEL):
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
			else:
				return
		Phase.GAME_OVER:
			return
	_publish_state()


func _change_phase(next_phase: Phase) -> void:
	phase = next_phase
	seconds_remaining = 0.0
	match phase:
		Phase.READY:
			seconds_remaining = ready_seconds
			if level > LAST_LEVEL:
				seconds_remaining += ENDLESS_HINT_EXTRA_SECONDS
			_generate_layout()
			_set_movement_allowed(not sprint_tutorial)
			var center := floori(grid_size * 0.5)
			_arena.apply_layout(grid_size, tile_color_ids)
			_arena.set_colors_visible(sprint_tutorial)
			var spawn_row := grid_size - 1 if sprint_tutorial or _ring_only else center
			var spawn_tile := _arena.get_tile_body(Vector2i(center, spawn_row))
			_player.spawn_point = spawn_tile.global_position + Vector3.UP * 0.12
			_player.reset_to_spawn()
			_player.set_physics_process(_player.mouse_captured)
		Phase.MEMORIZE:
			_set_movement_allowed(not check_variation(FROZEN_LEVEL))
			seconds_remaining = memorize_seconds
			_arena.set_colors_visible(true)
		Phase.HIDE, Phase.WAIT:
			_set_movement_allowed(false)
			_arena.set_colors_visible(false)
			if phase == Phase.WAIT:
				seconds_remaining = WAIT_SECONDS
		Phase.MOVE:
			_set_movement_allowed(true)
			seconds_remaining = move_seconds
			if sprint_tutorial:
				seconds_remaining = _sprint_tutorial_time()
				target_color_id = tile_color_ids[0]
			elif check_variation(SEQUENCE_LEVEL):
				var start_tile := _arena.get_nearest_tile(_player.global_position)
				target_sequence = _routes_by_start[start_tile]
				target_color_id = target_sequence[0]
			else:
				var colors := _arena.get_active_color_ids()
				target_color_id = colors[randi_range(0, colors.size() - 1)]
		Phase.CHECK:
			_set_movement_allowed(false)
			_publish_state()
			_check_standing_tile()
			return
		Phase.RESULT:
			_set_movement_allowed(false)
			seconds_remaining = 2.0 if result.passed else 0.0
			_arena.set_colors_visible(true)
			if check_variation(SEQUENCE_LEVEL) and result.reason == Result.Reason.WRONG_COLOR:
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
	var tile := _arena.get_tile_at_position(_player.global_position)
	var color_id := color_id_at(tile)
	var reason := Result.Reason.CORRECT
	if color_id == -1:
		reason = Result.Reason.NO_TILE
	elif not _player.is_on_floor():
		reason = Result.Reason.AIRBORNE
	elif color_id != target_color_id:
		reason = Result.Reason.WRONG_COLOR
	if reason != Result.Reason.CORRECT or not check_variation(SEQUENCE_LEVEL):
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


func _tick_restart_countdown(remaining: float, delta: float) -> float:
	var seconds_left := maxf(remaining - delta, 0.0)
	if remaining > 0.0:
		restart_countdown_changed.emit(seconds_left)
	return seconds_left


func _generate_layout() -> void:
	if not (_ring_only and grid_size == BoardGenerator.WIDE_RING_SIDE):
		grid_size = clampi(grid_size, BoardGenerator.MIN_SIDE, BoardGenerator.MAX_SIDE)
	var palette := _arena.get_color_ids()
	color_count = clampi(color_count, 1, palette.size())
	last_layout_seed = replay_layout_seed if replay_layout_seed >= 0 else _layout_seeds.randi()
	sprint_tutorial = level == SPRINT_UNLOCK_LEVEL and round_in_level == 1 and not _skip_sprint_tutorial
	if _initial_replay != null:
		grid_size = _initial_replay.side
		color_count = _initial_replay.color_count
		last_layout_seed = _initial_replay.layout_seed
		_ring_only = _initial_replay.ring_only
		_ring_layout_version = _initial_replay.ring_layout_version
		# Keep ordinary replays of level 3 round 1 on their recorded board.
		_skip_sprint_tutorial = sprint_tutorial and not _initial_replay.sprint_tutorial
		sprint_tutorial = _initial_replay.sprint_tutorial
		_initial_replay = null
	_arena.warm_palette = check_variation(WARM_LEVEL)
	if sprint_tutorial:
		grid_size = BoardGenerator.MAX_SIDE
		color_count = maxi(color_count, 3)
		tile_color_ids = BoardGenerator.generate(grid_size, palette, color_count - 1, last_layout_seed)
		for column in grid_size:
			tile_color_ids[column] = palette[color_count - 1]
	elif check_variation(SEQUENCE_LEVEL):
		var route := SequenceRoute.build(grid_size, palette.slice(0, color_count), last_layout_seed, sequence_length, _ring_only)
		tile_color_ids = route["layout"]
		_routes_by_start = route["routes"]
	else:
		tile_color_ids = BoardGenerator.generate(
			grid_size, palette, color_count, last_layout_seed, _ring_only, _ring_layout_version)


func get_board_replay_code() -> String:
	var replay := BoardReplay.new(grid_size, color_count, last_layout_seed, sprint_tutorial)
	replay.level = level
	replay.round_in_level = round_in_level
	replay.mode_level = mode_level
	replay.combo_variations = combo_variations
	replay.ring_only = _ring_only
	replay.ring_layout_version = _ring_layout_version
	if _endless_sequence_length > 0 and check_variation(SEQUENCE_LEVEL):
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
	if result.passed:
		score += POINTS_PER_ROUND[round_in_level - 1]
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
	if not _player.controls_enabled:
		_player.velocity.x = 0.0
		_player.velocity.z = 0.0


func _on_player_fell() -> void:
	if phase == Phase.GAME_OVER:
		return
	if result == null:
		_finish_round(Result.Reason.FELL)
	_player.velocity = Vector3.ZERO
	_player.set_physics_process(false)
	if lives == 0:
		_change_phase(Phase.GAME_OVER)
	elif not result.passed:
		_fall_retry_remaining = fall_retry_seconds
		_publish_state()


func _on_capture_changed(captured: bool) -> void:
	set_process(captured)
	_player.set_physics_process(captured and not auto_retry_pending and phase != Phase.GAME_OVER)
	_set_movement_allowed(movement_allowed)
