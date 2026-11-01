class_name RecallPlayer
extends CharacterBody3D
## Camera-relative walking; the visual uses Johnny Rouddro's Godot-Chan asset.
## The controller is intentionally small so Movement/Physics can extend it.

signal mouse_capture_changed(captured: bool)
signal respawned

@export var walk_speed: float = 2.8
@export var acceleration: float = 12.0
@export var braking: float = 16.0
@export var turn_smoothing: float = 12.0
@export var gravity: float = 22.0
@export var respawn_height: float = -14.0
@export var spawn_point: Vector3 = Vector3(0, 0.12, 0)

@onready var visual: Node3D = $Visual
@onready var camera_rig: RecallCamera = $CameraRig
@onready var animation_player: AnimationPlayer = $Visual/Character/AnimationPlayer

var controls_enabled: bool = true
var mouse_captured: bool = false
var _animation: StringName = &""


func _ready() -> void:
	floor_snap_length = 0.25
	for animation_name in [&"idle", &"walk"]:
		animation_player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR
	_play_animation(&"idle")
	set_mouse_captured(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("release_mouse"):
		set_mouse_captured(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		set_mouse_captured(true)
	elif event.is_action_pressed("reset_player"):
		reset_to_spawn()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		set_mouse_captured(false)


func _physics_process(delta: float) -> void:
	var input_vector := Vector2.ZERO
	if controls_enabled and mouse_captured:
		input_vector = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := camera_rig.movement_direction(input_vector)
	var desired := direction * walk_speed
	var rate := acceleration if not direction.is_zero_approx() else braking
	velocity.x = move_toward(velocity.x, desired.x, rate * delta)
	velocity.z = move_toward(velocity.z, desired.z, rate * delta)
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= gravity * delta
	move_and_slide()

	if not direction.is_zero_approx():
		# This model, as in the tutorial, faces local +Z.
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(direction.x, direction.z), 1.0 - exp(-turn_smoothing * delta))
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horizontal_speed > 0.12:
		_play_animation(&"walk")
		animation_player.speed_scale = clampf(horizontal_speed / 1.8, 0.25, 1.7)
	else:
		_play_animation(&"idle")
		animation_player.speed_scale = 1.0
	if global_position.y < respawn_height:
		reset_to_spawn()


func set_mouse_captured(captured: bool) -> void:
	mouse_captured = captured
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE
	mouse_capture_changed.emit(captured)


func reset_to_spawn() -> void:
	global_position = spawn_point
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	respawned.emit()


func _play_animation(animation_name: StringName) -> void:
	if _animation == animation_name:
		return
	_animation = animation_name
	animation_player.play(animation_name, 0.18)
