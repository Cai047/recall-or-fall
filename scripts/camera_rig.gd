class_name RecallCamera
extends Node3D
## Free orbit with exponential smoothing, following the tutorial's yaw/pitch idea.

@export var mouse_sensitivity: float = 0.0025
@export var smoothing: float = 18.0
@export var minimum_pitch: float = -65.0
@export var maximum_pitch: float = 15.0
@export var initial_pitch: float = -18.0
@export var initial_yaw: float = 0.0

@onready var yaw_pivot: Node3D = $Yaw
@onready var pitch_pivot: SpringArm3D = $Yaw/Pitch

var _target_yaw: float
var _target_pitch: float
var look_enabled: bool = true


func _ready() -> void:
	_target_yaw = deg_to_rad(initial_yaw)
	_target_pitch = deg_to_rad(initial_pitch)
	yaw_pivot.rotation.y = _target_yaw
	pitch_pivot.rotation.x = _target_pitch
	pitch_pivot.add_excluded_object((get_parent() as PhysicsBody3D).get_rid())


func _unhandled_input(event: InputEvent) -> void:
	if look_enabled and event is InputEventMouseMotion and get_parent().get("mouse_captured"):
		_target_yaw = wrapf(_target_yaw - event.screen_relative.x * mouse_sensitivity, -PI, PI)
		_target_pitch = clampf(_target_pitch - event.screen_relative.y * mouse_sensitivity, deg_to_rad(minimum_pitch), deg_to_rad(maximum_pitch))


func _physics_process(delta: float) -> void:
	var weight := 1.0 - exp(-smoothing * delta)
	yaw_pivot.rotation.y = lerp_angle(yaw_pivot.rotation.y, _target_yaw, weight)
	pitch_pivot.rotation.x = lerp_angle(pitch_pivot.rotation.x, _target_pitch, weight)


func movement_direction(input_vector: Vector2) -> Vector3:
	return yaw_pivot.global_basis * Vector3(input_vector.x, 0, input_vector.y)
