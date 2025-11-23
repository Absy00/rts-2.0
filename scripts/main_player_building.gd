#TODO: ADD UI NODES FOR MUTATIONS, MUTATION PROGRESS BAR.
#FIX: TOGGLE BUILDING PANELS
extends AnimatedSprite2D

class_name building

signal queue_changed(queue: Array) # emituje aktualny snapshot kolejki
signal recruit_started(item: Dictionary) # {kind, scene, time, icon}
signal recruit_finished(item: Dictionary) # {kind, scene, time, icon}

var HP: int = 10000
var HPMax: int = 10000
var is_constructing: bool = true
var barracks_panel_instance: Node = null
var hall_panel_instance: Node = null
var upgrade_panel_instance: Node = null
@onready var spawn_point: Node2D = $SpawnPoint
@export var building_index: int = 0

@export var reveal_radius: float = 380.0

# Konfiguracja czasów rekrutacji (sekundy), ścieżek scen i ikon
const UNIT_DATA := {
	"budowniczy": {
		"scene": "res://Prefabs/Units/Builder/Builder.tscn",
		"time": 2.0,
		"icon": "res://Resources/Sprites/Icons/Bob.png",
		"cost": 50
	},
	"mutant": {
		"scene": "res://Prefabs/Units/Mutant/Mutant.tscn",
		"time": 5.0,
		"icon": "res://Resources/Sprites/Icons/background_removed_image.png",
		"cost": 220
	},
	"zwiadowca": {
		"scene": "res://Prefabs/Units/Pathfinder/Pathfinder.tscn",
		"time": 3.5,
		"icon": "res://Resources/Sprites/Icons/path.png",
		"cost": 120
	},
	"zbrojny": {
		"scene": "res://Prefabs/Units/Tank/Tank.tscn",
		"time": 8.0,
		"icon": "res://Resources/Sprites/Icons/tank-icon.png",
		"cost": 1050
	}
}

# Kolejka rekrutacji
var _recruit_queue: Array = [] # element: { "kind": String, "scene": String, "time": float, "icon": String }
var _is_recruiting: bool = false
var _recruit_timer: Timer


# Parametry spawnowania
@export var spawn_clearance: float = 28.0
@export var spawn_search_rings: int = 6
@export var spawn_points_per_ring: int = 8
var _spawn_index: int = 0

func _ready() -> void:
	add_to_group("buildings")
	self_modulate = Color.GREEN
	# Timer do rekrutacji
	_recruit_timer = Timer.new()
	_recruit_timer.one_shot = true
	add_child(_recruit_timer)
	_recruit_timer.timeout.connect(_on_recruit_timer_timeout)

func _process(_delta: float) -> void:
	if is_constructing:
		construction()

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
	$StaticBody2D/CollisionShape2D.disabled = false
	Global.building_types[building_index]["number_built"] += 1
	
	
func _on_area_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if is_constructing:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		toggle_barracks_panel()

func toggle_barracks_panel() -> void:
	if barracks_panel_instance == null:
		var barracks_interface_scene: PackedScene = load("res://barracks_panel.tscn") as PackedScene
		barracks_panel_instance = barracks_interface_scene.instantiate()
		var main_scene: Node = get_tree().current_scene
		var ui_container: Node = main_scene.find_child("bottom_screen", true, false)
		if ui_container:
			ui_container.add_child(barracks_panel_instance)
			get_tree().get_root().get_node("Main/World").toggler_build(barracks_panel_instance)
			
		# Podpinanie przycisków
		var buttons: Dictionary = {
			"Mutant": "recruit_mutant",
			"Pathfinder": "recruit_pathfinder",
			"Tank": "recruit_tank"
		}
		for name in buttons.keys():
			var btn := barracks_panel_instance.find_child(name, true, false) as BaseButton
			if btn:
				btn.connect("pressed", Callable(self, String(buttons[name])))
			else:
				print("Nie znaleziono guzika: %s" % name)
		# Podpięcie wizualizacji kolejki
		var qc: Node = barracks_panel_instance.find_child("queue_container", true, false)
		if qc:
			if qc.get_script() == null:
				qc.set_script(load("res://queue_container.gd"))
			if qc.has_method("set_building"):
				qc.call("set_building", self)
	else:
		barracks_panel_instance.queue_free()
		barracks_panel_instance = null

func toggle_hall_panel() -> void:
	if hall_panel_instance == null:
		var hall_interface_scene: PackedScene = load("res://hall_panel.tscn") as PackedScene
		hall_panel_instance = hall_interface_scene.instantiate()
		var main_scene: Node = get_tree().current_scene
		var ui_container: Node = main_scene.find_child("bottom_screen", true, false)
		if ui_container:
			ui_container.add_child(hall_panel_instance)
			get_tree().get_root().get_node("Main/World").toggler_build(hall_panel_instance)
		var recruit_button := hall_panel_instance.find_child("RecruitBuilderButton", true, false) as BaseButton
		if recruit_button:
			recruit_button.connect("pressed", Callable(self, "recruit_builder"))
		else:
			print("Nie znaleziono guzika RecruitBuilderButton!")
		# Podpięcie wizualizacji kolejki
		var qc2: Node = hall_panel_instance.find_child("queue_container", true, false)
		if qc2:
			if qc2.get_script() == null:
				qc2.set_script(load("res://queue_container.gd"))
			if qc2.has_method("set_building"):
				qc2.call("set_building", self)
	else:
		hall_panel_instance.queue_free()
		hall_panel_instance = null

func toggle_upgrade_panel() -> void:
	var main_scene: Node = get_tree().current_scene
	var ui_container: Node = main_scene.find_child("MutationContainer", true, false)
	if ui_container:
		ui_container.visible = not ui_container.visible
		if ui_container.visible:
			get_tree().get_root().get_node("Main/World").toggler(1)

func take_damage(damage: int) -> void:
	HP -= damage
	$hpBar.value = (float(HP) / float(HPMax)) * 100.0
	if HP < 0:
		HP = 0
	update_building_stage()
	if HP <= 0:
		queue_free()

func update_building_stage() -> void:
	var hp_percentage: float = float(HP) / float(HPMax)
	if hp_percentage > 0.75:
		frame = 0
	elif hp_percentage > 0.50:
		frame = 1
	elif hp_percentage > 0.25:
		frame = 2
	else:
		frame = 3

func construction() -> void:
	global_position = get_global_mouse_position()
	var colided: Array = $Area2D.get_overlapping_areas()
	if colided.size() > 0:
		self_modulate = Color.RED
	else:
		self_modulate = Color.GREEN

func _on_area_2d_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if is_constructing:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		toggle_hall_panel()

func _on_upgrade_input_event(_viewport: Node, event: InputEvent, _shape_idx: int, _extra_arg_0: int) -> void:
	if is_constructing:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		toggle_upgrade_panel()

# ===== Spawning z omijaniem kolizji =====

func _is_position_free(pos: Vector2, radius: float) -> bool:
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = radius
	var params: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	params.shape = shape
	params.transform = Transform2D(0.0, pos)
	params.collide_with_bodies = true
	params.collide_with_areas = true
	if has_node("Area2D") and is_instance_valid($Area2D):
		params.exclude = [$Area2D.get_rid()]
	var dss: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var hits: Array = dss.intersect_shape(params, 8)
	return hits.is_empty()

func _find_free_spawn_position(origin: Vector2) -> Vector2:
	if _is_position_free(origin, spawn_clearance):
		return origin
	var last_pos: Vector2 = origin
	var step: float = spawn_clearance * 1.2
	for ring in range(1, spawn_search_rings + 1):
		var radius: float = step * ring
		var needed: int = int(ceil(2.0 * PI * radius / step))
		var points: int = max(spawn_points_per_ring, needed)
		for i in range(points):
			var angle: float = (TAU * float(i) / float(points)) + float(_spawn_index) * 0.17
			var pos: Vector2 = origin + Vector2(cos(angle), sin(angle)) * radius
			last_pos = pos
			if _is_position_free(pos, spawn_clearance):
				_spawn_index += 1
				return pos
	return last_pos

func _spawn_unit(scene_path: String) -> void:
	var scene: PackedScene = load(scene_path) as PackedScene
	if scene == null:
		push_warning("Nie udało się załadować sceny: %s" % scene_path)
		return
	var inst: Node2D = scene.instantiate() as Node2D
	var base_pos: Vector2 = spawn_point.global_position
	inst.global_position = _find_free_spawn_position(base_pos)
	get_tree().current_scene.add_child(inst)

# ===== API dla UI =====

func get_queue() -> Array:
	return _recruit_queue.duplicate(true)

func is_recruiting() -> bool:
	return _is_recruiting

func get_recruit_progress() -> float:
	if not _is_recruiting or _recruit_timer.wait_time <= 0.0:
		return 0.0
	return 1.0 - (_recruit_timer.time_left / _recruit_timer.wait_time)

# ===== Kolejka rekrutacji z różnym czasem =====

func _enqueue_recruit(kind: String, scene_path: String, duration_sec: float, icon_path: String) -> void:
	if is_constructing:
		print("Budowa w toku – rekrutacja wstrzymana.")
		return
	var item := {
		"kind": kind,
		"scene": scene_path,
		"time": duration_sec,
		"icon": icon_path
	}
	_recruit_queue.push_back(item)
	emit_signal("queue_changed", get_queue())
	_try_start_next_recruit()

func _try_start_next_recruit() -> void:
	if _is_recruiting or _recruit_queue.is_empty():
		return
	_is_recruiting = true
	var current: Dictionary = _recruit_queue.front()
	emit_signal("recruit_started", current)
	var mult: float = 1.0
	var upg = get_node_or_null("/root/Upgrades")
	if upg != null:
		var prop: Variant = upg.get("recruitment_speed_multiplier")
		if prop != null:
			mult = max(0.001, float(prop))
	_recruit_timer.start(float(current["time"]) / mult)

func _on_recruit_timer_timeout() -> void:
	if _recruit_queue.is_empty():
		_is_recruiting = false
		return
	var current: Dictionary = _recruit_queue.pop_front()
	emit_signal("queue_changed", get_queue())
	emit_signal("recruit_finished", current)
	_spawn_unit(String(current["scene"]))
	_is_recruiting = false
	_try_start_next_recruit()

func _enqueue_unit(kind: String) -> void:
	if not UNIT_DATA.has(kind):
		push_warning("Nieznany typ jednostki: %s" % kind)
		return
	var data: Dictionary = UNIT_DATA[kind]
	var cost := int(data.get("cost", 0))
	if cost > 0:
		if not ResourceManager.can_afford(cost):
			if has_node("/root/Main/World"):
				get_node("/root/Main/World").new_notification("Za mało biomasy na %s (%d)" % [kind, cost])
			return
		if not ResourceManager.spend_gold(cost):
			if has_node("/root/Main/World"):
				get_node("/root/Main/World").new_notification("Za mało biomasy na %s" % kind)
			return
	_enqueue_recruit(
		kind,
		String(data["scene"]),
		float(data["time"]),
		String(data["icon"])
	)

func recruit_builder() -> void:
	_enqueue_unit("budowniczy")

func recruit_mutant() -> void:
	_enqueue_unit("mutant")

func recruit_pathfinder() -> void:
	_enqueue_unit("zwiadowca")

func recruit_tank() -> void:
	_enqueue_unit("zbrojny")
