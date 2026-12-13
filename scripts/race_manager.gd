class_name RaceManager
extends Node2D

@export var cena_rival: PackedScene
@export var quantidade_rivais: int = 3
@export var caminho: Path2D
@export var waypoints: PackedVector2Array
@export var distancia_grid: float = 76.0
@export var largura_grid: float = 96.0
@export var lado_grid: float = 1.0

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
	if caminho == null:
		caminho = get_parent().get_node_or_null("CaminhoRivais") as Path2D
	if caminho == null or caminho.curve == null:
		return
	var pontos := caminho.curve.get_baked_points()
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
	var frente := Vector2.RIGHT.rotated(jogador.rotation)
	var lateral := frente.orthogonal()
	for i in quantidade_rivais:
		var rival := cena_rival.instantiate() as Car
		if rival == null:
			continue
		rival.eh_jogador = false
		rival.mascara_superficie = jogador.mascara_superficie
		rival.mapa_sprite = jogador.mapa_sprite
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
	var carros := carros_por_progresso()
	if carros.is_empty():
		return
	var jogador := get_parent().get_node_or_null("Car") as Car
	var posicao := carros.find(jogador) + 1
	if posicao > 0:
		_hud_posicao.text = "P: %d / %d" % [posicao, carros.size()]


func carros_por_progresso() -> Array[Car]:
	var jogador := get_parent().get_node_or_null("Car") as Car
	var carros: Array[Car] = []
	if jogador != null:
		carros.append(jogador)
	for rival in _rivais:
		if is_instance_valid(rival):
			carros.append(rival)
	if carros.size() < 2:
		return carros

	var progressos := {}
	for carro in carros:
		progressos[carro] = _progresso(carro)
	carros.sort_custom(func(a, b): return progressos[a] > progressos[b])
	return carros


func posicao_do_jogador() -> int:
	var jogador := get_parent().get_node_or_null("Car") as Car
	return carros_por_progresso().find(jogador) + 1


func total_de_carros() -> int:
	return carros_por_progresso().size()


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
