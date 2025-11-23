extends Panel



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass



func _on_close_tab_2_pressed() -> void:
	var ui_panel := get_tree().current_scene.get_node("UI/Panel")
	ui_panel.visible = false
	Engine.time_scale = 1
	
