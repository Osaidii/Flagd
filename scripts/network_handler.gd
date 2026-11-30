extends Node2D

const MAINMENU = preload("uid://bj036ei1co418")

const IP_ADDRESS := "127.0.0.1"
const CONNECT_TIMEOUT := 3.0
const PORT := 7583

var match_id := ""
var connected := false
var was_open := false
var socket: WebSocketPeer 
var current_scene: Control = null
var pending_messages: Array[String] = []
var connect_t := 0.0
var attempts := 0

func start_client() -> bool:
	if socket != null and socket.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		return false
	socket = WebSocketPeer.new()
	pending_messages.clear()
	attempts = 1
	connect_t = 0.0
	var err := socket.connect_to_url("ws://" + IP_ADDRESS + ":" + str(PORT))
	if err != OK:
		push_error("connect failed: %d" % err)
		return false
	connected = false
	return true

func send_to_server(type: String, args: Array = []) -> bool:
	if socket == null:
		return false
	var state = socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		socket.send_text(JSON.stringify({"type": type, "args":args}))
		return true 
	if state == WebSocketPeer.STATE_CONNECTING and socket != null and connected:
		pending_messages.append(JSON.stringify({"type": type, "args": args}))
		return true
	push_warning("not connected, dropped: %s" % type)
	return false

func _handle_message(text: String) -> void:
	var json = JSON.parse_string(text)
	if typeof(json) != TYPE_DICTIONARY:
		return
	var type = json.get("type", "")
	var args = json.get("args", [])
	match type:
		"match_found":
			if current_scene and current_scene.has_signal("match_found"):
				current_scene.emit_signal("match_found")
				match_id = args[0]
		"matchmaking_status":
			if args.is_empty():
				return
			match args[0]:
				"started searching":
					if current_scene and current_scene.has_signal("search_started"):
						current_scene.emit_signal("search_started")
				"already searching":
					if current_scene and current_scene.has_signal("already_searching"):
						current_scene.emit_signal("already_searching")
				"cancelled searching":
					if current_scene and current_scene.has_signal("searching_cancelled"):
						current_scene.emit_signal("searching_cancelled")
		"opponent_left":
			if current_scene and current_scene.has_signal("opponent_left"):
				current_scene.emit_signal("opponent_left")
		"codes_list":
			if current_scene and current_scene.has_signal("list_recieved"):
				print("list recieved %d" % args[0])
				current_scene.list_recieved.emit(args[0])

func _process(_delta: float) -> void:
	if socket == null:
		return
	socket.poll()
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		was_open = true
		connected = true
		while not pending_messages.is_empty():
			socket.send_text(pending_messages.pop_front())
		while socket.get_available_packet_count() > 0:
			var text := socket.get_packet().get_string_from_utf8()
			var msg = JSON.parse_string(text)
			if typeof(msg) == TYPE_DICTIONARY:
				_handle_message(text)
			else:
				push_warning("server sent invalid JSON: %s" % text)
	elif state == WebSocketPeer.STATE_CONNECTING:
		connect_t += _delta
		if connect_t >= CONNECT_TIMEOUT:
			socket.close()
			socket = null
			connected = false
			pending_messages.clear()
			if attempts < 2 and not was_open:
				attempts += 1
				connect_t = 0.0
				socket = WebSocketPeer.new()
				if socket.connect_to_url("ws://" + IP_ADDRESS + ":" + str(PORT)) != OK:
					socket = null
	elif state == WebSocketPeer.STATE_CLOSED:
		was_open = false
		pending_messages.clear()
		connected = false
		socket = null
