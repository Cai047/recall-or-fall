
extends CanvasLayer
## Author: Yourui Yang
## Technical Art - Runtime visual integration.

const Materials = preload(
	"res://scripts/visual/tile_materials.gd"
)

const Graphics = preload(
	"res://scripts/visual/graphics_settings.gd"
)

var _arena: SkyArena
var _round: RoundController
var _quality: int
var _status: Label
var ui_managed: bool = false


func _ready() -> void:
	layer = 5

	if not ui_managed:
		_create_status_label()
	_connect_game.call_deferred()


func _connect_game() -> void:
	var game := get_parent()

	_arena = game.get_node_or_null("Arena") as SkyArena

	_round = game.get_node_or_null(
		"RoundController"
	) as RoundController

	if _arena == null:
		push_warning("VisualManager: Arena not found.")
		return

	if not ui_managed:
		_quality = Graphics.load_quality()
		Graphics.apply(_arena, _quality)

	if _round != null:
		_round.state_changed.connect(_update_round_visuals)
		_update_round_visuals()
	else:
		Materials.update_board(_arena)

	_refresh_status()


func _update_round_visuals() -> void:
	if not is_instance_valid(_arena):
		return

	var reveal_target := (
		_round.phase == RoundController.Phase.RESULT
		and _round.result != null
	)

	Materials.update_board(
		_arena,
		_round.target_color_id,
		reveal_target
	)


func _create_status_label() -> void:
	_status = Label.new()

	_status.set_anchors_and_offsets_preset(
		Control.PRESET_TOP_RIGHT
	)

	_status.offset_left = -330
	_status.offset_right = -24
	_status.offset_top = 24
	_status.offset_bottom = 80

	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", Color.WHITE)
	_status.add_theme_color_override("font_shadow_color", Color.BLACK)

	_status.add_theme_constant_override("shadow_offset_x", 2)
	_status.add_theme_constant_override("shadow_offset_y", 2)

	add_child(_status)


func _refresh_status() -> void:
	if not is_instance_valid(_status):
		return
	_status.text = (
		"F2: Graphics - "
		+ Graphics.get_quality_name(_quality)
	)

	if _round != null:
		_status.text += "\nF1: Tutorial"


func _input(event: InputEvent) -> void:
	if ui_managed:
		return
	if not is_instance_valid(_arena):
		return

	if not event is InputEventKey:
		return

	if not event.pressed or event.echo:
		return

	match event.keycode:
		KEY_F2:
			_quality = (_quality + 1) % 3

			Graphics.apply(_arena, _quality)

			var error := Graphics.save_quality(_quality)

			_refresh_status()

			if error != OK:
				_status.text += "\nSettings not saved"

			get_viewport().set_input_as_handled()

		KEY_F1:
			if _round != null:
				get_viewport().set_input_as_handled()

				get_tree().change_scene_to_file(
					"res://scenes/tutorial.tscn"
				)
