extends Control

@onready var flag: TextureRect = %Flag
@onready var text_input: LineEdit = %"Text Input"
@onready var text_bg: ColorRect = %Zone
@onready var flag_name: Label = %"Flag Name"
@onready var camera: Camera2D = %Camera
@onready var menu_anims: AnimationPlayer = $"Menu Anims"
@onready var waiting_for_opponent: Label = $"Waiting for Opponent"

const FILES_MISSING = preload("uid://b5unk6re2a6ax") as PackedScene
const MAIN_MENU = preload("uid://xiwcw4ptloj7") as PackedScene

const COUNTRIES = "res://storage/countries.json"
const FLAGS = "res://assets/flags/"

var countries_json: Dictionary
var current_country_code: String
var codes_list: Array
var started := false

signal opponent_left
signal list_recieved(list: Array)

func load_json() -> Dictionary:
	var file = FileAccess.open(COUNTRIES, FileAccess.READ)
	var json_string = file.get_as_text()
	file.close()
	var json = JSON.new()
	var error = json.parse(json_string)
	if error != OK:
		get_tree().change_scene_to_packed(FILES_MISSING)
		return {}
	return json.data

func load_flag(country_code) -> void:
	var flag_texture: ImageTexture
	var path: String = FLAGS.path_join(country_code.to_lower() + ".png")
	current_country_code = country_code
	var image = Image.new()
	image = Image.load_from_file(path)
	flag_texture = ImageTexture.create_from_image(image)
	flag.texture = flag_texture
	flag_name.text = ""
	flag_name.text = ""

func check_answer(answer: String, country_code: String) -> bool:
	var correct_answers := []
	if not countries_json["countries"].has(country_code):
		return false
	correct_answers.append(countries_json["countries"][country_code])
	if countries_json["aliases"].has(country_code):
		for alias in countries_json["aliases"][country_code]:
			correct_answers.append(alias)
	for ans in correct_answers:
		if answer.strip_edges().to_lower() == ans.to_lower():
			return true
	return false

func correct_answer() -> void:
	flag_name.text = str(countries_json["countries"][current_country_code])
	text_bg.color = Color(0.0, 1.0, 0.0, 1.0)
	await get_tree().create_timer(2.0).timeout
	text_bg.color = Color(1.0, 1.0, 1.0, 1.0)
	text_input.clear()
	text_input.grab_focus()

func wrong_answer() -> void:
	camera.screen_shake(10, 0.3)
	text_bg.color = Color(1.0, 0.0, 0.0, 1.0)
	await get_tree().create_timer(0.5).timeout
	text_bg.color = Color(1.0, 1.0, 1.0, 1.0)
	text_input.grab_focus()

func random_country_code(exclude: String = "") -> String:
	var codes: Array = countries_json["countries"].keys()
	if exclude != "":
		codes = codes.filter(func(c): return c != exclude)
	if codes.is_empty():
		return ""
	return codes.pick_random()

func start_match() -> void:
	waiting_for_opponent.text = "Match starting in ..."
	await get_tree().create_timer(2.0).timeout
	waiting_for_opponent.text = "3"
	await get_tree().create_timer(1.0).timeout
	waiting_for_opponent.text = "2"
	await get_tree().create_timer(1.0).timeout
	waiting_for_opponent.text = "1"
	await get_tree().create_timer(1.0).timeout
	started = true

func _ready() -> void:
	list_recieved.connect(_list_recieved)
	opponent_left.connect(_opponent_left)
	await get_tree().create_timer(1.0).timeout
	Transition.black_off()
	await get_tree().create_timer(1.5).timeout
	menu_anims.play("load scene")
	await get_tree().create_timer(1.0).timeout
	NetworkHandler.send_to_server("match_ready", [])

func _process(delta: float) -> void:
	if started:
		print(codes_list)

func _opponent_left() -> void:
	get_tree().change_scene_to_packed(MAIN_MENU)

func _list_recieved(codes: Array) -> void:
	codes_list = codes
	start_match()

func _on_answer_submitted(new_text: String) -> void:
	if !NetworkHandler.CONNECTED:
		NetworkHandler.start_client()
	NetworkHandler.send_to_server("check_answer", [new_text])
	if check_answer(new_text, current_country_code):
		await correct_answer()
		load_flag(random_country_code())
	else:
		wrong_answer()
 
