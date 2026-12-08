extends RefCounted
## Generate a complete row-major board using a private random stream.
## The caller owns the seed so a reported round can be replayed on this engine.

const MIN_SIDE := 3
const MAX_SIDE := 5
const WIDE_RING_SIDE := 7
const RING_LAYOUT_CYCLE := 1
const RING_LAYOUT_RANDOM := 4


static func generate(side: int, palette: PackedInt32Array, active_count: int,
		layout_seed: int, ring_only: bool = false, ring_layout_version: int = RING_LAYOUT_CYCLE) -> PackedInt32Array:
	var wide_ring := ring_only and side == WIDE_RING_SIDE
	if side < MIN_SIDE or (side > MAX_SIDE and not wide_ring) or palette.is_empty():
		return PackedInt32Array()
	var cells: Array[Vector2i] = []
	if ring_only:
		cells = ring_cells(side)
		if wide_ring:
			for cell in ring_cells(side - 2):
				cells.append(cell + Vector2i.ONE)
	var tile_count := cells.size() if ring_only else side * side
	var used := clampi(active_count, 1, mini(palette.size(), tile_count))
	var colors := palette.slice(0, used)
	var rng := RandomNumberGenerator.new()
	rng.seed = layout_seed
	_shuffle(colors, rng)
	var tile_colors := PackedInt32Array()
	tile_colors.resize(tile_count)
	for index in tile_count:
		tile_colors[index] = colors[index % used]
	if not ring_only or ring_layout_version == RING_LAYOUT_RANDOM:
		_shuffle(tile_colors, rng)
	if not ring_only:
		return tile_colors

	var layout := PackedInt32Array()
	layout.resize(side * side)
	layout.fill(-1)
	for index in cells.size():
		var cell := cells[index]
		layout[cell.y * side + cell.x] = tile_colors[index]
	return layout


static func ring_cells(side: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var last := side - 1
	for offset in last:
		cells.append(Vector2i(offset, 0))
	for offset in last:
		cells.append(Vector2i(last, offset))
	for offset in last:
		cells.append(Vector2i(last - offset, last))
	for offset in last:
		cells.append(Vector2i(0, last - offset))
	return cells


static func _shuffle(values: PackedInt32Array, rng: RandomNumberGenerator) -> void:
	for last in range(values.size() - 1, 0, -1):
		var other := rng.randi_range(0, last)
		var saved := values[last]
		values[last] = values[other]
		values[other] = saved
