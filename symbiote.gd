# The fairy's body: chat box, link to the Python brain, and the actions it can take
extends Node

const TRUNK := Color("6b4a2b")
const PLANK := Color("b5793e")

var game: Node3D # main.gd
var net := PacketPeerUDP.new()
var chat := LineEdit.new()
var bubble := Label3D.new()
var task := "follow"
var spot := Vector3.ZERO
var tree = null # Vector3i of the trunk block being gathered
var wood := 0
var timer := 0.0

func _ready() -> void:
	game = get_parent()
	net.connect_to_host("127.0.0.1", 9999)
	var layer := CanvasLayer.new()
	chat.placeholder_text = "Talk to your symbiote, then press Enter"
	chat.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 16)
	chat.visible = false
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
	if text.strip_edges() != "":
		bubble.text = "..."
		net.put_packet(JSON.stringify({"text": text, "wood": wood, "task": task}).to_utf8_buffer())

func _process(delta: float) -> void:
	while net.get_available_packet_count() > 0:
		var data = JSON.parse_string(net.get_packet().get_string_from_utf8())
		if data is Dictionary:
			bubble.text = str(data.get("say", ""))
			start(str(data.get("tool", "")))
	if task == "gather_wood":
		gather(delta)

func start(tool_name: String) -> void:
	match tool_name:
		"follow":
			task = "follow"
		"stay":
			task = "stay"
			spot = game.buddy.position
		"gather_wood":
			tree = nearest_trunk()
			task = "gather_wood" if tree != null else "follow"
			if tree == null:
				bubble.text = "I can't find a tree nearby."
		"build_wall":
			build_wall()

# Where the fairy should fly to; main.gd passes in the normal follow position
func target(follow_goal: Vector3) -> Vector3:
	if task == "stay":
		return spot
	if task == "gather_wood" and tree != null:
		return Vector3(tree) + Vector3(0.5, 1.2, 0.5)
	return follow_goal

func nearest_trunk():
	var best = null
	for p in game.edits:
		if game.edits[p] == TRUNK and Vector3(p).distance_to(game.player.position) < 40.0:
			if best == null or Vector3(p).distance_to(game.buddy.position) < Vector3(best).distance_to(game.buddy.position):
				best = p
	return best

func gather(delta: float) -> void:
	if game.buddy.position.distance_to(target(Vector3.ZERO)) > 1.0:
		return
	timer += delta
	if timer < 0.7:
		return
	timer = 0.0
	if game.edits.get(tree) == TRUNK: # the player may have mined it first
		game.change_block(tree, null)
		wood += 1
		bubble.text = "Wood: %d" % wood
	tree = nearest_trunk()
	if tree == null or wood >= 12:
		task = "follow"
		bubble.text = "Done. I have %d wood." % wood

func build_wall() -> void:
	if wood < 6:
		bubble.text = "I need 6 wood, I have %d." % wood
		return
	var yaw: float = game.player.rotation.y + game.avatar.rotation.y
	var forward := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(-forward.z, 0, forward.x)
	var base: Vector3 = game.player.position + forward * 3.0
	var used := 0
	for side in [-1, 0, 1]:
		for level in 2:
			var p := Vector3i((base + right * side + Vector3(0, level - 0.5, 0)).floor())
			if game.block(p) == null:
				game.change_block(p, PLANK)
				used += 1
	wood -= used
