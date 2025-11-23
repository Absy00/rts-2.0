extends Sprite2D

@export var attack_range: float = 300.0
@export var attack_damage: int = 50
@export var attack_cooldown: float = 1.5
var attack_timer: float = 0.0
var current_target: Node2D = null
var HP: int = 4500
var HPMax: int = 4500

@onready var sprite = $AnimatedSprite2D
@onready var hp_bar = $hpBar

func _ready():
	add_to_group("enemy_towers")

func _physics_process(delta: float) -> void:
	check_visibilty()
	attack_timer -= delta
	if current_target and is_instance_valid(current_target):
		if global_position.distance_to(current_target.global_position) <= attack_range:
			if attack_timer <= 0:
				attack_target()
				attack_timer = attack_cooldown
		else:
			current_target = null
	else:
		find_new_target()
func check_visibilty():
	if Global.fog == null:
		return
	if Global.fog.get_alpha_at_world(global_position) < 0.5:
		$hpBar.visible = true
	else:
		$hpBar.visible = false

func find_new_target() -> void:
	var units = get_tree().get_nodes_in_group("units")
	current_target = find_closest_node(units)

func find_closest_node(nodes: Array) -> Node2D:
	var closest_distance := INF
	var closest_node: Node2D = null
	
	for node in nodes:
		if node.HP <= 0:
			continue
		var distance = global_position.distance_to(node.global_position)
		if distance < closest_distance:
			closest_distance = distance
			closest_node = node
			
	return closest_node

func attack_target() -> void:
	if current_target and current_target.has_method("take_damage"):
		current_target.take_damage(attack_damage)
		print("Tower attacking: ", current_target)

func take_damage(damage: int) -> void:
	HP -= damage
	hp_bar.value = (float(HP) / float(HPMax)) * 100.0
	if HP <= 0:
		death()

func death() -> void:
	queue_free()
