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
var building := false
var actions = preload("res://actions.gd").new()
var dock: CanvasLayer = preload("res://dock.gd").new()
var me := {"inventory": preload("res://inventory.gd").new(), "node": null, "reach": 8.0}
var symbiote: Node = preload("res://symbiote.gd").new()
var colours := {}
var heights := {}
var material := StandardMaterial3D.new()
var player := CharacterBody3D.new()
var camera := Camera3D.new()
var buddy := Node3D.new() # the fairy
var wings: Array[Node3D] = []
var avatar := Node3D.new()
var helmet := Node3D.new()
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var stride := 0.0
var arm := SpringArm3D.new()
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
	make_avatar()
	player.add_child(avatar)
	arm.position = Vector3(0, 0.9, 0)
	arm.rotation.x = -0.25
	arm.spring_length = 3.0
	arm.margin = 0.3
	arm.add_excluded_object(player.get_rid())
	camera.h_offset = 0.55 # over the shoulder, so the character does not hide the target
	player.add_child(arm)
	arm.add_child(camera)
	add_child(player)
	player.position = Vector3(0.5, maxi(h(0, 0), WorldGen.SEA) + 3, 0.5)
	make_fairy()
	buddy.position = player.position
	add_child(buddy)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			build(Vector2i(dx, dz))
	var hud := CenterContainer.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cross := Label.new()
	cross.text = "+"
	hud.add_child(cross)
	add_child(hud)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	actions.game = self
	me.node = player
	add_child(symbiote)
	dock.inventory = me.inventory
	dock.other = symbiote.me.inventory
	add_child(dock)

func part(parent: Node3D, mesh: PrimitiveMesh, size: Vector3, at: Vector3, colour: Color, glow := false) -> void:
	var node := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if colour.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	node.mesh = mesh
	node.scale = size # primitive meshes are 1 unit across (spheres: see radius)
	if mesh is SphereMesh:
		mesh.radius = 0.5
		mesh.height = 1.0
	node.position = at
	parent.add_child(node)

const GOLD := Color("e8b53c")
const BLUE := Color("1f4fb8")
const MAGIC := Color("5fd8ff")

# Armoured golem: nothing touches, magic holds the pieces together. Faces -Z.
func make_avatar() -> void:
	# chest plate, blue tabard, chest gem and floating waist
	armour(avatar, tapered(0.34, 0.2, 0.55), Vector3(0, 0.17, 0), GOLD)
	armour(avatar, box(0.2, 0.42, 0.06), Vector3(0, 0.08, -0.27), BLUE)
	armour(avatar, orb(0.08), Vector3(0, 0.26, -0.31), MAGIC, true)
	armour(avatar, tapered(0.2, 0.15, 0.14), Vector3(0, -0.24, 0), BLUE)
	# floating helmet: dome, glowing visor, neck guard, crest and horns
	helmet.position = Vector3(0, 0.74, 0)
	avatar.add_child(helmet)
	armour(helmet, orb(0.21), Vector3.ZERO, GOLD)
	armour(helmet, tapered(0.2, 0.24, 0.13), Vector3(0, -0.13, 0.02), BLUE)
	armour(helmet, box(0.26, 0.045, 0.05), Vector3(0, -0.01, -0.21), MAGIC, true)
	armour(helmet, box(0.06, 0.16, 0.36), Vector3(0, 0.21, 0.03), BLUE)
	for side in [-1, 1]:
		var horn := armour(helmet, tapered(0.0, 0.055, 0.28), Vector3(0.23 * side, 0.14, 0), GOLD)
		horn.rotation.z = -0.55 * side
		# legs: thigh and boot, each tapering downwards
		var leg := joint(Vector3(0.17 * side, -0.22, 0))
		armour(leg, tapered(0.11, 0.07, 0.25), Vector3(0, -0.24, 0), GOLD)
		armour(leg, tapered(0.1, 0.045, 0.22), Vector3(0, -0.51, 0), BLUE)
		legs.append(leg)
		# arms: shoulder plate, upper arm, then a gauntlet tapering to a point
		var limb := joint(Vector3(0.54 * side, 0.4, 0))
		armour(limb, orb(0.14), Vector3(0.02 * side, 0.03, 0), BLUE)
		armour(limb, tapered(0.085, 0.055, 0.24), Vector3(0, -0.24, 0), GOLD)
		armour(limb, orb(0.035), Vector3(0, -0.41, 0), MAGIC, true)
		armour(limb, tapered(0.11, 0.025, 0.32), Vector3(0, -0.63, 0), GOLD)
		arms.append(limb)
	var light := OmniLight3D.new()
	light.light_color = MAGIC
	light.omni_range = 2.5
	light.light_energy = 0.6
	avatar.add_child(light)

func joint(at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	avatar.add_child(pivot)
	return pivot

func tapered(top: float, bottom: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = 8 # flat facets read as armour plates
	return m

func box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m

func orb(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	return m

func armour(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, colour: Color, glow := false) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.metallic = 0.6
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = colour
	mat.emission_energy_multiplier = 1.8 if glow else 0.12
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node

func animate(delta: float) -> void:
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var swing := 0.0
	if speed > 0.5:
		stride += delta * 10.0
		swing = sin(stride) * 0.75
		# turn the body toward where it is walking (avatar is a child of player)
		var world_yaw := atan2(-player.velocity.x, -player.velocity.z)
		avatar.rotation.y = lerp_angle(avatar.rotation.y, world_yaw - player.rotation.y, minf(1.0, delta * 12.0))
	# magic hover: helmet and arms drift gently out of step
	var t := Time.get_ticks_msec() / 1000.0
	helmet.position.y = 0.74 + sin(t * 2.2) * 0.025
	for i in 2:
		arms[i].position.y = 0.4 + sin(t * 2.6 + i * PI) * 0.03
		var side := 1.0 if i == 0 else -1.0
		legs[i].rotation.x = lerpf(legs[i].rotation.x, swing * side, minf(1.0, delta * 15.0))
		arms[i].rotation.x = lerpf(arms[i].rotation.x, -swing * side, minf(1.0, delta * 15.0))

func make_fairy() -> void:
	part(buddy, SphereMesh.new(), Vector3(0.14, 0.26, 0.14), Vector3(0, -0.04, 0), Color("8ff7d0"), true)
	part(buddy, SphereMesh.new(), Vector3(0.16, 0.16, 0.16), Vector3(0, 0.15, 0), Color("fff0c8"), true)
	for side in [-1, 1]:
		var wing := Node3D.new() # pivot at the fairy's back, so the wing flaps around it
		part(wing, SphereMesh.new(), Vector3(0.34, 0.24, 0.02), Vector3(0.19 * side, 0.08, 0), Color(0.8, 0.95, 1.0, 0.6), true)
		part(wing, SphereMesh.new(), Vector3(0.22, 0.14, 0.02), Vector3(0.13 * side, -0.09, 0), Color(0.9, 0.8, 1.0, 0.6), true)
		wing.position.z = 0.07
		buddy.add_child(wing)
		wings.append(wing)
	var light := OmniLight3D.new()
	light.light_color = Color("9dffd9")
	light.omni_range = 5.0
	buddy.add_child(light)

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
		var k := Vector2i(p.x, p.z)
		if not colours.has(k):
			colours[k] = WorldGen.surface_colour(p.x, p.z, top)
		return colours[k]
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

func build(c: Vector2i, fresh := true, spread := false) -> void:
	if chunks.has(c):
		if fresh:
			return
		chunks[c].free()
	elif fresh and not spans.has(c):
		plant_trees(c)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var started := Time.get_ticks_usec()
	for x in range(c.x * SIZE, (c.x + 1) * SIZE):
		for z in range(c.y * SIZE, (c.y + 1) * SIZE):
			# streaming: spend at most 6 ms per frame, so the camera stays responsive
			if spread and Time.get_ticks_usec() - started > 6000:
				await get_tree().process_frame
				started = Time.get_ticks_usec()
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
	if building:
		return
	var here := chunk_of(floori(player.position.x), floori(player.position.z))
	for c in chunks.keys():
		if maxi(absi(c.x - here.x), absi(c.y - here.y)) > VIEW + 1:
			chunks[c].queue_free()
			chunks.erase(c)
	for r in VIEW + 1: # nearest first, one chunk per frame
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if not chunks.has(here + Vector2i(dx, dz)):
					building = true
					await build(here + Vector2i(dx, dz), true, true)
					building = false
					return

func _physics_process(delta: float) -> void:
	var input := Vector3(
		int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)), 0,
		int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W)))
	if symbiote.typing():
		input = Vector3.ZERO
	var move := (player.basis * input).normalized() * 6.0
	player.velocity.x = move.x
	player.velocity.z = move.z
	var swimming := player.position.y < WorldGen.SEA + 1
	player.velocity.y -= (3.0 if swimming else 20.0) * delta
	if not symbiote.typing() and Input.is_physical_key_pressed(KEY_SPACE) and (swimming or player.is_on_floor()):
		player.velocity.y = 3.0 if swimming else 7.5
	player.move_and_slide()

func _process(delta: float) -> void:
	stream()
	animate(delta)
	# Q/E and arrow keys also turn the camera (works when a touchpad locks during typing)
	if not symbiote.typing():
		look(Vector2(
		int(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_E))
			- int(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_Q)),
		int(Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_UP))) * 2.2 * delta)
	sea.position = Vector3(player.position.x, WorldGen.SEA + 0.8, player.position.z)
	var t := Time.get_ticks_msec() / 1000.0
	var goal := player.position + player.basis * Vector3(-0.9, 0.9, -0.4)
	goal = symbiote.target(goal)
	goal.y += sin(t * 3.0) * 0.15 # hover
	buddy.position = buddy.position.lerp(goal, minf(1.0, delta * 3.0))
	buddy.rotation.y = lerp_angle(buddy.rotation.y, player.rotation.y, minf(1.0, delta * 5.0))
	for i in wings.size():
		wings[i].rotation.y = sin(t * 22.0) * 0.7 * (-1 if i == 0 else 1)
	sun.rotation.x = -fmod(Time.get_ticks_msec() / 1000.0 / 2400.0 * TAU + 0.9, TAU)

func look(amount: Vector2) -> void:
	player.rotate_y(-amount.x)
	avatar.rotate_y(amount.x)
	arm.rotation.x = clampf(arm.rotation.x - amount.y, -1.3, 0.6)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative * 0.003)
	elif event is InputEventKey and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventKey and event.pressed and event.keycode == KEY_C:
		symbiote.bubble.text = actions.perform("craft_planks", me)
	elif event is InputEventMouseButton and event.pressed and event.button_index <= MOUSE_BUTTON_RIGHT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		edit(event.button_index == MOUSE_BUTTON_LEFT)

func edit(mine: bool) -> void:
	var centre := get_viewport().get_visible_rect().size / 2.0
	var from := camera.project_ray_origin(centre)
	var query := PhysicsRayQueryParameters3D.create(from, from + camera.project_ray_normal(centre) * 14.0, 1, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.position.distance_to(player.position) > 6.0:
		return
	var aim: Vector3 = hit.position - player.position
	avatar.rotation.y = atan2(-aim.x, -aim.z) - player.rotation.y
	var p := Vector3i((hit.position + hit.normal * (-0.5 if mine else 0.5)).floor())
	var problem := ""
	if mine:
		problem = actions.perform("mine", me, {"target": p})
	elif dock.held() != "":
		problem = actions.perform("place", me, {"target": p, "item": dock.held()})
	if problem != "":
		symbiote.bubble.text = problem

func change_block(p: Vector3i, value) -> void:
	set_block(p, value)
	for d in [Vector3i.ZERO, Vector3i(1,0,0), Vector3i(-1,0,0), Vector3i(0,0,1), Vector3i(0,0,-1)]:
		var c := chunk_of(p.x + d.x, p.z + d.z)
		if chunks.has(c):
			build(c, false)
