extends CharacterBody2D

var speed = 500
var HP = 2500
var HPMax = 2500
var attack_range = 200.0
var attack_damage = 350
var attack_cooldown = 1.0
var attack_timer = 0.0
var current_target: Node2D = null
var death_timer = 0.8

@onready var detect_area = $DetectEnemy
@onready var sprite = $AnimatedSprite2D



func _ready():
	add_to_group("enemies")
	detect_area.connect("body_entered", Callable(self, "_on_body_entered"))
	detect_area.connect("body_exited", Callable(self, "_on_body_exited"))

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
			sprite.play("idle")
			if attack_timer <= 0:
				attack_target()
				attack_timer = attack_cooldown
		else:
			sprite.play("running")
			var direction = global_position.direction_to(current_target.global_position)
			velocity = direction * speed
			move_and_slide()
	else:
		sprite.play("idle")
		velocity = Vector2.ZERO
		current_target == null
		
func check_visibilty():
	if Global.fog == null:
		return
	if Global.fog.get_alpha_at_world(global_position) < 0.5:
		$hpBar.visible = true
	else:
		$hpBar.visible = false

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
	
	if units.size() == 0 and buildings.size() == 0:
		current_target = null
		return

func find_closest_node(nodes: Array) -> Node2D:
	var closest_distance := INF
	var closest_node: Node2D = null
	
	for node in nodes:
		if node == self or node.HP <= 0:
			continue
			
		var distance = global_position.distance_to(node.global_position)
		if distance < closest_distance:
			closest_distance = distance
			closest_node = node
			
	return closest_node

func _on_body_exited(body):
	if body == current_target:
		current_target = null

func attack_target():
	if current_target and current_target.has_method("take_damage"):
		current_target.take_damage(attack_damage)
		attack_timer = attack_cooldown
		print("Attacking: ", current_target)
		if current_target.HP <= 0:
			current_target = null
			
func take_damage(damage):
	HP -= damage
	$hpBar.value = (float(HP)/float(HPMax)) * 100.0

func death(delta):
	death_timer -= delta
	if death_timer < 0:
		await get_tree().create_timer(2.0).timeout
		#ResourceManager.add_gold(25)
		print("Gaining 100 gold")
		var ui_panel := get_tree().current_scene.get_node("UI/Panel")
		if ui_panel:
			ui_panel.visible = true
		Engine.time_scale = 0.000000000000
		queue_free()
