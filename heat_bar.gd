extends TextureProgressBar

# Progi (dla 3 poziomów)
@export var thresholds := PackedFloat32Array([0.33, 0.66, 1.0])

# Tekstury dla kolejnych poziomów (0 = niski, 1 = średni, 2 = wysoki)
@export var level_textures: Array[Texture2D] = []

# Którą właściwość paska zmieniać
@export_enum("progress", "under", "over") var target := "progress"

var _current_stage := -1

func _ready() -> void:
	var um := get_node_or_null("/root/UpgradesManager")
	if um:
		um.heat_changed.connect(_on_heat_changed)
		_on_heat_changed(um.get_heat())
	else:
		push_warning("Brak autoloada '/root/UpgradesManager'.")

func _on_heat_changed(v: float) -> void:
	v = clamp(v, 0.0, 1.0)
	value = v * max_value
	var s := _stage_for(v)
	if s != _current_stage:
		_apply_stage(s)
		_current_stage = s

func _stage_for(v: float) -> int:
	if level_textures.is_empty():
		return -1
	for i in range(thresholds.size()):
		if v <= thresholds[i] + 0.0001:
			return min(i, level_textures.size() - 1)
	return min(thresholds.size() - 1, level_textures.size() - 1)

func _apply_stage(i: int) -> void:
	if i < 0 or i >= level_textures.size() or level_textures[i] == null:
		return
	match target:
		"under":
			texture_under = level_textures[i]
		"over":
			texture_over = level_textures[i]
		_:
			texture_progress = level_textures[i]
