class_name AIController
extends Node

@export var waypoints: PackedVector2Array
@export var linha_offset: float = 0.0
@export var velocidade_alvo: float = 620.0
@export var distancia_ponto: float = 180.0
@export var ganho_direcao: float = 2.4
@export var distancia_ultrapassagem: float = 280.0

var car: Car
var indice: int = 0
var voltas: int = 0
var tempo_parado: float = 0.0
var tempo_reverso: float = 0.0
var offset_dinamico: float = 0.0


func _ready() -> void:
	car = get_parent() as Car
	offset_dinamico = linha_offset


func obter_controles(delta: float) -> Dictionary:
	if car == null or waypoints.size() < 2:
		return {"acelerador": 0.0, "direcao": 0.0, "freio_mao": false}

	var pos := car.global_position
	var alvo := waypoints[indice]

	if pos.distance_to(alvo) < distancia_ponto:
		var indice_anterior := indice
		indice = (indice + 1) % waypoints.size()
		if indice < indice_anterior:
			voltas += 1
		alvo = waypoints[indice]

	var proximo := waypoints[(indice + 1) % waypoints.size()]
	var direcao_segmento := (proximo - alvo).normalized()
	if direcao_segmento == Vector2.ZERO:
		direcao_segmento = Vector2.RIGHT
	var lateral := Vector2(-direcao_segmento.y, direcao_segmento.x)

	var alvo_offset := linha_offset
	for outro in get_tree().get_nodes_in_group(&"corredor"):
		if outro == car or not (outro is Car):
			continue
		var rel: Vector2 = outro.global_position - pos
		if rel.length() > 0.1 and rel.length() < distancia_ultrapassagem:
			var frente := Vector2.RIGHT.rotated(car.rotation)
			if frente.dot(rel.normalized()) > 0.7:
				var direita := frente.orthogonal()
				alvo_offset = linha_offset + (80.0 if rel.dot(direita) > 0.0 else -80.0)
				break
	offset_dinamico = move_toward(offset_dinamico, alvo_offset, 260.0 * delta)

	var alvo_ajustado := alvo + lateral * offset_dinamico
	var diff := wrapf((alvo_ajustado - pos).angle() - car.rotation, -PI, PI)
	var direcao := clampf(diff * ganho_direcao, -1.0, 1.0)

	var velocidade := car.modelo.velocidade.length()
	var acelerador := 1.0

	if absf(diff) > 0.55:
		acelerador = 0.35
	if absf(diff) > 1.0 and velocidade > 220.0:
		acelerador = -0.7
	if velocidade > velocidade_alvo:
		acelerador = -0.35

	if velocidade < 25.0 and tempo_reverso <= 0.0:
		tempo_parado += delta
		if tempo_parado > 1.2:
			tempo_reverso = 0.7
			tempo_parado = 0.0
	else:
		tempo_parado = 0.0

	if tempo_reverso > 0.0:
		tempo_reverso -= delta
		return {"acelerador": -0.7, "direcao": -signf(diff), "freio_mao": false}

	return {"acelerador": acelerador, "direcao": direcao, "freio_mao": false}
