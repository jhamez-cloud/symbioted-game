extends Node

## Narrow global bus. Feature-local communication belongs on the owning node.
## Keep this surface small: lifecycle and cross-scene preferences only.

signal match_started(config: Resource)
signal match_ended(winner_team: int, reason: StringName)
signal team_order_issued(order: StringName, target_position: Vector3)
signal ping_issued(ping_type: StringName, world_position: Vector3)
signal settings_changed
signal campaign_progress_changed
