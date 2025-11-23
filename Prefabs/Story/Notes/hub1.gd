extends Control




func _on_misja_pressed() -> void:
	get_tree().change_scene_to_file("res://Prefabs/Story/Notes/Warunki.tscn")


func _on_poscig_pressed() -> void:
	get_tree().change_scene_to_file("res://Prefabs/Story/Notes/Hubb/Poscig.tscn")


func _on_gosc_pressed() -> void:
	get_tree().change_scene_to_file("res://Prefabs/Story/Notes/Hubb/Gosc.tscn")


func _on_ewakuacja_pressed() -> void:
	get_tree().change_scene_to_file("res://Prefabs/Story/Notes/Hubb/Ewakuacja.tscn")


func _on_dalej_pressed() -> void:
	get_tree().change_scene_to_file("res://Prefabs/Story/Notes/Hubb/Dalej.tscn")
