extends Node2D

@export var boss_scene: PackedScene = preload("res://Prefabs/Enemies/Boss/Boss.tscn")
@export var spawn_interval: float = 1.0          # co ile sekund spawn
@export var initial_delay: float = 0.0            # opóźnienie przed pierwszym spawnem
@export var max_spawns: int = 1                   # 0 = nieskończoność
@export var spawn_points: Array[NodePath] = []    # opcjonalne punkty spawnu (Position2D/Node2D)

var _spawns_done: int = 0
var _timer: Timer

func _ready() -> void:
	randomize()
	if initial_delay > 0.0:
		await get_tree().create_timer(initial_delay).timeout
	_start_timer()

func _start_timer() -> void:
	_timer = Timer.new()
	_timer.wait_time = spawn_interval
	_timer.one_shot = false
	add_child(_timer)
	_timer.timeout.connect(_on_spawn_timeout)
	_timer.start()

func _on_spawn_timeout() -> void:
	if max_spawns > 0 and _spawns_done >= max_spawns:
		_timer.stop()
		return
	_spawn_boss()
	_spawns_done += 1

func _spawn_boss() -> void:
	if boss_scene == null:
		push_error("boss_scene nie jest ustawione.")
		return
	var boss := boss_scene.instantiate()
	if boss is Node2D:
		(boss as Node2D).global_position = _pick_spawn_position()
	# dodaj do głównej sceny (lub użyj get_parent().add_child(boss) jeśli wolisz)
	get_tree().current_scene.add_child(boss)

func _pick_spawn_position() -> Vector2:
	var candidates: Array[Node2D] = []
	for p in spawn_points:
		if has_node(p):
			var n := get_node(p)
			if n is Node2D:
				candidates.append(n)
	if candidates.size() > 0:
		var idx := int(randi() % candidates.size())
		return candidates[idx].global_position
	return global_position
