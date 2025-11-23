extends Sprite2D

@export var EnemyBarracks: PackedScene = load("res://Prefabs/Enemy_Buildings/Enemy_Barracks/EnemyBarracks.tscn")
@export var EnemyTower: PackedScene = load("res://Prefabs/Enemy_Buildings/EnemyTower/EnemyTower.tscn") # NOWA WIEŻA
@export var initial_spawn_delay: float = 5.0
@export var spawn_interval: float = 10.0
@export var max_barracks: int = 5
@export var max_towers: int = 5
@export var safe_distance: float = 150.0
@export var tower_spawn_chance: float = 1 # 0..1 szansa że przy ticku powstanie wieża

var HP: int = 55000
var HPMax: int = 55000

var existing_barracks: Array[Node2D] = []
var existing_towers: Array[Node2D] = []

var rng := RandomNumberGenerator.new()
var spawn_timer: Timer

func _ready():
	add_to_group("enemy_base")
	rng.randomize()
	# Timer startowy (jednorazowy)
	var timer = Timer.new()
	timer.wait_time = initial_spawn_delay
	timer.one_shot = true
	add_child(timer)
	timer.timeout.connect(_on_initial_spawn_timer_timeout)
	timer.start()
	# Główny cykliczny timer
	spawn_timer = Timer.new()
	spawn_timer.wait_time = spawn_interval
	spawn_timer.one_shot = false
	add_child(spawn_timer)
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)

func _physics_process(delta):
	if HP <= 0:
		destroy(delta)
	check_visibilty()

func check_visibilty():
	if Global.fog == null:
		return
	if Global.fog.get_alpha_at_world(global_position) < 0.5:
		$hpBar.visible = true
	else:
		$hpBar.visible = false

func _on_initial_spawn_timer_timeout():
	if HP > 0:
		try_spawn_barracks(position)
		try_spawn_tower(position)
		if (existing_barracks.size() < max_barracks or existing_towers.size() < max_towers):
			spawn_timer.start()

func _on_spawn_timer_timeout():
	if HP <= 0:
		return
	var spawned_something := false
	if existing_barracks.size() < max_barracks:
		spawned_something = try_spawn_barracks(position) or spawned_something
	if existing_towers.size() < max_towers:
		spawned_something = try_spawn_tower(position) or spawned_something
	if not spawned_something:
		# Brak miejsca / limit – wstrzymaj do zniszczenia któregoś budynku
		spawn_timer.stop()

func take_damage(damage: int):
	HP -= damage
	$hpBar.value = (float(HP)/float(HPMax)) * 100.0

# --- SPAWN API ---

func try_spawn_barracks(base_position: Vector2) -> bool:
	return spawn_structure(base_position, EnemyBarracks, existing_barracks)

func try_spawn_tower(base_position: Vector2) -> bool:
	if EnemyTower == null:
		return false
	if rng.randf() > tower_spawn_chance:
		return false
	return spawn_structure(base_position, EnemyTower, existing_towers)

func spawn_structure(base_position: Vector2, scene: PackedScene, store: Array) -> bool:
	if scene == null:
		return false
	var max_attempts := 300
	for i in range(max_attempts):
		var random_offset = Vector2(
			rng.randf_range(200, 350),
			rng.randf_range(-350, 350)
		)
		var test_position = base_position + random_offset
		if can_spawn(test_position):
			create_structure(scene, test_position, store)
			return true
	return false

# Zachowano dla kompatybilności (jeśli inne skrypty wywołują)
func spawn_barracks(base_position: Vector2) -> bool:
	return spawn_structure(base_position, EnemyBarracks, existing_barracks)

func can_spawn(test_position: Vector2) -> bool:
	# Dystans od istniejących baraków
	for b in existing_barracks:
		if b is Node2D and b.is_inside_tree():
			if b.position.distance_to(test_position) < safe_distance:
				return false
	# Dystans od istniejących wież
	for t in existing_towers:
		if t is Node2D and t.is_inside_tree():
			if t.position.distance_to(test_position) < safe_distance:
				return false
	# Prostokątna kolizja w przestrzeni
	var space = get_world_2d().direct_space_state
	var query = PhysicsShapeQueryParameters2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(300, 300)
	query.shape = shape
	query.transform = Transform2D(0, test_position)
	query.collision_mask = 1
	var exclude_list: Array = [self]
	for b in existing_barracks:
		if b is Node2D:
			exclude_list.append(b)
	for t in existing_towers:
		if t is Node2D:
			exclude_list.append(t)
	query.exclude = exclude_list
	var results = space.intersect_shape(query)
	return results.is_empty()

func create_barracks(position: Vector2):
	create_structure(EnemyBarracks, position, existing_barracks)

func create_structure(scene: PackedScene, position: Vector2, store: Array) -> void:
	var inst = scene.instantiate()
	inst.position = position
	get_parent().add_child(inst)
	store.append(inst)
	inst.tree_exited.connect(func():
		store.erase(inst)
		# Jeśli coś się zwolniło i timer zatrzymany – wznowimy cykl
		if HP > 0 and (existing_barracks.size() < max_barracks or existing_towers.size() < max_towers) and spawn_timer.is_stopped():
			spawn_timer.start())

func destroy(delta):
	queue_free()
