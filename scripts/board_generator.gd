extends RefCounted
## Generate a complete row-major board using a private random stream.
## The caller owns the seed so a reported round can be replayed on this engine.

const MIN_SIDE := 3
const MAX_SIDE := 5


static func generate(side: int, palette: PackedInt32Array, active_count: int,
		layout_seed: int, ring_only: bool = false, decoy_id: int = -1,
		ring_shift_slots: int = 0) -> PackedInt32Array:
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
		var decoy_parity := -1
		# Half the tiles can be nonadjacent only if they alternate around the loop.
		if decoy_id >= 0:
			if colors.has(decoy_id):
				return PackedInt32Array()
			decoy_parity = rng.randi_range(0, 1)
		var target_index := 0
		for index in cells.size():
			var cell := cells[index]
			var color_id := decoy_id
			if index % 2 != decoy_parity:
				var slot := target_index % used
				# With four colored slots per half, a half-turn would restore every
				# color. Swap adjacent pairs in the second half for this draw.
				if ring_shift_slots == 4 and used == 4 and target_index >= used:
					slot = slot + 1 if slot % 2 == 0 else slot - 1
				color_id = colors[slot]
				target_index += 1
			layout[cell.y * side + cell.x] = color_id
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
