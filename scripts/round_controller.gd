class_name RoundController
extends Node
# Levels using the arena, player, and HUD supplied by main.gd.

const BoardGenerator = preload("res://scripts/board_generator.gd")
const BoardReplay = preload("res://scripts/board_replay.gd")
const ROUNDS_PER_LEVEL := 3
const TIME_REDUCTION_PER_LEVEL := 0.5
const MIN_MEMORIZE_SECONDS := 3.0
const MIN_MOVE_SECONDS := 4.0
const SPRINT_UNLOCK_BOARD_SIZE := BoardGenerator.MAX_SIDE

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


enum Phase { READY, MEMORIZE, HIDE, MOVE, CHECK, RESULT }

signal state_changed
signal round_finished(result: Result)
signal restart_countdown_changed(seconds_left: float)

@export_group("Round settings")
@export var rounds_enabled: bool = true
@export_range(3, 5) var grid_size: int = 3
## Set a nonnegative seed to replay a board with the same size and palette.
@export_range(-1, 4294967295, 1) var replay_layout_seed: int = -1
var last_layout_seed: int
var _layout_seeds := RandomNumberGenerator.new()
var _initial_replay: BoardReplay
@export var color_count: int = 3 # first n colors from existing colors in arena
@export var ready_seconds: float = 2.0
@export var memorize_seconds: float = 6.0
@export var move_seconds: float = 5.0
@export_range(0.0, 3.0, 0.05) var fall_retry_seconds: float = 0.75

var phase: Phase = Phase.READY
var level: int = 1
var round_in_level: int = 1
var seconds_remaining: float = 0.0
var target_color_id: int = -1
var memorize_elapsed: float = 0.0
var move_elapsed: float = 0.0
var movement_allowed: bool = false
var result: Result
var tile_color_ids := PackedInt32Array() # get arena color IDS

var colors_visible: bool:
	get:
		if _sprint_tutorial:
			return true
		return phase in [Phase.READY, Phase.MEMORIZE, Phase.RESULT]

var auto_retry_pending: bool:
	get:
		return _fall_retry_remaining >= 0.0

var _fall_retry_remaining: float = -1.0
var _phase_just_changed: bool = false
var _sprint_tutorial := false
var _sprint_tutorial_finished := false
var _move_duration := 0.0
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
	_player.reset_requested.connect(restart_round)
	_player.next_round_requested.connect(next_round)
	_player.fell.connect(_on_player_fell)
	_player.mouse_capture_changed.connect(_on_capture_changed)
	_initial_replay = BoardReplay.from_arguments(OS.get_cmdline_user_args(), arena.get_color_ids().size())
	_on_capture_changed(_player.mouse_captured)
	start_round()


func start_round() -> void:
	_fall_retry_remaining = -1.0
	_change_phase(Phase.READY)


func next_round() -> void:
	if not rounds_enabled:
		return
	_advance_round()
	start_round()


func restart_round() -> void:
	if result != null and result.passed:
		_advance_round()
	start_round()


func _advance_round() -> void:
	if _sprint_tutorial:
		_sprint_tutorial_finished = true
	if round_in_level < ROUNDS_PER_LEVEL:
		round_in_level += 1
		return

	level += 1
	round_in_level = 1
	grid_size = mini(level + 2, BoardGenerator.MAX_SIDE)
	color_count = clampi(level + 1, 3, 7)
	if level % 3 == 0:
		memorize_seconds = move_toward(memorize_seconds, minf(memorize_seconds, MIN_MEMORIZE_SECONDS), TIME_REDUCTION_PER_LEVEL)
	if level % 2 == 0:
		move_seconds = move_toward(move_seconds, minf(move_seconds, MIN_MOVE_SECONDS), TIME_REDUCTION_PER_LEVEL)


# Each phase declares movement first, sets up once, then counts down or wait.
func _process(delta: float) -> void:
	if auto_retry_pending:
		_fall_retry_remaining = _tick_restart_countdown(_fall_retry_remaining, delta)
		if _fall_retry_remaining <= 0.0:
			restart_round()
		return

	var first_frame := _phase_just_changed
	_phase_just_changed = false

	match phase:
		Phase.READY:
			if first_frame:
				# Generate new board and reset the player
				target_color_id = -1
				result = null
				memorize_elapsed = 0.0
				move_elapsed = 0.0
				seconds_remaining = ready_seconds
				_generate_layout()
				_set_movement_allowed(not _sprint_tutorial)
				_arena.apply_layout(grid_size, tile_color_ids)
				_arena.set_colors_visible(true)
				var center := floori(grid_size * 0.5)
				var spawn_row := grid_size - 1 if _sprint_tutorial else center
				var spawn_tile := _arena.get_tile_body(Vector2i(center, spawn_row))
				_player.spawn_point = spawn_tile.global_position + Vector3.UP * 0.12
				_player.reset_to_spawn()
				_player.set_physics_process(true)
			else:
				seconds_remaining = maxf(0.0, seconds_remaining - delta)
				if seconds_remaining == 0.0:
					_change_phase(Phase.MOVE if _sprint_tutorial else Phase.MEMORIZE)
					return

		Phase.MEMORIZE:
			_set_movement_allowed(true)
			if first_frame:
				# Keep board visible
				seconds_remaining = memorize_seconds
				_arena.set_colors_visible(true)
			else:
				seconds_remaining = maxf(0.0, seconds_remaining - delta)
				memorize_elapsed = memorize_seconds - seconds_remaining
				if seconds_remaining == 0.0:
					_change_phase(Phase.HIDE)
					return

		Phase.HIDE:
			_set_movement_allowed(false)
			if first_frame:
				_arena.set_colors_visible(false)
			else:
				# Show the gray board for one frame before revealing target color
				_change_phase(Phase.MOVE)
				return

		Phase.MOVE:
			_set_movement_allowed(true)
			if first_frame:
				if _sprint_tutorial:
					target_color_id = tile_color_ids[0]
					_move_duration = _sprint_tutorial_time()
				else:
					var colors := _arena.get_active_color_ids()
					target_color_id = colors[randi_range(0, colors.size() - 1)]
					_move_duration = move_seconds
				seconds_remaining = _move_duration
			else:
				if _sprint_tutorial and move_elapsed == 0.0:
					var horizontal_velocity := Vector2(_player.velocity.x, _player.velocity.z)
					if horizontal_velocity.is_zero_approx():
						return
				seconds_remaining = maxf(0.0, seconds_remaining - delta)
				move_elapsed = _move_duration - seconds_remaining
				if seconds_remaining == 0.0:
					_change_phase(Phase.CHECK)
					return

		Phase.CHECK:
			_set_movement_allowed(false)
			# Read the player's position before removing any tiles.
			_publish_state()
			var tile := _arena.get_tile_at_position(_player.global_position)
			var color_id := color_id_at(tile)
			var reason := Result.Reason.CORRECT
			if color_id == -1:
				reason = Result.Reason.NO_TILE
			elif not _player.is_on_floor():
				reason = Result.Reason.AIRBORNE
			elif color_id != target_color_id:
				reason = Result.Reason.WRONG_COLOR
			_finish_round(reason, tile)
			return

		Phase.RESULT:
			_set_movement_allowed(true)
			if first_frame:
				seconds_remaining = 2.0 if result.passed else 0.0
				_arena.set_colors_visible(true)
				_arena.keep_matching_tiles(target_color_id)
				_publish_state()
				round_finished.emit(result)
			elif result.passed:
				seconds_remaining = _tick_restart_countdown(seconds_remaining, delta)
				if seconds_remaining == 0.0:
					restart_round()
				else:
					_publish_state()
			return

	_publish_state()


func _tick_restart_countdown(remaining: float, delta: float) -> float:
	var seconds_left := maxf(remaining - delta, 0.0)
	if remaining > 0.0:
		restart_countdown_changed.emit(seconds_left)
	return seconds_left


func _generate_layout() -> void:
	grid_size = clampi(grid_size, BoardGenerator.MIN_SIDE, BoardGenerator.MAX_SIDE)
	color_count = clampi(color_count, 1, _arena.get_color_ids().size())
	last_layout_seed = replay_layout_seed if replay_layout_seed >= 0 else _layout_seeds.randi()
	if _initial_replay != null:
		grid_size = _initial_replay.side
		color_count = _initial_replay.color_count
		last_layout_seed = _initial_replay.layout_seed
		_initial_replay = null
	_sprint_tutorial = grid_size >= SPRINT_UNLOCK_BOARD_SIZE and not _sprint_tutorial_finished
	var colors := _arena.get_color_ids()
	if _sprint_tutorial:
		color_count = maxi(color_count, 3)
		tile_color_ids = BoardGenerator.generate(grid_size, colors, color_count - 1, last_layout_seed)
		for column in grid_size:
			tile_color_ids[column] = colors[color_count - 1]
	else:
		tile_color_ids = BoardGenerator.generate(grid_size, colors, color_count, last_layout_seed)


func get_board_replay_code() -> String:
	return BoardReplay.new(grid_size, color_count, last_layout_seed, _sprint_tutorial).code()


func _sprint_tutorial_time() -> float:
	# Measure from the starting tile's center to the far row's near edge.
	var distance := (grid_size - 1) * (_arena.tile_size + _arena.tile_gap) - _arena.tile_size * 0.5
	var run_time := distance / _player.run_speed + _player.run_speed / (2.0 * _player.acceleration)
	var sprint_time := distance / _player.sprint_speed + _player.sprint_speed / (2.0 * _player.acceleration)
	return lerpf(sprint_time, run_time, 0.65)


# Run the new phase setup immediately
func _change_phase(next_phase: Phase) -> void:
	phase = next_phase
	seconds_remaining = 0.0
	_phase_just_changed = true
	_process(0.0)


func _finish_round(reason: Result.Reason, tile: Vector2i = Vector2i(-1, -1)) -> void:
	result = Result.new()
	result.target_color_id = target_color_id
	result.selected_tile = tile
	result.reason = reason
	result.memorize_elapsed = memorize_elapsed
	result.move_elapsed = move_elapsed
	_change_phase(Phase.RESULT)


func color_id_at(tile: Vector2i) -> int:
	return _arena.get_tile_color_id(tile)


func _publish_state() -> void:
	_hud.update_round(self, _arena.get_color(target_color_id), _arena.get_color_name(target_color_id))
	state_changed.emit()


func _set_movement_allowed(allowed: bool) -> void:
	movement_allowed = allowed
	_player.controls_enabled = allowed and _player.mouse_captured
	if not _player.controls_enabled:
		_player.velocity.x = 0.0
		_player.velocity.z = 0.0


func _on_player_fell() -> void:
	if phase == Phase.MOVE:
		_finish_round(Result.Reason.FELL)
	# Hold briefly below the board before retrying a failed attempt.
	_player.velocity = Vector3.ZERO
	_player.set_physics_process(false)
	if result == null or not result.passed:
		_fall_retry_remaining = fall_retry_seconds
		_publish_state()


func _on_capture_changed(captured: bool) -> void:
	set_process(captured)
	_set_movement_allowed(movement_allowed)
