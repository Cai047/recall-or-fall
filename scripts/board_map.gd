extends RefCounted
## Owns tile identities and their horizontal footprints in arena-local space.
## Rendering, target selection and round checks can all query the same map.

const INVALID_CELL := Vector2i(-1, -1)

var side: int
var _ids := PackedInt32Array()
var _colors_present := PackedInt32Array()


func replace(board_side: int, ids: PackedInt32Array, palette_size: int, decoy_id: int = -1) -> bool:
	if board_side < 1 or ids.size() != board_side * board_side:
		return false
	var present := PackedInt32Array()
	for color_id in ids:
		if color_id == -1:
			continue
		if color_id < 0 or color_id >= palette_size:
			return false
		if color_id != decoy_id and not present.has(color_id):
			present.append(color_id)
	if present.is_empty():
		return false
	# Install only after checking the entire input. Callers may reuse their
	# input buffer immediately without changing an installed board.
	side = board_side
	_ids = ids.duplicate()
	_colors_present = present
	return true


func set_practice_layout(board_side: int, palette_size: int) -> void:
	var ids := PackedInt32Array()
	ids.resize(board_side * board_side)
	for index in ids.size():
		ids[index] = index % palette_size
	replace(board_side, ids, palette_size)


func active_colors() -> PackedInt32Array:
	return _colors_present.duplicate()


func color_at(coords: Vector2i) -> int:
	if coords.x < 0 or coords.x >= side or coords.y < 0 or coords.y >= side:
		return -1
	return _ids[coords.y * side + coords.x]


func local_center(coords: Vector2i, tile_width: float, gap: float) -> Vector3:
	var half_side := (side - 1) * 0.5
	var pitch := tile_width + gap
	return Vector3((coords.x - half_side) * pitch, 0.0, (coords.y - half_side) * pitch)


func nearest_cell(local_point: Vector3, tile_width: float, gap: float) -> Vector2i:
	if side == 0 or not local_point.is_finite():
		return INVALID_CELL
	var pitch := tile_width + gap
	var half_side := (side - 1) * 0.5
	# Clamp the nearest center so both outer edges are included, even on
	# gapless boards. The footprint comparison rejects points beyond it.
	var col := clampi(floori(local_point.x / pitch + half_side + 0.5), 0, side - 1)
	var row := clampi(floori(local_point.z / pitch + half_side + 0.5), 0, side - 1)
	return Vector2i(col, row)


func cell_at(local_point: Vector3, tile_width: float, gap: float) -> Vector2i:
	var coords := nearest_cell(local_point, tile_width, gap)
	if coords == INVALID_CELL or color_at(coords) == -1:
		return INVALID_CELL
	var offset := local_point - local_center(coords, tile_width, gap)
	if absf(offset.x) > tile_width * 0.5 or absf(offset.z) > tile_width * 0.5:
		return INVALID_CELL
	return coords
