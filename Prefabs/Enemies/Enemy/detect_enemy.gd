extends Area2D

@export var formation_manager: Node

func _input(event):
	if event.is_action_pressed("attack") and formation_manager:
		var enemy = get_parent()
		if is_instance_valid(enemy):
			formation_manager.set_enemy(enemy)
