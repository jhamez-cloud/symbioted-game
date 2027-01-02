class_name UnitVisualFactory
extends RefCounted


static func populate_hero(root: Node3D, definition: HeroDefinition, team: int, is_player: bool) -> void:
	_clear(root)
	var model_loaded := false
	if definition != null and not definition.model_scene_path.is_empty() and ResourceLoader.exists(definition.model_scene_path):
		var packed := ResourceLoader.load(definition.model_scene_path) as PackedScene
		if packed != null:
			var model := packed.instantiate()
			root.add_child(model)
			model_loaded = true
	var accent := definition.accent_color if definition != null else TeamTypes.color(team)
	if not model_loaded:
		var body := VisualLibrary.mesh_instance(VisualLibrary.capsule_mesh(0.42, 1.8), accent, 0.3)
		body.position = Vector3(0.0, 0.95, 0.0)
		root.add_child(body)
		var head := VisualLibrary.mesh_instance(VisualLibrary.sphere_mesh(0.28), accent.lightened(0.18), 0.35)
		head.position = Vector3(0.0, 1.95, 0.0)
		root.add_child(head)
	VisualLibrary.add_team_ring(root, team, 0.9)
	if is_player:
		var player_ring := VisualLibrary.mesh_instance(VisualLibrary.torus_mesh(0.98, 1.08), Color(1.0, 0.82, 0.3), 0.9)
		player_ring.position = Vector3(0.0, 0.1, 0.0)
		player_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		root.add_child(player_ring)
	var label := Label3D.new()
	label.text = definition.display_name if definition != null else "Hero"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 28
	label.outline_size = 7
	label.modulate = Color(0.95, 0.98, 1.0)
	label.position = Vector3(0.0, 2.65, 0.0)
	label.pixel_size = 0.005
	root.add_child(label)


static func populate_minion(root: Node3D, team: int, kind: int) -> void:
	_clear(root)
	var color := TeamTypes.color(team)
	var is_super := kind == UnitKinds.Kind.SUPER_MINION
	var is_siege := kind == UnitKinds.Kind.SIEGE_BOSS
	var is_ranged := kind == UnitKinds.Kind.RANGED_MINION
	var body_color := color.lightened(0.18) if is_super or is_siege else color
	if is_siege:
		var body := VisualLibrary.mesh_instance(VisualLibrary.capsule_mesh(0.85, 3.0), body_color, 0.45)
		body.position = Vector3(0.0, 1.55, 0.0)
		root.add_child(body)
		var crown := VisualLibrary.mesh_instance(VisualLibrary.torus_mesh(0.7, 0.95), Color(1.0, 0.8, 0.25), 0.9)
		crown.position = Vector3(0.0, 2.9, 0.0)
		crown.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		root.add_child(crown)
	else:
		var body := VisualLibrary.mesh_instance(VisualLibrary.capsule_mesh(0.3, 1.05), body_color, 0.25)
		body.position = Vector3(0.0, 0.55, 0.0)
		root.add_child(body)
		if is_ranged:
			var focus := VisualLibrary.mesh_instance(VisualLibrary.sphere_mesh(0.16), body_color.lightened(0.3), 0.8)
			focus.position = Vector3(0.0, 1.35, 0.0)
			root.add_child(focus)
		if is_super:
			var crest := VisualLibrary.mesh_instance(VisualLibrary.box_mesh(Vector3(0.55, 0.12, 0.55)), Color(1.0, 0.8, 0.28), 0.7)
			crest.position = Vector3(0.0, 1.35, 0.0)
			root.add_child(crest)
	VisualLibrary.add_team_ring(root, team, 0.58 if is_super else 0.4)


static func populate_structure(root: Node3D, team: int, kind: int, tier: int) -> void:
	_clear(root)
	var color := TeamTypes.color(team)
	var base := VisualLibrary.mesh_instance(VisualLibrary.cylinder_mesh(1.2, 1.55, 0.55), color.darkened(0.25), 0.2)
	base.position = Vector3(0.0, 0.3, 0.0)
	root.add_child(base)
	if kind == UnitKinds.Kind.CORE:
		var crystal := VisualLibrary.mesh_instance(VisualLibrary.sphere_mesh(1.45), color.lightened(0.15), 0.8)
		crystal.position = Vector3(0.0, 2.1, 0.0)
		crystal.scale = Vector3(0.85, 1.35, 0.85)
		root.add_child(crystal)
		for ring_index in range(2):
			var ring := VisualLibrary.mesh_instance(VisualLibrary.torus_mesh(1.5 + ring_index * 0.35, 1.7 + ring_index * 0.35), color.lightened(0.25), 1.0)
			ring.position = Vector3(0.0, 2.1, 0.0)
			ring.rotation_degrees = Vector3(90.0 + ring_index * 35.0, ring_index * 55.0, 0.0)
			root.add_child(ring)
		return
	var height := 2.2 + float(tier) * 0.35
	var pillar := VisualLibrary.mesh_instance(VisualLibrary.cylinder_mesh(0.35, 0.65, height), color, 0.3)
	pillar.position = Vector3(0.0, 0.55 + height * 0.5, 0.0)
	root.add_child(pillar)
	var crown := VisualLibrary.mesh_instance(VisualLibrary.sphere_mesh(0.58), color.lightened(0.3), 0.8)
	crown.position = Vector3(0.0, 0.85 + height, 0.0)
	root.add_child(crown)


static func populate_jungle(root: Node3D, boss_kind: int) -> void:
	_clear(root)
	var color := Color(0.32, 0.62, 0.38)
	var radius := 0.75
	var height := 1.35
	if boss_kind == 1:
		color = Color(0.58, 0.36, 0.85)
		radius = 1.5
		height = 2.5
	elif boss_kind == 2:
		color = Color(0.9, 0.45, 0.22)
		radius = 1.85
		height = 3.2
	var body := VisualLibrary.mesh_instance(VisualLibrary.capsule_mesh(radius, height * 1.7), color, 0.28)
	body.position = Vector3(0.0, height * 0.9, 0.0)
	root.add_child(body)
	if boss_kind > 0:
		var ring := VisualLibrary.mesh_instance(VisualLibrary.torus_mesh(radius + 0.2, radius + 0.42), Color(1.0, 0.78, 0.25), 0.85)
		ring.position = Vector3(0.0, 0.25, 0.0)
		ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		root.add_child(ring)


static func _clear(root: Node3D) -> void:
	if root == null:
		return
	for child: Node in root.get_children():
		child.queue_free()
