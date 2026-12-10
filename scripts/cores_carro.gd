class_name CoresCarro
extends RefCounted

## Paleta unica dos carros. Cada cor e um modelo desenhado a mao em
## assets/sprites/carros/. "cor_hex" e a cor dominante da lataria, usada
## nos swatches da tela e no ponto do minimapa.

const CORES: Array[Dictionary] = [
	{"nome": "Ciano", "textura": preload("res://assets/sprites/carros/carro_ciano.png"), "cor_hex": "5fcde4"},
	{"nome": "Verde", "textura": preload("res://assets/sprites/carros/carro_verde.png"), "cor_hex": "6abe30"},
	{"nome": "Amarelo", "textura": preload("res://assets/sprites/carros/carro_amarelo.png"), "cor_hex": "f4ea3c"},
	{"nome": "Laranja", "textura": preload("res://assets/sprites/carros/carro_laranja.png"), "cor_hex": "df7126"},
	{"nome": "Vermelho", "textura": preload("res://assets/sprites/carros/carro_vermelho.png"), "cor_hex": "d95763"},
	{"nome": "Rosa", "textura": preload("res://assets/sprites/carros/carro_rosa.png"), "cor_hex": "d77bba"},
	{"nome": "Roxo", "textura": preload("res://assets/sprites/carros/carro_roxo.png"), "cor_hex": "ae40d5"},
]

# Valores de matiz da versao antiga (tint por shader), na mesma ordem acima.
# Servem apenas para migrar o config.cfg que ja estava salvo.
const MATIZES_ANTIGAS: Array[float] = [0.0, -0.19, -0.36, -0.44, 0.48, 0.34, 0.26]


static func total() -> int:
	return CORES.size()


static func textura(indice: int) -> Texture2D:
	return CORES[clampi(indice, 0, CORES.size() - 1)]["textura"] as Texture2D


static func cor(indice: int) -> Color:
	return Color(CORES[clampi(indice, 0, CORES.size() - 1)]["cor_hex"] as String)


static func nome(indice: int) -> String:
	return CORES[clampi(indice, 0, CORES.size() - 1)]["nome"] as String


static func indice_de_matiz_antiga(matiz: float) -> int:
	var melhor := 0
	var menor := INF
	for i in MATIZES_ANTIGAS.size():
		var diferenca := absf(MATIZES_ANTIGAS[i] - matiz)
		if diferenca < menor:
			menor = diferenca
			melhor = i
	return melhor
