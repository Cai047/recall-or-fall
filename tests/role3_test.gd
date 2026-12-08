extends SceneTree
## Run with --headless --fixed-fps 60 --script res://tests/role3_test.gd

const Generator = preload("res://scripts/board_generator.gd")
const Replay = preload("res://scripts/board_replay.gd")
const BoardMap = preload("res://scripts/board_map.gd")
const Audio = preload("res://scripts/round_audio.gd")
var palette := PackedInt32Array([0, 1, 2, 3, 4, 5, 6, 7, 8])

var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_generator()
	_test_map()
	_test_ring()
	_test_white_ring()
	var scene := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var round_node: RoundController = scene.get_node("RoundController")
	round_node.replay_layout_seed = 31
	root.add_child(scene)
	var launch_code: Replay = Replay.from_arguments(OS.get_cmdline_user_args(), 9)
	if launch_code != null:
		_check(round_node.get_board_replay_code() == launch_code.code(), "Command-line replay reaches the first live board.")
	var arena: SkyArena = scene.get_node("Arena")
	var audio: Audio = scene.get_node("RoundAudio")
	var player: RecallPlayer = scene.get_node("Player")
	# Step the round clock ourselves so the test is independent of wall time.
	round_node.set_process(false)
	_test_lookup(arena, round_node)
	await _test_audio(scene, round_node, player, audio)
	scene.queue_free()
	await process_frame
	# The dummy audio driver releases queued playbacks on its own clock.
	# Fixed-fps test frames can outrun that thread at process shutdown.
	for frame in 12:
		OS.delay_msec(12)
		await process_frame
	print("Role 3: %d checks, %d failures." % [checks, failures])
	quit(1 if failures else 0)


func _test_generator() -> void:
	var all_balanced := true
	var all_replayed := true
	var extras := PackedInt32Array([0, 0, 0])
	var layouts := {}
	for side in range(3, 6):
		for count in range(1, 10):
			for layout_seed in range(120):
				var layout := Generator.generate(side, palette, count, layout_seed)
				all_replayed = all_replayed and layout == Generator.generate(side, palette, count, layout_seed)
				var minimum := floori(float(side * side) / count)
				var maximum := ceili(float(side * side) / count)
				var total := 0
				for color in count:
					var frequency := layout.count(color)
					total += frequency
					all_balanced = all_balanced and frequency >= minimum and frequency <= maximum
					if side == 4 and count == 3 and frequency == 6:
						extras[color] += 1
				all_balanced = all_balanced and total == side * side and layout.size() == total
				if side == 4 and count == 3:
					layouts[layout] = true
	print("4x4 surplus counts by active color across 120 seeds: ", extras)
	_check(all_balanced, "All 3,240 boards use the requested colors with counts differing by at most one.")
	_check(all_replayed, "Identical size, palette and seed reproduce all 3,240 boards.")
	_check(not extras.has(0), "Every active color receives the surplus on some seeds.")
	_check(layouts.size() > 1, "Changing the seed varies positions.")
	_check(Generator.generate(6, palette, 3, 0).is_empty(), "Unsupported board size is rejected.")
	_check(Generator.generate(3, PackedInt32Array(), 1, 0).is_empty(), "Empty palette is rejected.")
	var code := Replay.new(5, 7, 4294967295).code()
	var parsed: Replay = Replay.parse(code, 9)
	_check(parsed != null and parsed.code() == code, "Maximum replay seed round-trips.")
	for pair in [
		["v2-4-4-2097-4-2-4", "v3-4-4-2097-4-2-4"],
		["v2-4-4-2097-5-3-5", "v3-4-4-2097-6-3-6"],
		["v2-4-4-2097-6-1-6", "v3-4-4-2097-7-1-7"],
		["v2-4-4-2097-7-1-3", "v5-4-4-2097-9-1-3-0-0"],
		["v2-4-4-2097-9-2-6", "v5-4-4-2097-11-2-7-2-0"],
		["v3-4-4-2097-8-1-7", "v5-4-4-2097-9-1-7-2-0"],
		["v3-4-4-2097-8-3-7", "v5-4-4-2097-9-3-7-3-0"],
		["v4-4-4-2097-8-1-7-3", "v5-4-4-2097-9-1-7-3-0"],
		["v4-4-4-2097-8-3-7-2", "v5-4-4-2097-9-3-7-2-0"],
		["v3-4-4-2097-5-1-5", "v3-4-4-2097-5-1-5"],
		["v3-4-4-2097-8-3-5", "v5-4-4-2097-9-3-5-0-0"],
	]:
		var campaign: Replay = Replay.parse(pair[0], 9)
		_check(campaign != null and campaign.code() == pair[1], "Replay %s maps to %s." % pair)
	var invalid := ["v2-3-3-0", "v1-2-3-0", "v1-3-0-0", "v1-3-10-0", "v1-3-3-4294967296", "v1-3-3-000", "",
		"v2-4-4-1-7-1-7", "v3-4-4-1-7-1-6", "v3-3-4-1-5-1-5", "v3-4-3-1-5-1-5", "v3-4-4-1-8-4-5",
		"v4-4-4-1-8-1-7-1", "v4-4-4-1-8-1-7-4", "v4-4-4-1-7-1-7-3", "v4-4-4-1-8-1-5-2",
		"v4-4-4-1-8-1-7", "v3-4-4-1-8-1-7-2"]
	for value in invalid:
		_check(Replay.parse(value, 9) == null, "Reject malformed or unsupported replay '%s'." % value)


func _test_ring() -> void:
	var routes_script := preload("res://scripts/sequence_route.gd")
	var valid := true
	for layout_seed in range(100):
		var layout := Generator.generate(5, palette, 4, layout_seed, true)
		valid = valid and layout.size() == 25 and layout.count(-1) == 9
		for color_id in 4:
			valid = valid and layout.count(color_id) == 4
		var route: Dictionary = routes_script.build(5, palette, layout_seed, 3, true)
		valid = valid and route["layout"] == layout and route["routes"].size() == 16
		for start: Vector2i in route["routes"]:
			var current := start
			for target: int in route["routes"][start]:
				var found := false
				for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var candidate := current + direction
					if candidate.x >= 0 and candidate.x < 5 and candidate.y >= 0 and candidate.y < 5 and layout[candidate.y * 5 + candidate.x] == target:
						current = candidate
						found = true
						break
				valid = valid and found
	_check(valid, "One hundred ring seeds preserve nine holes, balanced colors and walkable routes from every perimeter tile.")
	for code in ["v5-5-4-317-8-1-8-0-1", "v5-5-4-317-9-2-8-0-1", "v5-5-4-317-9-3-7-3-1"]:
		var replay: Replay = Replay.parse(code, 9)
		_check(replay != null and replay.ring_only and replay.code() == code, "Ring layout and sampled mode round-trip: " + code)
	for code in ["v5-4-4-317-8-1-8-0-1", "v5-5-3-317-8-1-8-0-1", "v5-5-4-317-8-1-8-0-0", "v5-5-4-317-8-1-8-2-1", "v5-5-4-317-9-1-7-0-1", "v5-5-4-317-8-1-8-0-2"]:
		_check(Replay.parse(code, 9) == null, "Reject inconsistent ring replay: " + code)
	var map := BoardMap.new()
	var layout := Generator.generate(5, palette, 4, 317, true)
	_check(map.replace(5, layout, 9) and map.cell_at(Vector3.ZERO, 3.7, 0.025) == BoardMap.INVALID_CELL
		and map.active_colors().size() == 4, "Ring holes do not become walkable cells or target colors.")


func _test_white_ring() -> void:
	var white := 8
	var cells := Generator.ring_cells(5)
	var layouts := {}
	var white_on_first := {}
	var map := BoardMap.new()
	for layout_seed in range(100):
		var layout := Generator.generate(5, palette, 4, layout_seed, true, white)
		var accepted := map.replace(5, layout, palette.size(), white)
		_check(accepted, "White ring produces a valid map for seed %d." % layout_seed)
		if not accepted:
			continue
		var targets := map.active_colors()
		targets.sort()
		var valid := layout.count(-1) == 9 and layout.count(white) == 8
		for color_id in 4:
			valid = valid and layout.count(color_id) == 2
		for index in cells.size():
			var cell := cells[index]
			var color_id := map.color_at(cell)
			var next := cells[(index + 1) % cells.size()]
			var opposite := cells[(index + 8) % cells.size()]
			valid = valid and (color_id == white) != (map.color_at(next) == white)
			valid = valid and color_id == map.color_at(opposite)
			valid = valid and map.cell_at(map.local_center(cell, 3.7, 0.025), 3.7, 0.025) == cell
		_check(valid and targets == PackedInt32Array([0, 1, 2, 3]),
			"Eight walkable decoys alternate with evenly distributed target colors for seed %d." % layout_seed)
		_check(layout == Generator.generate(5, palette, 4, layout_seed, true, white),
			"The white ring reproduces from its seed.")
		layouts[layout] = true
		white_on_first[map.color_at(cells[0]) == white] = true
	_check(layouts.size() > 2 and white_on_first.size() == 2, "Seeds vary both the white slots and the colored positions.")
	for version in ["v5", "v6", "v7", "v8", "v9"]:
		var code := "%s-5-4-317-8-1-8-0-1" % version
		var replay: Replay = Replay.parse(code, 9)
		_check(replay != null and replay.white_ring == (version != "v5")
			and replay.shifting_ring == (version in ["v7", "v8", "v9"])
			and replay.variable_ring_shift == (version in ["v8", "v9"])
			and replay.physical_ring_shift == (version == "v9") and replay.code() == code,
			"Ring replay keeps the recorded layout variant: " + code)
	for version in ["v7", "v8", "v9"]:
		_check(Replay.parse("%s-5-4-317-9-1-6-0-1" % version, 9) == null,
			"A moving-ring replay requires ring mode.")
	for version in ["v8", "v9"]:
		var endless_code := "%s-5-4-317-9-2-8-0-1" % version
		var endless_ring: Replay = Replay.parse(endless_code, 9)
		_check(endless_ring != null and endless_ring.variable_ring_shift
			and endless_ring.physical_ring_shift == (version == "v9") and endless_ring.code() == endless_code,
			"An endless variable-shift round preserves its replay seed and counting unit: " + version)


func _test_map() -> void:
	var map := BoardMap.new()
	var ids := PackedInt32Array([0, 1, 1, 2])
	_check(map.replace(2, ids, 3), "Arena map accepts existing small practice boards.")
	ids[0] = 9
	_check(map.color_at(Vector2i.ZERO) == 0, "Changing the caller's buffer cannot change a tile.")
	_check(not map.replace(2, ids, 3) and map.color_at(Vector2i.ZERO) == 0, "Invalid color with valid length is rejected atomically.")
	var colors := map.active_colors()
	colors.clear()
	_check(map.active_colors() == PackedInt32Array([0, 1, 2]), "Target choices include each present color exactly once.")
	_check(map.cell_at(Vector3(2, 0, 2), 2, 0) == Vector2i(1, 1), "Positive outer edge of a gapless board is included.")
	_check(map.cell_at(Vector3(-2, 0, -2), 2, 0) == Vector2i(0, 0), "Negative outer edge of a gapless board is included.")
	_check(map.cell_at(Vector3(2.001, 0, 2), 2, 0) == BoardMap.INVALID_CELL, "Position just beyond an outer edge is excluded.")


func _test_lookup(arena: SkyArena, round_node: RoundController) -> void:
	var initial_transform := arena.transform
	arena.position = Vector3(8.0, 0.0, -5.0)
	arena.rotation.y = 0.5
	for side in range(3, 6):
		round_node.grid_size = side
		round_node.restart_round()
		round_node.confirm_level_intro()
		var expected := Generator.generate(side, palette, 3, 31)
		_check(expected == round_node.tile_color_ids, "READY generates requested %dx%d replay." % [side, side])
		arena.set_colors_visible(false)
		var correct := true
		for row in side:
			for col in side:
				var coords := Vector2i(col, row)
				var tile := arena.get_tile_body(coords)
				var picked := arena.get_tile_at_position(tile.global_position)
				correct = correct and picked == coords and round_node.color_id_at(picked) == expected[row * side + col]
				var material := (tile.get_node("Top") as MeshInstance3D).material_override as StandardMaterial3D
				correct = correct and material.albedo_color.is_equal_approx(arena.HIDDEN_COLOR)
		_check(correct, "Every hidden tile retains its true ID on transformed %dx%d board." % [side, side])
		var left := arena.get_tile_body(Vector2i.ZERO).global_position
		var right := arena.get_tile_body(Vector2i.RIGHT).global_position
		var seam := arena.get_tile_at_position(left.lerp(right, 0.5))
		_check(seam == Vector2i(-1, -1) and round_node.color_id_at(seam) == -1, "Seam is outside both tiles.")
		_check(arena.get_tile_color_id(Vector2i(side, 0)) == -1, "Outside coordinates have no color.")
		_check(not arena.apply_layout(side, PackedInt32Array([-5])) and arena.get_tile_color_id(Vector2i.ZERO) == expected[0],
			"Rejected layout leaves the active board intact.")
	arena.transform = initial_transform
	round_node.color_count = 7
	round_node.result = RoundController.Result.new()
	round_node.result.reason = RoundController.Result.Reason.CORRECT
	round_node.restart_round()
	_check(round_node.grid_size == 5 and round_node.color_count == 7, "Progression stays in the supported range.")


func _test_audio(scene: Node, round_node: RoundController, player: RecallPlayer, audio: Audio) -> void:
	var music := audio.get_node("Music") as AudioStreamPlayer
	var effects := audio.get_node("Effects") as AudioStreamPlayer
	_check((music.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "Music has an authored loop.")
	var pcm := (music.stream as AudioStreamWAV).data
	_check(pcm.decode_s16(0) == 0 and pcm.decode_s16(pcm.size() - 2) == 0, "Loop joins at zero amplitude.")
	player.set_mouse_captured(true)
	round_node.set_process(false)
	round_node._process(round_node.ready_seconds)
	round_node._process(round_node.memorize_seconds)
	_check(round_node.phase == RoundController.Phase.WAIT and is_equal_approx(round_node.seconds_remaining, 2.0)
		and effects.stream != audio._bank.move, "The move cue waits through the ordinary two-second delay.")
	round_node._process(2.0)
	_check(round_node.phase == RoundController.Phase.MOVE and effects.stream == audio._bank.move,
		"Entering MOVE plays the start cue.")
	round_node._process(2.0)
	_check(effects.stream == audio._bank.ticks[2], "HUD second 3 selects the three-second cue.")
	effects.stop()
	round_node._process(0.2)
	_check(not effects.playing, "Repeated updates in second 3 do not retrigger the cue.")
	round_node._process(1.8)
	_check(effects.stream == audio._bank.ticks[0], "A long frame selects the current tick without a backlog.")
	for frame in 30:
		await process_frame
	_check(is_equal_approx(db_to_linear(music.volume_db), audio.music_volume * audio.move_music_factor), "Music fades to the MOVE mix.")
	player.set_mouse_captured(false)
	for frame in 30:
		await process_frame
	_check(music.volume_db <= -79.0 and not effects.playing, "Release fades music and stops cues.")
	var settings := scene.get_node("HUD/AudioSettings")
	var slider := settings.find_child("EffectsSlider", true, false) as HSlider
	slider.value = 0.21
	_check(settings.visible and is_equal_approx(db_to_linear(effects.volume_db), 0.21), "Paused effects slider adjusts the actual player.")
	var clock_before := round_node.seconds_remaining
	audio.preview_countdown()
	_check(effects.stream == audio._bank.ticks[2] and effects.playing, "Pause preview plays through the selected effects level.")
	for frame in 68:
		await process_frame
	_check(effects.stream == audio._bank.ticks[1] and round_node.seconds_remaining == clock_before, "Preview advances independently of the frozen game clock.")
	player.set_mouse_captured(true)
	round_node.set_process(false)
	_check(not settings.visible and not effects.playing, "Resume hides sliders without replaying a tick.")
	var result := RoundController.Result.new()
	result.reason = RoundController.Result.Reason.WRONG_COLOR
	round_node.round_finished.emit(result)
	_check(effects.stream == audio._bank.failure, "Failure has a distinct cue.")
	result.reason = RoundController.Result.Reason.CORRECT
	round_node.round_finished.emit(result)
	_check(effects.stream == audio._bank.success, "Success has its own ascending cue.")


func _check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)
