class_name RaceManager
extends Node2D

@export var cena_rival: PackedScene
@export var quantidade_rivais: int = 3
@export var caminho: Path2D
@export var waypoints: PackedVector2Array
@export var distancia_grid: float = 76.0
@export var largura_grid: float = 96.0
# Lado da segunda fileira pintada no mapa: 1 fica a direita do carro, -1 a
# esquerda.
@export var lado_grid: float = 1.0

# Ordem das cores dos rivais, como indices de CoresCarro. O jogador nunca
# recebe a mesma cor que escolheu: ela e filtrada antes da distribuicao.
const CORES_RIVAIS: Array[int] = [1, 2, 6, 3, 5, 4]  # verde, amarelo, roxo, laranja, rosa, vermelho

var _rivais: Array[Car] = []
var _linha_posicao: Control
var _hud_posicao: Label
var _linha_chegada: Node
var _ultimo_indice: Dictionary = {}
var _voltas_progresso: Dictionary = {}


func _ready() -> void:
	_carregar_caminho()
	_linha_posicao = get_parent().get_node_or_null("HUD/CantoDireito/LinhaPosicao") as Control
	_hud_posicao = get_parent().get_node_or_null("HUD/CantoDireito/LinhaPosicao/LabelPosicao") as Label
	_linha_chegada = get_parent().get_node_or_null("LinhaChegada")
	if _linha_posicao != null:
		_linha_posicao.visible = GameState.modo_corrida
	if GameState.modo_corrida:
		_criar_rivais.call_deferred()


func _carregar_caminho() -> void:
	# O caminho e um Path2D editavel na cena (CaminhoRivais). Se nao existir,
	# waypoints pode ser preenchido a mao no Inspetor como antes.
	if caminho == null:
		caminho = get_parent().get_node_or_null("CaminhoRivais") as Path2D
	if caminho == null or caminho.curve == null:
		return
	var pontos := caminho.curve.get_baked_points()
	# A curva e fechada repetindo o primeiro ponto; remove a copia para o
	# indice nao voltar para o mesmo lugar no inicio da volta.
	if pontos.size() > 2 and pontos[0].distance_to(pontos[pontos.size() - 1]) < 1.0:
		pontos.remove_at(pontos.size() - 1)
	if pontos.size() < 2:
		return
	var globais := PackedVector2Array()
	globais.resize(pontos.size())
	for i in pontos.size():
		globais[i] = caminho.to_global(pontos[i])
	waypoints = globais


func _criar_rivais() -> void:
	if cena_rival == null or waypoints.size() < 2:
		return
	var pista := get_parent()
	var jogador := pista.get_node_or_null("Car") as Car
	if jogador == null:
		return

	var cores := _cores_dos_rivais()
	# Grid atras do jogador, no sentido em que o carro dele esta apontando.
	var frente := Vector2.RIGHT.rotated(jogador.rotation)
	var lateral := frente.orthogonal()
	for i in quantidade_rivais:
		var rival := cena_rival.instantiate() as Car
		if rival == null:
			continue
		rival.eh_jogador = false
		rival.mascara_superficie = jogador.mascara_superficie
		rival.mapa_sprite = jogador.mapa_sprite
		# Vagas pintadas no mapa: 76 entre uma vaga e a seguinte, fileiras
		# alternadas a 96 para o lado da linha do jogador.
		rival.position = jogador.position - frente * distancia_grid * (i + 1) \
			- lateral * (largura_grid * lado_grid if i % 2 == 0 else 0.0)
		rival.rotation = jogador.rotation
		var ai := rival.get_node_or_null("AIController") as AIController
		if ai != null:
			ai.waypoints = waypoints
			ai.linha_offset = [-45.0, 0.0, 45.0][i % 3]
		pista.add_child(rival)
		rival.aplicar_cor(cores[i % cores.size()])
		_rivais.append(rival)


func _cores_dos_rivais() -> Array[int]:
	var disponiveis: Array[int] = []
	for cor in CORES_RIVAIS:
		if cor != GameState.cor_jogador:
			disponiveis.append(cor)
	# Se a paleta tiver menos cores que rivais, completa com as que sobrarem.
	for i in CoresCarro.total():
		if disponiveis.size() >= quantidade_rivais:
			break
		if i != GameState.cor_jogador and not disponiveis.has(i):
			disponiveis.append(i)
	if disponiveis.is_empty():
		disponiveis.append(GameState.cor_jogador)
	return disponiveis


func _process(_delta: float) -> void:
	if not GameState.modo_corrida or _hud_posicao == null or waypoints.size() < 2:
		return
	var pista := get_parent()
	var jogador := pista.get_node_or_null("Car") as Car
	var carros: Array[Car] = []
	if jogador != null:
		carros.append(jogador)
	for rival in _rivais:
		if is_instance_valid(rival):
			carros.append(rival)
	if carros.is_empty():
		return

	var progressos := {}
	for carro in carros:
		progressos[carro] = _progresso(carro)
	carros.sort_custom(func(a, b): return progressos[a] > progressos[b])
	var posicao := carros.find(jogador) + 1
	if posicao > 0:
		_hud_posicao.text = "P: %d / %d" % [posicao, carros.size()]


func _progresso(carro: Car) -> float:
	var n := waypoints.size()
	var indice := 0
	var menor := INF
	for i in n:
		var d := carro.global_position.distance_squared_to(waypoints[i])
		if d < menor:
			menor = d
			indice = i

	if not _ultimo_indice.has(carro):
		_ultimo_indice[carro] = indice
		# Carros que largam logo atras da linha (final da curva) comecam em -1
		# para que cruzar o waypoint 0 na largada alinhe todos na volta 0.
		_voltas_progresso[carro] = -1 if indice > n * 3 / 4 else 0
	else:
		var anterior: int = _ultimo_indice[carro]
		if anterior > n * 3 / 4 and indice < n / 4:
			_voltas_progresso[carro] += 1
		elif anterior < n / 4 and indice > n * 3 / 4:
			_voltas_progresso[carro] -= 1
		_ultimo_indice[carro] = indice

	var voltas: int = _voltas_progresso[carro]
	var proximo := waypoints[(indice + 1) % n]
	var distancia := carro.global_position.distance_to(proximo)
	return float(voltas * n + indice) * 10000.0 - distancia
