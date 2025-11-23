extends CharacterBody2D

var speed: float = 300.0
var HP = 1000
var HPMax = 1000
var selected = false
var target_position = null # legacy
var target = null          # legacy (Vector2 lub Node2D)
@onready var sprite = $AnimatedSprite2D

@export var reveal_radius: float = 280.0

var attack_range = 150.0
var attack_damage = 550
var attack_cooldown = 1.5
var attack_timer = 0.0
var current_enemy_target: Node2D = null

enum Order { IDLE, MOVE, ATTACK, ATTACK_MOVE, HOLD }
var order := Order.IDLE
var order_target_position: Vector2
var order_target_node: Node2D = null

func _ready():
	add_to_group("units")

func set_selected(is_selected: bool):
	selected = is_selected
	if selected:
		$AnimatedSprite2D.self_modulate = Color.GREEN
		print("Tank zaznaczony przez Selection Manager!")
	else:
		$AnimatedSprite2D.self_modulate = Color.WHITE
		if not is_mouse_over_ui():
			hide_builder_panel()

func hide_builder_panel():
	var main_scene = get_tree().current_scene
	var ui_container = main_scene.find_child("BuilderContainer", true, false)
	if ui_container:
		ui_container.visible = false

# API rozkazów
func command_move(pos: Vector2) -> void:
	order = Order.MOVE
	order_target_position = pos
	order_target_node = null
	current_enemy_target = null

func command_attack(node: Node2D) -> void:
	if not node or not is_instance_valid(node):
		return
	order = Order.ATTACK
	order_target_node = node
	current_enemy_target = node

func command_attack_move(pos: Vector2) -> void:
	order = Order.ATTACK_MOVE
	order_target_position = pos
	order_target_node = null
	current_enemy_target = null

func command_hold() -> void:
	order = Order.HOLD
	order_target_node = null
	current_enemy_target = null
	velocity = Vector2.ZERO

func command_stop() -> void:
	order = Order.IDLE
	order_target_node = null
	current_enemy_target = null
	velocity = Vector2.ZERO

func _physics_process(delta: float) -> void:
	attack_timer -= delta

	# Legacy shim: konwersja target/target_position
	if target != null:
		if target is Node2D:
			command_attack(target)
		elif typeof(target) == TYPE_VECTOR2:
			command_move(target)
		target = null
	elif target_position != null:
		command_move(target_position)
		target_position = null

	match order:
		Order.MOVE:
			var to_dest := order_target_position - global_position
			if to_dest.length() > 5.0:
				velocity = to_dest.normalized() * speed
				sprite.play("tank_run")
				move_and_slide()
			else:
				velocity = Vector2.ZERO
				order = Order.IDLE

		Order.ATTACK_MOVE:
			if current_enemy_target == null or not is_instance_valid(current_enemy_target):
				current_enemy_target = AttackSystem.find_nearest_enemy(self, attack_range * 1.2)
			if current_enemy_target and AttackSystem.is_in_range(self, current_enemy_target, attack_range) and attack_timer <= 0.0:
				AttackSystem.attack_target(self, current_enemy_target, attack_damage)
				attack_timer = attack_cooldown
			var to_dest := order_target_position - global_position
			if to_dest.length() > 5.0:
				velocity = to_dest.normalized() * speed
				sprite.play("tank_run")
				move_and_slide()
			else:
				velocity = Vector2.ZERO
				order = Order.IDLE

		Order.ATTACK:
			if order_target_node and is_instance_valid(order_target_node) and order_target_node.HP > 0:
				if AttackSystem.is_in_range(self, order_target_node, attack_range):
					velocity = Vector2.ZERO
					sprite.play("tank_idle")
					if attack_timer <= 0.0:
						var alive := AttackSystem.attack_target(self, order_target_node, attack_damage)
						attack_timer = attack_cooldown
						if not alive:
							order = Order.IDLE
							order_target_node = null
				else:
					velocity = AttackSystem.move_towards_target(self, order_target_node, speed)
					sprite.play("tank_run")
					move_and_slide()
			else:
				order = Order.IDLE
				order_target_node = null
				current_enemy_target = null

		Order.HOLD:
			sprite.play("tank_idle")
			velocity = Vector2.ZERO
			move_and_slide()

		_:
			# IDLE – lekki auto-aggro
			if current_enemy_target == null or not is_instance_valid(current_enemy_target):
				current_enemy_target = AttackSystem.find_nearest_enemy(self, attack_range * 1.5)
			if current_enemy_target and AttackSystem.is_in_range(self, current_enemy_target, attack_range):
				velocity = Vector2.ZERO
				sprite.play("tank_idle")
				if attack_timer <= 0.0:
					var alive := AttackSystem.attack_target(self, current_enemy_target, attack_damage)
					attack_timer = attack_cooldown
					if not alive:
						current_enemy_target = null
				move_and_slide()
			elif current_enemy_target:
				velocity = AttackSystem.move_towards_target(self, current_enemy_target, speed)
				sprite.play("tank_run")
				move_and_slide()
			else:
				velocity = Vector2.ZERO
				sprite.play("tank_idle")
				move_and_slide()

func is_mouse_over_ui() -> bool:
	var main_scene = get_tree().current_scene
	var ui_container = main_scene.find_child("BuilderContainer", true, false)
	if ui_container and ui_container.visible:
		var mouse_pos = ui_container.get_global_mouse_position()
		var container_rect = ui_container.get_global_rect()
		return container_rect.has_point(mouse_pos)
	return false

func take_damage(damage):
	# [ADDED] Globalny mnożnik obrażeń otrzymywanych (kary)
	var final_damage := int(round(float(damage) * Upgrades.damage_taken_multiplier))
	HP -= final_damage
	$hpBar.value = (float(HP)/float(HPMax)) * 100.0
	print("Jednostka: ", HP)
	if HP <= 0:
		death()

func death():
	if selected:
		var formation_manager = get_tree().get_first_node_in_group("formation_manager")
		if formation_manager and formation_manager.has_node("selecting"):
			var selecting = formation_manager.get_node("selecting")
			if selecting and selecting.selected:
				for entry in selecting.selected:
					if entry.has("collider") and entry.collider == self:
						selecting.selected.erase(entry)
						break
	queue_free()
