extends Label


func _ready():
	var carro = get_tree().get_first_node_in_group("player")
	for numero in ["3", "2", "1"]:
		text = numero
		await get_tree().create_timer(1.0, false).timeout
	text = "VAI!"
	carro.pode_andar = true
	await get_tree().create_timer(0.5, false).timeout
	hide()
