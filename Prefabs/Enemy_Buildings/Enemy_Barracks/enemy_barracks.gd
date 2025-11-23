extends Sprite2D

# ...existing code...
@export var enemy_scene_paths: Array[String] = [
	"res://Prefabs/Enemies/Enemy/Enemy.tscn",
	"res://Prefabs/Enemies/Enemy2/Enemy2.tscn" # dodaj kolejne ścieżki jeśli potrzebne
]
var enemy_scenes: Array[PackedScene] = []
var HP = 45000
var HPMax = 45000
@onready var spawn_timer = $SpawnEnemyTimer
@onready var spawn_position = $EnemySpawner
var spawnTimer: float = 0.0
var next_enemy_index = 0
# ...existing code...

func _process(delta: float) -> void:
	spawnTimer += delta
	if spawnTimer >= spawn_timer.wait_time:
		spawnTimer = 0.0
	$recruitBar.value = (spawnTimer / spawn_timer.wait_time) * 100.0
	check_visibilty()

func check_visibilty():
	if Global.fog == null:
		return
	if Global.fog.get_alpha_at_world(global_position) < 0.5:
		$hpBar.visible = true
		$recruitBar.visible = true
	else:
		$hpBar.visible = false
		$recruitBar.visible = false

func _physics_process(delta):
	if HP <= 0:
		destroy(delta)

func _ready():
	add_to_group("enemy_barracks")
	_load_enemy_scenes()
	spawn_timer.wait_time = 1000.0
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	spawn_timer.start()

func _load_enemy_scenes():
	enemy_scenes.clear()
	for p in enemy_scene_paths:
		var sc: PackedScene = load(p)
		if sc:
			enemy_scenes.append(sc)
		else:
			print("Failed to load enemy scene: ", p)
	print("Loaded enemy scenes: ", enemy_scenes.size())

func _on_spawn_timer_timeout():
	spawn_enemy()

func spawn_enemy():
	if enemy_scenes.is_empty():
		print("ERROR: no enemy scenes loaded!")
		return
	var scene: PackedScene = enemy_scenes[next_enemy_index]
	next_enemy_index = (next_enemy_index + 1) % enemy_scenes.size()
	var enemy_instance = scene.instantiate()
	enemy_instance.global_position = spawn_position.global_position
	get_parent().add_child(enemy_instance)
	print("Enemy spawned (", scene.resource_path, ") at: ", spawn_position.global_position)

func take_damage(damage):
	HP -= damage
	$hpBar.value = (float(HP)/float(HPMax)) * 100.0

func destroy(delta):
	await get_tree().create_timer(2.0).timeout
	queue_free()
