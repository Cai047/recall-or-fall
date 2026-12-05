extends RefCounted
## A self-contained board description for typed bug reports and paired
## playtests. Include the side and palette size because a seed alone is
## ambiguous once the round controller advances the difficulty.

const BoardGenerator = preload("res://scripts/board_generator.gd")
const ARG_PREFIX := "--board="
const VERSION := "v1"
const CAMPAIGN_VERSION := "v3"
const LAST_LEVEL := 7
const MAX_SEED := 0xffffffff

var side: int
var color_count: int
var layout_seed: int
var level := 1
var round_in_level := 1
var mode_level := 1


func _init(board_side: int, active_colors: int, seed_value: int) -> void:
	side = board_side
	color_count = active_colors
	layout_seed = seed_value


func code() -> String:
	if level == 1 and round_in_level == 1:
		return "%s-%d-%d-%d" % [VERSION, side, color_count, layout_seed]
	return "%s-%d-%d-%d-%d-%d-%d" % [CAMPAIGN_VERSION, side, color_count, layout_seed, level, round_in_level, mode_level]


static func parse(value: String, palette_size: int) -> RefCounted:
	var parts := value.strip_edges().split("-", true)
	var legacy := parts.size() == 4 and parts[0] == VERSION
	var campaign := parts.size() == 7 and parts[0] == CAMPAIGN_VERSION
	if not legacy and not campaign:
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
	var board := new(values[0], values[1], values[2])
	if not legacy:
		board.level = values[3]
		board.round_in_level = values[4]
		board.mode_level = values[5]
		if board.level < 1 or board.level > LAST_LEVEL or board.mode_level != board.level:
			return null
		if board.round_in_level < 1 or board.round_in_level > 3:
			return null
		if board.mode_level >= 5 and (board.side != 4 or board.color_count != 4):
			return null
	return board


static func from_arguments(arguments: PackedStringArray, palette_size: int) -> RefCounted:
	for argument in arguments:
		if argument.begins_with(ARG_PREFIX):
			var replay := parse(argument.trim_prefix(ARG_PREFIX), palette_size)
			if replay == null:
				push_warning("Invalid board replay. Use the code from Copy board code.")
			return replay
	return null
