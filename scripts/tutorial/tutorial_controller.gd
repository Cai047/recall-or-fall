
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
const MEMORIZE_SECONDS := 8.0
const RECALL_SECONDS := 12.0

enum Step {
	WELCOME,
	MOVEMENT,
	MEMORIZE,
	RECALL,
	FAILED,
	COMPLETE
}

signal step_changed(new_step: int)
signal tutorial_completed
signal exit_requested(start_game: bool)
var ui_managed: bool = false

@onready var arena: SkyArena = $Arena
@onready var player: RecallPlayer = $Player

var step: Step = Step.WELCOME
var remaining: float = 0.0

var _hud: TutorialHUD

var _start_position: Vector3
var _start_yaw: float
var _start_pitch: float

var _moved := false
var _looked := false

var _retry_movement := false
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

	reset_tutorial()


func _reset_board() -> void:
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
	player.set_physics_process(true)

	player.sprint_unlocked = false


func reset_tutorial() -> void:
	_moved = false
	_looked = false
	_retry_movement = false
	_failure_message = ""

	_reset_board()

	remaining = 0.0

	_change_step(Step.WELCOME)


func _begin_movement() -> void:
	_reset_board()

	_start_position = player.global_position

	_start_yaw = (
		player.camera_rig.yaw_pivot.rotation.y
	)

	_start_pitch = (
		player.camera_rig.pitch_pivot.rotation.x
	)

	_moved = false
	_looked = false

	_change_step(Step.MOVEMENT)


func _begin_memorize() -> void:
	_reset_board()

	remaining = MEMORIZE_SECONDS

	_change_step(Step.MEMORIZE)


func _begin_recall() -> void:
	arena.set_colors_visible(false)

	# Never reveal the target during the challenge.
	Materials.update_board(arena)

	remaining = RECALL_SECONDS

	_change_step(Step.RECALL)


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

			if remaining <= 0.0:
				_check_answer()

	_refresh_hud()


func _check_movement() -> void:
	var offset := (
		player.global_position - _start_position
	)

	var distance := Vector2(
		offset.x,
		offset.z
	).length()

	_moved = _moved or distance >= 1.0

	var current_yaw := (
		player.camera_rig.yaw_pivot.rotation.y
	)

	var current_pitch := (
		player.camera_rig.pitch_pivot.rotation.x
	)

	var yaw_difference := absf(
		angle_difference(
			_start_yaw,
			current_yaw
		)
	)

	var pitch_difference := absf(
		current_pitch - _start_pitch
	)

	_looked = (
		_looked
		or yaw_difference >= 0.15
		or pitch_difference >= 0.15
	)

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

		remaining = 0.0

		_change_step(Step.COMPLETE)

		tutorial_completed.emit()

	else:
		_fail(
			"Stand on a red tile before the timer ends."
		)


func _on_player_fell() -> void:
	if step in [Step.MOVEMENT, Step.RECALL]:
		_fail_after_fall.call_deferred()


func _fail_after_fall() -> void:
	if step in [Step.MOVEMENT, Step.RECALL]:
		_fail("You fell off the board.")


func _fail(message: String) -> void:
	_retry_movement = step == Step.MOVEMENT

	_failure_message = message

	remaining = 0.0

	_reset_board()

	_change_step(Step.FAILED)


func retry_step() -> void:
	match step:
		Step.WELCOME:
			reset_tutorial()

		Step.MOVEMENT:
			_begin_movement()

		Step.FAILED:
			if _retry_movement:
				_begin_movement()
			else:
				_begin_memorize()

		Step.MEMORIZE, Step.RECALL, Step.COMPLETE:
			_begin_memorize()


func _change_step(new_step: Step) -> void:
	step = new_step

	_update_movement()

	_refresh_hud()

	step_changed.emit(step)


func _update_movement() -> void:
	player.controls_enabled = (
		player.mouse_captured
		and step in [Step.MOVEMENT, Step.RECALL]
	)

	if not player.controls_enabled and (not ui_managed or step not in [Step.MOVEMENT, Step.RECALL]):
		player.velocity.x = 0.0
		player.velocity.z = 0.0


func _on_capture_changed(_captured: bool) -> void:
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
				Step.WELCOME:
					_begin_movement()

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
		Step.WELCOME:
			_hud.show_step(
				"1 / 4 - Welcome",
				"Remember the colored tiles. When they turn gray, find the requested color. Press Enter to begin.",
				0.0
			)

		Step.MOVEMENT:
			var movement_hint := (
				"Done" if _moved
				else "Move at least one meter"
			)

			var camera_hint := (
				"Done" if _looked
				else "Move your mouse to look around"
			)

			_hud.show_step(
				"2 / 4 - Movement and Camera",
				"%s / Arrows: %s\nMouse: %s   |   %s: Jump" % [
					_movement_keys(),
					movement_hint,
					camera_hint,
					_key_name("jump")
				],
				25.0
			)

		Step.MEMORIZE:
			_hud.show_step(
				"3 / 4 - Memorize (%ds)" % ceili(remaining),
				"Remember the locations of the RED tiles. Look around carefully.",
				50.0 + (
					1.0 - remaining / MEMORIZE_SECONDS
				) * 25.0
			)

		Step.RECALL:
			_hud.show_step(
				"4 / 4 - Recall (%ds)" % ceili(remaining),
				"Target: RED. Land on a red tile before time runs out.",
				75.0 + (
					1.0 - remaining / RECALL_SECONDS
				) * 25.0
			)

		Step.FAILED:
			_hud.show_step(
				"Try Again",
				_failure_message + " Press " + _key_name("reset_player") + " or Enter to retry.",
				25.0 if _retry_movement else 50.0,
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
