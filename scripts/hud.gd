extends CanvasLayer

@onready var linha_posicao: Control = $CantoDireito/LinhaPosicao
@onready var linha_volta: Control = $CantoDireito/LinhaVolta


func _ready() -> void:
	if linha_posicao != null:
		linha_posicao.visible = GameState.modo_corrida
	linha_volta.visible = GameState.modo_corrida
