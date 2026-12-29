extends Node

const SETTINGS_PATH := "user://settings.cfg"

var control_mode: int = ControlModes.Mode.CLASSIC_MOBA
var edge_pan_enabled: bool = true
var ollama_enabled: bool = true
var ollama_url: String = "http://localhost:11434"
var ollama_model: String = "qwen3:1.7b"
var ai_poll_min_seconds: float = 2.5
var ai_poll_max_seconds: float = 4.0
var master_volume: float = 0.8


func _ready() -> void:
	load_settings()


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	control_mode = int(config.get_value("controls", "mode", control_mode))
	edge_pan_enabled = bool(config.get_value("controls", "edge_pan", edge_pan_enabled))
	ollama_enabled = bool(config.get_value("ai", "ollama_enabled", ollama_enabled))
	ollama_url = str(config.get_value("ai", "ollama_url", ollama_url)).strip_edges()
	ollama_model = str(config.get_value("ai", "ollama_model", ollama_model)).strip_edges()
	ai_poll_min_seconds = clampf(float(config.get_value("ai", "poll_min", ai_poll_min_seconds)), 1.5, 8.0)
	ai_poll_max_seconds = clampf(float(config.get_value("ai", "poll_max", ai_poll_max_seconds)), ai_poll_min_seconds, 10.0)
	master_volume = clampf(float(config.get_value("audio", "master", master_volume)), 0.0, 1.0)


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("controls", "mode", control_mode)
	config.set_value("controls", "edge_pan", edge_pan_enabled)
	config.set_value("ai", "ollama_enabled", ollama_enabled)
	config.set_value("ai", "ollama_url", ollama_url)
	config.set_value("ai", "ollama_model", ollama_model)
	config.set_value("ai", "poll_min", ai_poll_min_seconds)
	config.set_value("ai", "poll_max", ai_poll_max_seconds)
	config.set_value("audio", "master", master_volume)
	config.save(SETTINGS_PATH)


func set_control_mode(mode: int) -> void:
	if mode == control_mode:
		return
	control_mode = mode
	save_settings()
	GlobalEventBus.settings_changed.emit()


func toggle_control_mode() -> void:
	set_control_mode(ControlModes.Mode.WASD_ACTION if control_mode == ControlModes.Mode.CLASSIC_MOBA else ControlModes.Mode.CLASSIC_MOBA)


func set_ollama_enabled(enabled: bool) -> void:
	ollama_enabled = enabled
	save_settings()
	GlobalEventBus.settings_changed.emit()


func set_ollama_endpoint(url: String, model: String) -> void:
	ollama_url = url.strip_edges().trim_suffix("/")
	ollama_model = model.strip_edges()
	save_settings()
	GlobalEventBus.settings_changed.emit()


func set_edge_pan_enabled(enabled: bool) -> void:
	edge_pan_enabled = enabled
	save_settings()
	GlobalEventBus.settings_changed.emit()


func set_ai_poll_range(min_seconds: float, max_seconds: float) -> void:
	ai_poll_min_seconds = clampf(min_seconds, 1.5, 8.0)
	ai_poll_max_seconds = clampf(max_seconds, ai_poll_min_seconds, 10.0)
	save_settings()
	GlobalEventBus.settings_changed.emit()


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	save_settings()
	GlobalEventBus.settings_changed.emit()
