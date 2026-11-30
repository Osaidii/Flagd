extends Control

const MATCH = preload("uid://65yassg2f5h0") as PackedScene
const FILES_MISSING = preload("uid://b5unk6re2a6ax") as PackedScene
const COUNTRIES = "res://storage/countries.json"
const FLAGS = "res://assets/flags/"

@onready var matchmaking: Button = %Mathcmaking
@onready var animations: AnimationPlayer = $Animations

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

func _ready() -> void:
	NetworkHandler.current_scene = self
	match_found.connect(_on_match_found)
	search_started.connect(_search_started)
	searching_cancelled.connect(_search_cancelled)
	already_searching.connect(_already_searching)
	matchmaking.grab_focus()

func _on_matchmaking_pressed() -> void:
	if !NetworkHandler.start_client():
		animations.play("no server")
	NetworkHandler.send_to_server("start_matchmaking", [])

func _on_match_found() -> void:
	get_tree().change_scene_to_packed(MATCH)

func _search_started() -> void:
	matchmaking.disabled = true

func _search_cancelled() -> void:
	matchmaking.disabled = false

func _already_searching() -> void:
	matchmaking.disabled = true

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_settings_pressed() -> void:
	animations.play("settings")
