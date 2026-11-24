extends Node3D
## Brief world-space confirmation of a correct tile.

const RING_HEIGHT := 0.045
const PULSE_SECONDS := 0.55
const START_SCALE := Vector3(0.52, 0.10, 0.52)
const END_SCALE := Vector3(1.28, 0.10, 1.28)

@onready var _ring: MeshInstance3D = $Ring
@onready var _outline_material := _ring.material_override as StandardMaterial3D
@onready var _highlight_material := $Ring/Highlight.material_override as StandardMaterial3D

var _pulse: Tween


func play_at(feet: Vector3) -> void:
	clear()
	global_position = feet + Vector3.UP * RING_HEIGHT
	_ring.scale = START_SCALE
	_set_opacity(0.0)
	show()
	_pulse = create_tween().set_parallel()
	_pulse.tween_property(_ring, "scale", END_SCALE, PULSE_SECONDS) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pulse.tween_method(_set_opacity, 0.0, 1.0, 0.08)
	_pulse.tween_method(_set_opacity, 1.0, 0.0, PULSE_SECONDS - 0.14).set_delay(0.14)
	_pulse.chain().tween_callback(hide)


func clear() -> void:
	if _pulse != null:
		_pulse.kill()
		_pulse = null
	hide()


func _set_opacity(opacity: float) -> void:
	_outline_material.albedo_color.a = opacity * 0.85
	_highlight_material.albedo_color.a = opacity
