# One registry for every player and agent ability. Each returns "" on success, or why not.
extends RefCounted

const ITEMS := {"grass": "4c9a3a", "dry_grass": "b5a044", "sand": "d9c27e", "snow": "eef4f7",
	"rock": "7d8288", "stone": "6f7378", "dirt": "80603f", "wood": "6b4a2b",
	"leaves": "2f7a32", "plank": "b5793e"}

var game: Node3D
var registry := {"mine": _mine, "place": _place, "craft_planks": _craft}

func perform(action: String, actor: Dictionary, args := {}) -> String:
	if not registry.has(action):
		return "I don't know how to do that."
	return registry[action].call(actor, args)

static func item_of(colour: Color) -> String:
	for item in ITEMS:
		if Color(ITEMS[item]).is_equal_approx(colour):
			return item
	return "stone"

func _in_reach(actor: Dictionary, p: Vector3i) -> bool:
	return actor.node.position.distance_to(Vector3(p) + Vector3.ONE * 0.5) <= actor.reach

func _mine(actor: Dictionary, args: Dictionary) -> String:
	var p: Vector3i = args.target
	var colour = game.block(p)
	if colour == null or not _in_reach(actor, p):
		return "Nothing to mine there."
	if not actor.inventory.add(item_of(colour)):
		return "Inventory full."
	game.change_block(p, null)
	return ""

func _place(actor: Dictionary, args: Dictionary) -> String:
	var p: Vector3i = args.target
	if game.block(p) != null or not _in_reach(actor, p):
		return "Can't build there."
	if Vector3(p).distance_to(game.player.position - Vector3(0.5, 0.5, 0.5)) < 1.2:
		return "Someone is standing there."
	if not actor.inventory.remove(args.item):
		return "No %s left." % args.item
	game.change_block(p, Color(ITEMS[args.item]))
	return ""

func _craft(actor: Dictionary, _args: Dictionary) -> String:
	if not actor.inventory.remove("wood"):
		return "I need wood."
	if not actor.inventory.add("plank", 4):
		actor.inventory.add("wood")
		return "Inventory full."
	return ""
