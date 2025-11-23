extends Control

@onready var label: Label = $ResourcesLabel

func _process(_delta):
	if label:
		label.text = "Biomasa: %d" % ResourceManager.get_gold()
