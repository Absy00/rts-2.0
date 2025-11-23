extends Node

# Funkcja do znajdowania najbliższego wroga
func find_nearest_enemy(attacker: Node2D, attack_range: float = 500.0) -> Node2D:
	var enemies = []
	
	# Zbierz wszystkich wrogów
	enemies += get_tree().get_nodes_in_group("enemies")
	enemies += get_tree().get_nodes_in_group("enemy_barracks") 
	enemies += get_tree().get_nodes_in_group("enemy_base")
	enemies += get_tree().get_nodes_in_group("enemy_towers")
	
	var closest_distance = attack_range
	var closest_enemy = null
	
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
			
		# Sprawdź czy wróg ma HP i czy żyje
		if enemy.has_method("take_damage") and enemy.HP > 0:
			var distance = attacker.global_position.distance_to(enemy.global_position)
			if distance < closest_distance:
				closest_distance = distance
				closest_enemy = enemy
	
	return closest_enemy

# Funkcja do wykonania ataku
func attack_target(attacker: Node2D, target: Node2D, damage: int) -> bool:
	if target and is_instance_valid(target) and target.has_method("take_damage"):
		target.take_damage(damage)
		print(attacker.name, " atakuje ", target.name, " zadając ", damage, " obrażeń")
		return target.HP > 0  # Zwraca true jeśli cel nadal żyje
	return false

# Funkcja do sprawdzania czy cel jest w zasięgu
func is_in_range(attacker: Node2D, target: Node2D, range: float) -> bool:
	if not target or not is_instance_valid(target):
		return false
	return attacker.global_position.distance_to(target.global_position) <= range

# Funkcja do poruszania się w kierunku celu
func move_towards_target(attacker: CharacterBody2D, target: Node2D, speed: float) -> Vector2:
	if not target or not is_instance_valid(target):
		return Vector2.ZERO
		
	var direction = (target.global_position - attacker.global_position).normalized()
	return direction * speed
