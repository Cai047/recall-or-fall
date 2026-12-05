extends RefCounted
## Generate a balanced board and an ordered route that can be walked from any starting tile.

const BoardGenerator = preload("res://scripts/board_generator.gd")
const COLOR_COUNT := 4


static func build(side: int, palette: PackedInt32Array, layout_seed: int, count: int,
		ring_only: bool = false) -> Dictionary:
	var bounds := Rect2i(0, 0, side, side)
	var colors := palette.slice(0, COLOR_COUNT)
	var rng := RandomNumberGenerator.new()
	rng.seed = layout_seed
	if ring_only:
		return _build_ring(side, colors, layout_seed, count, rng)
	var layout := PackedInt32Array()
	for attempt in 4:
		var seed_for_board := layout_seed if attempt == 0 else rng.randi()
		layout = BoardGenerator.generate(side, colors, COLOR_COUNT, seed_for_board)
		var routes := _routes_for_board(layout, bounds, colors, count, rng)
		if not routes.is_empty():
			return {"layout": layout, "routes": routes}
	# A row of four cycling colors always offers every starting tile a route.
	# Vary the orientation and color offset for seeded fallback layouts.
	var offset := rng.randi_range(0, COLOR_COUNT - 1)
	var transpose := rng.randi_range(0, 1) == 1
	for row in side:
		for col in side:
			var index := (col + row) % COLOR_COUNT
			if transpose:
				index = posmod(col - row, COLOR_COUNT)
			layout[row * side + col] = colors[(index + offset) % COLOR_COUNT]
	return {"layout": layout, "routes": _routes_for_board(layout, bounds, colors, count, rng)}


static func _build_ring(side: int, colors: PackedInt32Array, layout_seed: int, count: int,
		rng: RandomNumberGenerator) -> Dictionary:
	var cells := BoardGenerator.ring_cells(side)
	var layout := BoardGenerator.generate(side, colors, COLOR_COUNT, layout_seed, true)
	var routes := {}
	for index in cells.size():
		var direction := -1 if rng.randi_range(0, 1) == 0 else 1
		var route := PackedInt32Array()
		for step in range(1, count + 1):
			var target := cells[posmod(index + direction * step, cells.size())]
			route.append(layout[target.y * side + target.x])
		routes[cells[index]] = route
	return {"layout": layout, "routes": routes}


static func _routes_for_board(layout: PackedInt32Array, bounds: Rect2i, colors: PackedInt32Array,
		count: int, rng: RandomNumberGenerator) -> Dictionary:
	var routes := {}
	for row in bounds.size.y:
		for col in bounds.size.x:
			var start := Vector2i(col, row)
			var origin: Array[Vector2i] = [start]
			var choices: Array[PackedInt32Array] = []
			_find_routes(layout, bounds, colors, origin, PackedInt32Array(), count, choices)
			if choices.is_empty():
				return {}
			routes[start] = choices[rng.randi_range(0, choices.size() - 1)]
	return routes


static func _find_routes(layout: PackedInt32Array, bounds: Rect2i, palette: PackedInt32Array,
		positions: Array[Vector2i], prefix: PackedInt32Array, count: int,
		choices: Array[PackedInt32Array]) -> void:
	if prefix.size() == count:
		choices.append(prefix)
		return
	for color_id in palette:
		if prefix.has(color_id):
			continue
		if prefix.is_empty() and layout[positions[0].y * bounds.size.x + positions[0].x] == color_id:
			continue
		var next := _next_positions(layout, bounds, positions, color_id)
		if next.is_empty():
			continue
		var route := prefix.duplicate()
		route.append(color_id)
		_find_routes(layout, bounds, palette, next, route, count, choices)


static func _next_positions(layout: PackedInt32Array, bounds: Rect2i,
		positions: Array[Vector2i], color_id: int) -> Array[Vector2i]:
	var next: Array[Vector2i] = []
	for pos in positions:
		var can_walk_straight := false
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var dest := pos + Vector2i(dx, dy)
				if dest == pos or not bounds.has_point(dest):
					continue
				if layout[dest.y * bounds.size.x + dest.x] != color_id:
					continue
				# A corner approach might land diagonally. Even from that tile,
				# the following target must be available across an ordinary edge.
				if dx == 0 or dy == 0:
					can_walk_straight = true
				if not next.has(dest):
					next.append(dest)
		if not can_walk_straight:
			return []
	return next
