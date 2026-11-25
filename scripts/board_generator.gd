extends RefCounted
## Generate a complete row-major board using a private random stream.
## The caller owns the seed so a reported round can be replayed on this engine.

const MIN_SIDE := 3
const MAX_SIDE := 5


static func generate(side: int, palette: PackedInt32Array, active_count: int,
		layout_seed: int) -> PackedInt32Array:
	if side < MIN_SIDE or side > MAX_SIDE or palette.is_empty():
		return PackedInt32Array()
	var used := clampi(active_count, 1, mini(palette.size(), side * side))
	var colors := palette.slice(0, used)
	var rng := RandomNumberGenerator.new()
	rng.seed = layout_seed
	# Shuffle the palette first. Otherwise the earliest IDs always get the
	# extra safe tile whenever the cell count is indivisible by the palette size.
	_shuffle(colors, rng)
	var layout := PackedInt32Array()
	layout.resize(side * side)
	for index in layout.size():
		layout[index] = colors[index % used]
	_shuffle(layout, rng)
	return layout


static func _shuffle(values: PackedInt32Array, rng: RandomNumberGenerator) -> void:
	for last in range(values.size() - 1, 0, -1):
		var other := rng.randi_range(0, last)
		var saved := values[last]
		values[last] = values[other]
		values[other] = saved
