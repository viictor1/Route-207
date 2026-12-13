extends Control

const MAIN_MENU_SCENE := "res://scenes/menu.tscn"
const TRACK_2_SCENE := "res://scenes/pista_2.tscn"
const TRACK_3_SCENE := "res://scenes/pista_inglaterra.tscn"
const TRACK_4_SCENE := "res://scenes/pista_brasil.tscn"
const TRACK_5_SCENE := "res://scenes/pista_china.tscn"
const TRACK_6_SCENE := "res://scenes/pista_monaco.tscn"

const COLOR_SELECT_SCENE := "res://scenes/selecao_cor.tscn"

@onready var _track_2_button: Button = $Center/MenuBox/TrackGrid/Track2Button
@onready var _track_3_button: Button = $Center/MenuBox/TrackGrid/Track3Button
@onready var _track_4_button: Button = $Center/MenuBox/Track4Button
@onready var _track_5_button: Button = $Center/MenuBox/TrackGrid/Track5Button
@onready var _track_6_button: Button = $Center/MenuBox/TrackGrid/Track6Button
@onready var _back_button: Button = $Center/MenuBox/BackButton


func _ready() -> void:
	_track_2_button.pressed.connect(_on_track_2_pressed)
	_track_3_button.pressed.connect(_on_track_3_pressed)
	_track_4_button.pressed.connect(_on_track_4_pressed)
	_track_5_button.pressed.connect(_on_track_5_pressed)
	_track_6_button.pressed.connect(_on_track_6_pressed)
	_back_button.pressed.connect(_on_back_pressed)


	if not ResourceLoader.exists(TRACK_2_SCENE):
		_track_2_button.disabled = true
		_track_2_button.text += " (Mais pistas em breve)"

	_track_2_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()


func _on_track_2_pressed() -> void:
	if ResourceLoader.exists(TRACK_2_SCENE):
		GameState.cena_pista = TRACK_2_SCENE
		get_tree().change_scene_to_file(COLOR_SELECT_SCENE)

func _on_track_3_pressed() -> void:
	if ResourceLoader.exists(TRACK_3_SCENE):
		GameState.cena_pista = TRACK_3_SCENE
		get_tree().change_scene_to_file(COLOR_SELECT_SCENE)

func _on_track_4_pressed() -> void:
	if ResourceLoader.exists(TRACK_4_SCENE):
		GameState.cena_pista = TRACK_4_SCENE
		get_tree().change_scene_to_file(COLOR_SELECT_SCENE)

func _on_track_5_pressed() -> void:
	GameState.cena_pista = TRACK_5_SCENE
	get_tree().change_scene_to_file(COLOR_SELECT_SCENE)

func _on_track_6_pressed() -> void:
	GameState.cena_pista = TRACK_6_SCENE
	get_tree().change_scene_to_file(COLOR_SELECT_SCENE)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
