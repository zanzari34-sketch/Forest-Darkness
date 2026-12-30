extends SceneTree
## Run with Godot --headless --path . --script res://tests/balance_test.gd.
const Balance := preload("res://scripts/balance/combat_balance.gd")
var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", message)

func _initialize() -> void:
	var modifiers := [
		{"stat": "damage", "type": "flat", "value": 5.0, "tags": []},
		{"stat": "damage", "type": "increased", "value": 0.2, "tags": ["melee"]},
		{"stat": "damage", "type": "increased", "value": 0.1, "tags": []},
		{"stat": "damage", "type": "more", "value": 0.3, "tags": ["melee"]}
	]
	check(is_equal_approx(Balance.stat_value(10.0, "damage", modifiers, ["melee"]), 25.35), "flat × increased × more")
	check(is_equal_approx(Balance.stat_value(10.0, "damage", modifiers, ["projectile"]), 16.5), "tag filtering")
	check(absf(Balance.wave_hp(30, 0) - 15.8631) < 0.01, "wave 30 HP")
	check(absf(Balance.wave_damage(30, 0) - 4.1161) < 0.01, "wave 30 damage")
	check(Balance.armor_reduction(10000.0) <= Balance.MAX_DAMAGE_REDUCTION, "armor cap")
	check(Balance.AFFIXES.size() == 20, "affix catalog")
	for id in Balance.AFFIXES:
		var affix: Dictionary = Balance.AFFIXES[id]
		check(float(affix["min"]) <= float(affix["max"]), "range: " + String(id))
		check(int(affix["tier"]) in [0, 1, 2], "tier: " + String(id))
		check(not Balance.describe(affix, float(affix["min"])).is_empty(), "description: " + String(id))
	print("Balance test failures: ", failures)
	quit(1 if failures else 0)
