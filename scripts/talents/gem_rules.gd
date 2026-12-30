extends RefCounted
## Inventory gems use the same modifier records as weapons and passive nodes.
const Balance := preload("res://scripts/balance/combat_balance.gd")
const NAMES := {
	"common": ["Мшистый осколок", "Дымчатый камень", "Тусклый самоцвет"],
	"rare": ["Ночная грань", "Кровавый кристалл", "Призрачный агат"],
	"legendary": ["Сердце бездны", "Корона сумрака", "Глаз затмения"]
}
const RARITY_NAMES := {"common":"Обычный", "rare":"Редкий", "legendary":"Легендарный"}

static func roll(rng: RandomNumberGenerator, wave: int, difficulty: int) -> Dictionary:
	var depth := clampf(float(wave - 1) * 0.012 + float(difficulty) * 0.025, 0.0, 0.45)
	var roll_value := rng.randf()
	var rarity := "legendary" if roll_value < 0.02 + depth * 0.20 else ("rare" if roll_value < 0.25 + depth else "common")
	var tier := ["common","rare","legendary"].find(rarity)
	var count := rng.randi_range(tier + 1, tier + 2)
	var pool: Array = []
	for id in Balance.AFFIXES:
		var data: Dictionary = Balance.AFFIXES[id]
		if int(data["tier"]) <= tier:
			pool.append(id)
	var mods: Array = []
	for i in range(mini(count, pool.size())):
		var index := rng.randi_range(0, pool.size() - 1)
		var id := String(pool[index])
		pool.remove_at(index)
		var data: Dictionary = Balance.AFFIXES[id]
		var value := snappedf(rng.randf_range(float(data["min"]), float(data["max"])), 0.01)
		mods.append(Balance.modifier_from_affix(id, value))
	if rarity == "legendary":
		mods.append({"stat":"damage","type":"more","value":0.20,"tags":["area"]})
		mods.append({"stat":"damage","type":"more","value":-0.10,"tags":["direct"]})
	var names: Array = NAMES[rarity]
	return {"uid":"g_%d_%d" % [Time.get_ticks_usec(), rng.randi()], "name":names[rng.randi_range(0,names.size()-1)], "rarity":rarity, "level":wave, "mods":mods}

static func find_gem(inventory: Array, uid: String) -> Dictionary:
	for item in inventory:
		if item is Dictionary and String(item.get("uid", "")) == uid:
			return item
	return {}

static func used_by(sockets: Dictionary, uid: String) -> bool:
	for hero in sockets:
		var slots: Dictionary = sockets[hero]
		if slots.values().has(uid): return true
	return false

static func sanitize_inventory(raw: Variant) -> Array:
	var result: Array = []
	var seen: Array = []
	if not raw is Array: return result
	for item in raw:
		if not item is Dictionary: continue
		var uid := String(item.get("uid", ""))
		if uid.is_empty() or seen.has(uid) or not item.get("mods", []) is Array: continue
		if not RARITY_NAMES.has(String(item.get("rarity", ""))): continue
		var mods: Array = []
		for mod in item["mods"]:
			if mod is Dictionary and String(mod.get("type","")) in ["flat","increased","more","trigger"] and mod.has("stat"):
				mods.append(mod)
		if mods.is_empty(): continue
		var copy: Dictionary = item.duplicate()
		copy["mods"] = mods
		result.append(copy)
		seen.append(uid)
	return result
