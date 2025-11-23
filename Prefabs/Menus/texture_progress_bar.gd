extends TextureRect

@export var rotation_speed_deg: float = 180.0
@export_file("*.tscn") var target_scene_path: String = "res://main.tscn"
@export var delay_seconds: float = 1.0

func _ready() -> void:
	pivot_offset = size * 0.5
	resized.connect(_on_resized)
	if target_scene_path != "":
		_load_scene_later()

func _process(delta: float) -> void:
	rotation_degrees = wrapf(rotation_degrees + rotation_speed_deg * delta, 0.0, 360.0)

func _on_resized() -> void:
	pivot_offset = size * 0.5

func _load_scene_later() -> void:
	if delay_seconds > 0.0:
		await get_tree().create_timer(delay_seconds).timeout
	get_tree().change_scene_to_file(target_scene_path)
