extends Node
class_name FormationManager

@export var SoldierBucket: Node

enum FormationType { LINE, SQUARE, TRIANGLE, CIRCLE }
var current_formation = FormationType.SQUARE
var enemies: Array = []
var units: Array = []
var spacing: float = 85.0

func _ready() -> void:
	add_to_group("formation_manager")

func _process(delta):
	scan_entities()

func set_enemy(enemy):
	clean_units_array()
	for unit in units:
		unit.enemy = enemy

func set_wagon(wagon):
	clean_units_array()
	for unit in units:
		unit.wagon = wagon

func set_units(new_units: Array) -> void:
	units = new_units

func set_formation_type(formation: FormationType) -> void:
	current_formation = formation

func move_units_to_position(target_pos: Vector2) -> void:
	clean_units_array()
	if units.is_empty():
		return
	match current_formation:
		FormationType.SQUARE:
			apply_square_formation(target_pos)
		FormationType.TRIANGLE:
			apply_triangle_formation(target_pos)
		FormationType.CIRCLE:
			apply_circle_formation(target_pos)
		FormationType.LINE:
			apply_line_formation(target_pos)

func attack_move_units_to_position(target_pos: Vector2) -> void:
	clean_units_array()
	if units.is_empty():
		return
	var unit_count = units.size()
	var side_length = ceil(sqrt(unit_count))
	var start_pos = target_pos - Vector2(spacing * side_length / 2, spacing * side_length / 2)
	var current_pos = start_pos
	var units_in_row = 0
	for unit in units:
		if is_instance_valid(unit):
			if unit.has_method("command_attack_move"):
				unit.command_attack_move(current_pos)
			else:
				unit.target = current_pos # fallback legacy
		units_in_row += 1
		current_pos.x += spacing
		if units_in_row >= side_length:
			units_in_row = 0
			current_pos.x = start_pos.x
			current_pos.y += spacing

func apply_square_formation(target_pos: Vector2) -> void:
	var unit_count = units.size()
	var side_length = ceil(sqrt(unit_count))
	var start_pos = target_pos - Vector2(spacing * side_length / 2, spacing * side_length / 2)

	var current_pos = start_pos
	var units_in_row = 0

	for unit in units:
		if is_instance_valid(unit):
			if unit.has_method("command_move"):
				unit.command_move(current_pos)
			else:
				unit.target = current_pos # fallback legacy
		units_in_row += 1
		current_pos.x += spacing

		if units_in_row >= side_length:
			units_in_row = 0
			current_pos.x = start_pos.x
			current_pos.y += spacing

func apply_triangle_formation(target_pos: Vector2) -> void:
	var row = 0
	var units_in_row = 1
	var current_pos = target_pos
	var unit_index = 0

	while unit_index < units.size():
		var row_start = target_pos + Vector2(-spacing * (units_in_row - 1) / 2, spacing * row)

		for i in range(units_in_row):
			if unit_index >= units.size():
				break
			var unit = units[unit_index]
			if is_instance_valid(unit):
				if unit.has_method("command_move"):
					unit.command_move(row_start + Vector2(spacing * i, 0))
				else:
					unit.target = row_start + Vector2(spacing * i, 0)
			unit_index += 1

		row += 1
		units_in_row += 1

func apply_circle_formation(target_pos: Vector2) -> void:
	var radius = spacing * 2
	var units_per_circle = 8
	var current_circle = 0
	var unit_index = 0

	while unit_index < units.size():
		var current_radius = radius * (current_circle + 1)
		var current_units = min(units_per_circle * (current_circle + 1), units.size() - unit_index)
		var current_angle_step = (2 * PI) / current_units

		for i in range(current_units):
			if unit_index >= units.size():
				break
			var angle = current_angle_step * i
			var offset = Vector2(cos(angle) * current_radius, sin(angle) * current_radius)
			var unit = units[unit_index]
			if is_instance_valid(unit):
				if unit.has_method("command_move"):
					unit.command_move(target_pos + offset)
				else:
					unit.target = target_pos + offset
			unit_index += 1

		current_circle += 1

func apply_line_formation(target_pos: Vector2) -> void:
	var start_pos = target_pos - Vector2(spacing * units.size() / 2, 0)
	for i in range(units.size()):
		var unit = units[i]
		if is_instance_valid(unit):
			var pos = start_pos + Vector2(spacing * i, 0)
			if unit.has_method("command_move"):
				unit.command_move(pos)
			else:
				unit.target = pos

func clean_units_array():
	var valid_units = []
	for unit in units:
		if is_instance_valid(unit) and unit.HP > 0:
			valid_units.append(unit)
	units = valid_units

func scan_entities():
	clean_units_array()
	if SoldierBucket:
		for Soldier in SoldierBucket.get_children():
			if Soldier.HP <= 0:
				if units.has(Soldier):
					units.erase(Soldier)
				Soldier.death()
