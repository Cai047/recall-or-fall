
extends Node3D
## Author: Yourui Yang
## Onboarding - Independent tutorial state machine.

const TutorialHUD = preload(
	"res://scripts/tutorial/tutorial_hud.gd"
)

const Materials = preload(
	"res://scripts/visual/tile_materials.gd"
)

const MAIN_SCENE := "res://scenes/enhanced_main.tscn"

const BOARD_LAYOUT := [
	1, 0, 2,
	2, 1, 0,
	0, 2, 1
]

const TARGET_COLOR := 0
const MEMORIZE_SECONDS := 6.0
const RECALL_SECONDS := 5.0
const WALK_DISTANCE := 1.0
const LOOK_ANGLE := 0.15

enum Step {
	MOVEMENT,
	MEMORIZE,
	RECALL,
	FAILED,
	COMPLETE
}

signal step_changed(new_step: int)
signal recall_clock_changed(seconds_left: float)
signal restart_countdown_changed(seconds_left: float)
signal tutorial_completed
signal exit_requested(start_game: bool)
var ui_managed: bool = false

@onready var arena: SkyArena = $Arena
@onready var player: RecallPlayer = $Player

var step: Step = Step.MOVEMENT
var remaining: float = 0.0

var _hud: TutorialHUD

var _start_position: Vector3
var _start_yaw: float
var _start_pitch: float
var _moved := false
var _looked := false

var _retry_movement := false
var _waiting_to_respawn := false
var _failure_message := ""


func _ready() -> void:
	_hud = TutorialHUD.new()
	add_child(_hud)

	player.reset_managed_externally = true

	player.reset_requested.connect(retry_step)
	player.fell.connect(_on_player_fell)

	player.mouse_capture_changed.connect(
		_on_capture_changed
	)

	$RoundAudio.bind_player(player)
	reset_tutorial()


func _reset_board() -> void:
	_waiting_to_respawn = false
	arena.apply_layout(
		3,
		PackedInt32Array(BOARD_LAYOUT)
	)

	arena.set_colors_visible(true)

	Materials.update_board(arena)

	var center_tile := arena.get_tile_body(
		Vector2i(1, 1)
	)

	player.spawn_point = (
		center_tile.global_position
		+ Vector3.UP * 0.12
	)

	player.reset_to_spawn()
	player.set_physics_process(player.mouse_captured)

	player.sprint_unlocked = false


func reset_tutorial() -> void:
	_retry_movement = false
	_failure_message = ""
	_begin_movement()


func _begin_movement() -> void:
	_reset_board()
	remaining = 0.0

	_start_position = player.global_position
	_start_yaw = player.camera_rig.yaw_pivot.rotation.y
	_start_pitch = player.camera_rig.pitch_pivot.rotation.x
	_moved = false
	_looked = false

	_change_step(Step.MOVEMENT)


func _begin_memorize() -> void:
	remaining = MEMORIZE_SECONDS

	_change_step(Step.MEMORIZE)


func _begin_recall() -> void:
	arena.set_colors_visible(false)

	# Never reveal the target during the challenge.
	Materials.update_board(arena)

	remaining = RECALL_SECONDS

	_change_step(Step.RECALL)
	recall_clock_changed.emit(remaining)


func _process(delta: float) -> void:
	if not player.mouse_captured:
		return

	match step:
		Step.MOVEMENT:
			_check_movement()

		Step.MEMORIZE:
			remaining = maxf(
				0.0,
				remaining - delta
			)

			if remaining <= 0.0:
				_begin_recall()

		Step.RECALL:
			remaining = maxf(
				0.0,
				remaining - delta
			)
			recall_clock_changed.emit(remaining)
			if remaining <= 0.0:
				_check_answer()

		Step.FAILED:
			remaining = maxf(0.0, remaining - delta)
			if _waiting_to_respawn:
				restart_countdown_changed.emit(remaining)
				if remaining == 0.0:
					retry_step()
			elif remaining == 0.0:
				_start_respawn_countdown()

	_refresh_hud()


func _check_movement() -> void:
	var offset := player.global_position - _start_position
	_moved = _moved or Vector2(offset.x, offset.z).length() >= WALK_DISTANCE
	var yaw_change := angle_difference(_start_yaw, player.camera_rig.yaw_pivot.rotation.y)
	var pitch_change := player.camera_rig.pitch_pivot.rotation.x - _start_pitch
	_looked = _looked or maxf(absf(yaw_change), absf(pitch_change)) >= LOOK_ANGLE
	if _moved and _looked and player.is_on_floor():
		_begin_memorize()


func is_correct_tile(
	coords: Vector2i,
	grounded: bool
) -> bool:
	if not grounded:
		return false

	if arena.get_tile_body(coords) == null:
		return false

	return (
		arena.get_tile_color_name(coords)
		== arena.get_color_name(TARGET_COLOR)
	)


func _check_answer() -> void:
	var coords := arena.get_tile_at_position(
		player.global_position
	)

	if is_correct_tile(
		coords,
		player.is_on_floor()
	):
		arena.set_colors_visible(true)

		arena.keep_matching_tiles(TARGET_COLOR)

		Materials.update_board(
			arena,
			TARGET_COLOR,
			true
		)

		var feet := player.global_position
		feet.y = arena.get_tile_body(coords).global_position.y
		$SuccessFeedback.play_at(feet)
		remaining = 0.0

		_change_step(Step.COMPLETE)

		tutorial_completed.emit()

	else:
		_fail(
			"Stand on a red tile before the timer ends."
		)


func _on_player_fell() -> void:
	if _can_walk():
		_fail("You fell off the board.")
	if step == Step.FAILED and not _waiting_to_respawn:
		_start_respawn_countdown()


func _start_respawn_countdown() -> void:
	_waiting_to_respawn = true
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	remaining = RoundController.DEFAULT_FALL_RETRY_SECONDS


func _fail(message: String) -> void:
	_retry_movement = step == Step.MOVEMENT
	_failure_message = message
	remaining = RoundController.FAILURE_FALL_TIMEOUT
	arena.set_colors_visible(true)
	arena.keep_matching_tiles(-1)
	Materials.update_board(arena)
	_change_step(Step.FAILED)


func retry_step() -> void:
	if step == Step.MOVEMENT or (step == Step.FAILED and _retry_movement):
		_begin_movement()
	else:
		_reset_board()
		_begin_memorize()


func _change_step(new_step: Step) -> void:
	step = new_step

	_update_movement()

	_refresh_hud()

	step_changed.emit(step)


func _can_walk() -> bool:
	return step in [Step.MOVEMENT, Step.MEMORIZE, Step.RECALL]


func _update_movement() -> void:
	var can_walk := _can_walk()
	player.controls_enabled = player.mouse_captured and can_walk
	if not player.controls_enabled and (not ui_managed or not can_walk):
		player.velocity.x = 0.0
		player.velocity.z = 0.0


func _on_capture_changed(captured: bool) -> void:
	player.set_physics_process(captured and not _waiting_to_respawn)
	_update_movement()
	_refresh_hud()


func _input(event: InputEvent) -> void:
	if ui_managed and get_tree().paused:
		return
	if not event is InputEventKey:
		return

	if not event.pressed or event.echo:
		return
	if ui_managed and event.is_action_pressed("reset_player"):
		get_viewport().set_input_as_handled()
		retry_step()
		return

	match event.keycode:
		KEY_F1:
			get_viewport().set_input_as_handled()
			_exit_tutorial()

		KEY_T:
			if not ui_managed:
				get_viewport().set_input_as_handled()
				reset_tutorial()

		KEY_ENTER:
			get_viewport().set_input_as_handled()

			if not player.mouse_captured:
				return

			match step:
				Step.FAILED:
					retry_step()

				Step.COMPLETE:
					_exit_tutorial(true)


func _exit_tutorial(start_game: bool = false) -> void:
	if ui_managed:
		exit_requested.emit(start_game)
	else:
		get_tree().change_scene_to_file(MAIN_SCENE)


func _refresh_hud() -> void:
	if not is_instance_valid(_hud):
		return

	if not player.mouse_captured:
		_hud.show_step(
			"Paused",
			"Click inside the game to resume.",
			0.0
		)

		return

	match step:
		Step.MOVEMENT:
			_hud.show_step(
				"1 / 3 - Walk and look around",
				"%s\n%s" % [
					"Walk: Done" if _moved else "Walk a few steps with %s or the arrow keys." % _movement_keys(),
					"Look around: Done" if _looked else "Look around with the mouse."
				],
				0.0
			)

		Step.MEMORIZE:
			_hud.show_step(
				"2 / 3 - Memorize (%ds)" % ceili(remaining),
				"Remember where the red tiles are. You can move and look around.",
				lerpf(66.7, 33.3, remaining / MEMORIZE_SECONDS)
			)

		Step.RECALL:
			_hud.show_step(
				"3 / 3 - Recall (%ds)" % ceili(remaining),
				"Target: RED. Stand on a red tile when time runs out.",
				lerpf(100.0, 66.7, remaining / RECALL_SECONDS)
			)

		Step.FAILED:
			_hud.show_step(
				"Trying again…",
				_failure_message + " Restarting automatically.",
				0.0 if _retry_movement else 33.3,
				false,
				true
			)

		Step.COMPLETE:
			_hud.show_step(
				"Tutorial Complete!",
				"Great job! You found the correct color. Press Enter to start the main game.",
				100.0,
				true
			)

func _key_name(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return OS.get_keycode_string(event.physical_keycode if event.physical_keycode else event.keycode)
	return "?"

func _movement_keys() -> String:
	return "%s %s %s %s" % [_key_name("move_forward"), _key_name("move_left"), _key_name("move_backward"), _key_name("move_right")]

func refresh_controls() -> void:
	_hud.refresh_controls()
	_refresh_hud()
