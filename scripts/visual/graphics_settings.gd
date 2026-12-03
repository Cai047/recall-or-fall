
extends RefCounted
## Author: Yourui Yang
## Technical Art - Lighting and graphics settings.

enum Quality {
	LOW,
	MEDIUM,
	HIGH
}

const QUALITY_NAMES := ["Low", "Medium", "High"]
const SETTINGS_PATH := "user://graphics_settings.cfg"


static func load_quality() -> int:
	var config := ConfigFile.new()

	if config.load(SETTINGS_PATH) != OK:
		return Quality.MEDIUM

	var value: Variant = config.get_value("graphics", "quality", Quality.MEDIUM)
	return clampi(value, Quality.LOW, Quality.HIGH) if value is int else Quality.MEDIUM


static func save_quality(quality: int) -> Error:
	var config := ConfigFile.new()

	config.set_value(
		"graphics",
		"quality",
		clampi(quality, Quality.LOW, Quality.HIGH)
	)

	return config.save(SETTINGS_PATH)


static func apply(arena: SkyArena, quality: int) -> void:
	quality = clampi(
		quality,
		Quality.LOW,
		Quality.HIGH
	)

	var sunlight := arena.get_node_or_null(
		"WarmSunlight"
	) as DirectionalLight3D

	var world := arena.get_node_or_null(
		"SkyEnvironment"
	) as WorldEnvironment

	if world != null and world.environment != null:
		world.environment.ambient_light_energy = 0.42

	if sunlight != null:
		sunlight.light_energy = 0.72
		sunlight.shadow_enabled = quality != Quality.LOW

		match quality:
			Quality.LOW:
				sunlight.directional_shadow_max_distance = 25.0
			Quality.MEDIUM:
				sunlight.directional_shadow_max_distance = 40.0
			Quality.HIGH:
				sunlight.directional_shadow_max_distance = 70.0

	var viewport := arena.get_viewport()

	match quality:
		Quality.LOW:
			viewport.msaa_3d = Viewport.MSAA_DISABLED

		Quality.MEDIUM:
			viewport.msaa_3d = Viewport.MSAA_2X

		Quality.HIGH:
			viewport.msaa_3d = Viewport.MSAA_4X


static func get_quality_name(quality: int) -> String:
	return QUALITY_NAMES[
		clampi(quality, Quality.LOW, Quality.HIGH)
	]
