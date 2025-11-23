extends Node

signal gold_changed(new_value: int)

var _gold := 2500

func get_gold():
	return _gold

func set_gold(value):
	_gold = max(0, int(value))
	emit_signal("gold_changed", _gold)

func add_gold(amount):
	if amount <= 0:
		return
	_gold += int(amount)
	emit_signal("gold_changed", _gold)

func can_afford(cost):
	return _gold >= max(0, int(cost))

func spend_gold(cost):
	cost = max(0, int(cost))
	if _gold >= cost:
		_gold -= cost
		emit_signal("gold_changed", _gold)
		return true
	return false

func reset_gold():
	_gold = 0
	emit_signal("gold_changed", _gold)
