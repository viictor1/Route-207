extends Control

@onready var logo: TextureRect = $TextureRect

var _transitioning := false
var _tween: Tween


func _ready() -> void:
	modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.8)
	_tween.tween_interval(1.5)
	_tween.tween_property(self, "modulate:a", 0.0, 0.8)
	_tween.tween_callback(_go_to_menu)


func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		_go_to_menu()


func _go_to_menu() -> void:
	if _transitioning:
		return
	_transitioning = true
	if _tween and _tween.is_valid():
		_tween.kill()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
