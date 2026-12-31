class_name OllamaClient
extends Node

signal request_completed(request_id: int, success: bool, content: String, error: String)

const MAX_CONCURRENT := 2
const MAX_QUEUE := 16

var _workers: Array[Dictionary] = []
var _queue: Array[Dictionary] = []
var _next_request_id: int = 1


func _ready() -> void:
	_ensure_workers()


func _ensure_workers() -> void:
	if not _workers.is_empty():
		return
	for index in range(MAX_CONCURRENT):
		var request := HTTPRequest.new()
		request.timeout = 2.5
		request.use_threads = true
		request.accept_gzip = true
		add_child(request)
		request.request_completed.connect(_on_worker_completed.bind(index))
		_workers.append({
			"node": request,
			"busy": false,
			"id": -1,
			"callback": Callable(),
		})


func request_chat(
	messages: Array,
	schema: Dictionary,
	callback: Callable,
	timeout_seconds: float = 2.5,
) -> int:
	if not GameSettings.ollama_enabled:
		return -1
	if _queue.size() >= MAX_QUEUE:
		return -1
	var url := GameSettings.ollama_url.strip_edges().trim_suffix("/") + "/api/chat"
	if not url.begins_with("http://") and not url.begins_with("https://"):
		return -1
	var payload := {
		"model": GameSettings.ollama_model,
		"stream": false,
		"think": false,
		"format": schema,
		"messages": messages,
		"options": {
			"temperature": 0.2,
			"num_predict": 120,
			"num_ctx": 2048,
		},
	}
	var request_id := _next_request_id
	_next_request_id += 1
	_queue.append({
		"id": request_id,
		"url": url,
		"payload": JSON.stringify(payload),
		"callback": callback,
		"timeout": clampf(timeout_seconds, 0.5, 8.0),
	})
	_pump_queue()
	return request_id


func cancel_all() -> void:
	_queue.clear()
	_ensure_workers()
	for worker: Dictionary in _workers:
		var request := worker["node"] as HTTPRequest
		if bool(worker["busy"]):
			request.cancel_request()
		worker["busy"] = false
		worker["id"] = -1
		worker["callback"] = Callable()


func _pump_queue() -> void:
	_ensure_workers()
	while not _queue.is_empty():
		var free_worker := _find_free_worker()
		if free_worker < 0:
			return
		var item: Dictionary = _queue.pop_front()
		var worker: Dictionary = _workers[free_worker]
		var request := worker["node"] as HTTPRequest
		worker["busy"] = true
		worker["id"] = int(item["id"])
		worker["callback"] = item["callback"]
		request.timeout = float(item["timeout"])
		var headers := PackedStringArray(["Content-Type: application/json"])
		var error := request.request(str(item["url"]), headers, HTTPClient.METHOD_POST, str(item["payload"]))
		if error != OK:
			worker["busy"] = false
			worker["id"] = -1
			var callback: Callable = worker["callback"]
			worker["callback"] = Callable()
			_invoke_failure(callback, "request_error_%d" % error)


func _find_free_worker() -> int:
	for index in range(_workers.size()):
		if not bool(_workers[index]["busy"]):
			return index
	return -1


func _on_worker_completed(
	result: int,
	response_code: int,
	_headers: PackedStringArray,
	body: PackedByteArray,
	worker_index: int,
) -> void:
	var worker: Dictionary = _workers[worker_index]
	worker["busy"] = false
	var request_id := int(worker["id"])
	var callback: Callable = worker["callback"]
	worker["id"] = -1
	worker["callback"] = Callable()
	if result != HTTPRequest.RESULT_SUCCESS:
		_invoke_failure(callback, "http_result_%d" % result)
		_pump_queue()
		return
	if response_code < 200 or response_code >= 300:
		_invoke_failure(callback, "http_status_%d" % response_code)
		_pump_queue()
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not parsed is Dictionary:
		_invoke_failure(callback, "invalid_ollama_json")
		_pump_queue()
		return
	var response: Dictionary = parsed
	var content := ""
	var message: Variant = response.get("message", null)
	if message is Dictionary:
		content = str((message as Dictionary).get("content", ""))
	elif response.has("response"):
		content = str(response["response"])
	elif response.has("action"):
		content = JSON.stringify(response)
	if content.is_empty():
		_invoke_failure(callback, "empty_content")
	else:
		if callback.is_valid():
			callback.call(true, content, "")
		request_completed.emit(request_id, true, content, "")
	_pump_queue()


func _invoke_failure(callback: Callable, error: String) -> void:
	call_deferred("_deferred_failure", callback, error)


func _deferred_failure(callback: Callable, error: String) -> void:
	if callback.is_valid():
		callback.call(false, "", error)
	request_completed.emit(-1, false, "", error)
