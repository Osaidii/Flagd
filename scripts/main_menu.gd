extends Control

const MATCH = preload("uid://65yassg2f5h0") as PackedScene
const FILES_MISSING = preload("uid://b5unk6re2a6ax") as PackedScene
const COUNTRIES = "res://storage/countries.json"
const FLAGS = "res://assets/flags/"

@onready var matchmaking: Button = %Matchmaking
@onready var message_anims: AnimationPlayer = %"Message Anims"
@onready var menu_anims: AnimationPlayer = %"Menu Anims"
@onready var waiting_particles: CPUParticles2D = %"Waiting Particles"
@onready var cancel: Button = %Cancel
@onready var searching: Label = $Searching

var dots_in_search := 0

signal match_found
signal search_started
signal searching_cancelled
signal already_searching

func validate_files() -> void: 
	if not FileAccess.file_exists(str(COUNTRIES)):
		get_tree().change_scene_to_packed(FILES_MISSING)
	elif not DirAccess.dir_exists_absolute(FLAGS):
		get_tree().change_scene_to_packed(FILES_MISSING)
	if DirAccess.get_files_at(FLAGS).size() != 508:
		get_tree().change_scene_to_packed(FILES_MISSING)

func update_searching_text() -> void:
	match dots_in_search:
		0:
			searching.text = "Searching."
		1:
			searching.text = "Searching.."
		2:
			searching.text = "Searching..."
		3:
			searching.text = "Searching"
	dots_in_search += 1
	if dots_in_search >= 4:
		dots_in_search = 0

func _ready() -> void:
	NetworkHandler.current_scene = self
	match_found.connect(_on_match_found)
	search_started.connect(_search_started)
	searching_cancelled.connect(_search_cancelled)
	already_searching.connect(_already_searching)
	matchmaking.grab_focus()

func _on_matchmaking_pressed() -> void:
	if not NetworkHandler.start_client():
		if !message_anims.is_playing():
			message_anims.play("no server")
		return
	while NetworkHandler.socket != null and NetworkHandler.socket.get_ready_state() == WebSocketPeer.STATE_CONNECTING:
		await get_tree().process_frame
	if NetworkHandler.connected:
		NetworkHandler.send_to_server("start_matchmaking", [])
	else:
		if !message_anims.is_playing():
			message_anims.play("no server")

func _on_match_found() -> void:
	message_anims.stop()
	searching.text = "Match Found"
	cancel.disabled = true
	waiting_particles.emitting = false
	await get_tree().create_timer(1.0).timeout
	Transition.black_on()
	await get_tree().create_timer(1.2).timeout
	get_tree().change_scene_to_packed(MATCH)

func _search_started() -> void:
	matchmaking.disabled = true
	waiting_particles.emitting = true
	if menu_anims.is_playing():
		return
	menu_anims.play("menu to making")
	cancel.grab_focus()
	await get_tree().create_timer(1.1).timeout
	if !message_anims.is_playing():
		message_anims.play("searching")

func _search_cancelled() -> void:
	matchmaking.disabled = false

func _already_searching() -> void:
	matchmaking.disabled = true

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_settings_pressed() -> void:
	if !message_anims.is_playing():
		message_anims.play("settings")

func _on_cancel_pressed() -> void:
	if menu_anims.is_playing():
		return
	menu_anims.play("making to menu")
	matchmaking.grab_focus()
	NetworkHandler.send_to_server("cancel_matchmaking", [])
