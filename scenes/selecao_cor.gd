extends Control

const TRACK_SELECT_SCENE := "res://scenes/track_select.tscn"

@onready var _cores_box: HBoxContainer = $Center/Box/Cores
@onready var _previa: TextureRect = $Center/Box/Previa
@onready var _nome_cor: Label = $Center/Box/NomeCor
@onready var _correr: Button = $Center/Box/Botoes/Correr
@onready var _voltar: Button = $Center/Box/Botoes/Voltar

var _botoes: Array[Button] = []
var _selecionado: int = 0


func _ready() -> void:
	for i in CoresCarro.total():
		var botao := Button.new()
		botao.custom_minimum_size = Vector2(72, 72)
		botao.focus_mode = Control.FOCUS_ALL
		botao.tooltip_text = CoresCarro.nome(i)
		botao.icon = CoresCarro.textura(i)
		botao.expand_icon = true
		botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		botao.pressed.connect(_escolher.bind(i))
		botao.focus_entered.connect(_selecionar.bind(i))
		_cores_box.add_child(botao)
		_botoes.append(botao)

	var inicial := clampi(GameState.cor_jogador, 0, CoresCarro.total() - 1)
	_selecionar(inicial)
	_botoes[inicial].grab_focus()

	_correr.pressed.connect(_on_correr_pressed)
	_voltar.pressed.connect(_on_voltar_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_voltar_pressed()
		get_viewport().set_input_as_handled()


func _selecionar(indice: int) -> void:
	_selecionado = indice
	GameState.definir_cor_jogador(indice)
	_previa.texture = CoresCarro.textura(indice)
	_nome_cor.text = CoresCarro.nome(indice)

	for i in _botoes.size():
		var selecionada := i == indice
		_botoes[i].add_theme_stylebox_override("normal", _estilo(i, selecionada))
		_botoes[i].add_theme_stylebox_override("hover", _estilo(i, true))
		_botoes[i].add_theme_stylebox_override("pressed", _estilo(i, true))
		_botoes[i].add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _escolher(indice: int) -> void:
	_selecionar(indice)
	_correr.grab_focus()


func _estilo(indice: int, selecionada: bool) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = CoresCarro.cor(indice).darkened(0.55)
	estilo.set_corner_radius_all(8)
	estilo.set_border_width_all(4 if selecionada else 2)
	if selecionada:
		estilo.border_color = Color(1.0, 0.95, 0.85)
	else:
		estilo.border_color = CoresCarro.cor(indice).darkened(0.25)
	return estilo


func _on_correr_pressed() -> void:
	get_tree().change_scene_to_file(GameState.cena_pista)


func _on_voltar_pressed() -> void:
	get_tree().change_scene_to_file(TRACK_SELECT_SCENE)
