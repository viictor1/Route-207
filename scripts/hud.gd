extends CanvasLayer

@onready var linha_posicao: Control = $CantoDireito/LinhaPosicao


func _ready() -> void:
	if linha_posicao != null:
		linha_posicao.visible = GameState.modo_corrida
