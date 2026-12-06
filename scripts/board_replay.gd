extends RefCounted
## A self-contained board description for typed bug reports and paired
## playtests. Include the side and palette size because a seed alone is
## ambiguous once the round controller advances the difficulty.

const BoardGenerator = preload("res://scripts/board_generator.gd")
const ARG_PREFIX := "--board="
const VERSION := "v1"
const SPRINT_VERSION := "sprint"
const SPRINT_LEVEL := 3
const CAMPAIGN_VERSION := "v3"
const SEQUENCE_VERSION := "v4"
const CURRENT_VERSION := "v5"
const SEQUENCE_LEVEL := 7
const RING_LEVEL := 8
const LAST_LEVEL := RING_LEVEL
const MAX_SEED := 0xffffffff

var side: int
var color_count: int
var layout_seed: int
var sprint_tutorial: bool
var level := 1
var round_in_level := 1
var mode_level := 1
var sequence_length := 0
var ring_only := false


func _init(board_side: int, active_colors: int, seed_value: int, is_sprint_tutorial: bool = false) -> void:
	side = board_side
	color_count = active_colors
	layout_seed = seed_value
	sprint_tutorial = is_sprint_tutorial
	if sprint_tutorial:
		level = SPRINT_LEVEL
		mode_level = SPRINT_LEVEL


func code() -> String:
	if sprint_tutorial:
		return "%s-%d-%d-%d" % [SPRINT_VERSION, side, color_count, layout_seed]
	if level == 1 and round_in_level == 1 and not ring_only:
		return "%s-%d-%d-%d" % [VERSION, side, color_count, layout_seed]
	if level >= RING_LEVEL or ring_only:
		return "%s-%d-%d-%d-%d-%d-%d-%d-%d" % [CURRENT_VERSION, side, color_count, layout_seed, level, round_in_level, mode_level, sequence_length, int(ring_only)]
	return "%s-%d-%d-%d-%d-%d-%d" % [CAMPAIGN_VERSION, side, color_count, layout_seed, level, round_in_level, mode_level]


static func parse(value: String, palette_size: int) -> RefCounted:
	var parts := value.strip_edges().split("-", true)
	var legacy := parts.size() == 4 and parts[0] in [VERSION, SPRINT_VERSION]
	var campaign := parts.size() == 7 and parts[0] in ["v2", CAMPAIGN_VERSION]
	var explicit_sequence := parts.size() == 8 and parts[0] == SEQUENCE_VERSION
	var current := parts.size() == 9 and parts[0] == CURRENT_VERSION
	if not legacy and not campaign and not explicit_sequence and not current:
		return null
	var values := PackedInt64Array()
	for part in parts.slice(1):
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
	var board := new(values[0], values[1], values[2], tutorial)
	if legacy:
		return board
	board.level = values[3]
	board.round_in_level = values[4]
	board.mode_level = values[5]
	var last_level := LAST_LEVEL if current else (6 if parts[0] == "v2" else SEQUENCE_LEVEL)
	if board.level < 1 or board.round_in_level < 1 or board.round_in_level > 3:
		return null
	if board.level <= last_level and board.mode_level != board.level:
		return null
	if board.level > last_level and (board.mode_level < 3 or board.mode_level > last_level):
		return null
	if current:
		if values[7] not in [0, 1]:
			return null
		board.ring_only = values[7] == 1
		if board.mode_level == RING_LEVEL and not board.ring_only:
			return null
	if board.ring_only:
		if board.side != BoardGenerator.MAX_SIDE or board.color_count != 4:
			return null
	elif board.mode_level >= 5 and (board.side != 4 or board.color_count != 4):
		return null
	if parts[0] == "v2":
		if board.level >= 5:
			board.level += 1
		if board.mode_level >= 5:
			board.mode_level += 1
	if not current and board.level >= RING_LEVEL:
		board.level += 1
	var endless_sequence := board.level > LAST_LEVEL and board.mode_level == SEQUENCE_LEVEL
	if explicit_sequence or current:
		if endless_sequence:
			if values[6] not in [2, 3]:
				return null
			board.sequence_length = values[6]
		elif explicit_sequence or values[6] != 0:
			return null
	elif endless_sequence:
		board.sequence_length = 3 if board.round_in_level == 3 else 2
	return board


static func from_arguments(arguments: PackedStringArray, palette_size: int) -> RefCounted:
	for argument in arguments:
		if argument.begins_with(ARG_PREFIX):
			var replay := parse(argument.trim_prefix(ARG_PREFIX), palette_size)
			if replay == null:
				push_warning("Invalid board replay. Use the code from Copy board code.")
			return replay
	return null
