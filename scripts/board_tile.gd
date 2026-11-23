extends StaticBody3D
## Moves the tile's two meshes while the arena controls its collision layer.

const DROP_DISTANCE := 2.6
const DROP_SECONDS := 0.42
const DROP_FADE_DELAY := 0.10
const ENTRY_DISTANCE := 0.16
const ENTRY_SECONDS := 0.38

@onready var _surfaces: Array[MeshInstance3D] = [$Frame, $Top]

var _rest_heights: Array[float] = []
var _motion: Tween
var _eliminated: bool = false


func _ready() -> void:
	for surface in _surfaces:
		_rest_heights.append(surface.position.y)


func play_entry(delay: float) -> void:
	_stop_motion()
	_motion = create_tween().set_parallel()
	for index in _surfaces.size():
		var surface := _surfaces[index]
		var rest_height := _rest_heights[index]
		surface.position.y = rest_height - ENTRY_DISTANCE
		_motion.tween_property(surface, "position:y", rest_height, ENTRY_SECONDS) \
			.set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func set_eliminated_visual(eliminated: bool) -> void:
	if _eliminated == eliminated:
		return
	_eliminated = eliminated
	_stop_motion()
	if not eliminated:
		_restore_surfaces()
		return

	_motion = create_tween().set_parallel()
	for index in _surfaces.size():
		var surface := _surfaces[index]
		var material := surface.material_override as StandardMaterial3D
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_motion.tween_property(surface, "position:y", _rest_heights[index] - DROP_DISTANCE, DROP_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_motion.tween_property(material, "albedo_color:a", 0.0, DROP_SECONDS - DROP_FADE_DELAY) \
			.set_delay(DROP_FADE_DELAY)
	_motion.chain().tween_callback(hide)


func _restore_surfaces() -> void:
	for index in _surfaces.size():
		var surface := _surfaces[index]
		var material := surface.material_override as StandardMaterial3D
		surface.position.y = _rest_heights[index]
		material.albedo_color.a = 1.0
		material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	show()


func _stop_motion() -> void:
	if _motion != null:
		_motion.kill()
		_motion = null
