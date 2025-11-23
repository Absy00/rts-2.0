extends Area2D

var player_units_in_area = 0
var mining_rate_per_unit = 15.0
var gold_accumulated = 0.0


func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body):
	if body.is_in_group("units"):
		player_units_in_area += 1
		if player_units_in_area == 1:
			GameSignals.mining_active = true
			print("wlazl i wydobywa")
		if body.has_method("start_mining"):
			body.start_mining()
		else:
			var anim:  AnimatedSprite2D = body.get_node_or_null("AnimatedSprite2D")
			if anim:
				anim.play("builder_build")

func _on_body_exited(body):
	if body.is_in_group("units"):
		player_units_in_area = max(0, player_units_in_area - 1)
		if body.has_method("stop_mining"):
			body.stop_mining()
		else:
			var anim: AnimatedSprite2D = body.get_node_or_null("AnimatedSprite2D")
			if anim:
				anim.play("builder_idle")
		if player_units_in_area == 0:
			GameSignals.mining_active = false
			print("wylazl i nie wydobywa")

func _physics_process(delta):
	if player_units_in_area <= 0:
		return
	gold_accumulated += mining_rate_per_unit * player_units_in_area * delta
	var whole = int(floor(gold_accumulated))
	if whole > 0:
		ResourceManager.add_gold(whole)
		gold_accumulated -= float(whole)
