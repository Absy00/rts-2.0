extends Control

@onready var label: Label = $Label

func _ready() -> void:
	add_to_group("occupation_timer_ui")
	hide()

func show_started(total_time: float) -> void:
	show()

func show_progress(current: float, total_time: float) -> void:
	var left: float = clampf(total_time - current, 0.0, total_time)
	label.text = "Przejmowanie: %.1fs" % left

func hide_panel() -> void:
	hide()
