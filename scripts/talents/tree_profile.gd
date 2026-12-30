extends RefCounted
## Migration and validation for the persistent shared tree.
const Catalog := preload("res://scripts/talents/talent_catalog.gd")
const Gems := preload("res://scripts/talents/gem_rules.gd")

static func migrate(parsed: Dictionary) -> Dictionary:
	var graph := Catalog.build()
	var nodes: Dictionary = graph["nodes"]
	var links := Catalog.adjacency(graph["edges"])
	var result := {"tree_schema":3, "tree_allocations":{"zombie":[],"bat":[]}, "tree_sockets":{"zombie":{},"bat":{}}, "gem_inventory":Gems.sanitize_inventory(parsed.get("gem_inventory", [])), "refund":{"zombie":0,"bat":0}}
	if int(parsed.get("tree_schema", 0)) < 2:
		for hero in ["zombie","bat"]:
			var old: Variant = parsed.get(hero + "_talents", [])
			if old is Array: result["refund"][hero] = Catalog.legacy_refund(old)
		return result
	var allocations: Variant = parsed.get("tree_allocations", {})
	var sockets: Variant = parsed.get("tree_sockets", {})
	if not allocations is Dictionary: allocations = {}
	if not sockets is Dictionary: sockets = {}
	var used: Array = []
	for hero in ["zombie","bat"]:
		var raw: Variant = allocations.get(hero, [])
		if not raw is Array: raw = []
		var valid: Array = []
		var seen: Array = []
		for id in raw:
			if not id is String or not nodes.has(id) or seen.has(id): continue
			seen.append(id)
			if String(nodes[id]["type"]) == "start": continue
			if Catalog.is_allowed(nodes, Catalog.STARTS[hero], id):
				valid.append(id)
			else:
				result["refund"][hero] += int(nodes[id]["cost"])
		var reachable := Catalog.paths(links, Catalog.STARTS[hero], valid)
		for id in valid:
			if reachable.has(id):
				result["tree_allocations"][hero].append(id)
			else:
				result["refund"][hero] += int(nodes[id]["cost"])
		var raw_slots: Variant = sockets.get(hero, {})
		if not raw_slots is Dictionary: continue
		for id in raw_slots:
			var uid := String(raw_slots[id])
			if not result["tree_allocations"][hero].has(id) or String(nodes[id]["type"]) != "socket": continue
			if used.has(uid) or Gems.find_gem(result["gem_inventory"], uid).is_empty(): continue
			result["tree_sockets"][hero][id] = uid
			used.append(uid)
	return result
