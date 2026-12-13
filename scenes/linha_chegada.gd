extends Area2D

const CENA_FIM := preload("res://scenes/fim_corrida.tscn")

@export var label_volta: Label
@export var label_tempo: Label
@export var label_melhor: Label
@export var checkpoints: Array[Area2D]
@export var total_voltas: int = 3

var voltas: int = 0
var tempo_volta: float = 0.0
var tempo_total: float = 0.0
var melhor_volta: float = INF
var proximo_checkpoint: int = 0
var largada_feita: bool = false
var terminou: bool = false
var _jogador: Car


func _ready():
	for i in checkpoints.size():
		if checkpoints[i] != null:
			checkpoints[i].body_entered.connect(_on_checkpoint.bind(i))
	atualizar_label_volta()
	_jogador = get_parent().get_node_or_null("Car") as Car


func _process(delta: float):
	if terminou:
		return
	if _jogador != null and _jogador.pode_andar:
		tempo_total += delta
	if largada_feita:
		tempo_volta += delta
		label_tempo.text = "A: " + formatar(tempo_volta)


func _on_checkpoint(body: Node2D, indice: int):
	if terminou:
		return
	if body.is_in_group("player") and indice == proximo_checkpoint:
		proximo_checkpoint += 1


func _on_body_entered(body: Node2D):
	if terminou or not body.is_in_group("player"):
		return

	# A primeira passagem e a largada: comeca a contar o tempo, mas nao conta volta.
	if not largada_feita:
		largada_feita = true
		tempo_volta = 0.0
		proximo_checkpoint = 0
		atualizar_label_volta()
		return

	if proximo_checkpoint < checkpoints.size():
		return

	if tempo_volta < melhor_volta:
		melhor_volta = tempo_volta
		label_melhor.text = "MV: " + formatar(melhor_volta)

	tempo_volta = 0.0
	voltas += 1
	atualizar_label_volta()
	proximo_checkpoint = 0

	if GameState.modo_corrida and voltas >= total_voltas:
		_terminar_corrida()


func _terminar_corrida():
	terminou = true
	var posicao := 1
	var total := 1
	var gerenciador := get_parent().get_node_or_null("RaceManager")
	if gerenciador != null:
		posicao = gerenciador.posicao_do_jogador()
		total = gerenciador.total_de_carros()

	for carro in get_tree().get_nodes_in_group("corredor"):
		carro.encerrar_corrida()

	var pausa := get_parent().get_node_or_null("PauseMenu")
	if pausa != null:
		pausa.visible = false
		pausa.set_process_unhandled_input(false)

	var hud := get_parent().get_node_or_null("HUD") as CanvasLayer
	if hud != null:
		hud.visible = false

	var tela := CENA_FIM.instantiate()
	get_parent().add_child(tela)
	tela.mostrar(posicao, total, tempo_total, melhor_volta)


func atualizar_label_volta():
	if GameState.modo_corrida:
		label_volta.text = "V: %d / %d" % [mini(voltas + 1, total_voltas), total_voltas]
	else:
		label_volta.text = "V: %d" % (voltas + 1)


func formatar(tempo: float) -> String:
	return "%02d:%06.3f" % [int(tempo) / 60, fmod(tempo, 60.0)]
