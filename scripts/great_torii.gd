@tool
extends Node3D
## Scaled interpretation of the six-pillar Great Torii at Itsukushima Shrine.

const WOOD_NORMAL := preload("res://assets/environment/torii_wood_normal.jpg")
const WOOD_ROUGHNESS := preload("res://assets/environment/torii_wood_roughness.jpg")
const ROOF_SEGMENTS := 32

## Extends named timbers below their default feet to fit uneven ground.
@export var foundation_extensions: Dictionary[String, float] = {}

func _ready() -> void:
	var lacquer := _finish(Color("b8492b"), 0.85, 0.30)
	var darker_lacquer := _finish(Color("8b3427"), 0.82, 0.27)
	var shaded_lacquer := _finish(Color("96412d"), 0.87, 0.27)
	var stone_stain := _finish(Color("462e25"), 0.95, 0.36)
	var cypress := _finish(Color("3b4945"), 0.9, 0.34)
	var ridge := _finish(Color("515b4f"), 0.84, 0.28)
	var plaque := _finish(Color("292523"), 0.78, 0.12)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("b48a45")
	gold.metallic = 0.37
	gold.roughness = 0.67

	for side in [-1.0, 1.0]:
		var label := "West" if side < 0.0 else "East"
		var trunk_name := label + "CamphorTrunk"
		var trunk_depth: float = foundation_extensions.get(trunk_name, 0.0)
		var trunk_foot := Vector3(side * 2.03, -0.12 - trunk_depth, 0.0)
		var trunk_top := Vector3(side * 1.92, 4.93, 0.0)
		_pillar(trunk_name, trunk_foot, trunk_top, 0.53, 0.43,
			lacquer if side < 0.0 else shaded_lacquer)
		_pillar(label + "TrunkFoot", trunk_foot - Vector3.UP * 0.02,
			trunk_foot + Vector3.UP * 0.30, 0.549, 0.527, stone_stain)
		for facing in [-1.0, 1.0]:
			var brace := label + ("Rear" if facing < 0.0 else "Front")
			var support_name := brace + "Support"
			var support_depth: float = foundation_extensions.get(support_name, 0.0)
			var foot := Vector3(side * 2.24, -0.13 - support_depth, facing * 2.34)
			var top := Vector3(side * 2.20, 3.03, facing * 2.07)
			_pillar(support_name, foot, top, 0.32, 0.25, lacquer)
			_pillar(brace + "Foot", foot - Vector3.UP * 0.02,
				foot + Vector3.UP * 0.25, 0.339, 0.322, stone_stain)
			_pillar(brace + "Cap", top - Vector3.UP * 0.04,
				top + Vector3.UP * 0.10, 0.31, 0.33, cypress)
			_box(brace + "Tenon", Vector3(side * 2.35, 2.52, facing * 2.08),
				Vector3(0.17, 0.13, 0.69), darker_lacquer)
		_box(label + "UpperBrace", Vector3(side * 2.10, 2.57, 0),
			Vector3(0.32, 0.23, 4.83), lacquer)
		_box(label + "LowerBrace", Vector3(side * 2.12, 1.17, 0),
			Vector3(0.29, 0.22, 4.84), darker_lacquer)

	_box("ThroughBeam", Vector3(0, 3.92, 0), Vector3(7.00, 0.35, 0.56), lacquer)
	_box("ThroughBeamLowerEdge", Vector3(0, 3.75, 0), Vector3(7.03, 0.07, 0.59), shaded_lacquer)
	_curved_beam("RedShimaki", 8.09, 0.96, 4.81, 0.29, 0.13, shaded_lacquer)
	_curved_beam("VermilionFascia", 8.53, 1.22, 5.00, 0.29, 0.30, lacquer)
	_curved_beam("CypressBarkCap", 8.83, 1.52, 5.20, 0.20, 0.36, cypress)
	_curved_beam("WeatheredRoofLip", 8.88, 1.58, 5.31, 0.065, 0.38, ridge)

	_box("PlaqueMount", Vector3(0, 4.43, 0), Vector3(0.69, 0.94, 0.48), darker_lacquer)
	for face in [-1.0, 1.0]:
		var label := "Rear" if face < 0.0 else "Front"
		_box(label + "PlaqueRim", Vector3(0, 4.48, face * 0.294), Vector3(0.60, 0.81, 0.095), gold)
		_box(label + "Plaque", Vector3(0, 4.48, face * 0.347), Vector3(0.51, 0.70, 0.025), plaque)
		_box(label + "PlaqueInlay", Vector3(0, 4.45, face * 0.363), Vector3(0.034, 0.40, 0.009), gold)
		var badge := _pillar(label + "GildedEmblem", Vector3(0, 4.77, face * 0.362),
			Vector3(0, 4.77, face * 0.374), 0.082, 0.082, gold)
		badge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _finish(color: Color, roughness: float, relief: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.roughness_texture = WOOD_ROUGHNESS
	material.normal_enabled = true
	material.normal_texture = WOOD_NORMAL
	material.normal_scale = relief
	material.metallic_specular = 0.24
	return material

func _place(part_name: String, mesh: Mesh, position_in_gate: Vector3,
		material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.position = position_in_gate
	part.material_override = material
	add_child(part)
	return part

func _pillar(part_name: String, foot: Vector3, top: Vector3, bottom_radius: float,
		top_radius: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	var axis := top - foot
	mesh.height = axis.length()
	mesh.bottom_radius = bottom_radius
	mesh.top_radius = top_radius
	mesh.radial_segments = 36
	mesh.rings = 1
	var part := _place(part_name, mesh, (top + foot) * 0.5, material)
	part.quaternion = Quaternion(Vector3.UP, axis.normalized())
	return part

func _box(part_name: String, center: Vector3, size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_place(part_name, mesh, center, material)

func _curved_beam(part_name: String, width: float, depth: float, height: float,
		thickness: float, lift: float, material: Material) -> void:
	var half_depth := depth * 0.5
	var half_thickness := thickness * 0.5
	var bevel := minf(thickness * 0.26, 0.075)
	var profile := PackedVector2Array([
		Vector2(-half_thickness, -half_depth + bevel),
		Vector2(-half_thickness + bevel, -half_depth),
		Vector2(half_thickness - bevel, -half_depth),
		Vector2(half_thickness, -half_depth + bevel),
		Vector2(half_thickness, half_depth - bevel),
		Vector2(half_thickness - bevel, half_depth),
		Vector2(-half_thickness + bevel, half_depth),
		Vector2(-half_thickness, half_depth - bevel),
	])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for segment in range(ROOF_SEGMENTS):
		var left := _beam_ring(profile, float(segment) / ROOF_SEGMENTS, width, height, lift)
		var right := _beam_ring(profile, float(segment + 1) / ROOF_SEGMENTS, width, height, lift)
		var along := float(segment) * 2.0 / ROOF_SEGMENTS
		var next_along := float(segment + 1) * 2.0 / ROOF_SEGMENTS
		for edge in range(profile.size()):
			var next := (edge + 1) % profile.size()
			_face(surface, left[edge], right[edge], right[next],
				Vector2(0, along), Vector2(0, next_along), Vector2(0.38, next_along))
			_face(surface, left[edge], right[next], left[next],
				Vector2(0, along), Vector2(0.38, next_along), Vector2(0.38, along))
	for end in [0.0, 1.0]:
		var ring := _beam_ring(profile, end, width, height, lift)
		var center := (ring[0] + ring[4]) * 0.5
		for edge in range(profile.size()):
			var next := (edge + 1) % profile.size()
			if end == 1.0:
				_face(surface, center, ring[next], ring[edge], Vector2(0.5, 0.0),
					Vector2(0.5, 0.0) + profile[next], Vector2(0.5, 0.0) + profile[edge])
			else:
				_face(surface, center, ring[edge], ring[next], Vector2(0.5, 0.0),
					Vector2(0.5, 0.0) + profile[edge], Vector2(0.5, 0.0) + profile[next])
	surface.generate_normals()
	surface.generate_tangents()
	_place(part_name, surface.commit(), Vector3.ZERO, material)

func _beam_ring(profile: PackedVector2Array, at: float, width: float, height: float,
		lift: float) -> PackedVector3Array:
	var along := at * 2.0 - 1.0
	var rise := pow(absf(along), 3.8) * lift
	var ring := PackedVector3Array()
	for point in profile:
		ring.append(Vector3(along * width * 0.5, height + rise + point.x, point.y))
	return ring

func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		uv_a: Vector2, uv_b: Vector2, uv_c: Vector2) -> void:
	surface.set_uv(uv_a)
	surface.add_vertex(a)
	surface.set_uv(uv_b)
	surface.add_vertex(b)
	surface.set_uv(uv_c)
	surface.add_vertex(c)
