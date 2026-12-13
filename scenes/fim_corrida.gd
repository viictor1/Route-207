extends CanvasLayer

const MAIN_MENU_SCENE := "res://scenes/menu.tscn"
const TRACK_SELECT_SCENE := "res://scenes/track_select.tscn"

@onready var _linha_posicao: HBoxContainer = $Center/MenuBox/LinhaPosicao
@onready var _label_posicao: Label = $Center/MenuBox/LinhaPosicao/LabelPosicao
@onready var _label_tempo: Label = $Center/MenuBox/LabelTempo
@onready var _label_melhor: Label = $Center/MenuBox/LabelMelhor
@onready var _correr_de_novo: Button = $Center/MenuBox/CorrerDeNovo
@onready var _escolher_pista: Button = $Center/MenuBox/EscolherPista
@onready var _menu: Button = $Center/MenuBox/MenuPrincipal


func _ready() -> void:
	_correr_de_novo.pressed.connect(_on_correr_de_novo)
	_escolher_pista.pressed.connect(_on_escolher_pista)
	_menu.pressed.connect(_on_menu)
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_on_menu()
		get_viewport().set_input_as_handled()


func mostrar(posicao: int, total_carros: int, tempo_total: float, melhor_volta: float) -> void:
	_linha_posicao.visible = GameState.modo_corrida and total_carros > 1
	_label_posicao.text = "%dº lugar" % posicao
	_label_tempo.text = "Tempo total: " + formatar(tempo_total)
	if melhor_volta < INF:
		_label_melhor.text = "Melhor volta: " + formatar(melhor_volta)
	else:
		_label_melhor.text = "Melhor volta: --:--.---"
	visible = true
	_correr_de_novo.grab_focus()


func formatar(tempo: float) -> String:
	return "%02d:%06.3f" % [int(tempo) / 60, fmod(tempo, 60.0)]


func _on_correr_de_novo() -> void:
	get_tree().reload_current_scene()


func _on_escolher_pista() -> void:
	get_tree().change_scene_to_file(TRACK_SELECT_SCENE)


func _on_menu() -> void:
	GameState.modo_corrida = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
