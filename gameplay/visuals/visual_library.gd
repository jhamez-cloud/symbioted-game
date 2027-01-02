class_name VisualLibrary
extends RefCounted

static var _materials: Dictionary = {}
static var _meshes: Dictionary = {}


static func material(color: Color, emission_strength: float = 0.25) -> StandardMaterial3D:
	var key := "%s:%.2f" % [color.to_html(), emission_strength]
	if _materials.has(key):
		return _materials[key] as StandardMaterial3D
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.62
	if emission_strength > 0.0:
		result.emission_enabled = true
		result.emission = color
		result.emission_energy_multiplier = emission_strength
	_materials[key] = result
	return result


static func sphere_mesh(radius: float) -> SphereMesh:
	var key := "sphere:%.2f" % radius
	if _meshes.has(key):
		return _meshes[key] as SphereMesh
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	_meshes[key] = mesh
	return mesh


static func capsule_mesh(radius: float, height: float) -> CapsuleMesh:
	var key := "capsule:%.2f:%.2f" % [radius, height]
	if _meshes.has(key):
		return _meshes[key] as CapsuleMesh
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 4
	_meshes[key] = mesh
	return mesh


static func box_mesh(size: Vector3) -> BoxMesh:
	var key := "box:%.2f:%.2f:%.2f" % [size.x, size.y, size.z]
	if _meshes.has(key):
		return _meshes[key] as BoxMesh
	var mesh := BoxMesh.new()
	mesh.size = size
	_meshes[key] = mesh
	return mesh


static func cylinder_mesh(top_radius: float, bottom_radius: float, height: float) -> CylinderMesh:
	var key := "cylinder:%.2f:%.2f:%.2f" % [top_radius, bottom_radius, height]
	if _meshes.has(key):
		return _meshes[key] as CylinderMesh
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 2
	_meshes[key] = mesh
	return mesh


static func torus_mesh(inner_radius: float, outer_radius: float) -> TorusMesh:
	var key := "torus:%.2f:%.2f" % [inner_radius, outer_radius]
	if _meshes.has(key):
		return _meshes[key] as TorusMesh
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner_radius
	mesh.outer_radius = outer_radius
	mesh.rings = 24
	mesh.ring_segments = 6
	_meshes[key] = mesh
	return mesh


static func mesh_instance(mesh: Mesh, color: Color, emission: float = 0.25) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material(color, emission)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


static func add_team_ring(parent: Node3D, team: int, radius: float = 0.85) -> MeshInstance3D:
	var ring := mesh_instance(torus_mesh(radius - 0.08, radius), TeamTypes.color(team), 0.55)
	ring.position = Vector3(0.0, 0.08, 0.0)
	ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	parent.add_child(ring)
	return ring
