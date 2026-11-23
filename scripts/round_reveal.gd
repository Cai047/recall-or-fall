extends CanvasLayer
## Visually covers the respawn using the round's own countdown.

const DARKEN_SECONDS := 0.20
const REVEAL_SECONDS := 0.32

@onready var _shade: ColorRect = $Shade

var _reveal: Tween


func darken_before_restart(seconds_left: float) -> void:
	if seconds_left >= DARKEN_SECONDS:
		return
	_stop_reveal()
	_shade.modulate.a = 1.0 - smoothstep(0.0, DARKEN_SECONDS, seconds_left)


func reveal_board() -> void:
	_stop_reveal()
	if is_zero_approx(_shade.modulate.a):
		return
	_reveal = create_tween()
	_reveal.tween_property(_shade, "modulate:a", 0.0, REVEAL_SECONDS) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_reveal() -> void:
	if _reveal != null:
		_reveal.kill()
		_reveal = null
