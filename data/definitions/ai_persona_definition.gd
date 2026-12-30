class_name AIPersonaDefinition
extends Resource

@export var id: StringName = &"balanced"
@export var display_name: String = "Balanced Tactician"
@export_multiline var description: String = ""
@export_range(0.0, 1.0) var aggression: float = 0.55
@export_range(0.0, 1.0) var cohesion: float = 0.6
@export_range(0.0, 1.0) var objective_focus: float = 0.6
@export_range(0.0, 1.0) var risk_tolerance: float = 0.5
@export var lane_preference: int = -1
@export var preferred_actions: Array[StringName] = []
@export var chat_lines: Array[String] = []
@export var accent_color: Color = Color(0.55, 0.8, 1.0)
