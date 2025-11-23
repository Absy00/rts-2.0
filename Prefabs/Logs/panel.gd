extends Panel

@export var timer: float

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	timer -= delta
	if timer <= 0:
		queue_free()
		
