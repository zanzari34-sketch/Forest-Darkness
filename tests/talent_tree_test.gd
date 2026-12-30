extends SceneTree
## Run with Godot --headless --path . --script res://tests/talent_tree_test.gd
const Catalog := preload("res://scripts/talents/talent_catalog.gd")
const Profile := preload("res://scripts/talents/tree_profile.gd")
const Gems := preload("res://scripts/talents/gem_rules.gd")
const Balance := preload("res://scripts/balance/combat_balance.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func _initialize() -> void:
	var graph := Catalog.build()
	var nodes: Dictionary = graph["nodes"]
	var links := Catalog.adjacency(graph["edges"])
	var counts := {}
	for id in nodes:
		var kind := String(nodes[id]["type"])
		counts[kind] = int(counts.get(kind, 0)) + 1
	check(nodes.size() == 60, "60 nodes")
	check(counts == {"start":2,"small":40,"notable":8,"keystone":4,"socket":6}, "node types")
	for hero in ["zombie","bat"]:
		var start: String = Catalog.STARTS[hero]
		var all: Array = nodes.keys()
		all.erase("start_z")
		all.erase("start_b")
		var paths := Catalog.paths(links, start, all)
		check(paths.size() == 59, hero + " can reach whole tree")
		check(Catalog.can_buy(links, start, [], String(links[start][0]), nodes), "buy adjacent")
		check(not Catalog.can_buy(links, start, [], "k1", nodes), "cannot skip")
		check(not Catalog.can_buy(links, start, [], "start_b" if hero == "zombie" else "start_z", nodes), "cannot buy another start")
		var foreign := "d1" if hero == "bat" else "h1"
		check(not Catalog.is_allowed(nodes, start, foreign), "foreign class node blocked")
		check(Catalog.route(links, start, [], foreign, nodes).is_empty(), "no route through foreign nodes")
		var route := Catalog.route(links, start, [], "socket5", nodes)
		check(route.size() > 2 and route[0] == start and route[-1] == "socket5", "hover route")
		for id in nodes:
			if Catalog.is_allowed(nodes, start, id):
				check(not Catalog.route(links, start, [], id, nodes).is_empty(), hero + " can reach " + String(id))
		var branch: Array = ["a1","a2","a3"] if hero == "zombie" else ["e1","e2","e3"]
		check(not Catalog.can_refund(links, start, branch, branch[0]), "cannot cut branch")
		check(Catalog.can_refund(links, start, branch, branch[2]), "can refund leaf")
	var migrated := Profile.migrate({"zombie_talents":["rotting_stamina","iron_hide","iron_hide"],"bat_talents":["echo_followup","keen_hunt"]})
	check(migrated["refund"]["zombie"] == 160 and migrated["refund"]["bat"] == 190, "legacy refund once")
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var inventory: Array = []
	for i in range(100):
		var gem := Gems.roll(rng, 20, 2)
		check(not gem["mods"].is_empty(), "gem has modifiers")
		check(Gems.find_gem(inventory, String(gem["uid"])).is_empty(), "unique gem")
		inventory.append(gem)
	var gem_uid := String(inventory[0]["uid"])
	var saved := {"tree_schema":2,"tree_allocations":{"zombie":["a1","a2","c4"],"bat":[]},"tree_sockets":{"zombie":{"socket1":gem_uid},"bat":{}},"gem_inventory":inventory}
	var restored := Profile.migrate(saved)
	check(restored["tree_allocations"]["zombie"].size() == 2, "remove disconnected")
	check(restored["refund"]["zombie"] == 5, "refund disconnected")
	check(restored["tree_sockets"]["zombie"].is_empty(), "reject unallocated socket")
	check(restored["gem_inventory"].size() == 100, "keep gems")
	var class_migration := Profile.migrate({"tree_schema":2,"tree_allocations":{"bat":["a1","a2","e1"],"zombie":[]},"tree_sockets":{},"gem_inventory":[]})
	check(class_migration["refund"]["bat"] == 10 and class_migration["tree_allocations"]["bat"] == ["e1"], "refund off-class nodes")
	var mods := [{"stat":"damage","type":"flat","value":5,"tags":[]},{"stat":"damage","type":"increased","value":0.2,"tags":["melee"]},{"stat":"damage","type":"more","value":-0.2,"tags":["direct"]}]
	check(is_equal_approx(Balance.stat_value(10,"damage",mods,["melee","direct"]),14.4), "shared modifier math")
	print("Talent tree test failures: ", failures)
	quit(1 if failures else 0)
