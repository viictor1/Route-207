extends Control

@export var mundo_min: Vector2 = Vector2(-2820, -1650)
@export var mundo_max: Vector2 = Vector2(1820, 620)
@export var margem: Vector2 = Vector2(7.5, 7.5)

@onready var pista: TextureRect = $Pista
@onready var ponto: TextureRect = $Ponto

var carro: Node2D


func _ready() -> void:
	ponto.self_modulate = CoresCarro.cor(GameState.cor_jogador)


func _process(_delta: float):
	if carro == null:
		carro = get_tree().get_first_node_in_group("player")
		return

	var t := (carro.global_position - mundo_min) / (mundo_max - mundo_min)
	var area := pista.size - margem * 2
	ponto.position = pista.position + margem + t * area - ponto.size / 2
