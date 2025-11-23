extends Area2D

@export var time_to_win: float =  15.0 * 60
@onready var label: Label = get_node_or_null("/root/Main/UI/New_UI/top_screen/Control3/Label")
var occupation_timer: float = 0.0
@onready var visual_indicator: Sprite2D = get_parent() as Sprite2D

signal fully_occupied
signal occupation_started(total_time: float)
signal occupation_stopped()
signal occupation_progress(current_time: float, total_time: float)

var _emitted := false
var _was_occupied := false

func _ready() -> void:
	add_to_group("victory_zones")

func _physics_process(delta: float) -> void:
	if not is_instance_valid(visual_indicator):
		return

	var has_units := false
	for body in get_overlapping_bodies():
		if body.is_in_group("units"):
			has_units = true
			break

	# Start/stop sygnały
	if has_units and not _was_occupied:
		_was_occupied = true
		emit_signal("occupation_started", time_to_win)
	elif not has_units and _was_occupied:
		_was_occupied = false
		emit_signal("occupation_stopped")

	# Licznik
	if has_units:
		occupation_timer = min(time_to_win, occupation_timer + delta)
		emit_signal("occupation_progress", occupation_timer, time_to_win)
		if label:
			var s := ceili(time_to_win - occupation_timer)
			label.visible = true
			label.text = "Czas do wygranej %02d:%02d" % [int(s / 60), s % 60]
	else:
		occupation_timer = 0.0
		if label:
			label.visible = false

	var progress: float = clampf(occupation_timer / time_to_win, 0.0, 1.0)
	visual_indicator.modulate = Color.WHITE.lerp(Color.LIME_GREEN, progress)

	if not _emitted and occupation_timer >= time_to_win:
		_emitted = true
		emit_signal("fully_occupied")
