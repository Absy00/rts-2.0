extends Node

# UpgradesManager – singleton (Autoload) zarządzający mutacjami/ulepszeniami.
# Modyfikuje:
# - attack_damage   (Wzrost mięśni)
# - HPMax i HP      (Znieczulenie; zachowuje procent aktualnego HP)
# - speed           (jeśli jednostka ma zmienną var speed – w przeciwnym razie użyj mnożnika w ruchu)
# - production_speed_multiplier (ekspozycja dla systemu produkcji)
#
# Anty-spam:
# - globalny cooldown po zakupie
# - heat rośnie po każdym zakupie i sam opada; po osiągnięciu 1.0 wyzwala KARĘ (zamiast lockoutu) [CHANGED]

signal upgrade_purchased(id: StringName, new_level: int)
signal damage_multiplier_changed(value: float)
signal hp_multiplier_changed(value: float)
signal speed_multiplier_changed(value: float)
signal production_speed_multiplier_changed(value: float)
signal recruitment_speed_multiplier_changed(value: float)

# UI/anty-spam
signal heat_changed(value: float) # 0..1
signal locked_changed(locked: bool, remaining: float) # [LEFT FOR COMPAT] zawsze false po starcie
signal cooldown_changed(remaining: float) # pozostały globalny cooldown
signal purchase_denied(id: StringName, reason: String) # "cooldown" | "max_level" | "unknown" | "no_gold"

# [ADDED] Kary (overheat)
signal penalty_applied(id: StringName, name: String, description: String, duration: float)

const UPGRADE_IDS := {
	"muscle_growth": "muscle_growth", # Wzrost mięśni – dmg
	"blood_rush": "blood_rush",       # Dziki pęd – speed
	"anesthesia": "anesthesia",       # Znieczulenie – HP
	"overgrowth": "overgrowth",       # Rozrost – produkcja
}
const PENALTY_ICON_PATHS := {
	PENALTY_IDS.boiling_blood: "res://Resources/Sprites/Icons/penalty_blood.png",
	PENALTY_IDS.peeling_skin: "res://Resources/Sprites/Icons/penalty_skin.png",
	PENALTY_IDS.costly_mutation: "res://Resources/Sprites/Icons/penalty_gold.png",
	PENALTY_IDS.muscle_atrophy: "res://Resources/Sprites/Icons/penalty_atrophy.png",
}
# Przyjazne nazwy do komunikatów UI
const UPGRADE_NAMES := {
	UPGRADE_IDS.muscle_growth: "Wzrost mięśni",
	UPGRADE_IDS.blood_rush: "Dziki pęd",
	UPGRADE_IDS.anesthesia: "Znieczulenie",
	UPGRADE_IDS.overgrowth: "Rozrost",
}

# Przyrosty na poziom
const DAMAGE_PER_LEVEL := 0.20
const HP_PER_LEVEL := 0.20
const SPEED_PER_LEVEL := 0.15
const PRODUCTION_PER_LEVEL := 5

# Limity poziomów (dostosuj pod balans)
const MAX_LEVELS := {
	UPGRADE_IDS.muscle_growth: 100,
	UPGRADE_IDS.blood_rush: 100,
	UPGRADE_IDS.anesthesia: 100,
	UPGRADE_IDS.overgrowth: 100,
}

# Anty‑spam (bez lockoutu) [CHANGED]
const GLOBAL_COOLDOWN_TIME := 0.75
const HEAT_GAIN_PER_PURCHASE := 0.20
const HEAT_DECAY_PER_SECOND := 0.08

# [ADDED] Definicje kar (overheat penalties)
const PENALTY_IDS := {
	"boiling_blood": "boiling_blood",     # Gotująca się krew
	"peeling_skin": "peeling_skin",       # Skóra schodząca płatami
	"costly_mutation": "costly_mutation", # Kosztowna mutacja
	"muscle_atrophy": "muscle_atrophy",   # Atrofia mięśni
}

const PENALTY_NAMES := {
	PENALTY_IDS.boiling_blood: "Gotująca się krew",
	PENALTY_IDS.peeling_skin: "Skóra schodząca płatami",
	PENALTY_IDS.costly_mutation: "Kosztowna mutacja",
	PENALTY_IDS.muscle_atrophy: "Atrofia mięśni",
}

const PENALTY_DESCRIPTIONS := {
	PENALTY_IDS.boiling_blood: "Jednostki tracą 5 HP/s przez 10 s.",
	PENALTY_IDS.peeling_skin: "Jednostki odnoszą 20% więcej obrażeń przez 10 s.",
	PENALTY_IDS.costly_mutation: "Następna mutacja kosztuje +100 złota.",
	PENALTY_IDS.muscle_atrophy: "Jednostki zadają 20% mniej obrażeń przez 10 s.",
}

# [ADDED] Parametry kar
const BOILING_BLOOD_DPS := 5.0
const BOILING_BLOOD_DURATION := 10.0
const PEELING_SKIN_DURATION := 10.0
const PEELING_SKIN_INCOMING_MULT := 1.20
const MUSCLE_ATROPHY_DURATION := 10.0
const MUSCLE_ATROPHY_DEALT_MULT := 0.80
const COSTLY_MUTATION_EXTRA := 100

# Publiczne mnożniki (inne systemy mogą z nich korzystać bezpośrednio)
var damage_multiplier: float = 1.0
var hp_multiplier: float = 1.0
var speed_multiplier: float = 1.0
var recruitment_speed_multiplier: float = 1.0
var production_speed_multiplier: float = 1.0

# [ADDED] Mnożniki kar
var damage_taken_multiplier: float = 1.0 # wpływa na take_damage w jednostkach
var penalty_damage_dealt_multiplier: float = 1.0 # wpływa na attack_damage poprzez _apply_to_node

# Stany wewnętrzne
var _levels: Dictionary = {
	UPGRADE_IDS.muscle_growth: 0,
	UPGRADE_IDS.blood_rush: 0,
	UPGRADE_IDS.anesthesia: 0,
	UPGRADE_IDS.overgrowth: 0,
}

var _apply_version: int = 0 # inkrementowane po zmianie mnożników
var _cooldown_timer: float = 0.0
var heat: float = 0.0 # zakres 0..1

# [ADDED] Stany kar/overheatu
var _active_penalties: Dictionary = {} # id -> remaining_time (timed) lub true dla stanów nietrwałych
var _boil_tick_accum: float = 0.0
var _overheat_armed: bool = true # wyzwalaj karę tylko przy przejściu z <1.0 do >=1.0
var _next_purchase_extra_cost: int = 0

func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)
	_reapply_to_all_units()
	set_process(true)
	# Wyemituj początkowe wartości dla UI
	emit_signal("heat_changed", heat)
	emit_signal("cooldown_changed", _cooldown_timer)
	emit_signal("locked_changed", false, 0.0) # [CHANGED] lockout nieużywany, zawsze false

func _process(delta: float) -> void:
	# [CHANGED] Brak lockoutu; przetwarzanie opadania heat
	if heat > 0.0:
		var prev := heat
		heat = max(0.0, heat - HEAT_DECAY_PER_SECOND * delta)
		if abs(prev - heat) > 0.0005:
			emit_signal("heat_changed", heat)
	# Uzbrój wyzwalacz po zejściu spodu 1.0
	if heat < 1.0 and not _overheat_armed:
		_overheat_armed = true

	# Odliczanie cooldownu
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
		if _cooldown_timer < 0.0:
			_cooldown_timer = 0.0
	emit_signal("cooldown_changed", _cooldown_timer)

	# [ADDED] Obsługa kar czasowych
	_process_penalties(delta)

# --- Koszty ---
const UPGRADE_BASE_COST := {
	UPGRADE_IDS.muscle_growth: 100,
	UPGRADE_IDS.blood_rush: 100,
	UPGRADE_IDS.anesthesia: 100,
	UPGRADE_IDS.overgrowth: 0,
}
const UPGRADE_COST_GROWTH := 1.6

func get_purchase_cost(id: StringName) -> int:
	var key := String(id)
	var lvl := int(_levels.get(key, 0))
	var base := int(UPGRADE_BASE_COST.get(key, 0))
	var cost := int(round(base * pow(UPGRADE_COST_GROWTH, lvl)))
	# [ADDED] Extra koszt z kary "Kosztowna mutacja"
	cost += _next_purchase_extra_cost
	return max(cost, 0)

# --- API ---

# Próba zakupu (zwraca true gdy się udało).
func purchase(id: StringName) -> bool:
	var check := can_purchase(id)
	if not bool(check.get("ok", false)):
		if String(check.get("reason", "")) == "no_gold":
			var nm := _get_upgrade_name(id)
			var cost := get_purchase_cost(id)
			var world := get_tree().get_root().get_node("Main/World")
			if world and world.has_method("new_notification"):
				world.new_notification("Za mało biomasy na: %s (koszt: %d)" % [nm, cost])
		emit_signal("purchase_denied", id, String(check.get("reason", "")))
		return false

	# Zapłać koszt
	var cost := get_purchase_cost(id)
	if cost > 0 and not ResourceManager.spend_gold(cost):
		var nm := _get_upgrade_name(id)
		var world := get_tree().get_root().get_node("Main/World")
		if world and world.has_method("new_notification"):
			world.new_notification("Za mało biomasy na: %s (koszt: %d)" % [nm, cost])
		emit_signal("purchase_denied", id, "no_gold")
		return false

	_levels[String(id)] += 1

	match id:
		UPGRADE_IDS.muscle_growth:
			damage_multiplier *= (1.0 + DAMAGE_PER_LEVEL)
			emit_signal("damage_multiplier_changed", damage_multiplier)
		UPGRADE_IDS.anesthesia:
			hp_multiplier *= (1.0 + HP_PER_LEVEL)
			emit_signal("hp_multiplier_changed", hp_multiplier)
		UPGRADE_IDS.blood_rush:
			speed_multiplier *= (1.0 + SPEED_PER_LEVEL)
			emit_signal("speed_multiplier_changed", speed_multiplier)
		UPGRADE_IDS.overgrowth:
			# [NOTE] Podłącz to do Twojego systemu produkcji/rekrutacji według potrzeb
			production_speed_multiplier *= (1.0 + PRODUCTION_PER_LEVEL)
			emit_signal("production_speed_multiplier_changed", production_speed_multiplier)
		_:
			pass

	emit_signal("upgrade_purchased", id, _levels[String(id)])

	# Przelicz jednostki (ważne dla ewentualnego debuffu obrażeń) [CHANGED]
	_apply_version += 1
	_reapply_to_all_units()

	# Anty‑spam: cooldown + heat + ew. kara [CHANGED]
	_cooldown_timer = GLOBAL_COOLDOWN_TIME
	emit_signal("cooldown_changed", _cooldown_timer)

	var prev_heat := heat
	heat = clamp(heat + HEAT_GAIN_PER_PURCHASE, 0.0, 1.0)
	if abs(prev_heat - heat) > 0.0005:
		emit_signal("heat_changed", heat)

	# [ADDED] Wyzwalanie kary tylko przy przejściu przez próg 1.0
	if _overheat_armed and prev_heat < 1.0 and heat >= 1.0:
		_overheat_armed = false
		_trigger_random_penalty()

	# [ADDED] Skonsumuj jednorazowy extra koszt po udanym zakupie
	if _next_purchase_extra_cost > 0:
		_next_purchase_extra_cost = 0

	return true

func can_purchase(id: StringName) -> Dictionary:
	# [CHANGED] usunięto blokadę lockout
	if _cooldown_timer > 0.0:
		return {"ok": false, "reason": "cooldown"}
	if not _levels.has(String(id)):
		return {"ok": false, "reason": "unknown"}
	if _levels[String(id)] >= MAX_LEVELS.get(String(id), 0):
		return {"ok": false, "reason": "max_level"}
	var cost := get_purchase_cost(id)
	if cost > 0 and not ResourceManager.can_afford(cost):
		return {"ok": false, "reason": "no_gold", "cost": cost}
	return {"ok": true, "reason": ""}

func get_level(id: StringName) -> int:
	return int(_levels.get(String(id), 0))

func get_max_level(id: StringName) -> int:
	return int(MAX_LEVELS.get(String(id), 0))

func is_locked() -> bool:
	# [CHANGED] Lockout usunięty – zawsze false
	return false

func get_lockout_remaining() -> float:
	# [CHANGED] zachowane dla kompatybilności z UI
	return 0.0

func get_cooldown_remaining() -> float:
	return max(_cooldown_timer, 0.0)

func get_heat() -> float:
	return heat

# --- Wewnętrzne nakładanie na jednostki ---

func _on_node_added(node: Node) -> void:
	if node.is_in_group("units"):
		_apply_to_node(node)

func _reapply_to_all_units() -> void:
	var nodes := get_tree().get_nodes_in_group("units")
	for n in nodes:
		_apply_to_node(n)

func _apply_to_node(n: Node) -> void:
	if n == null or not is_instance_valid(n):
		return
	if not n.has_method("get"):
		return
	if n.get_meta("upgrades_apply_version", -1) == _apply_version:
		return

	# Zachowaj wartości bazowe tylko raz
	if not n.has_meta("base_HPMax") and n.get("HPMax") != null:
		n.set_meta("base_HPMax", int(n.get("HPMax")))
	if not n.has_meta("base_HP") and n.get("HP") != null:
		n.set_meta("base_HP", int(n.get("HP")))
	if not n.has_meta("base_attack_damage") and n.get("attack_damage") != null:
		n.set_meta("base_attack_damage", int(n.get("attack_damage")))

	# HP z zachowaniem proporcji
	if n.get("HPMax") != null and n.has_meta("base_HPMax"):
		var base_max: int = int(n.get_meta("base_HPMax"))
		var new_max: int = int(round(base_max * hp_multiplier))
		if new_max < 1:
			new_max = 1
		var cur_hp: int = int(n.get("HP")) if n.get("HP") != null else new_max
		var prev_max: int = int(n.get("HPMax"))
		var ratio: float = 1.0
		if prev_max > 0:
			ratio = float(cur_hp) / float(prev_max)
		n.set("HPMax", new_max)
		n.set("HP", clamp(int(round(new_max * ratio)), 1, new_max))

	# Damage (uwzględnia debuff "Atrofia mięśni") [CHANGED]
	if n.get("attack_damage") != null and n.has_meta("base_attack_damage"):
		var base_dmg: int = int(n.get_meta("base_attack_damage"))
		var new_dmg: int = max(1, int(round(base_dmg * damage_multiplier * penalty_damage_dealt_multiplier)))
		n.set("attack_damage", new_dmg)

	# Speed (jeśli jednostka ma var speed)
	if n.get("speed") != null and n.get_script() != null:
		if not n.has_meta("base_speed"):
			n.set_meta("base_speed", float(n.get("speed")))
		var base_speed: float = float(n.get_meta("base_speed"))
		n.set("speed", base_speed * speed_multiplier)

	n.set_meta("upgrades_apply_version", _apply_version)

# --- Kary (wewnętrzne) [ADDED] ---

func _process_penalties(delta: float) -> void:
	# Gotująca się krew – DOT 5 HP/s
	if _active_penalties.has(PENALTY_IDS.boiling_blood):
		_active_penalties[PENALTY_IDS.boiling_blood] -= delta
		_boil_tick_accum += delta
		while _boil_tick_accum >= 1.0:
			_boil_tick_accum -= 1.0
			_apply_flat_damage_to_all_units(int(BOILING_BLOOD_DPS)) # 5 HP co sekundę
		if _active_penalties[PENALTY_IDS.boiling_blood] <= 0.0:
			_active_penalties.erase(PENALTY_IDS.boiling_blood)
			_boil_tick_accum = 0.0

	# Skóra schodząca płatami – +20% otrzymywanych obrażeń
	if _active_penalties.has(PENALTY_IDS.peeling_skin):
		_active_penalties[PENALTY_IDS.peeling_skin] -= delta
		if _active_penalties[PENALTY_IDS.peeling_skin] <= 0.0:
			_active_penalties.erase(PENALTY_IDS.peeling_skin)
			damage_taken_multiplier = 1.0

	# Atrofia mięśni – -20% zadawanych obrażeń (wymaga przeliczenia jednostek po zakończeniu)
	if _active_penalties.has(PENALTY_IDS.muscle_atrophy):
		_active_penalties[PENALTY_IDS.muscle_atrophy] -= delta
		if _active_penalties[PENALTY_IDS.muscle_atrophy] <= 0.0:
			_active_penalties.erase(PENALTY_IDS.muscle_atrophy)
			if penalty_damage_dealt_multiplier != 1.0:
				penalty_damage_dealt_multiplier = 1.0
				_apply_version += 1
				_reapply_to_all_units()

func _trigger_random_penalty() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	# Preferuj kary czasowe, które nie są aktualnie aktywne; "Kosztowna mutacja" zawsze może wejść (stackuje +100)
	var candidates: Array = []
	if not _active_penalties.has(PENALTY_IDS.boiling_blood):
		candidates.append(PENALTY_IDS.boiling_blood)
	if not _active_penalties.has(PENALTY_IDS.peeling_skin):
		candidates.append(PENALTY_IDS.peeling_skin)
	if not _active_penalties.has(PENALTY_IDS.muscle_atrophy):
		candidates.append(PENALTY_IDS.muscle_atrophy)
	# Zawsze dodaj możliwość podbicia kosztu
	candidates.append(PENALTY_IDS.costly_mutation)

	var pick := StringName(candidates[rng.randi_range(0, candidates.size() - 1)])

	match pick:
		PENALTY_IDS.boiling_blood:
			_active_penalties[PENALTY_IDS.boiling_blood] = BOILING_BLOOD_DURATION
			_boil_tick_accum = 0.0
			_notify_penalty(pick, BOILING_BLOOD_DURATION)
		PENALTY_IDS.peeling_skin:
			_active_penalties[PENALTY_IDS.peeling_skin] = PEELING_SKIN_DURATION
			damage_taken_multiplier = PEELING_SKIN_INCOMING_MULT
			_notify_penalty(pick, PEELING_SKIN_DURATION)
		PENALTY_IDS.muscle_atrophy:
			_active_penalties[PENALTY_IDS.muscle_atrophy] = MUSCLE_ATROPHY_DURATION
			penalty_damage_dealt_multiplier = MUSCLE_ATROPHY_DEALT_MULT
			_apply_version += 1
			_reapply_to_all_units()
			_notify_penalty(pick, MUSCLE_ATROPHY_DURATION)
		_:
			# Kosztowna mutacja (stackuje +100)
			_next_purchase_extra_cost += COSTLY_MUTATION_EXTRA
			_notify_penalty(PENALTY_IDS.costly_mutation, 0.0)

func _notify_penalty(penalty_id: StringName, duration: float) -> void:
	var name := String(PENALTY_NAMES.get(String(penalty_id), String(penalty_id)))
	var desc := String(PENALTY_DESCRIPTIONS.get(String(penalty_id), ""))
	emit_signal("penalty_applied", penalty_id, name, desc, duration)
	var world := get_tree().get_root().get_node("Main/World")
	if world and world.has_method("new_notification"):
		var msg := "%s – %s" % [name, desc]
		var tex := _get_penalty_icon(penalty_id)
		if world.has_method("new_penalty_notification"):
			world.new_penalty_notification(msg, tex)
		elif world.has_method("new_notification"):
			world.new_notification(msg)
			
func _get_penalty_icon(penalty_id: StringName) -> Texture2D:
	var path := String(PENALTY_ICON_PATHS.get(String(penalty_id), ""))
	if path == "":
		return null
	var res := load(path)
	return res if res is Texture2D else null

func _apply_flat_damage_to_all_units(amount: int) -> void:
	var nodes := get_tree().get_nodes_in_group("units")
	for n in nodes:
		if n and is_instance_valid(n) and n.has_method("take_damage"):
			# Uwaga: to przejdzie przez globalny mnożnik obrażeń otrzymywanych (może się stackować z „Skóra…”).
			n.take_damage(amount)

# --- pomocnicze ---

func _get_upgrade_name(id: StringName) -> String:
	return String(UPGRADE_NAMES.get(String(id), String(id)))
