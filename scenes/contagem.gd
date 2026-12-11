extends Label


func _ready():
	await get_tree().process_frame
	await get_tree().process_frame
	$Som.play()
	for numero in ["3", "2", "1"]:
		text = numero
		await get_tree().create_timer(1.0, false).timeout
	text = "VAI!"
	for carro in get_tree().get_nodes_in_group("corredor"):
		carro.pode_andar = true
	get_tree().current_scene.get_node("Musica").play()
	await get_tree().create_timer(0.5, false).timeout
	hide()
