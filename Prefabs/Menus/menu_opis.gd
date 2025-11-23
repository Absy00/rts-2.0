extends Control

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://Prefabs/Menus/Story.tscn")
	
func _on_story_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Prefabs/Menus/Budynki.tscn")

func _on_instructions_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Prefabs/Menus/Instructions.tscn")

func _on_twórcy_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Prefabs/Menus/Jednostki.tscn")

func _on_exit_pressed() -> void:
	get_tree().change_scene_to_file("res://Prefabs/Menus/menu.tscn")


func _on_poboczni_pressed() -> void:
	get_tree().change_scene_to_file("res://Prefabs/Menus/Poboczni.tscn")
