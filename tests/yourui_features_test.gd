
extends SceneTree
## Author: Yourui Yang
## Tests for Technical Art and Onboarding.

const Tutorial = preload(
	"res://scripts/tutorial/tutorial_controller.gd"
)

const Materials = preload(
	"res://scripts/visual/tile_materials.gd"
)

const Graphics = preload(
	"res://scripts/visual/graphics_settings.gd"
)

var _checks := 0
var _failures := 0
var _retry_respawns := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, description: String) -> void:
	_checks += 1

	if condition:
		print("PASS: " + description)
	else:
		_failures += 1
		push_error("FAIL: " + description)


func _run() -> void:
	var scene := load(
		"res://scenes/tutorial.tscn"
	) as PackedScene

	if scene == null:
		_check(false, "Tutorial scene loads")
		_finish()
		return

	var tutorial := scene.instantiate() as Tutorial

	root.add_child(tutorial)
	current_scene = tutorial

	tutorial.set_process(false)

	var arena := tutorial.arena

	_check(
		tutorial.step == Tutorial.Step.MOVEMENT,
		"Tutorial opens on movement practice"
	)

	_check(
		arena.grid_size == 3,
		"Tutorial uses a 3 x 3 board"
	)

	tutorial._begin_memorize()

	_check(
		tutorial.step == Tutorial.Step.MEMORIZE,
		"Memorization step initializes"
	)

	_check(
		is_equal_approx(
			tutorial.remaining,
			6.0
		),
		"Memorization gives the player six seconds"
	)

	var target := arena.get_tile_body(
		Vector2i(1, 0)
	)

	var other := arena.get_tile_body(
		Vector2i(1, 1)
	)

	var target_top := target.get_node(
		"Top"
	) as MeshInstance3D

	var other_top := other.get_node(
		"Top"
	) as MeshInstance3D

	var target_material := (
		target_top.material_override
		as StandardMaterial3D
	)

	var other_material := (
		other_top.material_override
		as StandardMaterial3D
	)

	_check(
		target_material.albedo_color == arena.get_color(0),
		"Original red tile color is preserved"
	)

	_check(
		is_equal_approx(
			target_material.roughness,
			Materials.TOP_ROUGHNESS
		),
		"Technical art material is applied"
	)

	tutorial._begin_recall()

	_check(
		tutorial.step == Tutorial.Step.RECALL and is_equal_approx(tutorial.remaining, 5.0),
		"Recall gives the player a fresh five seconds"
	)

	_check(
		target_material.albedo_color
			== other_material.albedo_color,
		"Hidden tiles use the same gray color"
	)

	_check(
		not target_material.emission_enabled
		and not other_material.emission_enabled,
		"No target highlight during recall"
	)

	_check(
		tutorial.is_correct_tile(
			Vector2i(1, 0),
			true
		),
		"Correct grounded target is accepted"
	)

	_check(
		not tutorial.is_correct_tile(
			Vector2i(1, 1),
			true
		),
		"Wrong color is rejected"
	)

	_check(
		not tutorial.is_correct_tile(
			Vector2i(1, 0),
			false
		),
		"Airborne answer is rejected"
	)

	_check(
		not tutorial.is_correct_tile(
			Vector2i(-1, -1),
			true
		),
		"Off-board answer is rejected"
	)

	arena.set_colors_visible(true)

	arena.keep_matching_tiles(0)

	Materials.update_board(arena, 0, true)

	_check(
		target_material.emission_enabled,
		"Correct tile receives result highlight"
	)

	_check(
		not other_material.emission_enabled,
		"Incorrect tile receives no highlight"
	)

	Materials.update_board(arena)

	_check(
		not target_material.emission_enabled,
		"Highlight can be cleared"
	)

	tutorial._fail("Test failure")

	_check(
		tutorial.step == Tutorial.Step.FAILED,
		"Failure enters retry state"
	)

	var retry := InputEventKey.new()
	retry.keycode = KEY_R
	retry.physical_keycode = KEY_R
	retry.pressed = true
	tutorial.player.respawned.connect(func(): _retry_respawns += 1)
	tutorial.player.set_mouse_captured(false)
	root.push_input(retry, true)
	_check(tutorial.step == Tutorial.Step.FAILED and _retry_respawns == 0, "R cannot retry while the standalone tutorial is paused")
	tutorial.player.set_mouse_captured(true)
	root.push_input(retry, true)

	_check(
		tutorial.step == Tutorial.Step.MEMORIZE and _retry_respawns == 1,
		"R retries the current step exactly once in the standalone tutorial"
	)
	retry.echo = true
	root.push_input(retry, true)
	_check(_retry_respawns == 1, "Holding R does not repeat the retry")
	retry.echo = false
	retry.pressed = false
	root.push_input(retry, true)

	tutorial.reset_tutorial()

	_check(
		tutorial.step == Tutorial.Step.MOVEMENT,
		"Full reset returns to movement practice"
	)

	_check(
		arena.get_tile_body(
			Vector2i(1, 1)
		).collision_layer == 1,
		"Reset restores board collisions"
	)

	var sunlight := arena.get_node(
		"WarmSunlight"
	) as DirectionalLight3D

	for quality in range(3):
		Graphics.apply(arena, quality)

		_check(
			sunlight.shadow_enabled == (quality > 0),
			"Graphics preset %d sets shadows" % quality
		)

	Graphics.apply(
		arena,
		Graphics.load_quality()
	)

	_finish()


func _finish() -> void:
	print("==============================")
	print("Yourui Features Test")
	print("Checks: %d" % _checks)
	print("Passed: %d" % (_checks - _failures))
	print("Failed: %d" % _failures)
	print("==============================")

	quit(0 if _failures == 0 else 1)
