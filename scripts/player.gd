class_name RecallPlayer
extends CharacterBody3D
## Camera-relative movement with smoothly blended regular and ninja running.
## The controller is intentionally small so Movement/Physics can extend it.

signal mouse_capture_changed(captured: bool)
signal respawned
signal sprint_unlock_changed(unlocked: bool)
signal reset_requested
signal fell

@export var walk_speed: float = 1.8
@export var run_speed: float = 5.2
@export var sprint_speed: float = 6.0
# The game updates this flag from the current board size.
@export var sprint_unlocked: bool = false:
	set(value):
		if sprint_unlocked == value:
			return
		sprint_unlocked = value
		if not value and is_node_ready():
			sprint_blend = 0.0
			animation_tree.set("parameters/Sprint/blend_amount", 0.0)
		sprint_unlock_changed.emit(value)
@export var acceleration: float = 16.0
@export var braking: float = 20.0
@export var turn_smoothing: float = 10.0
@export var animation_smoothing: float = 10.0
@export var walk_animation_speed: float = 1.09
@export var run_animation_speed: float = 1.0
@export var sprint_animation_speed: float = 1.12
@export var gravity: float = 22.0
@export var jump_speed: float = 7.0
@export var respawn_height: float = -14.0
@export var spawn_point: Vector3 = Vector3(0, 0.12, 0)
@export var reset_managed_externally: bool = false

@onready var visual: Node3D = $Visual
@onready var camera_rig: RecallCamera = $CameraRig
@onready var animation_player: AnimationPlayer = $Visual/Character/AnimationPlayer
@onready var animation_tree: AnimationTree = $AnimationTree

var controls_enabled: bool = true
var ui_managed: bool = false
var mouse_captured: bool = false
var locomotion_blend: float = 0.0
var run_blend: float = 0.0
var sprint_blend: float = 0.0
var _has_ground_contact: bool = false
var _falling: bool = false
var _fall_blend: float = 0.0
var _fall_reported: bool = false
var _jump_requested: bool = false


func _ready() -> void:
	floor_snap_length = 0.25
	for animation_name in [&"idle", &"walk_forward", &"run_forward", &"ninja_sprint", &"fall_down"]:
		animation_player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR
	animation_player.stop()
	animation_tree.active = true
	animation_tree.set("parameters/WalkSpeed/scale", walk_animation_speed)
	animation_tree.set("parameters/RunSpeed/scale", run_animation_speed)
	animation_tree.set("parameters/SprintSpeed/scale", sprint_animation_speed)
	set_mouse_captured(not ui_managed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump") and not event.is_echo():
		if controls_enabled and mouse_captured and is_physics_processing() and not get_tree().paused:
			_jump_requested = is_on_floor()
			get_viewport().set_input_as_handled()
		return
	if ui_managed:
		return
	if event.is_action_pressed("release_mouse"):
		set_mouse_captured(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		set_mouse_captured(true)
	elif event.is_action_pressed("reset_player") and not event.is_echo():
		if reset_managed_externally:
			reset_requested.emit()
		else:
			reset_to_spawn()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		set_mouse_captured(false)


func _physics_process(delta: float) -> void:
	var input_vector := Vector2.ZERO
	if controls_enabled and mouse_captured:
		input_vector = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := camera_rig.movement_direction(input_vector)
	# The animation is preserved, but Shift only works after the level unlocks it.
	var wants_sprint := sprint_unlocked and not direction.is_zero_approx() and is_on_floor() and Input.is_action_pressed("sprint")
	var speed := sprint_speed if wants_sprint else run_speed
	var desired := direction * speed
	var rate := acceleration if not direction.is_zero_approx() else braking
	velocity.x = move_toward(velocity.x, desired.x, rate * delta)
	velocity.z = move_toward(velocity.z, desired.z, rate * delta)
	if is_on_floor():
		velocity.y = jump_speed if _jump_requested and controls_enabled and mouse_captured else 0.0
	else:
		velocity.y -= gravity * delta
	_jump_requested = false
	move_and_slide()

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if horizontal_speed > 0.15:
		# Face the actual travel direction, including the brief acceleration turn.
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(velocity.x, velocity.z), 1.0 - exp(-turn_smoothing * delta))
	var grounded := is_on_floor()
	if grounded:
		_has_ground_contact = true
	var blend_weight := 1.0 - exp(-animation_smoothing * delta)
	var target_blend := clampf(horizontal_speed / walk_speed, 0.0, 1.0) if grounded else 0.0
	locomotion_blend = lerpf(locomotion_blend, target_blend, blend_weight)
	var target_run_blend := smoothstep(walk_speed, run_speed, horizontal_speed) if grounded else 0.0
	run_blend = lerpf(run_blend, target_run_blend, blend_weight)
	var target_sprint_blend := 1.0 if wants_sprint and grounded else 0.0
	sprint_blend = lerpf(sprint_blend, target_sprint_blend, blend_weight)
	# A fresh spawn settles onto the tile before an airborne pose can play.
	var falling := _has_ground_contact and not grounded and velocity.y <= 0.0
	if falling and not _falling:
		animation_tree.set("parameters/FallStart/seek_request", 0.0)
	_falling = falling
	_fall_blend = lerpf(_fall_blend, 1.0 if falling else 0.0, blend_weight)
	animation_tree.set("parameters/IdleWalk/blend_amount", locomotion_blend)
	animation_tree.set("parameters/Locomotion/blend_amount", run_blend)
	animation_tree.set("parameters/Sprint/blend_amount", sprint_blend)
	animation_tree.set("parameters/Fall/blend_amount", _fall_blend)
	if global_position.y < respawn_height and not _fall_reported:
		_fall_reported = true
		fell.emit()
		if not reset_managed_externally:
			reset_to_spawn()


func set_mouse_captured(captured: bool) -> void:
	if not captured:
		_jump_requested = false
	mouse_captured = captured
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE
	mouse_capture_changed.emit(captured)


func reset_to_spawn() -> void:
	_jump_requested = false
	_has_ground_contact = false
	_falling = false
	_fall_blend = 0.0
	_fall_reported = false
	global_position = spawn_point
	velocity = Vector3.ZERO
	locomotion_blend = 0.0
	run_blend = 0.0
	sprint_blend = 0.0
	animation_tree.set("parameters/IdleWalk/blend_amount", 0.0)
	animation_tree.set("parameters/Locomotion/blend_amount", 0.0)
	animation_tree.set("parameters/Sprint/blend_amount", 0.0)
	animation_tree.set("parameters/Fall/blend_amount", 0.0)
	reset_physics_interpolation()
	respawned.emit()
