extends Control

const COR_RIVAL := Color(1.0, 0.15, 0.15)

@export var mundo_min: Vector2 = Vector2(-2820, -1650)
@export var mundo_max: Vector2 = Vector2(1820, 620)
@export var margem: Vector2 = Vector2(7.5, 7.5)

@onready var pista: TextureRect = $Pista
@onready var ponto: TextureRect = $Ponto

var carro: Node2D
var _pontos_rivais := {}


func _ready() -> void:
	ponto.self_modulate = CoresCarro.cor(GameState.cor_jogador)


func _process(_delta: float):
	if carro == null:
		carro = get_tree().get_first_node_in_group("player")
	if carro != null:
		_posicionar(ponto, carro)
	_atualizar_rivais()


func _atualizar_rivais() -> void:
	for rival in _pontos_rivais.keys():
		if not is_instance_valid(rival):
			_pontos_rivais[rival].queue_free()
			_pontos_rivais.erase(rival)

	for rival in get_tree().get_nodes_in_group("rival"):
		if not (rival is Node2D):
			continue
		if not _pontos_rivais.has(rival):
			var novo := TextureRect.new()
			novo.texture = ponto.texture
			novo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			novo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			novo.size = ponto.size
			novo.self_modulate = COR_RIVAL
			novo.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(novo)
			_pontos_rivais[rival] = novo
		_posicionar(_pontos_rivais[rival], rival as Node2D)


func _posicionar(ponto_rect: TextureRect, alvo: Node2D) -> void:
	var t := (alvo.global_position - mundo_min) / (mundo_max - mundo_min)
	var area := pista.size - margem * 2
	ponto_rect.position = pista.position + margem + t * area - ponto_rect.size / 2
