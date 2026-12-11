class_name Car
extends CharacterBody2D

signal colidiu_com_carro(outro: Car, impacto: float)
const GRUPO := &"player"
const GRUPO_RESPAWN_RIO := &"respawn_rio"

const RODAS_CARRO: Array[Vector2] = [
	Vector2(36.0, -15.0),  # Dianteira esquerda
	Vector2(36.0, 15.0),   # Dianteira direita
	Vector2(-36.0, -15.0), # Traseira esquerda
	Vector2(-36.0, 15.0)   # Traseira direita
]

const MULT_ASFALTO: float = 1.0
const MULT_GRAMA: float = 0.50
const MULT_AREIA: float = 0.30
const COR_GRAMA := Color("2E521C")
const COR_BRITA := Color("6E665B")
const COR_MARCA_OLEO := Color(0.05, 0.05, 0.07, 0.75)
const COR_MARCA_DRIFT := Color(0.1, 0.1, 0.1, 0.45)

@export var modelo: CarModel
@export var rotacao_inicial_sprite: float = 90.0
@export var mapa_sprite: Sprite2D
@export var mascara_superficie: Texture2D = preload("res://assets/sprites/mapa-eua-mask.png")
@export var eh_jogador: bool = true
@export var tempo_respawn_rio: float = 1.2

@onready var sprite: Sprite2D = $Sprite2D
@onready var som_motor: AudioStreamPlayer2D = $SomMotor
@onready var som_agua: AudioStreamPlayer2D = $SomAgua
@onready var splash_particulas: CPUParticles2D = $SplashParticulas
@onready var som_grama: AudioStreamPlayer2D = $SomGrama
@onready var som_brita: AudioStreamPlayer2D = $SomBrita
@onready var som_derrapagem: AudioStreamPlayer2D = $SomDerrapagem
@onready var som_pulo: AudioStreamPlayer2D = $SomPulo
@onready var particulas_terreno: CPUParticles2D = $ParticulasTerreno

var imagem_mascara: Image
var tamanho_mascara: Vector2
var controlador: Node = null
var _tempo_contato: float = 0.0
var pode_andar: bool = false
var caindo_no_rio: bool = false
var rodas_areia: int = 0
var rodas_grama: int = 0
var marcas_ativas: Array[Line2D] = []
var marcas_no_oleo: bool = false


func _ready():
	if eh_jogador:
		add_to_group(&"player")
	else:
		add_to_group(&"rival")
	add_to_group(&"corredor")
	controlador = get_node_or_null("AIController")
	if not eh_jogador:
		som_motor.stop()
		som_motor.autoplay = false
	if modelo == null:
		modelo = CarModel.new()
	modelo.angulo = rotation
	sprite.rotation = deg_to_rad(rotacao_inicial_sprite)
	if eh_jogador:
		aplicar_cor(GameState.cor_jogador)

	if mapa_sprite == null:
		mapa_sprite = get_parent().get_node_or_null("MapaEua") as Sprite2D

	if mascara_superficie != null:
		imagem_mascara = mascara_superficie.get_image()
		tamanho_mascara = Vector2(imagem_mascara.get_size())

	for player in [som_grama, som_brita, som_derrapagem]:
		var wav := player.stream as AudioStreamWAV
		if wav != null:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * wav.mix_rate)


func aplica_oleo(duracao: float = 1.3):
	if caindo_no_rio:
		return
	modelo.aplicar_oleo(duracao)


func aplica_rampa(duracao: float = 0.75, impulso: float = 140.0):
	if caindo_no_rio or modelo.tempo_no_ar > 0.0:
		return
	modelo.aplicar_rampa(duracao, impulso)
	som_pulo.play()


func aplica_boost(duracao: float = 1.0, multiplicador: float = 1.4):
	if caindo_no_rio:
		return
	modelo.aplicar_boost(duracao, multiplicador)


func aplicar_cor(indice: int) -> void:
	sprite.texture = CoresCarro.textura(indice)


func _physics_process(delta: float):
	if not pode_andar or caindo_no_rio:
		return
	if modelo.tempo_no_ar > 0.0:
		var progresso := 1.0 - (modelo.tempo_no_ar / maxf(modelo.duracao_salto, 0.01))
		sprite.scale = Vector2.ONE * (1.0 + 0.42 * sin(progresso * PI))
	else:
		sprite.scale = Vector2.ONE
		if _esta_no_rio():
			cair_no_rio()
			return

	atualizar_terreno()

	var acelerador := 0.0
	var direcao := 0.0
	var freio_mao := false
	if controlador != null and controlador.has_method("obter_controles"):
		var controles: Dictionary = controlador.obter_controles(delta)
		acelerador = controles.get("acelerador", 0.0)
		direcao = controles.get("direcao", 0.0)
		freio_mao = controles.get("freio_mao", false)
	else:
		acelerador = Input.get_axis("brake", "throttle")
		direcao = Input.get_axis("steer_left", "steer_right")
		freio_mao = Input.is_action_pressed("handbrake")
		var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		# Segurando o LT (freio) o carro da re e o analogico vira como no teclado.
		if stick.length() > 0.25 and not Input.is_action_pressed("brake"):
			acelerador = minf(stick.length(), 1.0)
			direcao = clampf(angle_difference(modelo.angulo, stick.angle()) * 2.0, -1.0, 1.0)

	modelo.atualizar_fisica(acelerador, direcao, freio_mao, delta)

	_tempo_contato = maxf(_tempo_contato - delta, 0.0)

	velocity = modelo.velocidade
	rotation = modelo.angulo
	move_and_slide()

	var resolveu_carro := false
	for i in get_slide_collision_count():
		var colisao := get_slide_collision(i)
		var normal := colisao.get_normal()
		var corpo := colisao.get_collider()
		if corpo is Car:
			# Um contato entre dois carros pode gerar varios pontos; resolve
			# o par uma vez por frame para nao multiplicar o empurrao.
			if not resolveu_carro:
				resolveu_carro = true
				_resolver_colisao_carro(corpo as Car, normal)
		elif modelo.velocidade.dot(normal) < 0.0:
			modelo.velocidade = modelo.velocidade.slide(normal)

	var t := clampf(absf(modelo.velocidade_frente) / modelo.velocidade_maxima, 0.0, 1.0)
	som_motor.pitch_scale = lerpf(0.7, 1.6, t)
	som_motor.volume_db = lerpf(-37.0, -7.0, minf(t * 4.0, 1.0))

	_atualizar_efeitos_terreno(t)
	_atualizar_derrapagem(t)


func _resolver_colisao_carro(outro: Car, normal: Vector2) -> void:
	var velocidade_relativa := modelo.velocidade - outro.modelo.velocidade
	var aproximacao := velocidade_relativa.dot(normal)
	if aproximacao >= 0.0:
		return

	# So um dos dois carros resolve o par; senao a resposta seria aplicada
	# duas vezes (um freava e o outro acelerava sozinho).
	if get_instance_id() > outro.get_instance_id():
		return

	var impacto := -aproximacao
	# Reparte a perda de velocidade de aproximacao entre os dois: o de tras
	# perde, o da frente ganha, e os dois raspam em vez de parar de vez.
	var troca := impacto * 0.3
	modelo.velocidade += normal * troca
	outro.modelo.velocidade -= normal * troca

	if _tempo_contato <= 0.0:
		_tempo_contato = 0.18
		colidiu_com_carro.emit(outro, impacto)

		# Descola os carros lateralmente para nao ficarem grudados.
		var tangente := normal.orthogonal()
		var afastar := global_position - outro.global_position
		var lado := signf(afastar.dot(tangente))
		modelo.velocidade += tangente * lado * minf(impacto * 0.28, 120.0)


func atualizar_terreno():
	rodas_areia = 0
	rodas_grama = 0
	if imagem_mascara == null or mapa_sprite == null or mapa_sprite.texture == null:
		modelo.multiplicador_superficie = MULT_ASFALTO
		return

	var soma_mult := 0.0

	for ponto_roda in RODAS_CARRO:
		var cor := _amostrar_mascara(to_global(ponto_roda))

		if cor.a < 0.2:
			soma_mult += MULT_ASFALTO
		elif _e_agua(cor):
			soma_mult += MULT_AREIA
		elif cor.r > 0.6 and cor.g > 0.6: # Areia
			soma_mult += MULT_AREIA
			rodas_areia += 1
		elif cor.g > 0.45 and cor.r < 0.35 and cor.g > cor.b * 1.4: # Grama
			soma_mult += MULT_GRAMA
			rodas_grama += 1
		else: # Asfalto
			soma_mult += MULT_ASFALTO

	modelo.multiplicador_superficie = soma_mult / float(RODAS_CARRO.size())


func _atualizar_efeitos_terreno(intensidade_vel: float) -> void:
	var fora_pista := rodas_areia > 0 or rodas_grama > 0
	var em_movimento := modelo.velocidade.length() > 30.0
	if modelo.tempo_no_ar > 0.0 or not fora_pista or not em_movimento:
		particulas_terreno.emitting = false
		_parar_sons_terreno()
		return

	var na_brita := rodas_areia >= rodas_grama
	particulas_terreno.color = COR_BRITA if na_brita else COR_GRAMA
	particulas_terreno.emitting = true

	var som_ativo := som_brita if na_brita else som_grama
	var som_inativo := som_grama if na_brita else som_brita
	if som_inativo.playing:
		som_inativo.stop()

	som_ativo.pitch_scale = lerpf(0.88, 1.25, intensidade_vel)
	som_ativo.volume_db = lerpf(-36.0, -20.0, minf(intensidade_vel * 2.5, 1.0))
	if not som_ativo.playing:
		som_ativo.play()


func _parar_sons_terreno() -> void:
	if som_grama.playing:
		som_grama.stop()
	if som_brita.playing:
		som_brita.stop()


func _atualizar_derrapagem(intensidade_vel: float) -> void:
	var no_oleo := modelo.tempo_oleo > 0.0
	var deslizando := (no_oleo or modelo.fazendo_drift) and modelo.tempo_no_ar <= 0.0 and modelo.velocidade.length() > 30.0
	if not deslizando:
		_finalizar_marcas()
		if som_derrapagem.playing:
			som_derrapagem.stop()
		return

	if marcas_ativas.is_empty() or marcas_no_oleo != no_oleo:
		_finalizar_marcas()
		_iniciar_marcas(COR_MARCA_OLEO if no_oleo else COR_MARCA_DRIFT)
		marcas_no_oleo = no_oleo

	var indices_traseiras := [2, 3]
	for i in indices_traseiras.size():
		if i < marcas_ativas.size() and is_instance_valid(marcas_ativas[i]):
			var linha := marcas_ativas[i]
			var ponto := to_global(RODAS_CARRO[indices_traseiras[i]])
			if linha.get_point_count() == 0 or linha.get_point_position(linha.get_point_count() - 1).distance_squared_to(ponto) > 16.0:
				linha.add_point(ponto)

	som_derrapagem.pitch_scale = lerpf(0.9, 1.25, intensidade_vel)
	som_derrapagem.volume_db = lerpf(-20.0, -7.0, minf(intensidade_vel * 2.0, 1.0))
	if not som_derrapagem.playing:
		som_derrapagem.play()


func _iniciar_marcas(cor: Color) -> void:
	var pai := get_parent()
	if pai == null:
		return
	for idx in [2, 3]:
		var linha := Line2D.new()
		linha.z_index = 1
		linha.width = 6.0
		linha.default_color = cor
		linha.begin_cap_mode = Line2D.LINE_CAP_BOX
		linha.end_cap_mode = Line2D.LINE_CAP_BOX
		linha.joint_mode = Line2D.LINE_JOINT_BEVEL
		linha.add_point(to_global(RODAS_CARRO[idx]))
		pai.add_child(linha)
		marcas_ativas.append(linha)


func _finalizar_marcas() -> void:
	if marcas_ativas.is_empty():
		return
	for linha in marcas_ativas:
		if is_instance_valid(linha):
			var tween := linha.create_tween()
			tween.tween_interval(4.5)
			tween.tween_property(linha, "modulate:a", 0.0, 1.5)
			tween.tween_callback(linha.queue_free)
	marcas_ativas.clear()


func _amostrar_mascara(pos_global: Vector2) -> Color:
	var tamanho_textura := mapa_sprite.texture.get_size()
	var pos_mapa := mapa_sprite.to_local(pos_global)
	var uv := (pos_mapa + tamanho_textura * 0.5) / tamanho_textura
	var px := int(clampf(uv.x, 0.0, 0.999) * tamanho_mascara.x)
	var py := int(clampf(uv.y, 0.0, 0.999) * tamanho_mascara.y)
	return imagem_mascara.get_pixel(px, py)


func _e_agua(cor: Color) -> bool:
	return cor.a >= 0.2 and cor.b > 0.55 and cor.r < 0.35 and cor.g < 0.45


func _esta_no_rio() -> bool:
	if imagem_mascara == null or mapa_sprite == null or mapa_sprite.texture == null:
		return false
	return _e_agua(_amostrar_mascara(global_position))


func cair_no_rio() -> void:
	caindo_no_rio = true
	velocity = Vector2.ZERO
	modelo.velocidade = Vector2.ZERO
	modelo.velocidade_frente = 0.0
	modelo.velocidade_lateral = 0.0
	modelo.tempo_oleo = 0.0
	som_motor.volume_db = -80.0
	particulas_terreno.emitting = false
	_parar_sons_terreno()
	_finalizar_marcas()
	if som_derrapagem.playing:
		som_derrapagem.stop()

	som_agua.play()
	splash_particulas.restart()
	splash_particulas.emitting = true

	var tween := create_tween().set_parallel(true)
	tween.tween_property(sprite, "scale", Vector2(0.25, 0.25), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(sprite, "modulate", Color(0.25, 0.6, 1.0, 0.0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "rotation", rotation + 0.6, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	await get_tree().create_timer(tempo_respawn_rio, false).timeout
	if not is_inside_tree():
		return

	var destino := _obter_respawn_rio()
	global_position = destino.position
	rotation = destino.rotation
	modelo.angulo = destino.rotation
	modelo.velocidade = Vector2.ZERO
	modelo.velocidade_frente = 0.0
	modelo.velocidade_lateral = 0.0
	modelo.direcao_atual = 0.0
	modelo.angulo_derrapagem = 0.0
	modelo.fazendo_drift = false
	modelo.esta_parado = true
	velocity = Vector2.ZERO

	sprite.scale = Vector2.ONE
	sprite.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var fade_in := create_tween()
	fade_in.tween_property(sprite, "modulate", Color.WHITE, 0.2)

	caindo_no_rio = false


func _obter_respawn_rio() -> Dictionary:
	var marcadores := get_tree().get_nodes_in_group(GRUPO_RESPAWN_RIO)
	var mais_proximo: Node2D = null
	var menor_dist := INF
	for node in marcadores:
		if node is Node2D:
			var dist := global_position.distance_squared_to(node.global_position)
			if dist < menor_dist:
				menor_dist = dist
				mais_proximo = node
	if mais_proximo != null:
		return {"position": mais_proximo.global_position, "rotation": mais_proximo.global_rotation}
	return {"position": global_position, "rotation": rotation}
