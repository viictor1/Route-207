extends Control

const TRACK_SELECT_SCENE := "res://scenes/track_select.tscn"

@onready var _time_attack_button: Button = $Center/MenuBox/TimeAttackButton
@onready var _race_button: Button = $Center/MenuBox/RaceButton
@onready var _credits_button: Button = $Center/MenuBox/CreditsButton
@onready var _quit_button: Button = $Center/MenuBox/QuitButton
@onready var _credits_overlay: ColorRect = $CreditsOverlay
@onready var _close_credits_button: Button = $CreditsOverlay/CenterContainer/PanelContainer/VBoxContainer/CloseButton


func _ready() -> void:
	_time_attack_button.pressed.connect(_on_time_attack_pressed)
	_race_button.disabled = false
	_race_button.text = "Corrida"
	_race_button.pressed.connect(_on_race_pressed)
	_credits_button.pressed.connect(_on_credits_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_close_credits_button.pressed.connect(_on_close_credits_pressed)
	_time_attack_button.grab_focus()


func _input(event: InputEvent) -> void:
	if _credits_overlay.visible and event.is_action_pressed("ui_cancel"):
		_on_close_credits_pressed()
		get_viewport().set_input_as_handled()


func _on_time_attack_pressed() -> void:
	GameState.modo_corrida = false
	get_tree().change_scene_to_file(TRACK_SELECT_SCENE)


func _on_race_pressed() -> void:
	GameState.modo_corrida = true
	get_tree().change_scene_to_file(TRACK_SELECT_SCENE)


func _on_credits_pressed() -> void:
	_credits_overlay.visible = true
	_close_credits_button.grab_focus()


func _on_close_credits_pressed() -> void:
	_credits_overlay.visible = false
	_credits_button.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()
