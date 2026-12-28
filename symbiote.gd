# The fairy's body: chat box, link to the Python brain, and the actions it can take
extends Node

const TRUNK := Color("6b4a2b")
const RADIUS := 64 # as far as the world is drawn
const Navigator := preload("res://navigator.gd")

var game: Node3D # main.gd
var net := PacketPeerUDP.new()
var chat := LineEdit.new()
var bubble := Label3D.new()
var task := "follow"
var spot := Vector3.ZERO
var nav = Navigator.new()
var board := {"player_aim": null, "claim": null} # shared co-op blackboard
var queue: Array = [] # steps still to do
var route: Array[Vector3] = []
var stalls := 0
var closest := INF
var anchor = null # where the next build starts
var me := {"inventory": preload("res://inventory.gd").new(), "node": null, "reach": 8.0}
var timer := 0.0

func _ready() -> void:
	game = get_parent()
	nav.game = game
	me.node = game.buddy
	net.connect_to_host("127.0.0.1", 9999)
	var layer := CanvasLayer.new()
	chat.placeholder_text = "Talk to your symbiote, then press Enter"
	chat.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 16)
	chat.visible = false
	chat.offset_top -= 130 # sit above the dock
	chat.offset_bottom -= 130
	chat.text_submitted.connect(ask)
	layer.add_child(chat)
	add_child(layer)
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.no_depth_test = true
	bubble.pixel_size = 0.004
	bubble.position.y = 0.55
	bubble.text = "Press T to talk"
	game.buddy.add_child(bubble)

func typing() -> bool:
	return chat.visible

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.keycode == KEY_T and not typing():
		chat.visible = true
		chat.grab_focus()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if typing() and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close_chat()
		get_viewport().set_input_as_handled()

func close_chat() -> void:
	chat.clear()
	chat.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func ask(text: String) -> void:
	close_chat()
	if text.strip_edges() == "":
		return
	bubble.text = "..."
	var seen := {"text": text, "player": cell(game.player.position), "fairy": cell(game.buddy.position),
		"looking_at": null, "place_at": null, "inventory": me.inventory.slots.filter(func(s): return s != null), "nearby": nearby()}
	var hit := aim()
	anchor = null
	if not hit.is_empty():
		anchor = Vector3i((hit.position + hit.normal * 0.5).floor())
		seen.looking_at = cell(hit.position - hit.normal * 0.5)
		seen.place_at = cell(hit.position + hit.normal * 0.5)
	net.put_packet(JSON.stringify(seen).to_utf8_buffer())

func cell(p: Vector3) -> Array:
	return [floori(p.x), floori(p.y), floori(p.z)]

func aim() -> Dictionary:
	var camera: Camera3D = game.camera
	var centre := get_viewport().get_visible_rect().size / 2.0
	var from := camera.project_ray_origin(centre)
	var query := PhysicsRayQueryParameters3D.create(from, from + camera.project_ray_normal(centre) * 60.0, 1, [game.player.get_rid()])
	return game.get_world_3d().direct_space_state.intersect_ray(query)

func _process(delta: float) -> void:
	while net.get_available_packet_count() > 0:
		var data = JSON.parse_string(net.get_packet().get_string_from_utf8())
		if data is Dictionary:
			bubble.text = str(data.get("say", ""))
			plan(data.get("steps", []))
	var hit := aim()
	board.player_aim = null if hit.is_empty() else Vector3i((hit.position - hit.normal * 0.5).floor())
	if not queue.is_empty():
		work(queue[0], delta)

# A new order replaces the old plan, so "stop" always wins
func plan(steps: Array) -> void:
	if steps.is_empty():
		return
	queue.clear()
	next_step()
	task = "follow"
	# every step is queued and runs only when its turn comes, so it sees earlier results
	for step in steps:
		match str(step.get("tool", "")):
			"stop":
				queue.clear()
			"move_to", "mine", "place":
				if step.has("x") and step.has("z"):
					queue.append(step)
			"follow", "stay", "gather", "build", "design", "give":
				queue.append(step)
	if not queue.is_empty():
		task = "busy"

func next_step() -> void:
	route.clear()
	stalls = 0
	closest = INF
	timer = 0.0
	board.claim = null

func finish(problem := "") -> void:
	if problem != "":
		bubble.text = problem
		queue.clear()
	elif not queue.is_empty():
		queue.pop_front()
	next_step()
	if queue.is_empty():
		task = "stay" if problem == "" else "follow"
		spot = game.buddy.position

func work(step: Dictionary, delta: float) -> void:
	match step.tool:
		"follow", "stay":
			queue.clear()
			next_step()
			task = step.tool
			spot = game.buddy.position
			return
		"give":
			give()
			finish()
			return
		"build", "design":
			start_build(step.get("blocks", []))
			return
		"gather":
			if me.inventory.count(step.item) >= int(step.amount):
				finish()
				return
			var found = source(step.item)
			if found == null:
				finish("No %s within %d blocks. Move closer to some." % [step.item, RADIUS])
			else: # turn the goal into an ordinary mine step
				queue.push_front({"tool": "mine", "x": found.x, "y": found.y, "z": found.z})
				next_step()
			return
	var goal := Vector3(float(step.x) + 0.5, float(step.get("y", 0)) + 0.5, float(step.z) + 0.5)
	if step.tool == "move_to":
		goal = nav.point(Vector2i(int(step.x), int(step.z)))
	board.claim = Vector3i(goal.floor())
	var away: float = game.buddy.position.distance_to(goal)
	if step.has("skip") and away > 4.0:
		route = [goal + Vector3.UP * 1.5] # building: fly straight to the block
		return
	if away > (1.8 if step.tool == "move_to" else 4.0):
		travel(goal, away, delta)
		return
	if step.tool == "move_to":
		finish()
		return
	if step.tool == "mine" and board.claim == board.player_aim:
		bubble.text = "That one's yours, I'll wait."
		return
	timer += delta
	if timer < (0.15 if step.has("skip") else 0.6):
		return
	var args := {"target": board.claim, "item": str(step.get("item", "plank"))}
	if args.item == "plank" and step.tool == "place" and me.inventory.count("plank") == 0:
		game.actions.perform("craft_planks", me)
	var problem: String = game.actions.perform(step.tool, me, args)
	if step.has("skip") and (problem == "Can't build there." or problem == "Someone is standing there."):
		problem = "" # occupied spot: leave it and carry on
	finish(problem)

func travel(goal: Vector3, away: float, delta: float) -> void:
	while not route.is_empty() and game.buddy.position.distance_to(route[0]) < 1.6:
		route.pop_front()
	timer += delta
	if away < closest - 0.5:
		closest = away
		timer = 0.0
		stalls = 0
	elif timer > 1.5: # no progress: find another way, then give up
		route.clear()
		timer = 0.0
		stalls += 1
		if stalls >= 3:
			finish("I can't get there.")
			return
	if route.is_empty():
		route = nav.path(game.buddy.position, goal)
		if route.is_empty():
			route = [goal]

# Where the fairy should fly right now; main.gd passes in the follow position
func target(follow_goal: Vector3) -> Vector3:
	if task == "stay":
		return spot
	if task == "busy":
		return route[0] if not route.is_empty() else game.buddy.position
	return follow_goal

# Natural blocks on the surface or on trees, within RADIUS of the player
func natural() -> Array:
	var out: Array = []
	for p in game.edits:
		if game.edits[p] != null and game.actions.item_of(game.edits[p]) in ["wood", "leaves"]:
			out.append(p)
	var centre: Vector3 = game.player.position
	for x in range(int(centre.x) - RADIUS, int(centre.x) + RADIUS, 2):
		for z in range(int(centre.z) - RADIUS, int(centre.z) + RADIUS, 2):
			var p := Vector3i(x, game.h(x, z), z)
			if p.y > WorldGen.SEA and not game.edits.has(p):
				out.append(p)
	return out.filter(func(p): return Vector3(p).distance_to(centre) <= RADIUS)

# {material: distance to the nearest one}
func nearby() -> Dictionary:
	var out := {}
	for p in natural():
		var item: String = game.actions.item_of(game.block(p))
		var d := roundi(Vector3(p).distance_to(game.player.position))
		out[item] = mini(d, out.get(item, d))
	return out

func source(item: String):
	var best = null
	var fallback = null # dirt and stone can be reached by digging down
	for p in natural():
		if p == board.player_aim or Vector3(p).distance_to(game.player.position) < 4.0:
			continue
		var d: float = Vector3(p).distance_to(game.buddy.position)
		if game.actions.item_of(game.block(p)) == item:
			if best == null or d < Vector3(best).distance_to(game.buddy.position):
				best = p
	if best == null and item in ["dirt", "stone"]:
		var c: Vector3 = game.buddy.position
		var x := floori(c.x) + 5
		var z := floori(c.z)
		var y: int = game.h(x, z)
		while y > 1 and game.block(Vector3i(x, y, z)) == null:
			y -= 1
		fallback = Vector3i(x, y, z)
	return best if best != null else fallback

func start_build(blocks: Array) -> void:
	var yaw: float = game.player.rotation.y + game.avatar.rotation.y
	var f := Vector3(-sin(yaw), 0, -cos(yaw))
	var forward := Vector3i(signi(roundi(f.x)), 0, 0) if absf(f.x) > absf(f.z) else Vector3i(0, 0, signi(roundi(f.z)))
	var right := Vector3i(-forward.z, 0, forward.x)
	var base = anchor if anchor != null else Vector3i(game.player.position.floor()) + forward * 4 - Vector3i(0, 1, 0)
	var width := 0
	var need := {}
	for b in blocks:
		width = maxi(width, int(b[0]) + 1)
		need[b[3]] = need.get(b[3], 0) + 1
	var plan: Array = []
	var seen := nearby()
	# planks come from wood; then collect anything still missing
	var wood_needed: int = need.get("wood", 0) + ceili(maxi(0, need.get("plank", 0) - me.inventory.count("plank")) / 4.0)
	if wood_needed > 0:
		need["wood"] = wood_needed
	for item in need:
		if item != "plank" and me.inventory.count(item) < need[item]:
			if not seen.has(item) and not item in ["dirt", "stone"]:
				finish("No %s within %d blocks. Move closer to some." % [item, RADIUS])
				return
			plan.append({"tool": "gather", "item": item, "amount": need[item]})
	for b in blocks:
		var p: Vector3i = base + right * (int(b[0]) - width / 2) + Vector3i(0, int(b[1]), 0) + forward * int(b[2])
		plan.append({"tool": "place", "x": p.x, "y": p.y, "z": p.z, "item": b[3], "skip": true})
	queue = plan + queue.slice(1)
	next_step()

func give() -> void:
	var moved := 0
	for slot in me.inventory.slots.duplicate():
		if slot != null and game.me.inventory.add(slot.item, slot.count):
			me.inventory.remove(slot.item, slot.count)
			moved += 1
	bubble.text = "Here you go." if moved else "Nothing I can hand over."
