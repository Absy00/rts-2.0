extends AnimatedSprite2D

@export var attack_range: float = 500.0
@export var attack_damage: int = 100
@export var attack_cooldown: float = 1.5
var attack_timer: float = 0.0
var current_target: Node2D = null
var HP: int = 500
var HPMax: int = 500
var is_constructing: bool = true
@export var building_index: int = 0
@export var reveal_radius: float = 380.0
@onready var hp_bar = $hpBar

func _ready() -> void:
	add_to_group("buildings")
	self_modulate = Color.GREEN
	if has_node("hpBar"):
		$hpBar.value = 100.0
	building_index = Global.b_enum.TOWER
	
func _physics_process(delta: float) -> void:
	check_visibilty()
	if is_constructing:
		return
	attack_timer -= delta
	if current_target and is_instance_valid(current_target):
		if global_position.distance_to(current_target.global_position) <= attack_range:
			if attack_timer <= 0.0:
				attack_target()
				attack_timer = attack_cooldown
		else:
			current_target = null
	else:
		find_new_target()

func _process(_delta: float) -> void:
	if is_constructing:
		construction()

func check_visibilty():
	if Global.fog == null:
		return
	$hpBar.visible = Global.fog.get_alpha_at_world(global_position) < 0.5

func find_new_target() -> void:
	var enemies = get_tree().get_nodes_in_group("enemies")
	var bosses = get_tree().get_nodes_in_group("boss")
	var candidates: Array = enemies + bosses
	current_target = find_closest_node(candidates)

func find_closest_node(nodes: Array) -> Node2D:
	var closest_distance := INF
	var closest_node: Node2D = null
	for node in nodes:
		if node == self:
			continue
		if not is_instance_valid(node):
			continue
		# Zakładamy, że każdy kandydat ma HP i take_damage; inaczej pomiń.
		if not node.has_method("take_damage"):
			continue
		if node.HP <= 0:
			continue
		var distance = global_position.distance_to(node.global_position)
		if distance > attack_range:
			continue
		if distance < closest_distance:
			closest_distance = distance
			closest_node = node
	return closest_node

func attack_target() -> void:
	if current_target and is_instance_valid(current_target) and current_target.has_method("take_damage"):
		current_target.take_damage(attack_damage)
		print("Tower attacking: ", current_target)
		if current_target.HP <= 0:
			current_target = null

func take_damage(damage: int) -> void:
	HP -= damage
	hp_bar.value = (float(HP) / float(HPMax)) * 100.0
	if HP <= 0:
		death()

func death() -> void:
	queue_free()

func _input(event: InputEvent) -> void:
	if not is_constructing:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		try_construct()

func try_construct() -> void:
	if Global.building_types[building_index]["number_built"] >= Global.building_types[building_index]["number_max"]:
		get_tree().get_root().get_node("Main/World").new_notification("Nie można postawić więcej budynków tego typu")
		queue_free()
	var colided: Array = $Area2D.get_overlapping_areas()
	if colided.size() > 0:
		print("Nie można postawić, kolizja")
		return	
	is_constructing = false
	self_modulate = Color.WHITE
	$Area2D/CollisionShape2D.disabled = false
	$StaticBody2D/CollisionShape2D2.disabled = false
	Global.building_types[building_index]["number_built"] += 1

func construction() -> void:
	global_position = get_global_mouse_position()
	var colided: Array = $Area2D.get_overlapping_areas()
	if colided.size() > 0:
		self_modulate = Color.RED
	else:
		self_modulate = Color.GREEN
