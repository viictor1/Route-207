class_name AIController
extends Node

@export var waypoints: PackedVector2Array
@export var linha_offset: float = 0.0
@export var velocidade_alvo: float = 890.0
@export var velocidade_curva: float = 740.0
@export var passos_olhar: int = 5
@export var ganho_direcao: float = 2.2
@export var distancia_ultrapassagem: float = 280.0
@export var offset_maximo: float = 60.0

var car: Car
var indice: int = 0
var voltas: int = 0
var tempo_parado: float = 0.0
var tempo_reverso: float = 0.0
var offset_dinamico: float = 0.0

var _curvatura: PackedFloat32Array = PackedFloat32Array()
var _volta_em_curso: bool = false


func _ready() -> void:
	car = get_parent() as Car
	offset_dinamico = linha_offset
	_calcular_curvatura()
	if waypoints.size() > 1:
		indice = _indice_mais_proximo()


func _calcular_curvatura() -> void:
	_curvatura.resize(waypoints.size())
	for i in waypoints.size():
		var a := waypoints[(i + 3) % waypoints.size()] - waypoints[i]
		var b := waypoints[(i + 9) % waypoints.size()] - waypoints[(i + 3) % waypoints.size()]
		_curvatura[i] = absf(wrapf(b.angle() - a.angle(), -PI, PI))


func _indice_mais_proximo() -> int:
	var melhor := indice
	var menor := INF
	for i in waypoints.size():
		var d := car.global_position.distance_squared_to(waypoints[i])
		if d < menor:
			menor = d
			melhor = i
	return melhor


func _curvatura_a_frente() -> float:
	var maior := 0.0
	for i in 10:
		maior = maxf(maior, _curvatura[(indice + i) % _curvatura.size()])
	return maior


func obter_controles(delta: float) -> Dictionary:
	if car == null or waypoints.size() < 2 or _curvatura.is_empty():
		return {"acelerador": 0.0, "direcao": 0.0, "freio_mao": false}

	var vizinho := _indice_mais_proximo()
	if vizinho != indice:
		# A volta so conta depois de passar da metade da pista; assim a
		# posicao no grid atras da linha nao gera uma volta falsa.
		if vizinho >= waypoints.size() / 2 and indice < waypoints.size() / 2:
			_volta_em_curso = true
		if _volta_em_curso and indice > waypoints.size() * 3 / 4 and vizinho < waypoints.size() / 4:
			voltas += 1
			_volta_em_curso = false
		indice = vizinho

	var alvo := waypoints[(indice + passos_olhar) % waypoints.size()]
	var antes := waypoints[indice]
	var direcao_segmento := (alvo - antes).normalized()
	if direcao_segmento == Vector2.ZERO:
		direcao_segmento = Vector2.RIGHT
	var lateral := Vector2(-direcao_segmento.y, direcao_segmento.x)

	# Quanto mais fechada a curva a frente, menor a velocidade alvo.
	var curva := clampf(_curvatura_a_frente() / deg_to_rad(95.0), 0.0, 1.0)
	var alvo_velocidade := lerpf(velocidade_alvo, velocidade_curva, curva)

	var alvo_offset := linha_offset
	for outro in get_tree().get_nodes_in_group(&"corredor"):
		if outro == car or not (outro is Car):
			continue
		var rel: Vector2 = outro.global_position - car.global_position
		if rel.length() > 0.1 and rel.length() < distancia_ultrapassagem:
			var frente := Vector2.RIGHT.rotated(car.rotation)
			if frente.dot(rel.normalized()) > 0.7:
				var direita := frente.orthogonal()
				alvo_offset = linha_offset + (55.0 if rel.dot(direita) > 0.0 else -55.0)
				break
	# Nas curvas volta para o centro da pista em vez de raspar a parede.
	alvo_offset *= 1.0 - 0.7 * curva
	alvo_offset = clampf(alvo_offset, -offset_maximo, offset_maximo)
	offset_dinamico = move_toward(offset_dinamico, alvo_offset, 200.0 * delta)

	var alvo_ajustado := alvo + lateral * offset_dinamico
	var diff := wrapf((alvo_ajustado - car.global_position).angle() - car.rotation, -PI, PI)
	var direcao := clampf(diff * ganho_direcao, -1.0, 1.0)

	var velocidade := car.modelo.velocidade.length()
	var acelerador := clampf((alvo_velocidade - velocidade) / 40.0, -0.8, 1.0)
	if absf(diff) > 0.9:
		acelerador = minf(acelerador, -0.2)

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
