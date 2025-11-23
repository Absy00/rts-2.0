extends CharacterBody2D

var speed = 900
var HP = 300
var HPMax = 300
var attack_range = 170.0
var attack_damage = 60
var attack_cooldown = 0.6
var attack_timer = 0.0
var current_target: Node2D = null
var death_timer = 0.6

@onready var detect_area = $DetectEnemy
@onready var sprite = $AnimatedSprite2D

func _ready():
	add_to_group("enemies")
	detect_area.body_entered.connect(_on_body_entered)
	detect_area.body_exited.connect(_on_body_exited)

func _physics_process(delta):
	check_visibilty()
	if HP <= 0:
		death(delta)
	attack_timer -= delta
	if !current_target:
		find_new_target()
		if current_target == null:
			return
	if current_target and is_instance_valid(current_target):
		if global_position.distance_to(current_target.global_position) <= attack_range:
			sprite.play("IDLE")
			if attack_timer <= 0:
				attack_target()
				attack_timer = attack_cooldown
		else:
			sprite.play("IDLE")
			velocity = global_position.direction_to(current_target.global_position) * speed
			move_and_slide()
	else:
		sprite.play("IDLE")
		velocity = Vector2.ZERO
		current_target = null

func find_new_target():
	var units = get_tree().get_nodes_in_group("units")
	var closest_unit = find_closest_node(units)
	if closest_unit and closest_unit != self:
		current_target = closest_unit
		return
	var buildings = get_tree().get_nodes_in_group("buildings")
	var closest_building = find_closest_node(buildings)
	if closest_building:
		current_target = closest_building
	if units.is_empty() and buildings.is_empty():
		current_target = null

func check_visibilty():
	if Global.fog == null:
		return
	$hpBar.visible = Global.fog.get_alpha_at_world(global_position) < 0.5

func find_closest_node(nodes: Array) -> Node2D:
	var closest_distance := INF
	var closest_node: Node2D = null
	for node in nodes:
		if node == self or node.HP <= 0:
			continue
		var d = global_position.distance_to(node.global_position)
		if d < closest_distance:
			closest_distance = d
			closest_node = node
	return closest_node

func _on_body_entered(body): pass
func _on_body_exited(body):
	if body == current_target:
		current_target = null

func attack_target():
	if current_target and current_target.has_method("take_damage"):
		current_target.take_damage(attack_damage)
		if current_target.HP <= 0:
			current_target = null

func take_damage(damage):
	HP -= damage
	$hpBar.value = float(HP)/float(HPMax) * 100.0

func death(delta):
	death_timer -= delta
	if death_timer < 0:
		await get_tree().create_timer(1.0).timeout
		queue_free()
