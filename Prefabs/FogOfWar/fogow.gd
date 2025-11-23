extends Node2D

@export var world_rect: Rect2 = Rect2(Vector2(-3000, -3000), Vector2(6000, 6000))
@export var texture_size: Vector2i = Vector2i(512, 512)
@export var explored_alpha: float = 0.6
@export var update_interval: float = 0.12
@export var default_reveal_radius: float = 280.0
@export var feather: float = 0.15

var _img: Image
var _tex: ImageTexture
var _accum: float = 0.0
var overlay: Panel = null
var overlay_ui: Panel = null

func _ready() -> void:
	overlay_ui = get_tree().get_root().get_node("Main/Panel2")

	_img = Image.create(texture_size.x, texture_size.y, false, Image.FORMAT_L8)
	_img.fill(Color8(255, 255, 255))
	_tex = ImageTexture.create_from_image(_img)

	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load("res://Resources/Shaders/FOG.gdshader")
	mat.set_shader_parameter("mask_tex", _tex)

	overlay_ui.material = mat
	# Ustawiamy pozycję i rozmiar zamiast skalowania Sprite2D
	overlay_ui.position = world_rect.position
	overlay_ui.size = world_rect.size

	set_process(true)

func _process(delta: float) -> void:
	_accum += delta
	if _accum < update_interval:
		return
	_accum = 0.0
	_update_mask()

func _update_mask() -> void:
	for y in range(texture_size.y):
		for x in range(texture_size.x):
			var v: float = _img.get_pixel(x, y).r
			if v < explored_alpha:
				var c: Color = Color(explored_alpha, explored_alpha, explored_alpha)
				_img.set_pixel(x, y, c)

	var revealers: Array = []
	revealers += get_tree().get_nodes_in_group("units")
	revealers += get_tree().get_nodes_in_group("buildings")

	for n in revealers:
		if not is_instance_valid(n):
			continue
		var n2: Node2D = n as Node2D
		if n2 == null:
			continue
		var r: float = default_reveal_radius
		var got: Variant = n.get("reveal_radius")
		if typeof(got) == TYPE_INT or typeof(got) == TYPE_FLOAT:
			r = float(got)
		_paint_circle(n2.global_position, r)

	_tex.update(_img)
	(overlay_ui.material as ShaderMaterial).set_shader_parameter("mask_tex", _tex)

func _paint_circle(world_pos: Vector2, radius_world: float) -> void:
	var uv: Vector2 = _world_to_uv(world_pos)
	var cx: int = int(round(uv.x * float(texture_size.x - 1)))
	var cy: int = int(round(uv.y * float(texture_size.y - 1)))
	var px_per_unit_x: float = float(texture_size.x) / world_rect.size.x
	var px_per_unit_y: float = float(texture_size.y) / world_rect.size.y
	var pr: int = int(ceil(radius_world * 0.5 * (px_per_unit_x + px_per_unit_y)))

	var x0: int = clampi(cx - pr, 0, texture_size.x - 1)
	var x1: int = clampi(cx + pr, 0, texture_size.x - 1)
	var y0: int = clampi(cy - pr, 0, texture_size.y - 1)
	var y1: int = clampi(cy + pr, 0, texture_size.y - 1)

	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var dx: float = float(x - cx) / float(pr)
			var dy: float = float(y - cy) / float(pr)
			var d: float = sqrt(dx * dx + dy * dy)
			if d <= 1.0:
				var t: float = _smoothstep(1.0 - feather, 1.0, d)
				var new_v: float = t
				var cur: float = _img.get_pixel(x, y).r
				if new_v < cur:
					var c: Color = Color(new_v, new_v, new_v)
					_img.set_pixel(x, y, c)

func _world_to_uv(p: Vector2) -> Vector2:
	var rel: Vector2 = (p - world_rect.position)
	var uv: Vector2 = Vector2(rel.x / world_rect.size.x, rel.y / world_rect.size.y)
	return uv.clamp(Vector2.ZERO, Vector2.ONE)

func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var denom: float = max(edge1 - edge0, 0.000001)
	var t: float = clamp((x - edge0) / denom, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func get_alpha_at_world(world_pos: Vector2) -> float:
	if _img == null:
		return 1.0
	var uv := _world_to_uv(world_pos)
	var x := int(round(uv.x * float(texture_size.x - 1)))
	var y := int(round(uv.y * float(texture_size.y - 1)))
	x = clampi(x, 0, texture_size.x - 1)
	y = clampi(y, 0, texture_size.y - 1)
	# Obraz jest FORMAT_L8 – kanał R to nasz "alpha".
	return _img.get_pixel(x, y).r

func print_alpha_at_world(world_pos: Vector2) -> void:
	var a := get_alpha_at_world(world_pos)
	print("Alpha @ ", world_pos, " = ", a)
