extends CanvasLayer
## Shows the new control when sprint becomes available.

const SLIDE_DISTANCE := 14.0

@onready var _card: PanelContainer = $Card
@onready var _keycap: TextureRect = $Card/Content/Controls/KeyMotion/Keycap

var _motion: Tween
var _key_press: Tween


func set_unlocked(unlocked: bool) -> void:
	if _motion != null:
		_motion.kill()
		_motion = null
	if _key_press != null:
		_key_press.kill()
		_key_press = null
	if not unlocked:
		_card.hide()
		return

	_keycap.position.y = 0.0
	_keycap.scale = Vector2.ONE
	_keycap.modulate = Color.WHITE
	_set_slide_offset(-SLIDE_DISTANCE)
	_card.modulate.a = 0.0
	_card.show()

	_motion = create_tween()
	_motion.tween_interval(0.16)
	_motion.tween_method(_set_slide_offset, -SLIDE_DISTANCE, 0.0, 0.27) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_motion.parallel().tween_property(_card, "modulate:a", 1.0, 0.22)
	_motion.tween_callback(_animate_shift_key)
	_motion.tween_interval(1.24)
	_motion.tween_property(_card, "modulate:a", 0.0, 0.24)
	_motion.parallel().tween_method(_set_slide_offset, 0.0, -8.0, 0.24)
	_motion.tween_callback(_card.hide)


func _set_slide_offset(offset: float) -> void:
	var anchor_y := _card.get_viewport_rect().size.y * _card.anchor_top
	_card.position.y = anchor_y - _card.size.y * 0.5 + offset


func _animate_shift_key() -> void:
	_key_press = create_tween().set_loops(2)
	_key_press.tween_property(_keycap, "position:y", 6.0, 0.10) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_key_press.parallel().tween_property(_keycap, "modulate", Color(0.90, 0.92, 0.95), 0.10)
	_key_press.parallel().tween_property(_keycap, "scale:y", 0.94, 0.10)
	_key_press.tween_interval(0.10)
	_key_press.tween_property(_keycap, "position:y", 0.0, 0.14) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_key_press.parallel().tween_property(_keycap, "modulate", Color.WHITE, 0.14)
	_key_press.parallel().tween_property(_keycap, "scale:y", 1.0, 0.14)
	_key_press.tween_interval(0.20)
