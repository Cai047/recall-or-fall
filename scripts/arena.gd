extends Node3D
class_name SkyArena

## A small, solid practice board floating above the clouds.
## Tile tops are at local y = 0 so any player controller can use this scene.

const BoardTile = preload("res://scripts/board_tile.gd")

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

var _tiles: Dictionary = {}
var _tile_color_ids := PackedInt32Array()


func _ready() -> void:
	_build_sky()
	_build_board()
	_build_clouds()


func get_arena_width() -> float:
	return grid_size * tile_size + (grid_size - 1) * tile_gap


func get_color_ids() -> PackedInt32Array:
	return PackedInt32Array(range(TILE_COLORS.size()))


func get_color(color_id: int) -> Color:
	return TILE_COLORS[color_id] if color_id >= 0 and color_id < TILE_COLORS.size() else Color.TRANSPARENT


func get_color_name(color_id: int) -> String:
	return TILE_NAMES[color_id] if color_id >= 0 and color_id < TILE_NAMES.size() else ""


func get_tile_at_position(world_position: Vector3) -> Vector2i:
	var local_position: Vector3 = to_local(world_position)
	var pitch: float = tile_size + tile_gap
	var half_grid: float = (grid_size - 1) * 0.5
	var column: int = roundi(local_position.x / pitch + half_grid)
	var row: int = roundi(local_position.z / pitch + half_grid)
	if column < 0 or column >= grid_size or row < 0 or row >= grid_size:
		return Vector2i(-1, -1)
	var center_x: float = (column - half_grid) * pitch
	var center_z: float = (row - half_grid) * pitch
	if absf(local_position.x - center_x) > tile_size * 0.5:
		return Vector2i(-1, -1)
	if absf(local_position.z - center_z) > tile_size * 0.5:
		return Vector2i(-1, -1)
	return Vector2i(column, row)


func get_tile_color(tile_coords: Vector2i) -> Color:
	if not _tiles.has(tile_coords):
		return Color.TRANSPARENT
	return get_color(_color_index(tile_coords))


func get_tile_color_name(tile_coords: Vector2i) -> String:
	if not _tiles.has(tile_coords):
		return ""
	return get_color_name(_color_index(tile_coords))


func get_tile_body(tile_coords: Vector2i) -> StaticBody3D:
	return _tiles.get(tile_coords) as StaticBody3D


func _color_index(tile_coords: Vector2i) -> int:
	if not _tile_color_ids.is_empty():
		return _tile_color_ids[tile_coords.y * grid_size + tile_coords.x]
	return (tile_coords.y * grid_size + tile_coords.x) % TILE_COLORS.size()


func apply_layout(board_size: int, color_ids: PackedInt32Array) -> bool:
	if board_size < 1 or color_ids.size() != board_size * board_size:
		return false
	for color_id in color_ids:
		if color_id < 0 or color_id >= TILE_COLORS.size():
			return false
	var animate_entry := not _tile_color_ids.is_empty()
	grid_size = board_size
	_tile_color_ids = color_ids.duplicate()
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


func keep_matching_tiles(target_color_id: int) -> void:
	for coords in _tiles:
		var tile: BoardTile = _tiles[coords]
		var matches := _color_index(coords) == target_color_id
		tile.collision_layer = 1 if matches else 0
		tile.set_eliminated_visual(not matches)


func _build_board(animate_entry: bool = false) -> void:
	var board := Node3D.new()
	board.name = "ColorTiles"
	add_child(board)
	var half_grid: float = (grid_size - 1) * 0.5
	var pitch: float = tile_size + tile_gap
	for row in range(grid_size):
		for column in range(grid_size):
			var coords := Vector2i(column, row)
			var color_id := _color_index(coords)
			var color := get_color(color_id)
			var tile := BoardTile.new()
			tile.name = "Tile_%d_%d" % [column, row]
			tile.position = Vector3((column - half_grid) * pitch, 0.0, (row - half_grid) * pitch)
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
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("69b6e8")
	sky_material.sky_horizon_color = Color("d4edf9")
	sky_material.ground_horizon_color = Color("d4edf9")
	sky_material.ground_bottom_color = Color("a1cfe5")
	sky_material.sky_curve = 0.18
	sky_material.sun_angle_max = 12.0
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


func _build_clouds() -> void:
	var clouds := Node3D.new()
	clouds.name = "CloudsBelow"
	add_child(clouds)
	var cloud_material := _material(Color("f6fbff"))
	cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var cloud_mesh := SphereMesh.new()
	cloud_mesh.radius = 1.0
	cloud_mesh.height = 2.0
	cloud_mesh.radial_segments = 20
	cloud_mesh.rings = 10
	var cluster_positions: Array[Vector3] = [
		Vector3(-21.0, -9.0, -19.0), Vector3(21.0, -7.0, -24.0),
		Vector3(-22.0, -11.0, 15.0), Vector3(23.0, -13.0, 13.0),
		Vector3(1.0, -15.0, -42.0), Vector3(-5.0, -17.0, 36.0),
	]
	var puff_offsets: Array[Vector3] = [
		Vector3(-5.0, -0.35, 0.3), Vector3(-2.5, 0.05, -0.25),
		Vector3(0.0, 0.2, 0.0), Vector3(3.0, -0.1, 0.3),
		Vector3(5.5, -0.4, -0.1), Vector3(0.8, -0.25, 1.8),
	]
	for cluster_index in range(cluster_positions.size()):
		var cluster := Node3D.new()
		cluster.position = cluster_positions[cluster_index]
		cluster.rotation.y = cluster_index * 0.7
		clouds.add_child(cluster)
		for puff_index in range(puff_offsets.size()):
			var puff := MeshInstance3D.new()
			puff.mesh = cloud_mesh
			puff.material_override = cloud_material
			puff.position = puff_offsets[puff_index]
			var height: float = 1.0 + (puff_index % 3) * 0.3
			puff.scale = Vector3(3.8, height, 2.7)
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cluster.add_child(puff)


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
