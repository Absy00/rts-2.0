extends Node2D

@export var SoldierBucket: Node
@onready var notification_label = load("res://Prefabs/Logs/panel.tscn")

const MAX_NOTIFICATIONS = 3
const PENALTY_ICON_SIZE := Vector2(48, 48)
const PENALTY_NOTIFICATION_TIME := 3.0
var _penalty_notif_seq: int = 0

var defeat_triggered := false
var victory_triggered := false

func _process(delta: float) -> void:
	$"../UI/Label".text = "FPS =%s" % Engine.get_frames_per_second()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Monitorowanie usuwania węzłów i sprawdzanie warunku porażki
	get_tree().connect("node_removed", Callable(self, "_on_tree_node_removed"))
	# Podpinanie stref okupacyjnych (istniejących i dodawanych w locie)
	get_tree().connect("node_added", Callable(self, "_on_tree_node_added"))
	_connect_all_occupation_zones()
	# Sprawdzenie startowe (np. gdy scena zaczyna bez żadnych jednostek/budynków)
	call_deferred("_check_defeat_condition")
	#sprawdzenie mgły
	call_deferred("_spawn_fog_of_war")
	
#spawnowanie mgły	
func _spawn_fog_of_war() -> void:
	var fow_scene := load("res://Prefabs/FogOfWar/FogOfWar.tscn") as PackedScene
	if fow_scene:
		var fow := fow_scene.instantiate()
		# Ustaw granice mapy (dopasuj do swojej sceny)
		fow.world_rect = Rect2(Vector2(-3000, -3000), Vector2(6000, 6000))
		add_child(fow)
		Global.fog = fow
	
	

func building_spawn(id):
	var building_data = Global.building_types[id]
	var cost: int = int(building_data.get("cost", 0))
	var name_str := String(building_data.get("name", "Budowla"))
	if cost > 0:
		if not ResourceManager.can_afford(cost):
			new_notification("Nie stać cię na: %s (%d)" % [name_str, cost])
			return
		if not ResourceManager.spend_gold(cost):
			new_notification("Nie stać cię na: %s" % name_str)
			return
	var building_prefab = building_data["prefab"]
	var spawn = building_prefab.instantiate()
	$Buildings.add_child(spawn)

func toggler(id):
	if id == 0:
		$"../UI/BuilderContainer".visible = true
		$"../UI/MutationContainer".visible = false
	else:
		$"../UI/BuilderContainer".visible = false
		$"../UI/MutationContainer".visible = true

func toggler_build(build):
	for entry in $"../UI/bottom_screen".get_children():
		print("spełniony %s, %s" % [build.name, entry.name])
		if build.name == entry.name:
			continue
		else:
			entry.visible = false

func new_notification(message: String) -> void:
	var newNot = notification_label.instantiate()
	newNot.get_child(0).text = message
	$"../UI/New_UI/top_screen/Notifications".add_child(newNot)
	print()
	if $"../UI/New_UI/top_screen/Notifications".get_child_count() >= MAX_NOTIFICATIONS:
		$"../UI/New_UI/top_screen/Notifications".get_child(0).queue_free()
		
		#PENALTY NOTIF
func new_penalty_notification(message: String, icon: Texture2D) -> void:
	var cont := $"../UI/New_UI/top_screen/Notifications_Penalty"
	if cont == null:
		# Fallback do starej notyfikacji
		new_notification(message)
		return
		
	var icon_node := cont.get_node_or_null("Icon")
	if icon_node is TextureRect:
		icon_node.size_flags_horizontal = 0
		icon_node.size_flags_vertical = 0
		icon_node.position = Vector2.ZERO
		icon_node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_node.custom_minimum_size = PENALTY_ICON_SIZE
		icon_node.texture = icon
	var text_node := cont.get_node_or_null("Text")
	if text_node is Label:
		text_node.text = message
	
	cont.visible = true
	
	_penalty_notif_seq += 1
	var my_seq := _penalty_notif_seq
	await get_tree().create_timer(PENALTY_NOTIFICATION_TIME).timeout
	if my_seq != _penalty_notif_seq:
		return
	# Wygaszenie
	if icon_node is TextureRect:
		icon_node.texture = null
	if text_node is Label:
		text_node.text = ""
	cont.visible = false
	

# ===== Defeat logic =====

func _on_tree_node_removed(node: Node) -> void:
	if defeat_triggered or victory_triggered:
		return
	# Reaguj tylko na usuwanie naszych jednostek/budynków
	if node.is_in_group("units") or node.is_in_group("buildings"):
		# Odłóż sprawdzenie na następną klatkę
		call_deferred("_check_defeat_condition")

func _check_defeat_condition() -> void:
	if defeat_triggered or victory_triggered:
		return
	var units_left := 0
	for u in get_tree().get_nodes_in_group("units"):
		if is_instance_valid(u) and not u.is_queued_for_deletion():
			units_left += 1
	var buildings_left := 0
	for b in get_tree().get_nodes_in_group("buildings"):
		if is_instance_valid(b) and not b.is_queued_for_deletion():
			buildings_left += 1
	if units_left == 0 and buildings_left == 0:
		defeat_triggered = true
		call_deferred("_do_defeat")

func _do_defeat() -> void:
	get_tree().change_scene_to_file("res://Prefabs/Menus/Lost.tscn")

# ===== Victory via occupation zone =====

func _connect_all_occupation_zones() -> void:
	for zone in get_tree().get_nodes_in_group("victory_zones"):
		_connect_zone(zone)

func _on_tree_node_added(node: Node) -> void:
	if node.is_in_group("victory_zones"):
		_connect_zone(node)

func _connect_zone(zone: Node) -> void:
	if not zone.is_connected("fully_occupied", Callable(self, "_on_zone_fully_occupied")):
		zone.connect("fully_occupied", Callable(self, "_on_zone_fully_occupied"))

func _on_zone_fully_occupied() -> void:
	if victory_triggered or defeat_triggered:
		return
	victory_triggered = true
	call_deferred("_do_victory")

func _do_victory() -> void:
	get_tree().change_scene_to_file("res://Prefabs/Menus/Win.tscn")
