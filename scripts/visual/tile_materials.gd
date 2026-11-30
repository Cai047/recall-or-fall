
extends RefCounted
## Author: Yourui Yang
## Technical Art - Tile materials and target highlights.

const FRAME_ROUGHNESS := 0.85
const TOP_ROUGHNESS := 0.72
const HIGHLIGHT_COLOR := Color("ffd166")


static func update_tile(
	tile: StaticBody3D,
	highlighted: bool
) -> void:
	if not is_instance_valid(tile):
		return

	var frame := tile.get_node_or_null("Frame") as MeshInstance3D
	var top := tile.get_node_or_null("Top") as MeshInstance3D

	if frame == null or top == null:
		return

	var frame_material := frame.material_override as StandardMaterial3D
	var top_material := top.material_override as StandardMaterial3D

	if frame_material == null or top_material == null:
		return

	frame_material.roughness = FRAME_ROUGHNESS
	frame_material.metallic_specular = 0.12

	top_material.roughness = TOP_ROUGHNESS
	top_material.metallic_specular = 0.12

	frame_material.emission_enabled = highlighted
	frame_material.emission = HIGHLIGHT_COLOR
	frame_material.emission_energy_multiplier = 0.55

	top_material.emission_enabled = highlighted
	top_material.emission = top_material.albedo_color
	top_material.emission_energy_multiplier = 0.18


static func update_board(
	arena: SkyArena,
	target_color_id: int = -1,
	show_highlights: bool = false
) -> void:
	for row in range(arena.grid_size):
		for column in range(arena.grid_size):
			var coords := Vector2i(column, row)
			var tile := arena.get_tile_body(coords)

			if tile == null:
				continue

			var highlighted := (
				show_highlights
				and target_color_id >= 0
				and tile.collision_layer != 0
				and arena.get_tile_color_name(coords)
					== arena.get_color_name(target_color_id)
			)

			update_tile(tile, highlighted)
