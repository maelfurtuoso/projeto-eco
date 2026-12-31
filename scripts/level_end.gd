extends Area2D

@export var next_level = ""

func _on_body_entered(_body: Node2D) -> void:
	call_deferred("load_next_scene") #Vai chamar a função em paramêtro quando terminar todo o cálculo da física

func load_next_scene():
	get_tree().change_scene_to_file("res://scene/" + next_level + ".tscn")
