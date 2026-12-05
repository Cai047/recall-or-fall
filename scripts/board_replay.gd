extends RefCounted
## A self-contained board description for typed bug reports and paired
## playtests. Include the side and palette size because a seed alone is
## ambiguous once the round controller advances the difficulty.

const BoardGenerator = preload("res://scripts/board_generator.gd")
const ARG_PREFIX := "--board="
const VERSION := "v1"
const SPRINT_VERSION := "sprint"
const MAX_SEED := 0xffffffff

var side: int
var color_count: int
var layout_seed: int
var sprint_tutorial: bool


func _init(board_side: int, active_colors: int, seed_value: int, is_sprint_tutorial: bool = false) -> void:
	side = board_side
	color_count = active_colors
	layout_seed = seed_value
	sprint_tutorial = is_sprint_tutorial


func code() -> String:
	var version := SPRINT_VERSION if sprint_tutorial else VERSION
	return "%s-%d-%d-%d" % [version, side, color_count, layout_seed]


static func parse(value: String, palette_size: int) -> RefCounted:
	var parts := value.strip_edges().split("-", true)
	if parts.size() != 4 or parts[0] not in [VERSION, SPRINT_VERSION]:
		return null
	var values := PackedInt64Array()
	for part in parts.slice(1):
		# Round-trip each decimal to reject overflow, signs and ambiguous
		# spellings. Codes produced by code() always use canonical decimal.
		if not part.is_valid_int() or part.length() > 10:
			return null
		var number := part.to_int()
		if str(number) != part or number < 0:
			return null
		values.append(number)
	if values[0] < BoardGenerator.MIN_SIDE or values[0] > BoardGenerator.MAX_SIDE:
		return null
	if values[1] < 1 or values[1] > mini(palette_size, values[0] * values[0]):
		return null
	if values[2] > MAX_SEED:
		return null
	var tutorial := parts[0] == SPRINT_VERSION
	if tutorial and (values[0] != BoardGenerator.MAX_SIDE or values[1] < 3):
		return null
	return new(values[0], values[1], values[2], tutorial)


static func from_arguments(arguments: PackedStringArray, palette_size: int) -> RefCounted:
	for argument in arguments:
		if argument.begins_with(ARG_PREFIX):
			var replay := parse(argument.trim_prefix(ARG_PREFIX), palette_size)
			if replay == null:
				push_warning("Invalid board replay. Expected --board=v1-SIDE-COLORS-SEED or sprint-SIDE-COLORS-SEED.")
			return replay
	return null
