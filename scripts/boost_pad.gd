extends Area2D

@export var duracao_boost: float = 1.0
@export var multiplicador_boost: float = 1.4

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D):
	if not body is Car:
		return
	var sentido_pad := Vector2.UP.rotated(global_rotation)
	var frente_carro := Vector2.RIGHT.rotated(body.modelo.angulo)
	if frente_carro.dot(sentido_pad) > 0.0:
		body.aplica_boost(duracao_boost, multiplicador_boost)
