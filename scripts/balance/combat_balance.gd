extends RefCounted
## Shared combat arithmetic and data for item rolls and in-run upgrades.

const HEALTH_SCALE := 10
const BASE_HIT := 10
const BASE_CRIT_CHANCE := 0.05
const BASE_CRIT_MULTIPLIER := 1.5
const MAX_CRIT_CHANCE := 0.65
const MAX_DAMAGE_REDUCTION := 0.65
const MAX_COOLDOWN_REDUCTION := 0.65
const MAX_DOT_STACKS := 5
const DIFFICULTY_HP := [1.0, 1.35, 1.75, 2.25]
const DIFFICULTY_DAMAGE := [1.0, 1.15, 1.35, 1.60]

# Tags are requirements. An empty list applies to every source.
const AFFIXES := {
	"heavy_edge": {"name": "Тяжёлая грань", "stat": "damage", "type": "flat", "min": 2.0, "max": 5.0, "tier": 0, "tags": []},
	"rending": {"name": "Рассечение", "stat": "damage", "type": "increased", "min": 0.10, "max": 0.18, "tier": 0, "tags": ["melee"]},
	"flight_power": {"name": "Сила полёта", "stat": "damage", "type": "increased", "min": 0.10, "max": 0.18, "tier": 0, "tags": ["projectile"]},
	"precision": {"name": "Точный глаз", "stat": "crit_chance", "type": "flat", "min": 0.04, "max": 0.08, "tier": 0, "tags": []},
	"heartwood": {"name": "Крепкое сердце", "stat": "health", "type": "flat", "min": 10.0, "max": 20.0, "tier": 0, "tags": []},
	"plating": {"name": "Панцирь", "stat": "armor", "type": "flat", "min": 15.0, "max": 30.0, "tier": 0, "tags": []},
	"wide_impact": {"name": "Широкий удар", "stat": "damage", "type": "increased", "min": 0.15, "max": 0.25, "tier": 1, "tags": ["area"]},
	"venomous": {"name": "Ядовитая кровь", "stat": "trigger", "type": "trigger", "min": 0.25, "max": 0.40, "tier": 1, "tags": [], "trigger": "on_hit", "effect": "poison"},
	"septic": {"name": "Заражение", "stat": "damage", "type": "increased", "min": 0.20, "max": 0.35, "tier": 1, "tags": ["poison"]},
	"deep_cut": {"name": "Глубокая рана", "stat": "trigger", "type": "trigger", "min": 0.65, "max": 1.0, "tier": 1, "tags": [], "trigger": "on_crit", "effect": "bleed"},
	"blast_seed": {"name": "Семя взрыва", "stat": "trigger", "type": "trigger", "min": 0.35, "max": 0.60, "tier": 1, "tags": [], "trigger": "on_kill", "effect": "explode"},
	"critical_force": {"name": "Смертельная точность", "stat": "crit_multiplier", "type": "flat", "min": 0.20, "max": 0.40, "tier": 1, "tags": []},
	"arc": {"name": "Цепная дуга", "stat": "trigger", "type": "trigger", "min": 0.20, "max": 0.35, "tier": 1, "tags": [], "trigger": "on_hit", "effect": "chain"},
	"kindling": {"name": "Тлеющая рана", "stat": "trigger", "type": "trigger", "min": 0.70, "max": 1.0, "tier": 1, "tags": [], "trigger": "on_crit", "effect": "burn"},
	"execution": {"name": "Приговор", "stat": "damage", "type": "more", "min": 0.08, "max": 0.14, "tier": 2, "tags": ["melee"]},
	"focused": {"name": "Сосредоточение", "stat": "damage", "type": "more", "min": 0.08, "max": 0.14, "tier": 2, "tags": ["projectile"]},
	"virulence": {"name": "Вирулентность", "stat": "damage", "type": "more", "min": 0.12, "max": 0.20, "tier": 2, "tags": ["poison"]},
	"volatile": {"name": "Нестабильность", "stat": "damage", "type": "more", "min": 0.10, "max": 0.18, "tier": 2, "tags": ["area"]},
	"renewal": {"name": "Возрождение", "stat": "life_on_kill", "type": "flat", "min": 2.0, "max": 4.0, "tier": 2, "tags": []},
	"quickening": {"name": "Быстрая кровь", "stat": "cooldown", "type": "increased", "min": 0.10, "max": 0.18, "tier": 2, "tags": []}
}

static func source_tags(source: String) -> Array:
	match source:
		"melee": return ["melee", "physical", "direct"]
		"projectile": return ["projectile", "physical", "direct"]
		"area": return ["area", "physical"]
		"poison": return ["poison", "damage_over_time"]
		"bleed": return ["physical", "bleed", "damage_over_time"]
		"burn": return ["fire", "damage_over_time"]
		"explosion": return ["area", "fire"]
		"chain": return ["projectile", "lightning"]
		_: return []

static func matches_tags(modifier: Dictionary, tags: Array) -> bool:
	for tag in modifier.get("tags", []):
		if not tags.has(tag): return false
	return true

static func stat_value(base: float, stat: String, modifiers: Array, tags: Array = []) -> float:
	var flat := 0.0
	var increased := 0.0
	var more := 1.0
	for modifier in modifiers:
		if String(modifier.get("stat", "")) != stat or not matches_tags(modifier, tags): continue
		var value := float(modifier.get("value", 0.0))
		match String(modifier.get("type", "")):
			"flat": flat += value
			"increased": increased += value
			"more": more *= maxf(0.0, 1.0 + value)
	return maxf(0.0, (base + flat) * (1.0 + increased) * more)

static func armor_reduction(armor: float) -> float:
	return minf(MAX_DAMAGE_REDUCTION, maxf(0.0, armor) / (maxf(0.0, armor) + 100.0))

static func wave_hp(wave: int, difficulty: int) -> float:
	return pow(1.10, maxi(0, wave - 1)) * float(DIFFICULTY_HP[clampi(difficulty, 0, 3)])

static func wave_damage(wave: int, difficulty: int) -> float:
	return pow(1.05, maxi(0, wave - 1)) * float(DIFFICULTY_DAMAGE[clampi(difficulty, 0, 3)])

static func modifier_from_affix(id: String, value: float) -> Dictionary:
	var data: Dictionary = AFFIXES.get(id, {})
	if data.is_empty(): return {}
	var result := data.duplicate()
	result["value"] = value
	result["id"] = id
	return result

static func describe(data: Dictionary, value: float) -> String:
	var kind := String(data.get("type", ""))
	var stat := String(data.get("stat", ""))
	var amount := "%d" % roundi(value) if kind == "flat" and stat in ["damage", "health", "armor", "life_on_kill", "extra_projectiles"] else "%d%%" % roundi(value * 100.0)
	if kind == "trigger":
		var effects := {"poison": "отравление при попадании", "bleed": "кровотечение при крите", "explode": "взрыв при убийстве", "chain": "цепной разряд при попадании", "burn": "горение при крите"}
		var details := {"poison": "3 урона/с", "bleed": "4 урона/с", "burn": "4 урона/с", "explode": "8 урона в радиусе 2,8", "chain": "6 урона по 2 целям"}
		var effect := String(data.get("effect", ""))
		var duration := " · 3 с, до 5 стаков" if effect in ["poison", "bleed", "burn"] else ""
		return "%s шанс вызвать %s · %s%s." % [amount, String(effects.get(effect, "")), String(details.get(effect, "")), duration]
	var stats := {"damage": "урон", "crit_chance": "шанс крита", "crit_multiplier": "множитель крита", "health": "здоровье", "armor": "броню", "life_on_kill": "лечение за убийство", "cooldown": "скорость восстановления рывка", "attack_speed": "скорость атаки", "move_speed": "скорость движения", "claw_reach": "размах когтей", "extra_projectiles": "дополнительные снаряды"}
	var kind_name := {"flat": "+", "increased": "Увеличение", "more": "Отдельный множитель"}
	var tag_text := ""
	var tags := {"melee": "ближний бой", "projectile": "снаряды", "area": "область", "poison": "яд"}
	for tag in data.get("tags", []):
		tag_text += " · " + String(tags.get(tag, tag))
	return "%s %s · %s%s" % [String(kind_name.get(kind, "")), amount, String(stats.get(stat, stat)), tag_text]
