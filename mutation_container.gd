extends Control

const MUTATION_NAMES: Dictionary = {
	"muscle_growth": "Wzrost mięśni",
	"anesthesia": "Anestezja",
	"blood_rush": "Wzmożone krążenie",
	"overgrowth": "Przerost"
}
@onready var btn_muscle := $MuscleGrowth_Button
@onready var btn_anest := $Anesthesia_Button
@onready var btn_rush  := $Rush_Button
@onready var btn_over  := $Overgrowth_Button
@onready var heat_bar  := $"../HeatBar"

@onready var lvl_muscle := $MuscleGrowth_Button
@onready var lvl_anest  := $Anesthesia_Button
@onready var lvl_rush   := $Rush_Button
@onready var lvl_over   := $Overgrowth_Button

func _ready() -> void:
	# Podłącz guziki
	btn_muscle.pressed.connect(func(): Upgrades.purchase("muscle_growth"))
	btn_anest.pressed.connect(func(): Upgrades.purchase("anesthesia"))
	btn_rush.pressed.connect(func(): Upgrades.purchase("blood_rush"))
	btn_over.pressed.connect(func(): Upgrades.purchase("overgrowth"))
	
	Upgrades.upgrade_purchased.connect(func(_id, _lvl): _refresh_ui())
	Upgrades.heat_changed.connect(func(v): heat_bar.value = int(round(v * 100.0)))
	Upgrades.cooldown_changed.connect(func(_r): _refresh_buttons())
	Upgrades.locked_changed.connect(func(_locked, _rem): _refresh_buttons())
	Upgrades.purchase_denied.connect(func(_id, _reason): _refresh_buttons())

	# [CHANGED] Godot 4: ProgressBar ma tooltip_text (nie hint_tooltip)
	Upgrades.penalty_applied.connect(func(_id, name, desc, duration):
		heat_bar.tooltip_text = "%s – %s%s" % [name, desc, ("" if duration <= 0.0 else " (%.0fs)" % duration)]
	)

	# Odśwież poziomy na starcie i po zakupie
	_refresh_levels()
	Upgrades.upgrade_purchased.connect(func(_id, _lvl): _refresh_levels())

func _refresh_levels() -> void:
	lvl_muscle.text = str(Upgrades.get_level("muscle_growth"))
	lvl_anest.text  = str(Upgrades.get_level("anesthesia"))
	lvl_rush.text   = str(Upgrades.get_level("blood_rush"))
	lvl_over.text   = str(Upgrades.get_level("overgrowth"))

func _refresh_ui() -> void:
	_refresh_levels()
	_refresh_buttons()
	
func _refresh_buttons() -> void:
	_set_button_state(btn_muscle, "muscle_growth")
	_set_button_state(btn_anest,  "anesthesia")
	_set_button_state(btn_rush,   "blood_rush")
	_set_button_state(btn_over,   "overgrowth")
func _set_button_state(btn: Button, id: String) -> void:
	var check: Dictionary = Upgrades.can_purchase(id)
	var reason := String(check.get("reason", ""))
	var base_name: String = MUTATION_NAMES.get(id, id)
	var cost := Upgrades.get_purchase_cost(id) if Upgrades.has_method("get_purchase_cost") else 0
	# [CHANGED] Lockout już nie występuje; pozostawione dla kompatybilności, ale nie będzie zwracane z can_purchase
	btn.disabled = reason in ["cooldown", "lockout", "max_level", "unknown"]
	match reason:
		"cooldown":
			btn.tooltip_text = "%s\nOdczekaj %.1fs" % [base_name, Upgrades.get_cooldown_remaining()]
		"lockout":
			btn.tooltip_text = "%s\nPrzegrzanie! (kary aktywne zamiast blokady)" % base_name
		"max_level":
			btn.tooltip_text = "%s\nMaksymalny poziom (%d)" % [base_name, Upgrades.get_max_level(id)]
		"no_gold":
			btn.tooltip_text = "%s\nKoszt: %d (brak biomasy)" % [base_name, cost]
		_:
			if Upgrades.get_level(id) < Upgrades.get_max_level(id):
				btn.tooltip_text = "%s\nKoszt: %d" % [base_name, cost]
			else:
				btn.tooltip_text = base_name 
