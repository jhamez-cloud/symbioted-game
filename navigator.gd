# A* over voxel columns, read straight from world data, so it works in unloaded chunks too
extends RefCounted

const LEG := 24.0 # macro layer: long trips are split into legs
const LIMIT := 2500
var game: Node3D

func top(c: Vector2i) -> int:
	var y: int = game.h(c.x, c.y)
	while y > 0 and game.block(Vector3i(c.x, y, c.y)) == null:
		y -= 1
	while game.block(Vector3i(c.x, y + 1, c.y)) != null:
		y += 1
	return maxi(y, WorldGen.SEA)

func point(c: Vector2i) -> Vector3:
	return Vector3(c.x + 0.5, top(c) + 2.0, c.y + 0.5)

# Returns waypoints toward the goal (or toward the closest cell it could reach)
func path(from: Vector3, goal: Vector3) -> Array[Vector3]:
	var start := Vector2i(floori(from.x), floori(from.z))
	var flat := Vector2(goal.x - from.x, goal.z - from.z).limit_length(LEG)
	var end := Vector2i(floori(from.x + flat.x), floori(from.z + flat.y))
	var open := {start: Vector2(start).distance_to(end)}
	var cost := {start: 0.0}
	var parent := {}
	var best := start
	for i in LIMIT:
		if open.is_empty():
			break
		var current: Vector2i = open.keys()[0]
		for c in open:
			if open[c] < open[current]:
				current = c
		open.erase(current)
		if Vector2(current).distance_to(end) < Vector2(best).distance_to(end):
			best = current
		if current == end:
			break
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var next: Vector2i = current + Vector2i(dx, dz)
				var climb := top(next) - top(current)
				if next == current or climb > 6:
					continue
				var g: float = cost[current] + Vector2(dx, dz).length() + maxi(climb, 0) * 1.5
				if g < cost.get(next, INF):
					cost[next] = g
					parent[next] = current
					open[next] = g + Vector2(next).distance_to(end)
	var out: Array[Vector3] = []
	while best != start:
		out.push_front(point(best))
		best = parent[best]
	return out
