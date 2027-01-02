class_name ArenaBuilder
extends Node3D

const GROUND_SIZE := 124.0
const WALL_HEIGHT := 3.2
const NAV_HALF_EXTENT := 56.0


func build() -> void:
	_build_environment()
	_build_ground()
	_build_walls()
	_build_lanes()
	_build_bases()
	_build_decorations()
	_build_navigation_region()


func _build_environment() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.025, 0.035, 0.055)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.42, 0.5, 0.68)
	environment.ambient_light_energy = 0.85
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -32.0, 0.0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 75.0
	add_child(sun)


func _build_ground() -> void:
	var ground_body := StaticBody3D.new()
	ground_body.name = "Ground"
	ground_body.collision_layer = 1
	ground_body.collision_mask = 0
	var ground_mesh := VisualLibrary.mesh_instance(
		VisualLibrary.box_mesh(Vector3(GROUND_SIZE, 1.0, GROUND_SIZE)),
		Color(0.075, 0.095, 0.12),
		0.0,
	)
	ground_mesh.position = Vector3(0.0, -0.5, 0.0)
	ground_body.add_child(ground_mesh)
	var ground_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(GROUND_SIZE, 1.0, GROUND_SIZE)
	ground_shape.shape = box_shape
	ground_shape.position = Vector3(0.0, -0.5, 0.0)
	ground_body.add_child(ground_shape)
	add_child(ground_body)

	var river := VisualLibrary.mesh_instance(
		VisualLibrary.box_mesh(Vector3(162.0, 0.04, 6.0)),
		Color(0.08, 0.22, 0.28),
		0.15,
	)
	river.position = Vector3(0.0, 0.03, 0.0)
	river.rotation_degrees = Vector3(0.0, -45.0, 0.0)
	add_child(river)


func _build_walls() -> void:
	var wall_body := StaticBody3D.new()
	wall_body.name = "ArenaWalls"
	wall_body.collision_layer = 1
	wall_body.collision_mask = 0
	add_child(wall_body)
	var half := GROUND_SIZE * 0.5
	var wall_specs: Array[Dictionary] = [
		{"position": Vector3(0.0, WALL_HEIGHT * 0.5, -half), "size": Vector3(GROUND_SIZE, WALL_HEIGHT, 2.0)},
		{"position": Vector3(0.0, WALL_HEIGHT * 0.5, half), "size": Vector3(GROUND_SIZE, WALL_HEIGHT, 2.0)},
		{"position": Vector3(-half, WALL_HEIGHT * 0.5, 0.0), "size": Vector3(2.0, WALL_HEIGHT, GROUND_SIZE)},
		{"position": Vector3(half, WALL_HEIGHT * 0.5, 0.0), "size": Vector3(2.0, WALL_HEIGHT, GROUND_SIZE)},
	]
	for spec: Dictionary in wall_specs:
		var size: Vector3 = spec["size"]
		var mesh := VisualLibrary.mesh_instance(
			VisualLibrary.box_mesh(size),
			Color(0.12, 0.15, 0.19),
			0.05,
		)
		mesh.position = spec["position"]
		wall_body.add_child(mesh)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.position = spec["position"]
		wall_body.add_child(shape)


func _build_lanes() -> void:
	var lane_color := Color(0.18, 0.22, 0.27)
	for lane: int in LaneTypes.all():
		var path := ArenaLayout.get_blue_lane_path(lane)
		for index in range(path.size() - 1):
			_create_lane_segment(path[index], path[index + 1], 5.2, lane_color)


func _create_lane_segment(start: Vector3, end: Vector3, width: float, color: Color) -> void:
	var offset := end - start
	var length := offset.length()
	if length <= 0.01:
		return
	var direction := offset / length
	var mesh := VisualLibrary.mesh_instance(
		VisualLibrary.box_mesh(Vector3(length, 0.035, width)),
		color,
		0.05,
	)
	mesh.position = (start + end) * 0.5 + Vector3.UP * 0.025
	mesh.rotation.y = atan2(-direction.z, direction.x)
	add_child(mesh)


func _build_bases() -> void:
	for team in [TeamTypes.Team.BLUE, TeamTypes.Team.RED]:
		var platform := VisualLibrary.mesh_instance(
			VisualLibrary.cylinder_mesh(8.5, 8.5, 0.1),
			TeamTypes.color(team).darkened(0.55),
			0.35,
		)
		platform.position = ArenaLayout.get_base_position(team) + Vector3.UP * 0.05
		add_child(platform)
		var ring := VisualLibrary.mesh_instance(
			VisualLibrary.torus_mesh(7.7, 8.2),
			TeamTypes.color(team),
			0.65,
		)
		ring.position = ArenaLayout.get_base_position(team) + Vector3.UP * 0.14
		ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		add_child(ring)


func _build_decorations() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	var tree_multimesh := MultiMesh.new()
	tree_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	tree_multimesh.mesh = VisualLibrary.sphere_mesh(0.75)
	tree_multimesh.instance_count = 52
	for index in range(52):
		var side := index % 4
		var along := rng.randf_range(-59.0, 59.0)
		var depth := rng.randf_range(57.5, 60.5)
		var position := Vector3.ZERO
		match side:
			0:
				position = Vector3(along, rng.randf_range(1.2, 2.2), -depth)
			1:
				position = Vector3(along, rng.randf_range(1.2, 2.2), depth)
			2:
				position = Vector3(-depth, rng.randf_range(1.2, 2.2), along)
			_:
				position = Vector3(depth, rng.randf_range(1.2, 2.2), along)
		var scale_value := rng.randf_range(0.8, 1.5)
		tree_multimesh.set_instance_transform(index, Transform3D(Basis().scaled(Vector3(scale_value, scale_value * 1.25, scale_value)), position))
	var tree_instance := MultiMeshInstance3D.new()
	tree_instance.multimesh = tree_multimesh
	tree_instance.material_override = VisualLibrary.material(Color(0.12, 0.3, 0.22), 0.1)
	tree_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tree_instance)

	var rock_multimesh := MultiMesh.new()
	rock_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	rock_multimesh.mesh = VisualLibrary.sphere_mesh(0.55)
	rock_multimesh.instance_count = 34
	for index in range(34):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(58.0, 61.0)
		var position := Vector3(cos(angle) * radius, rng.randf_range(0.15, 0.45), sin(angle) * radius)
		var scale_value := rng.randf_range(0.6, 1.3)
		rock_multimesh.set_instance_transform(index, Transform3D(Basis().scaled(Vector3(scale_value * 1.3, scale_value * 0.7, scale_value)), position))
	var rock_instance := MultiMeshInstance3D.new()
	rock_instance.multimesh = rock_multimesh
	rock_instance.material_override = VisualLibrary.material(Color(0.2, 0.22, 0.25), 0.0)
	rock_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rock_instance)


func _build_navigation_region() -> void:
	var region := NavigationRegion3D.new()
	region.name = "ArenaNavigation"
	var nav_mesh := NavigationMesh.new()
	nav_mesh.agent_radius = 0.65
	nav_mesh.agent_height = 1.8
	nav_mesh.agent_max_climb = 0.5
	nav_mesh.cell_size = 0.5
	nav_mesh.cell_height = 0.25
	nav_mesh.vertices = PackedVector3Array([
		Vector3(-NAV_HALF_EXTENT, 0.08, -NAV_HALF_EXTENT),
		Vector3(NAV_HALF_EXTENT, 0.08, -NAV_HALF_EXTENT),
		Vector3(NAV_HALF_EXTENT, 0.08, NAV_HALF_EXTENT),
		Vector3(-NAV_HALF_EXTENT, 0.08, NAV_HALF_EXTENT),
	])
	nav_mesh.add_polygon(PackedInt32Array([0, 3, 2, 1]))
	region.navigation_mesh = nav_mesh
	add_child(region)
