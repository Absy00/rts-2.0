extends Camera2D

# Ustawienia ruchu kamery
var move_margin: int = 10  # Margines od krawędzi ekranu (w pikselach)
var move_speed: float = 500.0  # Prędkość ruchu kamery

# Referencja do nadrzędnego węzła świata
# Upewnij się, że węzeł nadrzędny (rodzic) ma właściwości 'map_width' i 'map_height'
@onready var world = get_parent()

func _ready() -> void:
	make_current()  # Ustawia tę kamerę jako aktywną

func _process(delta: float) -> void:
	# Pobierz pozycję myszy i rozmiar widoku
	var mouse_pos = get_viewport().get_mouse_position()
	var viewport_size = get_viewport().get_visible_rect().size # Lepiej użyć get_visible_rect().size dla dokładności

	# Oblicz wektor prędkości
	var velocity = Vector2.ZERO

	# Ruch w lewo/prawo
	if mouse_pos.x < move_margin:
		velocity.x = -1
	elif mouse_pos.x > viewport_size.x - move_margin:
		velocity.x = 1

	# Ruch w górę/dół
	if mouse_pos.y < move_margin:
		velocity.y = -1
	elif mouse_pos.y > viewport_size.y - move_margin:
		velocity.y = 1

	# Zastosuj ruch, jeśli istnieje
	if velocity != Vector2.ZERO:
		velocity = velocity.normalized() * move_speed * delta
		position += velocity

		# Użyj zoomu kamery do obliczenia granic, jeśli kamera może zoomować
	var zoom_factor = zoom.x # Zakładając jednolity zoom (zoom.x == zoom.y)
	var zoomed_viewport_size = viewport_size * zoom_factor

	var min_x = 576
	var max_x = 1784
	var min_y = 328
	var max_y = 1176

	position.x = clamp(position.x, min_x, max_x)
	position.y = clamp(position.y, min_y, max_y)
