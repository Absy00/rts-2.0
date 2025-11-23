extends HBoxContainer

const ICON_SIZE := Vector2(48, 48)

var building: Node = null

func set_building(b: Node) -> void:
	# Odczep stare sygnały
	if is_instance_valid(building):
		if building.is_connected("queue_changed", Callable(self, "_on_queue_changed")):
			building.disconnect("queue_changed", Callable(self, "_on_queue_changed"))
	building = b
	if is_instance_valid(building):
		building.connect("queue_changed", Callable(self, "_on_queue_changed"))
		set_process(true)
		# Inicjalny stan
		if building.has_method("get_queue"):
			_on_queue_changed(building.call("get_queue"))
	else:
		set_process(false)
		_clear()

func _process(_delta: float) -> void:
	if not is_instance_valid(building):
		return
	if not building.has_method("is_recruiting") or not building.has_method("get_recruit_progress"):
		return
	if not building.call("is_recruiting"):
		return
	if get_child_count() == 0:
		return
	# Aktualizuj pasek postępu dla pierwszej pozycji
	var prog: float = building.call("get_recruit_progress")
	var first := get_child(0)
	if first is VBoxContainer and first.has_node("Progress"):
		var bar := first.get_node("Progress") as ProgressBar
		if bar:
			bar.value = int(round(prog * 100.0))

func _on_queue_changed(queue: Array) -> void:
	_rebuild(queue)

func _clear() -> void:
	while get_child_count() > 0:
		var c := get_child(0)
		remove_child(c)
		c.queue_free()

func _rebuild(queue: Array) -> void:
	_clear()
	for i in queue.size():
		var item: Dictionary = queue[i]
		var box := VBoxContainer.new()
		box.name = "QueueItem_%d" % i
		box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		# Ikona
		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.set_expand_mode(icon.EXPAND_IGNORE_SIZE)
		icon.custom_minimum_size = ICON_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var tex_path := String(item.get("icon", ""))
		if tex_path != "":
			var tex: Texture2D = load(tex_path)
			icon.texture = tex
		box.add_child(icon)
		# Etykieta
		var lbl := Label.new()
		lbl.name = "Label"
		lbl.text = String(item.get("kind", "?"))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(lbl)
		# Pasek postępu dla pierwszego elementu
		if i == 0:
			var bar := ProgressBar.new()
			bar.name = "Progress"
			bar.min_value = 0
			bar.max_value = 100
			bar.value = 0
			bar.custom_minimum_size = Vector2(ICON_SIZE.x, 6)
			box.add_child(bar)
		add_child(box)
