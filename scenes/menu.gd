extends Control

const TRACK_SELECT_SCENE := "res://scenes/track_select.tscn"

@onready var _time_attack_button: Button = $Center/MenuBox/TimeAttackButton
@onready var _race_button: Button = $Center/MenuBox/RaceButton
@onready var _quit_button: Button = $Center/MenuBox/QuitButton


func _ready() -> void:
	_time_attack_button.pressed.connect(_on_time_attack_pressed)
	_race_button.disabled = false
	_race_button.text = "Corrida"
	_race_button.pressed.connect(_on_race_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_time_attack_button.grab_focus()


func _on_time_attack_pressed() -> void:
	GameState.modo_corrida = false
	get_tree().change_scene_to_file(TRACK_SELECT_SCENE)


func _on_race_pressed() -> void:
	GameState.modo_corrida = true
	get_tree().change_scene_to_file(TRACK_SELECT_SCENE)


func _on_quit_pressed() -> void:
	get_tree().quit()
