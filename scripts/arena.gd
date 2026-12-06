extends Node3D
class_name SkyArena

## A small, solid practice board floating above the clouds.
## Tile tops are at local y = 0 so any player controller can use this scene.

const BoardMap = preload("res://scripts/board_map.gd")
const BoardTile = preload("res://scripts/board_tile.gd")
const BoardGenerator = preload("res://scripts/board_generator.gd")

const CLOUD_PANORAMA := preload("res://shaders/cloud_panorama.gdshader")
const CLOUDSCAPE := preload("res://assets/environment/cloudscape.jpg")

const HIDDEN_COLOR := Color("828991")
const WHITE_TILE_ID := 8
const SHIFT_LABEL_HEIGHT_RATIO := 46.0 / 720.0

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
var _shift_markers: MultiMeshInstance3D
var _ring_centers := PackedVector3Array()
var _arrow_starts := PackedInt32Array()
var _shift_counts: Array[Label3D] = []
var _displayed_count := 0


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


## A grounded capsule can straddle a seam or overhang the rim of the ring.
## Use its actual supporting floor tiles only if its center missed every tile.
func get_standing_ring_tile(player: CharacterBody3D, target_id: int) -> Vector2i:
	var cell := get_tile_at_position(player.global_position)
	if cell != BoardMap.INVALID_CELL or not player.is_on_floor():
		return cell
	var closest_distance := INF
	var floor_dot := cos(player.floor_max_angle)
	for slide_index in player.get_slide_collision_count():
		var collision := player.get_slide_collision(slide_index)
		for hit in collision.get_collision_count():
			var tile := collision.get_collider(hit) as BoardTile
			if tile == null or collision.get_normal(hit).dot(player.up_direction) < floor_dot:
				continue
			var supported: Vector2i = tile.get_meta("tile_coordinates")
			if get_tile_body(supported) != tile:
				continue
			if get_tile_color_id(supported) == target_id:
				return supported
			var distance := player.global_position.distance_squared_to(tile.global_position)
			if distance < closest_distance or (distance == closest_distance and supported < cell):
				cell = supported
				closest_distance = distance
	return cell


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


func apply_layout(board_size: int, color_ids: PackedInt32Array, decoy_id: int = -1) -> bool:
	if not _map.replace(board_size, color_ids, TILE_COLORS.size(), decoy_id):
		return false
	hide_ring_shift()
	var animate_entry := _has_round_layout
	_has_round_layout = true
	grid_size = board_size
	var old_board := get_node("ColorTiles")
	remove_child(old_board)
	old_board.queue_free()
	_tiles.clear()
	_build_board(animate_entry)
	$Scenery.show()
	return true


func hide_for_endless_intro() -> void:
	$ColorTiles.hide()
	$Scenery.hide()
	hide_ring_shift()
	# The orbit camera can still collide with invisible tiles.
	for tile: BoardTile in _tiles.values():
		tile.collision_layer = 0


func set_colors_visible(show_colors: bool) -> void:
	for coords in _tiles:
		var tile: StaticBody3D = _tiles[coords]
		var color: Color = get_tile_color(coords) if show_colors else HIDDEN_COLOR
		var frame := tile.get_node("Frame") as MeshInstance3D
		var top := tile.get_node("Top") as MeshInstance3D
		(frame.material_override as StandardMaterial3D).albedo_color = color.darkened(0.38)
		(top.material_override as StandardMaterial3D).albedo_color = color


func show_ring_shift(progress: float, displayed_count: int, tile_steps: int) -> void:
	if _shift_markers == null:
		_shift_markers = MultiMeshInstance3D.new()
		_shift_markers.name = "RingShiftArrows"
		# The render-frame shift timer already supplies a continuous position.
		_shift_markers.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_shift_markers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shift_markers.multimesh = MultiMesh.new()
		_shift_markers.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_shift_markers.multimesh.mesh = _make_shift_arrow()
		_shift_markers.hide()
		add_child(_shift_markers)
		RenderingServer.multimesh_set_physics_interpolated(_shift_markers.multimesh.get_rid(), false)
	if not _shift_markers.visible:
		_ring_centers.clear()
		_arrow_starts.clear()
		for cell in BoardGenerator.ring_cells(grid_size):
			if get_tile_color_id(cell) != WHITE_TILE_ID:
				_arrow_starts.append(_ring_centers.size())
			_ring_centers.append(_map.local_center(cell, tile_size, tile_gap) + Vector3.UP * 0.10)
		_shift_markers.multimesh.instance_count = _arrow_starts.size()
		while _shift_counts.size() < _arrow_starts.size():
			var label := Label3D.new()
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.font_size = 64
			label.pixel_size = tile_size * 0.0038
			label.modulate = Color("fff2cc")
			label.outline_modulate = Color("202a30")
			label.outline_size = 10
			label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_shift_markers.add_child(label)
			_shift_counts.append(label)
		for index in _shift_counts.size():
			_shift_counts[index].visible = index < _arrow_starts.size()
		_displayed_count = 0
		_shift_markers.show()
	if displayed_count != _displayed_count:
		for label in _shift_counts:
			label.text = str(displayed_count)
		_displayed_count = displayed_count
	var travel := clampf(progress, 0.0, 1.0) * tile_steps
	var camera := get_viewport().get_camera_3d()
	var height_per_depth := 0.0
	if camera != null:
		height_per_depth = 2.0 * SHIFT_LABEL_HEIGHT_RATIO / camera.get_camera_projection().y.y
	for arrow in _arrow_starts.size():
		var start := _arrow_starts[arrow]
		var point := _ring_point(start, travel)
		var before := _ring_point(start, maxf(0.0, travel - 0.15))
		var after := _ring_point(start, minf(tile_steps, travel + 0.15))
		var direction := after - before
		var yaw := -atan2(direction.z, direction.x)
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * tile_size)
		_shift_markers.multimesh.set_instance_transform(arrow, Transform3D(basis, point))
		var label := _shift_counts[arrow]
		label.position = point + Vector3.UP * tile_size * 0.18
		if camera != null:
			var depth := 1.0 if camera.projection == Camera3D.PROJECTION_ORTHOGONAL else maxf(camera.near, -camera.to_local(label.global_position).z)
			var glyph_height := label.pixel_size * (label.font_size + label.outline_size)
			label.scale = Vector3.ONE * minf(1.0, height_per_depth * depth / glyph_height)
		else:
			label.scale = Vector3.ONE


func _ring_point(start: int, distance: float) -> Vector3:
	var leg := floori(distance)
	var index := (start + leg) % _ring_centers.size()
	return _ring_centers[index].lerp(_ring_centers[(index + 1) % _ring_centers.size()], distance - leg)


func hide_ring_shift() -> void:
	if _shift_markers != null:
		_shift_markers.hide()


func shift_ring_colors(layout: PackedInt32Array, decoy_id: int, tile_steps: int) -> PackedInt32Array:
	var ring := BoardGenerator.ring_cells(grid_size)
	var shifted := layout.duplicate()
	for index in ring.size():
		var source := ring[index]
		var destination := ring[(index + tile_steps) % ring.size()]
		shifted[destination.y * grid_size + destination.x] = layout[source.y * grid_size + source.x]
	_map.replace(grid_size, shifted, TILE_COLORS.size(), decoy_id)
	for cell in ring:
		_tiles[cell].set_meta("color_name", get_tile_color_name(cell))
	return shifted


# An unlit gold arrow with a dark rim reads at shallow camera angles on gray ice.
func _make_shift_arrow() -> ImmediateMesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := ImmediateMesh.new()
	var left := Vector2(-0.34, -0.075)
	var right := Vector2(-0.34, 0.075)
	var base_left := Vector2(0.015, left.y)
	var base_right := Vector2(0.015, right.y)
	var vertices := PackedVector2Array([
		left, right, base_right, left, base_right, base_left,
		Vector2(0.013, -0.23), Vector2(0.34, 0.0), Vector2(0.013, 0.23),
	])
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for face in 2:
		var scale_factor := 1.22 if face == 0 else 1.0
		var y := 0.0 if face == 0 else 0.005
		mesh.surface_set_color(Color("222e35") if face == 0 else Color("ffdd89"))
		for vertex in vertices:
			mesh.surface_add_vertex(Vector3(vertex.x * scale_factor, y, vertex.y * scale_factor))
	mesh.surface_end()
	return mesh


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
