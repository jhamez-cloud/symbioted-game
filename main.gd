extends Node3D

const SIZE := 16
const VIEW := 4
const FACES := [
	[Vector3i(0,1,0), [Vector3(0,1,0),Vector3(1,1,0),Vector3(1,1,1),Vector3(0,1,1)]],
	[Vector3i(0,-1,0), [Vector3(0,0,1),Vector3(1,0,1),Vector3(1,0,0),Vector3(0,0,0)]],
	[Vector3i(1,0,0), [Vector3(1,1,1),Vector3(1,1,0),Vector3(1,0,0),Vector3(1,0,1)]],
	[Vector3i(-1,0,0), [Vector3(0,1,0),Vector3(0,1,1),Vector3(0,0,1),Vector3(0,0,0)]],
	[Vector3i(0,0,1), [Vector3(0,1,1),Vector3(1,1,1),Vector3(1,0,1),Vector3(0,0,1)]],
	[Vector3i(0,0,-1), [Vector3(1,1,0),Vector3(0,1,0),Vector3(0,0,0),Vector3(1,0,0)]]]

var edits := {}   # Vector3i -> Color, or null for a mined block
var spans := {}   # chunk -> Vector2i(lowest, highest) edited y
var chunks := {}
var heights := {}
var material := StandardMaterial3D.new()
var player := CharacterBody3D.new()
var camera := Camera3D.new()
var buddy := MeshInstance3D.new()
var sun := DirectionalLight3D.new()
var sea := MeshInstance3D.new()

func _ready() -> void:
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("87bfe8")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.55, 0.65)
	add_child(env)
	add_child(sun)
	var water := PlaneMesh.new()
	water.size = Vector2(400, 400)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.15, 0.4, 0.7, 0.7)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.material = wm
	sea.mesh = water
	add_child(sea)
	var body := CollisionShape3D.new()
	body.shape = CapsuleShape3D.new()
	body.shape.radius = 0.35
	body.shape.height = 1.7
	player.add_child(body)
	camera.position.y = 0.65
	player.add_child(camera)
	add_child(player)
	player.position = Vector3(0.5, maxi(h(0, 0), WorldGen.SEA) + 3, 0.5)
	var orb := SphereMesh.new()
	orb.radius = 0.35
	orb.height = 0.7
	buddy.mesh = orb
	buddy.position = player.position
	add_child(buddy)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			build(Vector2i(dx, dz))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func h(x: int, z: int) -> int:
	var k := Vector2i(x, z)
	if not heights.has(k):
		heights[k] = WorldGen.height(x, z)
	return heights[k]

func chunk_of(x: int, z: int) -> Vector2i:
	return Vector2i(floori(x / float(SIZE)), floori(z / float(SIZE)))

func block(p: Vector3i):
	if edits.has(p):
		return edits[p]
	var top := h(p.x, p.z)
	if p.y > top:
		return null
	if p.y == top:
		return WorldGen.surface_colour(p.x, p.z, top)
	return Color("80603f") if p.y > top - 3 else Color("6f7378")

func set_block(p: Vector3i, value) -> void:
	edits[p] = value
	var c := chunk_of(p.x, p.z)
	var s: Vector2i = spans.get(c, Vector2i(p.y, p.y))
	spans[c] = Vector2i(mini(s.x, p.y), maxi(s.y, p.y))

func plant_trees(c: Vector2i) -> void:
	for x in range(c.x * SIZE + 2, c.x * SIZE + 14):
		for z in range(c.y * SIZE + 2, c.y * SIZE + 14):
			var top := h(x, z)
			if WorldGen.h2(x, z) < 0.985 or top <= 7 or top >= 40:
				continue
			for y in range(1, 5):
				set_block(Vector3i(x, top + y, z), Color("6b4a2b"))
			for dx in range(-2, 3):
				for dz in range(-2, 3):
					for y in range(4, 7):
						if absi(dx) + absi(dz) + absi(y - 5) < 4:
							set_block(Vector3i(x + dx, top + y, z + dz), Color("2f7a32"))

func build(c: Vector2i, fresh := true) -> void:
	if chunks.has(c):
		if fresh:
			return
		chunks[c].free()
	elif fresh and not spans.has(c):
		plant_trees(c)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(c.x * SIZE, (c.x + 1) * SIZE):
		for z in range(c.y * SIZE, (c.y + 1) * SIZE):
			var low := mini(h(x, z), mini(mini(h(x-1, z), h(x+1, z)), mini(h(x, z-1), h(x, z+1))))
			var high := h(x, z)
			if spans.has(c):
				low = mini(low, spans[c].x - 1)
				high = maxi(high, spans[c].y)
			for y in range(low, high + 1):
				var p := Vector3i(x, y, z)
				var colour = block(p)
				if colour == null:
					continue
				for f in FACES:
					if block(p + f[0]) != null:
						continue
					for i in [0, 1, 2, 0, 2, 3]:
						st.set_color(colour)
						st.set_normal(Vector3(f[0]))
						st.add_vertex(Vector3(p) + f[1][i])
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = material
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = mesh.mesh.create_trimesh_shape()
	shape.shape.backface_collision = true
	solid.add_child(shape)
	mesh.add_child(solid)
	add_child(mesh)
	chunks[c] = mesh

func stream() -> void:
	var here := chunk_of(floori(player.position.x), floori(player.position.z))
	for c in chunks.keys():
		if maxi(absi(c.x - here.x), absi(c.y - here.y)) > VIEW + 1:
			chunks[c].queue_free()
			chunks.erase(c)
	for r in VIEW + 1: # nearest first, one chunk per frame
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if not chunks.has(here + Vector2i(dx, dz)):
					build(here + Vector2i(dx, dz))
					return

func _physics_process(delta: float) -> void:
	var input := Vector3(
		int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)), 0,
		int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W)))
	var move := (player.basis * input).normalized() * 6.0
	player.velocity.x = move.x
	player.velocity.z = move.z
	var swimming := player.position.y < WorldGen.SEA + 1
	player.velocity.y -= (3.0 if swimming else 20.0) * delta
	if Input.is_physical_key_pressed(KEY_SPACE) and (swimming or player.is_on_floor()):
		player.velocity.y = 3.0 if swimming else 7.5
	player.move_and_slide()

func _process(delta: float) -> void:
	stream()
	sea.position = Vector3(player.position.x, WorldGen.SEA + 0.8, player.position.z)
	var goal := player.position + player.basis * Vector3(1.2, 0.3, -1.5)
	buddy.position = buddy.position.lerp(goal, minf(1.0, delta * 3.0))
	sun.rotation.x = -fmod(Time.get_ticks_msec() / 1000.0 / 2400.0 * TAU + 0.9, TAU)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.rotate_y(-event.relative.x * 0.003)
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * 0.003, -1.5, 1.5)
	elif event is InputEventKey and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		edit(event.button_index == MOUSE_BUTTON_LEFT)

func edit(mine: bool) -> void:
	var from := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - camera.global_basis.z * 6.0, 1, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var p := Vector3i((hit.position + hit.normal * (-0.5 if mine else 0.5)).floor())
	if not mine and Vector3(p).distance_to(player.position - Vector3(0.5, 0.5, 0.5)) < 1.2:
		return
	set_block(p, null if mine else Color("b5793e"))
	for d in [Vector3i.ZERO, Vector3i(1,0,0), Vector3i(-1,0,0), Vector3i(0,0,1), Vector3i(0,0,-1)]:
		var c := chunk_of(p.x + d.x, p.z + d.z)
		if chunks.has(c):
			build(c, false)
