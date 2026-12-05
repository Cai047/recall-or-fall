extends Node3D
class_name SkyArena

## A small, solid practice board floating above the clouds.
## Tile tops are at local y = 0 so any player controller can use this scene.

const BoardMap = preload("res://scripts/board_map.gd")
const BoardTile = preload("res://scripts/board_tile.gd")

const CLOUD_PANORAMA := preload("res://shaders/cloud_panorama.gdshader")
const CLOUDSCAPE := preload("res://assets/environment/cloudscape.jpg")

const HIDDEN_COLOR := Color("828991")

@export_range(1, 7, 1) var grid_size: int = 3
@export_range(1.5, 8.0, 0.1) var tile_size: float = 3.7
@export_range(0.0, 0.12, 0.005) var tile_gap: float = 0.025

const TILE_THICKNESS: float = 0.18
const TOP_THICKNESS: float = 0.012
const TOP_INSET: float = 0.02
const TILE_COLORS: Array[Color] = [
	Color("f20a24"), Color("1cf20b"), Color("3023f5"),
	Color("00e4e7"), Color("f4a1ed"), Color("fff000"),
	Color("eb8b1b"), Color("536b7c"), Color("f8f8f5"),
]
const TILE_NAMES: Array[String] = [
	"Red", "Green", "Blue", "Cyan", "Pink", "Yellow", "Orange", "Slate", "White",
]

# The warm palette uses the same four logical IDs as the regular board. Only their
# appearance and the names shown by the HUD change.
const WARM_COLORS: Array[Color] = [
	Color("a13e34"), Color("dc4a32"), Color("c77b37"), Color("ec907b"),
]
const WARM_NAMES: Array[String] = ["Brick", "Vermilion", "Copper", "Coral"]
var warm_palette := false

var _tiles: Dictionary = {}
var _map := BoardMap.new()
var _has_round_layout := false


func _ready() -> void:
	_map.set_practice_layout(grid_size, TILE_COLORS.size())
	_build_sky()
	_build_board()


func get_arena_width() -> float:
	return grid_size * tile_size + (grid_size - 1) * tile_gap


func get_color_ids() -> PackedInt32Array:
	return PackedInt32Array(range(TILE_COLORS.size()))


func get_color(color_id: int) -> Color:
	if warm_palette and color_id >= 0 and color_id < WARM_COLORS.size():
		return WARM_COLORS[color_id]
	return TILE_COLORS[color_id] if color_id >= 0 and color_id < TILE_COLORS.size() else Color.TRANSPARENT


func get_color_name(color_id: int) -> String:
	if warm_palette and color_id >= 0 and color_id < WARM_NAMES.size():
		return WARM_NAMES[color_id]
	return TILE_NAMES[color_id] if color_id >= 0 and color_id < TILE_NAMES.size() else ""


func get_tile_at_position(world_position: Vector3) -> Vector2i:
	return _map.cell_at(to_local(world_position), tile_size, tile_gap)


# A character's feet can span the narrow seam between two tiles during READY.
func get_nearest_tile(world_position: Vector3) -> Vector2i:
	var local_position := to_local(world_position)
	var nearest := _map.nearest_cell(local_position, tile_size, tile_gap)
	if nearest == BoardMap.INVALID_CELL or _tiles.has(nearest):
		return nearest
	var shortest_distance := INF
	for coords: Vector2i in _tiles:
		var tile: BoardTile = _tiles[coords]
		var distance := local_position.distance_squared_to(tile.position)
		if distance < shortest_distance:
			shortest_distance = distance
			nearest = coords
	return nearest


func get_active_color_ids() -> PackedInt32Array:
	return _map.active_colors()


func get_tile_color(tile_coords: Vector2i) -> Color:
	if not _tiles.has(tile_coords):
		return Color.TRANSPARENT
	return get_color(get_tile_color_id(tile_coords))


func get_tile_color_name(tile_coords: Vector2i) -> String:
	if not _tiles.has(tile_coords):
		return ""
	return get_color_name(get_tile_color_id(tile_coords))


func get_tile_body(tile_coords: Vector2i) -> StaticBody3D:
	return _tiles.get(tile_coords) as StaticBody3D


## A hidden tile keeps its identity. Positions in a seam or outside the
## board map to invalid coordinates and return -1 here.
func get_tile_color_id(tile_coords: Vector2i) -> int:
	return _map.color_at(tile_coords)


func apply_layout(board_size: int, color_ids: PackedInt32Array) -> bool:
	if not _map.replace(board_size, color_ids, TILE_COLORS.size()):
		return false
	var animate_entry := _has_round_layout
	_has_round_layout = true
	grid_size = board_size
	var old_board := get_node("ColorTiles")
	remove_child(old_board)
	old_board.queue_free()
	_tiles.clear()
	_build_board(animate_entry)
	return true


func set_colors_visible(show_colors: bool) -> void:
	for coords in _tiles:
		var tile: StaticBody3D = _tiles[coords]
		var color: Color = get_tile_color(coords) if show_colors else HIDDEN_COLOR
		var frame := tile.get_node("Frame") as MeshInstance3D
		var top := tile.get_node("Top") as MeshInstance3D
		(frame.material_override as StandardMaterial3D).albedo_color = color.darkened(0.38)
		(top.material_override as StandardMaterial3D).albedo_color = color


func keep_matching_tiles(target_color_id: int, falling_player: PhysicsBody3D = null) -> void:
	for coords in _tiles:
		var tile: BoardTile = _tiles[coords]
		var matches := get_tile_color_id(coords) == target_color_id
		tile.collision_layer = 1 if matches else 0
		tile.set_eliminated_visual(not matches)
		if matches and falling_player != null:
			# The player's feet can be on a wrong tile while the capsule
			# overlaps a safe neighbor. Only this board is ignored for the fall.
			falling_player.add_collision_exception_with(tile)


func _build_board(animate_entry: bool = false) -> void:
	var board := Node3D.new()
	board.name = "ColorTiles"
	add_child(board)
	var half_grid: float = (grid_size - 1) * 0.5
	for row in range(grid_size):
		for column in range(grid_size):
			var coords := Vector2i(column, row)
			var color_id := get_tile_color_id(coords)
			if color_id == -1:
				continue
			var color := get_color(color_id)
			var tile := BoardTile.new()
			tile.name = "Tile_%d_%d" % [column, row]
			tile.position = _map.local_center(coords, tile_size, tile_gap)
			tile.collision_layer = 1
			tile.collision_mask = 0
			tile.set_meta("tile_coordinates", coords)
			tile.set_meta("color_name", get_color_name(color_id))

			var collider := CollisionShape3D.new()
			collider.name = "CollisionShape3D"
			var box := BoxShape3D.new()
			box.size = Vector3(tile_size, TILE_THICKNESS, tile_size)
			collider.shape = box
			collider.position.y = -TILE_THICKNESS * 0.5
			tile.add_child(collider)

			# Thin flat panels with fine dark seams match the color-board reference.
			var frame_material := _material(color.darkened(0.38))
			_add_box(tile, Vector3(tile_size, TILE_THICKNESS - TOP_THICKNESS, tile_size),
				Vector3(0.0, -(TILE_THICKNESS + TOP_THICKNESS) * 0.5, 0.0), frame_material).name = "Frame"
			_add_box(tile, Vector3(tile_size - TOP_INSET * 2.0, TOP_THICKNESS,
				tile_size - TOP_INSET * 2.0),
				Vector3(0.0, -TOP_THICKNESS * 0.5, 0.0), _material(color)).name = "Top"

			board.add_child(tile)
			_tiles[coords] = tile
			if animate_entry:
				var distance_from_center := absf(column - half_grid) + absf(row - half_grid)
				tile.play_entry(minf(distance_from_center * 0.025, 0.10))


func _build_sky() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = CLOUD_PANORAMA
	sky_material.set_shader_parameter("sky_panorama", CLOUDSCAPE)
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("d7e9ff")
	environment.ambient_light_energy = 0.35
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world_environment := WorldEnvironment.new()
	world_environment.name = "SkyEnvironment"
	world_environment.environment = environment
	add_child(world_environment)

	var sunlight := DirectionalLight3D.new()
	sunlight.name = "WarmSunlight"
	sunlight.rotation_degrees = Vector3(-53.0, -32.0, 0.0)
	sunlight.light_color = Color("fff4df")
	sunlight.light_energy = 0.7
	sunlight.shadow_enabled = true
	sunlight.directional_shadow_max_distance = 70.0
	add_child(sunlight)


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	material.metallic_specular = 0.0
	return material


func _add_box(parent: Node3D, size: Vector3, center: Vector3,
		material: StandardMaterial3D) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = box
	mesh_instance.material_override = material
	mesh_instance.position = center
	parent.add_child(mesh_instance)
	return mesh_instance
