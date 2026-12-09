extends Node

const CAMINHO_CONFIG := "user://config.cfg"

var modo_corrida: bool = false
var cor_jogador: int = 0
var cena_pista: String = "res://scenes/main.tscn"


func _ready() -> void:
	_carregar()


func definir_cor_jogador(indice: int) -> void:
	cor_jogador = clampi(indice, 0, CoresCarro.total() - 1)
	_salvar()


func _salvar() -> void:
	var config := ConfigFile.new()
	config.set_value("jogo", "cor_jogador", cor_jogador)
	config.save(CAMINHO_CONFIG)


func _carregar() -> void:
	var config := ConfigFile.new()
	if config.load(CAMINHO_CONFIG) != OK:
		return
	if config.has_section_key("jogo", "cor_jogador"):
		cor_jogador = clampi(int(config.get_value("jogo", "cor_jogador", 0)), 0, CoresCarro.total() - 1)
	elif config.has_section_key("jogo", "matiz_jogador"):
		# Config antigo (tint por shader): converte para a cor equivalente.
		cor_jogador = CoresCarro.indice_de_matiz_antiga(float(config.get_value("jogo", "matiz_jogador", 0.0)))
