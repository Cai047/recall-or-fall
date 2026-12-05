extends RefCounted
## Generate a complete row-major board using a private random stream.
## The caller owns the seed so a reported round can be replayed on this engine.

const MIN_SIDE := 3
const MAX_SIDE := 5


static func generate(side: int, palette: PackedInt32Array, active_count: int,
		layout_seed: int, ring_only: bool = false) -> PackedInt32Array:
	if side < MIN_SIDE or side > MAX_SIDE or palette.is_empty():
		return PackedInt32Array()
	var tile_count := 4 * (side - 1) if ring_only else side * side
	var used := clampi(active_count, 1, mini(palette.size(), tile_count))
	var colors := palette.slice(0, used)
	var rng := RandomNumberGenerator.new()
	rng.seed = layout_seed
	# Shuffle the palette first. Otherwise the earliest IDs always get the
	# extra safe tile whenever the cell count is indivisible by the palette size.
	_shuffle(colors, rng)
	var layout := PackedInt32Array()
	layout.resize(side * side)
	if ring_only:
		layout.fill(-1)
		var cells := ring_cells(side)
		for index in cells.size():
			var cell := cells[index]
			layout[cell.y * side + cell.x] = colors[index % used]
		return layout
	for index in layout.size():
		layout[index] = colors[index % used]
	_shuffle(layout, rng)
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
