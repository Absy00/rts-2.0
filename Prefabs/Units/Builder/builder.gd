extends CharacterBody2D

const SPEED = 300
var HP = 150
var HPMax = 150
var builder_panel_instance = null
var selected = false
var target_position = null
var target = null

@export var reveal_radius: float = 280.0


var building_in_progress = null
var build_timer = 0.0
var build_duration = 10.0 

func _ready():
	add_to_group("units") 
func start_building(building):
	building_in_progress = building
	build_timer = 0.0
	building.is_constructing = true


func set_selected(is_selected: bool):
	selected = is_selected
	if selected:
		$AnimatedSprite2D.self_modulate = Color.GREEN
		print("Builder zaznaczony przez Selection Manager!")
		toggle_builder_panel()
	else:
		$AnimatedSprite2D.self_modulate = Color.WHITE
		if not is_mouse_over_ui():
			hide_builder_panel()

func toggle_builder_panel():
	var main_scene = get_tree().current_scene
	var ui_container = main_scene.find_child("BuilderContainer", true, false)
	if ui_container:
		ui_container.visible = true

func hide_builder_panel():
	var main_scene = get_tree().current_scene
	var ui_container = main_scene.find_child("BuilderContainer", true, false)
	if ui_container:
		ui_container.visible = false

func _physics_process(delta: float) -> void:
	var current_target = target if target else target_position
	if current_target:
		var direction = (current_target - global_position).normalized()
		var distance = global_position.distance_to(current_target)
		if distance > 5:
			velocity = direction * SPEED
			move_and_slide()
		else:
			velocity = Vector2.ZERO
			if target:
				target = null
			if target_position:
				target_position = null
	else:
			velocity = Vector2.ZERO
			move_and_slide()
func is_mouse_over_ui() -> bool:
	var main_scene = get_tree().current_scene
	var ui_container = main_scene.find_child("BuilderContainer", true, false)
	if ui_container and ui_container.visible:
		var mouse_pos = ui_container.get_global_mouse_position()
		var container_rect = ui_container.get_global_rect()
		return container_rect.has_point(mouse_pos)
	return false

func start_mining() -> void:
	$AnimatedSprite2D.play("builder_build")

func stop_mining() -> void:
	$AnimatedSprite2D.play("builder_idle")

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
		
		#for entry in $FormationManager/selecting.selected:
		#	if entry.rid == self.get_rid():
		#		$FormationManager/selecting.selected.erase(entry)
				
	#Global.unit_died_signal.emit() #09.06
	queue_free()
