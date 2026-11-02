extends SceneTree
## Run: Godot --headless --path . --script res://tests/smoke_test.gd
## Exercises real scene collisions, input, camera motion, and imported animation.

var failures: Array[String] = []
var checks: int = 0
var player: CharacterBody3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_check(false, "The main scene can be loaded.")
		_finish()
		return
	var scene := packed.instantiate() as Node3D
	root.add_child(scene)
	current_scene = scene
	await _frames(30)
	_check(scene.name == "RecallOrFall", "The playable main scene starts.")
	var arena := scene.get_node_or_null("Arena") as Node3D
	player = scene.get_node_or_null("Player") as CharacterBody3D
	if arena == null or player == null:
		_check(false, "Arena and Player are present in the main scene.")
		_finish()
		return
	_check(player.is_on_floor(), "The player settles onto the starting tile.")
	_check(absf(player.global_position.y) < 0.08, "The player's feet rest at the tile surface.")
	var view_camera := player.get_node("CameraRig/Yaw/Pitch/Camera3D") as Camera3D
	var viewport_size := scene.get_viewport().get_visible_rect().size
	var head_y: float = view_camera.unproject_position(player.global_position + Vector3(0.0, 1.7, 0.0)).y / viewport_size.y
	var feet_y: float = view_camera.unproject_position(player.global_position).y / viewport_size.y
	_check(head_y >= 0.40 and head_y <= 0.60 and feet_y >= 0.87 and feet_y <= 1.10,
		"The third-person camera frames the character from mid-screen down toward the lower edge.")
	var tiles := arena.get_node_or_null("ColorTiles")
	if tiles == null:
		_check(false, "The arena contains the color-tile board.")
		_finish()
		return
	_check(tiles.get_child_count() == 9, "The starting board has exactly nine tiles.")
	var collider := player.get_node("CollisionShape3D") as CollisionShape3D
	var capsule := collider.shape as CapsuleShape3D
	var tile_colors: Array[Color] = []
	for tile_node in tiles.get_children():
		var tile := tile_node as StaticBody3D
		if tile == null:
			_check(false, "Every tile provides a solid physics body.")
			continue
		var tile_collider := tile.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if tile_collider != null and tile_collider.shape is BoxShape3D and capsule != null:
			var box := tile_collider.shape as BoxShape3D
			_check(box.size.x >= 3.6 and box.size.x <= 3.8 and box.size.z >= 3.6 and box.size.z <= 3.8
				and box.size.x > capsule.height * 2.0 and box.size.z > capsule.height * 2.0,
				"%s is approximately 3.7 m wide and deep, still comfortably larger than the character." % tile.name)
		else:
			_check(false, "%s has a usable box collision shape." % tile.name)
		for child in tile.get_children():
			if child is MeshInstance3D and child.material_override is StandardMaterial3D:
				var color: Color = child.material_override.albedo_color
				if not tile_colors.has(color):
					tile_colors.append(color)
				break
		_place_player(tile.global_position + Vector3(0.0, 0.15, 0.0))
		await _frames(24)
		_check(player.is_on_floor() and absf(player.global_position.y - tile.global_position.y) < 0.08,
			"The player can stand on %s without falling through." % tile.name)
	_check(tile_colors.size() == 9, "The nine visible tiles have distinct colors.")

	var animation_player := player.get("animation_player") as AnimationPlayer
	_check(animation_player != null, "The imported character has an AnimationPlayer.")
	var animation_tree := player.get("animation_tree") as AnimationTree
	_check(animation_tree != null and animation_tree.active,
		"The character's idle/walk/run animation blending is active.")
	if animation_player != null:
		var original_walk := animation_player.get_animation("walk_forward")
		_check(original_walk != null and absf(original_walk.length - 1.2) < 0.01,
			"The original tutorial character retains its 1.2-second walk cycle.")
		var original_run := animation_player.get_animation("run_forward")
		_check(original_run != null and absf(original_run.length - 0.6) < 0.01,
			"The original tutorial character retains its 0.6-second running cycle.")
	if animation_tree != null:
		_check(absf(float(animation_tree.get("parameters/WalkSpeed/scale")) - 1.09) < 0.01,
			"The walk cycle plays near its original pace instead of being sped up.")
		_check(absf(float(animation_tree.get("parameters/RunSpeed/scale")) - 1.0) < 0.01,
			"The running pose uses the actual run cycle at its original playback rate.")
	var skeleton := _find_skeleton(player.get_node("Visual"))
	_check(skeleton != null, "The visible character is a rigged model.")

	# Run across the middle row and both real seams, using the default camera angle.
	var first_tile := tiles.get_node("Tile_0_1") as Node3D
	_place_player(first_tile.global_position + Vector3(0.0, 0.15, 0.0))
	await _frames(24)
	player.call("set_mouse_captured", true)
	var start_position := player.global_position
	var camera_yaw := player.get_node("CameraRig/Yaw") as Node3D
	var tile_pitch: float = float(arena.get("tile_size")) + float(arena.get("tile_gap"))
	# Reach the third column even when the camera is angled. A short extra period
	# accounts for acceleration before the character reaches its running speed.
	var sideways_speed: float = float(player.get("run_speed")) * absf(camera_yaw.global_basis.x.x)
	var walk_frames: int = ceili(2.0 * tile_pitch / maxf(sideways_speed, 0.1)
		* Engine.physics_ticks_per_second) + 12
	Input.action_press("move_right")
	await _frames(3)
	var starting_blend: float = float(player.get("locomotion_blend"))
	_check(starting_blend > 0.0 and starting_blend < 0.7,
		"Starting to move passes through an intermediate pose blend.")
	await _frames(33)
	_check(float(player.get("run_blend")) > 0.9
		and Vector2(player.velocity.x, player.velocity.z).length() > 4.9,
		"Default movement reaches running speed and fully blends into the running pose.")
	var running_pose := _bone_poses(skeleton)
	await _frames(14)
	_check(_poses_differ(running_pose, _bone_poses(skeleton)),
		"The running cycle changes the character's skeletal pose over time.")
	var stayed_above_board: bool = true
	for frame in range(maxi(walk_frames - 50, 1)):
		await physics_frame
		stayed_above_board = stayed_above_board and player.global_position.y > -0.08
	Input.action_release("move_right")
	_check(player.global_position.distance_to(start_position) > 1.5 * tile_pitch,
		"Movement input carries the player across multiple tiles.")
	var ending_tile: Vector2i = arena.call("get_tile_at_position", player.global_position)
	_check(stayed_above_board and player.is_on_floor() and ending_tile.x == 2,
		"The player crosses both column seams and reaches the third column without falling.")
	await _frames(45)
	_check(Vector2(player.velocity.x, player.velocity.z).length() < 0.05,
		"Releasing movement input stops the character.")
	_check(float(player.get("locomotion_blend")) < 0.02 and float(player.get("run_blend")) < 0.02,
		"Stopping smoothly removes both walk and run blends and returns to idle.")

	# Slow from a steady run using the actual walk-modifier action. Resetting only
	# the location keeps enough room on the smaller board for this transition.
	_place_player(first_tile.global_position + Vector3(0.0, 0.15, 0.0))
	await _frames(24)
	Input.action_press("move_right")
	await _frames(36)
	Input.action_press("walk_modifier")
	await _frames(45)
	var walking_speed := Vector2(player.velocity.x, player.velocity.z).length()
	_check(walking_speed > 1.7 and walking_speed < 1.9
		and float(player.get("locomotion_blend")) > 0.9 and float(player.get("run_blend")) < 0.02,
		"Holding Shift while moving slows to walking speed and blends from run into walk.")
	var walking_pose := _bone_poses(skeleton)
	await _frames(8)
	_check(_poses_differ(walking_pose, _bone_poses(skeleton)),
		"The walking cycle also changes the character's skeletal pose over time.")
	Input.action_release("move_right")
	Input.action_release("walk_modifier")
	await _frames(45)

	var escape_key := InputEventKey.new()
	escape_key.physical_keycode = KEY_ESCAPE
	escape_key.pressed = true
	Input.parse_input_event(escape_key)
	await _frames(3)
	var released_position := player.global_position
	Input.action_press("move_right")
	await _frames(30)
	Input.action_release("move_right")
	_check(not bool(player.get("mouse_captured"))
		and player.global_position.distance_to(released_position) < 0.05,
		"Escape releases the mouse and stops movement input.")
	escape_key = InputEventKey.new()
	escape_key.physical_keycode = KEY_ESCAPE
	escape_key.pressed = false
	Input.parse_input_event(escape_key)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	Input.parse_input_event(click)
	await _frames(3)
	_check(bool(player.get("mouse_captured")), "Clicking the game recaptures the mouse.")
	click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = false
	Input.parse_input_event(click)

	var yaw := player.get_node("CameraRig/Yaw") as Node3D
	var pitch := player.get_node("CameraRig/Yaw/Pitch") as SpringArm3D
	var previous_yaw := yaw.rotation.y
	_mouse_motion(Vector2(120.0, 0.0))
	await _frames(45)
	_check(absf(angle_difference(previous_yaw, yaw.rotation.y)) > 0.15,
		"Mouse movement rotates the third-person camera.")
	_mouse_motion(Vector2(0.0, 100000.0))
	await _frames(45)
	_check(pitch.rotation_degrees.x >= -65.1 and pitch.rotation_degrees.x <= -64.8,
		"Looking down stops at the camera pitch limit.")
	_mouse_motion(Vector2(0.0, -100000.0))
	await _frames(45)
	_check(pitch.rotation_degrees.x <= 15.1 and pitch.rotation_degrees.x >= 14.8,
		"Looking up stops at the camera pitch limit.")

	var reset_key := InputEventKey.new()
	reset_key.physical_keycode = KEY_R
	reset_key.pressed = true
	Input.parse_input_event(reset_key)
	await _frames(3)
	var spawn: Vector3 = player.get("spawn_point")
	_check(Vector2(player.global_position.x - spawn.x, player.global_position.z - spawn.z).length() < 0.05,
		"Pressing R returns the character to the starting tile.")
	reset_key = InputEventKey.new()
	reset_key.physical_keycode = KEY_R
	reset_key.pressed = false
	Input.parse_input_event(reset_key)
	_place_player(Vector3(30.0, float(player.get("respawn_height")) - 1.0, 30.0))
	await _frames(30)
	_check(player.global_position.distance_to(Vector3(spawn.x, 0.0, spawn.z)) < 0.15 and player.is_on_floor(),
		"Falling below the arena safely respawns the player on the center tile.")
	_finish()


func _frames(count: int) -> void:
	for frame in range(count):
		await physics_frame
	# Animation and camera updates run on the render/process frame.
	await process_frame


func _place_player(position: Vector3) -> void:
	player.global_position = position
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()


func _mouse_motion(movement: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = movement
	event.screen_relative = movement
	Input.parse_input_event(event)


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null


func _bone_poses(skeleton: Skeleton3D) -> Array[Transform3D]:
	var poses: Array[Transform3D] = []
	if skeleton != null:
		for bone in range(skeleton.get_bone_count()):
			poses.append(skeleton.get_bone_pose(bone))
	return poses


func _poses_differ(first: Array[Transform3D], second: Array[Transform3D]) -> bool:
	if first.is_empty() or first.size() != second.size():
		return false
	for bone in range(first.size()):
		if not first[bone].is_equal_approx(second[bone]):
			return true
	return false


func _check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures.append(description)
		push_error("FAIL: " + description)


func _finish() -> void:
	for action in ["move_forward", "move_backward", "move_left", "move_right", "walk_modifier"]:
		Input.action_release(action)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("Smoke test: %d checks, %d failures." % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
