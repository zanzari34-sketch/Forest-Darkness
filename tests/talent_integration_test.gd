extends SceneTree
## Integration smoke test. Run only in a project with an isolated user data directory.
const Catalog := preload("res://scripts/talents/talent_catalog.gd")
const Gems := preload("res://scripts/talents/gem_rules.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	if not String(ProjectSettings.get_setting("application/config/name", "")).contains("IntegrationTest"):
		printerr("Run this test in an isolated project with IntegrationTest in its application name.")
		quit(2)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	game.profile["zombie_meta_xp"] = 10000
	game.profile["bat_meta_xp"] = 10000
	game.profile["bat_unlocked"] = true
	game.show_talent_tree("zombie")
	await process_frame
	await process_frame
	check(is_instance_valid(game.tree_screen), "tree screen created")
	check(game.tree_screen.size.x > 0 and game.tree_screen.size.y > 0, "tree screen sized")
	var graph := Catalog.build()
	var links := Catalog.adjacency(graph["edges"])
	var all: Array = graph["nodes"].keys()
	all.erase("start_z")
	all.erase("start_b")
	var paths := Catalog.paths(links, "start_z", all)
	for id in paths["socket1"]:
		if id != "start_z": game.handle_tree_node(id, MOUSE_BUTTON_LEFT)
	check(game.profile["tree_allocations"]["zombie"].has("socket1"), "socket purchased")
	var gem := Gems.roll(game.round_rng, 20, 1)
	game.profile["gem_inventory"] = [gem]
	game.refresh_tree_screen()
	game.tree_screen.choose_gem("socket1")
	check(game.tree_screen.popup_uids.has(gem["uid"]), "gem available in socket picker")
	game.tree_screen.popup.hide()
	game.set_socket_gem("socket1", String(gem["uid"]))
	check(game.profile["tree_sockets"]["zombie"].get("socket1", "") == gem["uid"], "gem socketed")
	game.save_profile()
	game.load_profile()
	check(game.profile["tree_sockets"]["zombie"].get("socket1", "") == gem["uid"], "socket survives save")
	check(game.profile["tree_allocations"]["zombie"].has("socket1"), "allocation survives save")
	game.selected_character = "zombie"
	game.enter_arena()
	await process_frame
	check(game.run_combat_modifiers.size() > 0, "tree modifiers applied")
	var hp: int = game.player_health
	game.damage_player(10)
	check(game.player_health < hp and game.zombie_regen_clock == 0.0, "damage resets regeneration")
	game.show_talent_tree("zombie")
	game.handle_tree_node("socket1", MOUSE_BUTTON_RIGHT)
	check(not game.profile["tree_sockets"]["zombie"].has("socket1"), "refund returns gem")
	check(not Gems.find_gem(game.profile["gem_inventory"], String(gem["uid"])).is_empty(), "gem retained")
	game.change_tree_hero("bat")
	game.handle_tree_node("e1", MOUSE_BUTTON_LEFT)
	check(game.profile["tree_allocations"]["bat"].has("e1") and not game.profile["tree_allocations"]["zombie"].has("e1"), "independent allocations")
	game.show_screen("menu")
	game.music_player.stop()
	game.music_player.stream = null
	game.attack_sfx_player.stop()
	game.attack_sfx_player.stream = null
	game.queue_free()
	await process_frame
	await create_timer(0.15).timeout
	print("Talent integration failures: ", failures)
	quit(1 if failures else 0)
