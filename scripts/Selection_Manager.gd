extends Node2D
var dragging = false
var drag_start = Vector2.ZERO
var drag_end = Vector2.ZERO
var select_rect = RectangleShape2D.new()
var selected = []                        # surowe hity z fizyki (opcjonalne)
var selected_units: Array[Node2D] = []   # TYLKO Node'y jednostek

@export var formation_manager: FormationManager

func _ready():
	print("DEBUG >>> Selection_Manager loaded!")
	set_process_input(true)

func _input(event):
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					dragging = true
					drag_start = get_global_mouse_position()
					drag_end = drag_start
				else:
					if dragging:
						dragging = false
						drag_end = get_global_mouse_position()
						get_units()
						queue_redraw()

			MOUSE_BUTTON_RIGHT:
				if event.pressed and formation_manager:
					if formation_manager.units.size() == 0:
						return
					var mouse_pos = get_global_mouse_position()

					var space = get_world_2d().direct_space_state
					var query = PhysicsPointQueryParameters2D.new()
					query.position = mouse_pos
					query.collide_with_areas = true
					query.collide_with_bodies = true
					var hits = space.intersect_point(query, 32)

					var enemy_clicked: Node2D = null
					for h in hits:
						var c: Node2D = h.get("collider", null)
						if c and is_instance_valid(c) and (c.is_in_group("enemies") or c.is_in_group("enemy_barracks") or c.is_in_group("enemy_base") or c.is_in_group("enemy_towers")):
							enemy_clicked = c
							break

					if enemy_clicked:
						for u in formation_manager.units:
							if is_instance_valid(u) and u.has_method("command_attack"):
								u.command_attack(enemy_clicked)
					else:
						if event.shift_pressed:
							formation_manager.attack_move_units_to_position(mouse_pos)
						else:
							formation_manager.move_units_to_position(mouse_pos)

	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1:
				formation_manager.set_formation_type(formation_manager.FormationType.LINE)
			KEY_2:
				formation_manager.set_formation_type(formation_manager.FormationType.SQUARE)
			KEY_3:
				formation_manager.set_formation_type(formation_manager.FormationType.TRIANGLE)
			KEY_4:
				formation_manager.set_formation_type(formation_manager.FormationType.CIRCLE)

	elif event is InputEventMouseMotion and dragging:
		drag_end = get_global_mouse_position()
		queue_redraw()

func _draw():
	if dragging:
		var rect = Rect2(drag_start, drag_end - drag_start)
		draw_rect(rect, Color.GREEN_YELLOW, false, 2.0)

func get_units():
	# Bezpieczne odznaczanie poprzednich
	for u in selected_units:
		if is_instance_valid(u) and u.has_method("set_selected"):
			u.set_selected(false)
	selected_units.clear()

	var rect_size = abs(drag_end - drag_start)
	var rect_center = (drag_start + drag_end) / 2

	var hits := []
	if rect_size.length() < 10:
		var space = get_world_2d().direct_space_state
		var query = PhysicsPointQueryParameters2D.new()
		query.position = drag_start
		query.collision_mask = 1
		hits = space.intersect_point(query)
	else:
		var space = get_world_2d().direct_space_state
		var q = PhysicsShapeQueryParameters2D.new()
		q.shape = select_rect
		q.collision_mask = 1
		select_rect.size = rect_size
		q.transform = Transform2D(0, rect_center)
		hits = space.intersect_shape(q)

	selected = hits  # opcjonalnie: do debugowania

	# Zbierz nowe wybrane jednostki
	for item in hits:
		var c: Node2D = item.get("collider", null)
		if c and is_instance_valid(c) and c.is_in_group("units") and c.HP > 0:
			if c.has_method("set_selected"):
				c.set_selected(true)
			selected_units.append(c)

	formation_manager.set_units(selected_units)
	print("Selected units: ", selected_units.size())
