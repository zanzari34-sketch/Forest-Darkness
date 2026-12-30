extends Node3D

const Balance := preload("res://scripts/balance/combat_balance.gd")
const TalentCatalog := preload("res://scripts/talents/talent_catalog.gd")
const TreeProfile := preload("res://scripts/talents/tree_profile.gd")
const Gems := preload("res://scripts/talents/gem_rules.gd")
const TalentScreen := preload("res://scripts/talents/talent_screen.gd")
const WALK_SPEED := 4.0
const TURN_SPEED := 10.0
const SWIPE_GAP := 0.16
const SWIPE_COOLDOWN := 0.32
const AUTO_ATTACK_RANGE := 3.0
const DASH_SPEED := 14.5
const DASH_DURATION := 0.42
const DASH_COOLDOWN := 1.55
# Three procedural dash poses are available per hero. Selected poses are the
# zombie's low four-point crawl and the bat's tucked-wing dive.
const ZOMBIE_DASH_VARIANT := 0
const BAT_DASH_VARIANT := 2
# Five dog silhouettes are supported; the selected lean stray has clear ears,
# muzzle, four paws and a low chase profile at the arena camera distance.
const DOG_MODEL_VARIANT := 3
# Three fork thrusts were compared: a short jab, a broad shoulder-led lunge,
# and an overhead stab. The shoulder-led lunge is selected for clear wind-up
# and enough forward reach to visibly meet the player.
const PITCHFORK_ATTACK_VARIANT := 1
const DOG_CHASE_SPEED := 6.2
const DOG_BITE_RANGE := 1.55
const MAX_ACTIVE_ENEMIES := 64
const MAX_WAVE_ENEMIES_PER_BATCH := 2
const MAX_BLOOD_SPRAYS := 96
const EXPERIENCE_ORB_MERGE_DISTANCE := 3.5
const DIFFICULTY_IDS := ["normal", "hard", "impossible", "torment"]
const DIFFICULTY_NAMES := {"normal": "ОБЫЧНАЯ", "hard": "СЛОЖНАЯ", "impossible": "НЕВОЗМОЖНАЯ", "torment": "ИСТЯЗАНИЕ"}

const WEAPON_DATA := {
	"zombie_iron_claws": {"character": "zombie", "name": "Стальные костяшки", "rarity": "common", "effect": "+10% к скорости атак.", "attack_rate": 1.10, "reach": 0.0, "knockback": 1.0, "echo": 0.0, "projectile_radius": 0.0, "volley": 1, "special": ""},
	"zombie_bone_sickles": {"character": "zombie", "name": "Костяные серпы", "rarity": "rare", "effect": "+18% к досягаемости когтей и +18% к отталкиванию.", "attack_rate": 1.0, "reach": 0.18, "knockback": 1.18, "echo": 0.0, "projectile_radius": 0.0, "volley": 1, "special": ""},
	"zombie_grave_talons": {"character": "zombie", "name": "Когти Пожирателя", "rarity": "legendary", "effect": "+8% к скорости атаки, на 15% меньше урона когтей, всплеск по соседям каждые 4 попадания.", "attack_rate": 1.08, "reach": 0.10, "knockback": 1.12, "echo": 0.0, "projectile_radius": 0.0, "volley": 1, "special": "grave_burst"},
	"bat_dusk_membranes": {"character": "bat", "name": "Сумрачные перепонки", "rarity": "common", "effect": "+10% к скорости взмаха и +8% к размеру снаряда.", "attack_rate": 1.10, "reach": 0.0, "knockback": 1.0, "echo": 0.0, "projectile_radius": 0.08, "volley": 1, "special": ""},
	"bat_bone_swarm": {"character": "bat", "name": "Стая костяных крыльев", "rarity": "rare", "effect": "+12 процентных пунктов к шансу эхо-атаки и +10% к размеру снаряда.", "attack_rate": 1.0, "reach": 0.0, "knockback": 1.0, "echo": 0.12, "projectile_radius": 0.10, "volley": 1, "special": ""},
	"bat_blood_moon": {"character": "bat", "name": "Крылья Кровавой Луны", "rarity": "legendary", "effect": "Веер из 3 летучих мышей, на 30% меньше урона снаряда, +8% к скорости атак.", "attack_rate": 1.08, "reach": 0.0, "knockback": 1.0, "echo": 0.08, "projectile_radius": 0.05, "volley": 3, "special": "blood_moon_volley"}
}
const WEAPON_RARITY_NAMES := {"common": "ОБЫЧНОЕ", "rare": "РЕДКОЕ", "legendary": "ЛЕГЕНДАРНОЕ"}
const WEAPON_RARITY_COLORS := {"common": Color("c4c7c1"), "rare": Color("71b9ff"), "legendary": Color("f0c45e")}

# Affix tiers are rolled independently for each dropped item.
const WEAPON_AFFIXES := {
	"fleet": {"name": "Лёгкий шаг", "stat": "move", "tier": 0, "min": 0.03, "max": 0.07},
	"collector": {"name": "Притяжение", "stat": "magnet", "tier": 1, "min": 0.20, "max": 0.40},
	"echo_flight": {"name": "Долгий полёт", "stat": "flight", "tier": 1, "min": 0.12, "max": 0.25, "character": "bat"},
	"ghost_step": {"name": "Призрачный шаг", "stat": "move", "tier": 2, "min": 0.10, "max": 0.16},
	"grave_magnet": {"name": "Зов могилы", "stat": "magnet", "tier": 2, "min": 0.45, "max": 0.70},
	"fury": {"name": "Ярость", "stat": "rate", "tier": 0, "min": 0.04, "max": 0.10},
	"force": {"name": "Сила", "stat": "knockback", "tier": 0, "min": 0.06, "max": 0.16},
	"vigor": {"name": "Живучесть", "stat": "health", "tier": 0, "min": 1.0, "max": 2.0},
	"stride": {"name": "Проворство", "stat": "dash", "tier": 0, "min": 0.04, "max": 0.10},
	"long_talon": {"name": "Длинные когти", "stat": "reach", "tier": 1, "min": 0.10, "max": 0.22, "character": "zombie"},
	"wide_wing": {"name": "Широкий размах", "stat": "radius", "tier": 1, "min": 0.10, "max": 0.22, "character": "bat"},
	"repetition": {"name": "Отзвук", "stat": "echo", "tier": 1, "min": 0.05, "max": 0.12, "character": "bat"},
	"swift": {"name": "Стремительность", "stat": "rate", "tier": 1, "min": 0.12, "max": 0.22},
	"blood_pact": {"name": "Кровавый договор", "stat": "health", "tier": 2, "min": 3.0, "max": 4.0},
	"relentless": {"name": "Неудержимость", "stat": "rate", "tier": 2, "min": 0.22, "max": 0.32},
	"long_reach": {"name": "Хищный размах", "stat": "reach", "tier": 2, "min": 0.23, "max": 0.34, "character": "zombie"},
	"bat_echo": {"name": "Бесконечное эхо", "stat": "echo", "tier": 2, "min": 0.13, "max": 0.20, "character": "bat"}
}
const WEAPON_PASSIVES := {
	"siphon": {"name": "Кровопийца", "description": "Убийство восстанавливает 10 HP раз в 2 секунды.", "tier": 0},
	"momentum": {"name": "Разгон", "description": "Убийство сокращает ожидание рывка на 0,15 с.", "tier": 0},
	"fracture": {"name": "Разлом", "description": "Попадание с шансом 15% наносит ещё 5 урона.", "tier": 1},
	"harvest": {"name": "Жатва", "description": "Сферы опыта дают на 20% больше опыта.", "tier": 1},
	"grave_echo": {"name": "Гнилое эхо", "description": "Каждое четвёртое попадание вызывает всплеск по соседям.", "tier": 2, "character": "zombie"},
	"blood_flock": {"name": "Кровавая стая", "description": "Взмах выпускает веер из трёх снарядов.", "tier": 2, "character": "bat"},
	"devour": {"name": "Поглощение", "description": "Убийство восстанавливает 10 HP раз в 0,8 секунды.", "tier": 2},
	"rich_harvest": {"name": "Щедрая жатва", "description": "Сферы опыта дают на 35% больше опыта.", "tier": 2}
}
var run_combat_modifiers: Array[Dictionary] = []
var run_armor := 0.0
var run_life_on_kill := 0
var healing_window := 0.0
var healing_used := 0
var combat_numbers_active := 0
var combat_number_labels: Array[Dictionary] = []
var run_curses := 0
var pending_swarm_loot: Array = []
var checkpoint_loot_count := 0
var debug_wave := 30
var debug_build := "crit"
var debug_run := false
var inventory_selected_uid := ""
var inventory_scroll: ScrollContainer
var inventory_scroll_position := 0
var weapon_icon_cache: Dictionary = {}
var run_weapon_passive := ""
var run_move_bonus := 0.0
var run_magnet_bonus := 0.0
var run_xp_fraction := 0.0
var run_weapon_base_id := ""
var profile_save_pending := false
var profile_save_clock := 0.0
var weapon_uid_counter := 0
var run_damage_dealt := 0
var run_enemies_killed := 0
var run_xp_collected := 0
var run_elapsed := 0.0
var swarm_active := false
var swarm_elapsed := 0.0
var weapon_siphon_clock := 0.0

var player: CharacterBody3D
var camera: Camera3D
var forest_root: Node3D
var desert_root: Node3D
var environment: Environment
var shared_sphere_mesh: SphereMesh
var shared_box_mesh: BoxMesh
var shared_capsule_meshes: Dictionary = {}
var shared_material_cache: Dictionary = {}
var explosion_pulse_material: StandardMaterial3D
var sky_material: ProceduralSkyMaterial
var zombie_visual: Node3D
var bat_visual: Node3D
var bat_left_wing: Node3D
var bat_right_wing: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_claw: Area3D
var right_claw: Area3D
var ui: CanvasLayer
var panel: PanelContainer
var content: VBoxContainer
var hint: Label
var screen_art: TextureRect
var preview_frame: Panel
var preview_drag_hint: Label
var preview_container: SubViewportContainer
var preview_viewport: SubViewport
var preview_world_root: Node3D
var preview_model: Node3D
var preview_camera: Camera3D
var preview_dragging := false
var preview_rotation_basis := Basis.IDENTITY
var hud_panel: PanelContainer
var health_label: Label
var health_bar: ProgressBar
var round_label: Label
var boss_panel: PanelContainer
var boss_health_label: Label
var boss_health_bar: ProgressBar
var selected_character := "zombie"
var selected_map := "forest"
var profile := {"forest_kills": 0, "bat_achievement_ready": false, "bat_unlocked": false, "normal_completed": false, "selected_difficulty": "normal", "zombie_meta_xp": 0, "bat_meta_xp": 0, "zombie_talents": [], "bat_talents": [], "zombie_weapon_collection": [], "bat_weapon_collection": [], "zombie_equipped_weapon": "", "bat_equipped_weapon": "", "talent_schema": 2, "tree_schema": 3, "tree_allocations": {"zombie": [], "bat": []}, "tree_sockets": {"zombie": {}, "bat": {}}, "gem_inventory": []}
var selected_difficulty := "normal"
var player_health := 100
var player_max_health := 100
var character_level := 1
var experience := 0
var experience_to_next_level := 8
var pending_level_choices := 0
var level_choice_open := false
var run_upgrade_ranks: Dictionary = {}
var current_level_choices: Array[Dictionary] = []
var run_attack_rate_multiplier := 1.0
var run_dash_cooldown_multiplier := 1.0
var run_knockback_multiplier := 1.0
var run_echo_bonus := 0.0
var run_projectile_radius_bonus := 0.0
var run_projectile_life_bonus := 0.0
var run_claw_reach_bonus := 0.0
var zombie_hits_since_burst := 0
var weapon_hits_since_burst := 0
var xp_label: Label
var xp_bar: ProgressBar
var level_up_overlay: Control
var ui_root: Control
var music_player: AudioStreamPlayer
var attack_sfx_player: AudioStreamPlayer
var attack_sounds_zombie: Array[AudioStream] = []
var attack_sounds_bat: Array[AudioStream] = []
var last_zombie_sound := -1
var last_bat_sound := -1
var settings := {"volume": 0.72, "ui_scale": 1.0, "show_help": true}
var current_music_path := ""
var settings_return_screen := "menu"
var zombie_regen_clock := 0.0
var talent_tree_canvas: Control
var tree_screen
var tree_graph := TalentCatalog.build()
var tree_links := TalentCatalog.adjacency(tree_graph["edges"])
var pending_swarm_gems: Array = []
var run_extra_projectiles := 0
var regen_fraction := 0.0
var talent_tree_character := "zombie"
var developer_return_screen := "menu"
var developer_character := "zombie"
var invulnerable := false
var run_meta_xp_earned := 0
var stone_projectiles: Array[Dictionary] = []
var hostile_projectiles: Array[Dictionary] = []
var fire_tornadoes: Array[Area3D] = []
var poison_ticks_remaining := 0
var poison_tick_clock := 0.0
var current_round := 0
var round_spawned := 0
var round_kills := 0
var round_slingshot_spawned := 0
var round_dogs_spawned := 0
var round_elapsed := 0.0
var round_spawn_clock := 0.0
var round_rng := RandomNumberGenerator.new()
var boss: CharacterBody3D
var boss_health := 200
var boss_max_health := 200
var boss_title := "КОРОЛЕВСКИЙ ВЕПРЬ"
var boss_state := ""
var boss_state_timer := 0.0
var boss_contact_cooldown := 0.0
var boss_ability_index := 0
var boss_charge_direction := Vector3.ZERO
var boss_charge_hit := false
var boss_jump_start := Vector3.ZERO
var boss_jump_target := Vector3.ZERO
var boss_jump_elapsed := 0.0
var boss_legs: Array[Node3D] = []
var boss_gait_phase := 0.0
var boss_charge_line: MeshInstance3D
var boss_jump_marker: MeshInstance3D
var screen := "menu"
var attack_busy := false
var attack_index := 0
var swing_serial := 0
var attack_target: Node3D
var attack_animation_tween: Tween
var dash_timer := 0.0
var dash_elapsed := 0.0
var dash_cooldown_timer := 0.0
var dash_direction := Vector3.FORWARD
var dash_serial := 0
var bat_projectiles: Array[Dictionary] = []
var camera_yaw := 0.0
var camera_pitch := deg_to_rad(32.0)
var orbiting_camera := false
var camera_distance := 12.8
var blood_texture: Texture2D
var blood_sprays: Array[Dictionary] = []
var enemy_hit_feedback_targets: Array[WeakRef] = []
var fire_trails: Array[Area3D] = []
var red_flash_timer := 0.0
var red_flash_material: StandardMaterial3D
var achievement_popup: PanelContainer
var achievement_popup_timer := 0.0

func _ready() -> void:
	round_rng.randomize()
	load_settings()
	make_controls()
	load_profile()
	make_world()
	make_player()
	make_interface()
	show_screen("menu")

func _process(delta: float) -> void:
	update_combat_numbers(delta)
	if achievement_popup_timer <= 0.0 or not is_instance_valid(achievement_popup): return
	achievement_popup_timer -= delta
	if achievement_popup_timer <= 0.0:
		var fade := create_tween()
		fade.tween_property(achievement_popup, "modulate:a", 0.0, 0.28)
		fade.tween_callback(func(): achievement_popup.visible = false)

func show_achievement_popup(title: String, description: String) -> void:
	if not is_instance_valid(achievement_popup): return
	achievement_popup.find_child("PopupTitle", true, false).text = title
	achievement_popup.find_child("PopupDescription", true, false).text = description
	achievement_popup.visible = true
	achievement_popup.modulate.a = 0.0
	achievement_popup_timer = 5.0
	var appear := create_tween()
	appear.tween_property(achievement_popup, "modulate:a", 1.0, 0.25)

func make_controls() -> void:
	for action in ["move_left", "move_right", "move_forward", "move_back"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	var key_map := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN]
	}
	for action in key_map:
		for key_code in key_map[action]:
			var key := InputEventKey.new()
			key.physical_keycode = key_code
			InputMap.action_add_event(action, key)

func make_world() -> void:
	make_blood_effect_assets()
	var world := WorldEnvironment.new()
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_material = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("111b24")
	sky_material.sky_horizon_color = Color("283129")
	sky_material.ground_bottom_color = Color("111714")
	sky_material.ground_horizon_color = Color("283129")
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("78877b")
	environment.ambient_light_energy = 0.42
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color("303b35")
	environment.fog_density = 0.012
	world.environment = environment
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-48, -32, 0)
	moon.light_color = Color("9daec0")
	moon.light_energy = 0.52
	moon.shadow_enabled = true
	add_child(moon)
	forest_root = Node3D.new()
	forest_root.name = "Map_GothicForest"
	add_child(forest_root)
	make_ground(forest_root, Color("202b25"))
	make_forest(forest_root)
	desert_root = Node3D.new()
	desert_root.name = "Map_Desert"
	add_child(desert_root)
	make_ground(desert_root, Color("b28a52"), 56.0)
	make_desert(desert_root)
	desert_root.visible = false

func make_ground(parent: Node3D, color: Color, visual_radius := 56.0) -> void:
	var ground := StaticBody3D.new()
	ground.name = "MapGround"
	var floor_mesh := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = visual_radius
	disc.bottom_radius = visual_radius
	disc.height = 0.35
	disc.radial_segments = 96
	floor_mesh.mesh = disc
	floor_mesh.position.y = -0.18
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = color
	floor_mat.roughness = 1.0
	floor_mesh.material_override = floor_mat
	ground.add_child(floor_mesh)
	var floor_shape := CollisionShape3D.new()
	var disc_shape := CylinderShape3D.new()
	disc_shape.radius = visual_radius
	disc_shape.height = 0.45
	floor_shape.shape = disc_shape
	floor_shape.position.y = -0.20
	ground.add_child(floor_shape)
	parent.add_child(ground)

func set_map_collisions_enabled(map_root: Node3D, enabled: bool) -> void:
	if not is_instance_valid(map_root): return
	for collision_shape in map_root.find_children("*", "CollisionShape3D", true, false):
		collision_shape.set_deferred("disabled", not enabled)

func make_desert(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7341
	var sandstone := material(Color("a98150"), 0.96)
	var light_sandstone := material(Color("c09a64"), 0.96)
	var dark_stone := material(Color("54443a"), 0.98)
	var cactus_green := material(Color("526344"), 0.95)
	var dry_plant := material(Color("8e7147"), 1.0)
	var crystal := material(Color("d89039"), 0.35, true)
	# Ruined boundary pillars replace the dune wall. Ring radius matches the forest edge.
	for i in range(160):
		var angle := TAU * float(i) / 160.0 + rng.randf_range(-0.006, 0.006)
		var radius := rng.randf_range(50.0, 51.0)
		var marker := StaticBody3D.new()
		marker.name = "DesertBoundaryPillar"
		marker.position = Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		marker.rotation.y = angle + PI * 0.5
		var pillar_height := rng.randf_range(2.5, 3.8)
		var pillar_width := rng.randf_range(1.8, 2.05)
		var pillar_depth := 0.95
		var marker_shape_node := CollisionShape3D.new()
		var marker_shape := BoxShape3D.new()
		marker_shape.size = Vector3(pillar_width, pillar_height, pillar_depth)
		marker_shape_node.shape = marker_shape
		marker_shape_node.position.y = pillar_height * 0.5
		marker.add_child(marker_shape_node)
		add_box(marker, Vector3(0, pillar_height * 0.5, 0), Vector3(pillar_width, pillar_height, pillar_depth), sandstone if i % 3 else light_sandstone)
		add_box(marker, Vector3(0, pillar_height * 0.72, -0.44), Vector3(0.13, 0.52, 0.05), crystal)
		add_box(marker, Vector3(0, pillar_height * 0.72, -0.44), Vector3(0.34, 0.11, 0.05), crystal)
		parent.add_child(marker)
	# Small stones and scrub sit inside the arena; keep the starting basin clear.
	for i in range(100):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(7.0, 42.0)
		var rock := Node3D.new()
		rock.name = "DesertRock"
		rock.position = Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		rock.rotation.y = rng.randf_range(0.0, TAU)
		var rock_radius := rng.randf_range(0.16, 0.38)
		var rock_mesh := SphereMesh.new()
		rock_mesh.radius = 1.0
		rock_mesh.height = 2.0
		var rock_visual := MeshInstance3D.new()
		rock_visual.mesh = rock_mesh
		rock_visual.material_override = dark_stone if i % 4 == 0 else sandstone
		var rock_height := rock_radius * rng.randf_range(0.38, 0.52)
		rock_visual.scale = Vector3(rock_radius * 1.35, rock_height, rock_radius)
		rock_visual.position.y = rock_height + 0.01
		rock.add_child(rock_visual)
		parent.add_child(rock)
	for i in range(34):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(8.0, 40.0)
		var plant := Node3D.new()
		plant.position = Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		plant.rotation.y = rng.randf_range(0.0, TAU)
		var stem_height := rng.randf_range(0.65, 1.25)
		add_capsule(plant, Vector3(0, stem_height * 0.5, 0), 0.12, stem_height, cactus_green)
		if i % 3 == 0:
			var arm_left := add_capsule(plant, Vector3(-0.18, stem_height * 0.55, 0), 0.07, 0.43, cactus_green)
			arm_left.rotation.z = deg_to_rad(-55.0)
			var arm_right := add_capsule(plant, Vector3(0.18, stem_height * 0.68, 0), 0.07, 0.38, cactus_green)
			arm_right.rotation.z = deg_to_rad(50.0)
		else:
			for twig in range(3):
				var twig_mesh := MeshInstance3D.new()
				var twig_shape := CylinderMesh.new()
				twig_shape.top_radius = 0.015
				twig_shape.bottom_radius = 0.035
				twig_shape.height = 0.5
				twig_mesh.mesh = twig_shape
				twig_mesh.material_override = dry_plant
				twig_mesh.position = Vector3(rng.randf_range(-0.22, 0.22), 0.22, rng.randf_range(-0.22, 0.22))
				twig_mesh.rotation.z = rng.randf_range(-0.65, 0.65)
				plant.add_child(twig_mesh)
		parent.add_child(plant)

func make_forest(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60417
	var trunk_mat := material(Color("382f2a"), 1.0)
	var bark_light := material(Color("514139"), 1.0)
	var leaf_mats := [material(Color("17251f"), 1.0), material(Color("1c2a22"), 1.0), material(Color("263127"), 1.0)]
	for i in range(400):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(24.0, 47.8)
		var pos := Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		var tall := rng.randf_range(5.0, 9.0)
		var trunk_body := StaticBody3D.new()
		trunk_body.name = "TreeTrunk"
		trunk_body.position = pos
		var trunk_hitbox := CollisionShape3D.new()
		var trunk_shape := CylinderShape3D.new()
		trunk_shape.radius = 0.30
		trunk_shape.height = tall
		trunk_hitbox.shape = trunk_shape
		trunk_hitbox.position.y = tall * 0.5
		trunk_body.add_child(trunk_hitbox)
		parent.add_child(trunk_body)
		var trunk := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = rng.randf_range(0.20, 0.34)
		cylinder.bottom_radius = cylinder.top_radius * 1.55
		cylinder.height = tall
		trunk.mesh = cylinder
		trunk.material_override = trunk_mat if i % 3 else bark_light
		trunk.position = Vector3(0, tall * 0.5, 0)
		trunk_body.add_child(trunk)
		# Tall, layered canopies hide the horizon and make the woods feel unbounded.
		for layer in range(3):
			var crown := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = rng.randf_range(1.7, 2.8) * (1.0 - layer * 0.12)
			cone.height = rng.randf_range(3.0, 4.4)
			crown.mesh = cone
			crown.material_override = leaf_mats[rng.randi_range(0, leaf_mats.size() - 1)]
			crown.position = pos + Vector3(0, tall * 0.55 + layer * 1.7, 0)
			parent.add_child(crown)
		# Scattered roots break up the tree line at ground level.
		if i % 2 == 0:
			var root := MeshInstance3D.new()
			var root_mesh := BoxMesh.new()
			root_mesh.size = Vector3(0.28, 0.22, rng.randf_range(1.0, 1.7))
			root.mesh = root_mesh
			root.material_override = trunk_mat
			root.position = pos + Vector3(0, 0.12, 0)
			root.rotation.y = rng.randf_range(0, TAU)
			parent.add_child(root)
	# Low moss and stones suggest a path without marking a map edge.
	for i in range(240):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(8.0, 35.0)
		var stone := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = rng.randf_range(0.10, 0.32)
		mesh.height = mesh.radius * 0.6
		stone.mesh = mesh
		stone.material_override = material(Color("343a32"), 1.0)
		stone.position = Vector3(cos(angle) * radius, 0.02, sin(angle) * radius)
		stone.scale.y = 0.35
		parent.add_child(stone)
	# Continuous blocking tree ring conceals the round arena edge.
	for i in range(224):
		var angle := TAU * float(i) / 224.0
		var tall := 12.0 + rng.randf_range(-1.0, 1.0)
		var pos := Vector3(cos(angle) * 50.5, 0, sin(angle) * 50.5)
		var trunk_body := StaticBody3D.new()
		trunk_body.name = "ForestBoundaryTree"
		trunk_body.position = pos
		var trunk_hitbox := CollisionShape3D.new()
		var trunk_shape := CylinderShape3D.new()
		trunk_shape.radius = 0.80
		trunk_shape.height = tall
		trunk_hitbox.shape = trunk_shape
		trunk_hitbox.position.y = tall * 0.5
		trunk_body.add_child(trunk_hitbox)
		var trunk := MeshInstance3D.new()
		var bark := CylinderMesh.new()
		bark.top_radius = 0.48
		bark.bottom_radius = 0.78
		bark.height = tall
		trunk.mesh = bark
		trunk.material_override = bark_light
		trunk.position.y = tall * 0.5
		trunk_body.add_child(trunk)
		parent.add_child(trunk_body)
		for layer in range(3):
			var crown := MeshInstance3D.new()
			var canopy := CylinderMesh.new()
			canopy.top_radius = 0.0
			canopy.bottom_radius = 5.0 - layer * 0.35
			canopy.height = 5.0
			crown.mesh = canopy
			crown.material_override = leaf_mats[(i + layer) % leaf_mats.size()]
			crown.position = pos + Vector3(0, tall * 0.54 + layer * 1.5, 0)
			parent.add_child(crown)

func make_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Zombie"
	player.position = Vector3(0, 0.08, 0)
	add_child(player)
	var capsule := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.44
	shape.height = 1.75
	capsule.shape = shape
	capsule.position.y = 0.88
	player.add_child(capsule)
	zombie_visual = Node3D.new()
	zombie_visual.name = "ZombieModel"
	player.add_child(zombie_visual)
	var figure: Node3D = zombie_visual
	make_zombie_variant(figure, 4)
	var skin := material(Color("728768"), 0.92)
	var skin_shadow := material(Color("4e604b"), 0.94)
	var bone := material(Color("c6b995"), 0.76)
	var metal := material(Color("777b68"), 0.62)
	left_arm = make_arm(figure, Vector3(-0.50, 1.26, 0), skin, skin_shadow, true)
	right_arm = make_arm(figure, Vector3(0.50, 1.26, 0), skin, bone, false)
	left_claw = make_claw_area(left_arm, "LeftClaw", metal, bone)
	right_claw = make_claw_area(right_arm, "RightClaw", metal, bone)
	make_bat_visual()
	set_character_visuals()
	apply_equipped_weapon_visuals(zombie_visual, "zombie")
	apply_equipped_weapon_visuals(bat_visual, "bat")
	# Camera is a world-space follower, never a child of the rotating character.
	camera = Camera3D.new()
	camera.current = true
	add_child(camera)
	update_camera()

func make_zombie_variant(figure: Node3D, variant: int) -> void:
	# Five silhouettes are supported: hulking brute, thin ghoul, armored guard,
	# moss corpse, and the selected ragged grave-raider with the clearest face.
	var skin := material([Color("65765d"), Color("7e8d70"), Color("63725f"), Color("657d66"), Color("728768")][variant])
	var coat := material([Color("262f30"), Color("343b39"), Color("303638"), Color("2e3931"), Color("293630")][variant])
	var cloth := material(Color("515849"))
	var leather := material(Color("382e28"))
	var bone := material(Color("c6b995"))
	var eye := material(Color("dfaa4f"), 0.35, true)
	var dark := material(Color("20251f"))
	# Distinct boots and legs, with an asymmetrical torn coat hem.
	for side in [-1, 1]:
		var x: float = side * 0.19
		add_capsule(figure, Vector3(x, 0.35, 0.02), 0.14, 0.60, coat)
		add_box(figure, Vector3(x, 0.10, -0.11), Vector3(0.28, 0.18, 0.40), leather)
		add_box(figure, Vector3(x, 0.31, -0.04), Vector3(0.28, 0.07, 0.30), cloth)
	# Tapered chest and waist leave separation between torso, arms and head.
	var ribcage := CylinderMesh.new()
	ribcage.top_radius = 0.30
	ribcage.bottom_radius = 0.39
	ribcage.height = 0.78
	var torso := MeshInstance3D.new()
	torso.mesh = ribcage
	torso.material_override = coat
	torso.position = Vector3(0, 0.99, 0.02)
	figure.add_child(torso)
	add_box(figure, Vector3(-0.21, 0.53, -0.02), Vector3(0.27, 0.52, 0.30), cloth, Vector3(0, 0, -0.08))
	add_box(figure, Vector3(0.20, 0.55, -0.02), Vector3(0.27, 0.47, 0.30), coat, Vector3(0, 0, 0.08))
	add_box(figure, Vector3(0, 0.72, -0.205), Vector3(0.60, 0.10, 0.06), leather)
	add_box(figure, Vector3(0.02, 0.72, -0.245), Vector3(0.12, 0.13, 0.035), bone)
	# Neck, readable skull, projecting jaw, cheek, one bright eye and one dead socket.
	add_capsule(figure, Vector3(0, 1.43, 0.01), 0.13, 0.24, skin)
	add_ball(figure, Vector3(0, 1.68, -0.015), Vector3(0.30, 0.34, 0.28), skin)
	add_ball(figure, Vector3(-0.26, 1.65, 0.015), Vector3(0.09, 0.13, 0.10), material(Color("455440")))
	add_box(figure, Vector3(0.01, 1.48, -0.245), Vector3(0.34, 0.15, 0.15), material(Color("4c5946")), Vector3(0.10, 0, 0))
	add_box(figure, Vector3(-0.13, 1.73, -0.255), Vector3(0.13, 0.065, 0.055), material(Color("414d3e")), Vector3(0, 0, -0.12))
	add_box(figure, Vector3(0.13, 1.72, -0.252), Vector3(0.12, 0.06, 0.05), material(Color("414d3e")), Vector3(0, 0, 0.1))
	add_ball(figure, Vector3(-0.13, 1.66, -0.286), Vector3(0.067, 0.06, 0.04), eye)
	add_ball(figure, Vector3(0.13, 1.65, -0.281), Vector3(0.045, 0.043, 0.03), dark)
	add_box(figure, Vector3(-0.04, 1.51, -0.29), Vector3(0.10, 0.045, 0.04), bone, Vector3(0, 0, -0.12))
	add_box(figure, Vector3(0.09, 1.49, -0.285), Vector3(0.08, 0.04, 0.04), dark)
	# Small shoulder armor and ragged cloth define the silhouette without stacking slabs.
	add_ball(figure, Vector3(-0.46, 1.24, 0), Vector3(0.21, 0.22, 0.22), cloth)
	add_ball(figure, Vector3(0.46, 1.24, 0), Vector3(0.20, 0.22, 0.22), material(Color("455440")))
	add_box(figure, Vector3(-0.23, 0.39, -0.17), Vector3(0.18, 0.31, 0.05), cloth, Vector3(0, 0, -0.18))
	if variant == 0:
		add_ball(figure, Vector3(0, 1.47, 0.03), Vector3(0.40, 0.34, 0.36), coat)
	elif variant == 1:
		add_box(figure, Vector3(0, 0.92, -0.25), Vector3(0.50, 0.58, 0.08), leather)
	elif variant == 2:
		add_box(figure, Vector3(0, 1.05, -0.23), Vector3(0.50, 0.42, 0.06), material(Color("57594f")))
	elif variant == 3:
		add_ball(figure, Vector3(-0.35, 1.35, 0), Vector3(0.29, 0.20, 0.26), material(Color("59644a")))
	else:
		# Selected grave-raider: exposed ribs on one side, torn collar on the other.
		for rib_index in range(3):
			var rib_y := 1.00 + float(rib_index) * 0.105
			add_box(figure, Vector3(-0.16, rib_y, -0.307), Vector3(0.17, 0.035, 0.035), bone, Vector3(0, 0, -0.08))
		add_box(figure, Vector3(0.22, 1.08, -0.255), Vector3(0.10, 0.30, 0.045), cloth, Vector3(0, 0, 0.24))
		add_ball(figure, Vector3(0.36, 1.31, -0.015), Vector3(0.10, 0.09, 0.10), material(Color("63704f")))

func make_arm(parent: Node3D, offset: Vector3, arm_mat: Material, hand_mat: Material, left: bool) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = offset
	pivot.name = "LeftArmSlot" if left else "RightArmSlot"
	# Keep shoulders flared and elbows bent outward so the silhouette reads as arms.
	pivot.rotation = Vector3(0.0, 0.0, -0.44 if left else 0.44)
	parent.add_child(pivot)
	# Broad upper arm, bent forearm and palm: reads as an arm at rest, not a hanging leg.
	add_capsule(pivot, Vector3(0, -0.20, -0.015), 0.19, 0.40, arm_mat)
	add_ball(pivot, Vector3(0, -0.39, -0.07), Vector3(0.22, 0.19, 0.22), arm_mat)
	add_capsule(pivot, Vector3(0, -0.52, -0.13), 0.16, 0.32, arm_mat)
	# Palm faces outward/forward; the separate wrist cuff makes it read as a hand.
	add_box(pivot, Vector3(0, -0.72, -0.22), Vector3(0.34, 0.27, 0.20), hand_mat)
	add_box(pivot, Vector3(0, -0.57, -0.16), Vector3(0.29, 0.11, 0.20), material(Color("4c5145"), 0.8))
	return pivot

func make_bat_visual() -> void:
	# Final silhouette selected from three blockouts: (1) round familiar, (2) upright
	# imp, (3) lean flying hunter. Variant 3 reads most clearly at arena camera distance.
	bat_visual = Node3D.new()
	bat_visual.name = "BatModel"
	player.add_child(bat_visual)
	var fur := material(Color("272738"), 0.93)
	var fur_light := material(Color("4a4052"), 0.92)
	var eye_mat := material(Color("e05758"), 0.32, true)
	var ear_mat := material(Color("352936"), 0.9)
	# Narrow chest and separate head avoid the single oval/"bean on a stick" silhouette.
	add_ball(bat_visual, Vector3(0, 0.91, 0.015), Vector3(0.22, 0.43, 0.20), fur)
	add_ball(bat_visual, Vector3(0, 1.30, -0.055), Vector3(0.27, 0.24, 0.23), fur_light)
	add_ball(bat_visual, Vector3(0, 1.22, -0.26), Vector3(0.13, 0.10, 0.13), ear_mat)
	add_ball(bat_visual, Vector3(0, 0.52, 0.02), Vector3(0.14, 0.19, 0.15), fur)
	for side in [-1, 1]:
		var ear_mesh := MeshInstance3D.new()
		var ear := PrismMesh.new()
		ear.size = Vector3(0.20, 0.48, 0.10)
		ear_mesh.mesh = ear
		ear_mesh.material_override = ear_mat
		ear_mesh.position = Vector3(side * 0.17, 1.61, -0.015)
		ear_mesh.rotation.z = side * -0.18
		bat_visual.add_child(ear_mesh)
		add_ball(bat_visual, Vector3(side * 0.15, 1.33, -0.255), Vector3(0.075, 0.07, 0.045), eye_mat)
		add_capsule(bat_visual, Vector3(side * 0.11, 0.38, 0.015), 0.055, 0.22, fur_light)
	bat_left_wing = make_bat_wing(bat_visual, true, fur_light)
	bat_left_wing.name = "LeftWing"
	bat_left_wing.position = Vector3(-0.15, 1.17, 0.02)
	bat_right_wing = make_bat_wing(bat_visual, false, fur_light)
	bat_right_wing.name = "RightWing"
	bat_right_wing.position = Vector3(0.15, 1.17, 0.02)

func make_bat_wing(parent: Node3D, left_side: bool, wing_material: Material) -> Node3D:
	var pivot := Node3D.new()
	var direction := -1.0 if left_side else 1.0
	var vertices := PackedVector3Array([
		Vector3.ZERO,
		Vector3(direction * 1.42, 0.48, -0.02),
		Vector3(direction * 1.10, -0.28, 0.10),
		Vector3(direction * 0.84, 0.18, 0.04),
		Vector3(direction * 0.61, -0.34, 0.10),
		Vector3(direction * 0.41, 0.12, 0.04),
		Vector3(direction * 0.22, -0.24, 0.08),
		Vector3(0, -0.12, 0.02)
	])
	var indices := PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5, 0, 5, 6, 0, 6, 7])
	# Second offset membrane surface gives the wing visible thickness and a curved profile.
	var shell_vertices := vertices.duplicate()
	for vertex in vertices:
		shell_vertices.append(vertex + Vector3(0, 0, -0.09))
	var shell_indices := indices.duplicate()
	for i in range(0, indices.size(), 3):
		shell_indices.append(indices[i] + vertices.size())
		shell_indices.append(indices[i + 2] + vertices.size())
		shell_indices.append(indices[i + 1] + vertices.size())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = shell_vertices
	arrays[Mesh.ARRAY_INDEX] = shell_indices
	var wing_mesh := ArrayMesh.new()
	wing_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var surface := MeshInstance3D.new()
	surface.name = "WingMembrane"
	surface.mesh = wing_mesh
	var surface_material := wing_material as StandardMaterial3D
	surface_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.material_override = surface_material
	pivot.add_child(surface)
	var bone_mat := material(Color("a887a0"), 0.58)
	for tip in [Vector3(direction * 1.36, 0.40, -0.015), Vector3(direction * 1.08, -0.23, -0.015), Vector3(direction * 0.82, 0.13, -0.015), Vector3(direction * 0.59, -0.29, -0.015), Vector3(direction * 0.39, 0.08, -0.015), Vector3(direction * 0.21, -0.19, -0.015)]:
		add_bat_rib(pivot, Vector3.ZERO, tip, bone_mat)
	parent.add_child(pivot)
	return pivot

func add_bat_rib(parent: Node3D, from: Vector3, to: Vector3, rib_material: Material) -> void:
	var segment := MeshInstance3D.new()
	var rib := CapsuleMesh.new()
	var delta := to - from
	rib.radius = 0.026
	rib.height = delta.length() + 0.04
	segment.mesh = rib
	segment.material_override = rib_material
	segment.position = (from + to) * 0.5
	segment.quaternion = Quaternion(Vector3.UP, delta.normalized())
	parent.add_child(segment)

func set_character_visuals() -> void:
	if zombie_visual == null or bat_visual == null:
		return
	zombie_visual.visible = selected_character == "zombie"
	bat_visual.visible = selected_character == "bat"

func update_character_preview() -> void:
	if screen not in ["character", "inventory"]:
		return
	player.visible = false
	if is_instance_valid(preview_model):
		preview_model.queue_free()
	var source: Node3D = zombie_visual if selected_character == "zombie" else bat_visual
	preview_model = source.duplicate() as Node3D
	preview_model.position = Vector3.ZERO
	preview_model.basis = preview_rotation_basis
	apply_equipped_weapon_visuals(preview_model, selected_character)
	preview_world_root.add_child(preview_model)

func _on_preview_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		preview_dragging = event.pressed
		preview_container.mouse_default_cursor_shape = Control.CURSOR_DRAG if event.pressed else Control.CURSOR_ARROW
		preview_container.accept_event()
		return
	if event is InputEventMouseMotion and preview_dragging and is_instance_valid(preview_model):
		var motion := event as InputEventMouseMotion
		preview_model.rotate_object_local(Vector3.UP, -motion.relative.x * 0.012)
		preview_model.rotate_object_local(Vector3.RIGHT, motion.relative.y * 0.012)
		preview_rotation_basis = preview_model.basis.orthonormalized()
		preview_container.accept_event()

func apply_equipped_weapon_visuals(model_root: Node3D, character_id: String) -> void:
	if not is_instance_valid(model_root):
		return
	var weapon_id := get_equipped_weapon_id(character_id)
	if character_id == "zombie":
		for claw_name in ["LeftClaw", "RightClaw"]:
			var claw := model_root.find_child(claw_name, true, false) as Area3D
			if claw == null:
				continue
			var old_adornment := claw.get_node_or_null("WeaponAdornment")
			if old_adornment != null:
				claw.remove_child(old_adornment)
				old_adornment.queue_free()
			if weapon_id.is_empty() or not WEAPON_DATA.has(weapon_id):
				continue
			var side := -1.0 if claw_name == "LeftClaw" else 1.0
			var adornment := Node3D.new()
			adornment.name = "WeaponAdornment"
			claw.add_child(adornment)
			make_zombie_weapon_adornment(adornment, weapon_id, side)
	elif character_id == "bat":
		for wing_info in [["LeftWing", -1.0], ["RightWing", 1.0]]:
			var wing := model_root.get_node_or_null(String(wing_info[0])) as Node3D
			if wing == null:
				continue
			var old_adornment := wing.get_node_or_null("WeaponAdornment")
			if old_adornment != null:
				wing.remove_child(old_adornment)
				old_adornment.queue_free()
			if weapon_id.is_empty() or not WEAPON_DATA.has(weapon_id):
				continue
			var adornment := Node3D.new()
			adornment.name = "WeaponAdornment"
			wing.add_child(adornment)
			make_bat_weapon_adornment(adornment, weapon_id, float(wing_info[1]))

func make_zombie_weapon_adornment(parent: Node3D, weapon_id: String, side: float) -> void:
	var iron := material(Color("4b5150"), 0.48)
	var bronze := material(Color("b18a4d"), 0.40, true)
	var bone := material(Color("e2d5b1"), 0.78)
	var dark := material(Color("292323"), 0.34)
	var rune := material(Color("ad2837"), 0.28, true)
	match weapon_id:
		"zombie_iron_claws":
			add_box(parent, Vector3(0, -0.65, -0.34), Vector3(0.43, 0.16, 0.24), iron)
			for rivet_x in [-0.14, 0.14]:
				add_ball(parent, Vector3(rivet_x, -0.65, -0.47), Vector3(0.045, 0.045, 0.045), bronze)
			add_box(parent, Vector3(side * 0.15, -0.76, -0.57), Vector3(0.08, 0.08, 0.22), bronze, Vector3(0, side * 0.10, 0))
		"zombie_bone_sickles":
			add_box(parent, Vector3(0, -0.65, -0.34), Vector3(0.45, 0.19, 0.29), bone)
			for claw_index in range(3):
				var x := (float(claw_index) - 1.0) * 0.14
				add_weapon_talon(parent, Vector3(x, -0.69, -0.55), 0.52, 0.065, bone, (float(claw_index) - 1.0) * 0.16)
				add_ball(parent, Vector3(x, -0.62, -0.48), Vector3(0.045, 0.045, 0.045), material(Color("71624b"), 0.7))
		"zombie_grave_talons":
			add_box(parent, Vector3(0, -0.65, -0.34), Vector3(0.48, 0.21, 0.30), dark)
			add_box(parent, Vector3(0, -0.54, -0.44), Vector3(0.32, 0.045, 0.12), bronze)
			for claw_index in range(4):
				var x := (float(claw_index) - 1.5) * 0.12
				add_weapon_talon(parent, Vector3(x, -0.69, -0.57), 0.58, 0.052, bronze if claw_index % 2 == 0 else dark, (float(claw_index) - 1.5) * 0.12)
			add_ball(parent, Vector3(0, -0.59, -0.52), Vector3(0.075, 0.065, 0.045), rune)

func add_weapon_talon(parent: Node3D, at: Vector3, length: float, radius: float, talon_material: Material, bend: float) -> void:
	var talon := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.008
	mesh.bottom_radius = radius
	mesh.height = length
	talon.mesh = mesh
	talon.material_override = talon_material
	talon.position = at
	talon.rotation = Vector3(-PI * 0.5, 0, bend)
	parent.add_child(talon)

func make_bat_weapon_adornment(parent: Node3D, weapon_id: String, side: float) -> void:
	var bone := material(Color("b9a6c8"), 0.55)
	var silver := material(Color("d6d1de"), 0.34, true)
	var gold := material(Color("e2bd64"), 0.30, true)
	var blood := material(Color("bd344b"), 0.28, true)
	var root := Vector3(0, 0, -0.01)
	match weapon_id:
		"bat_dusk_membranes":
			add_bat_rib(parent, root, Vector3(side * 1.12, -0.25, 0.03), bone)
			add_bat_rib(parent, root, Vector3(side * 0.78, 0.12, 0.03), bone)
			add_ball(parent, Vector3(side * 0.22, -0.04, -0.015), Vector3(0.065, 0.06, 0.05), material(Color("77658d"), 0.38, true))
		"bat_bone_swarm":
			for tip in [Vector3(side * 1.28, 0.36, 0.03), Vector3(side * 1.00, -0.20, 0.03), Vector3(side * 0.69, -0.28, 0.03)]:
				add_bat_rib(parent, root, tip, bone)
			add_ball(parent, Vector3(side * 0.25, -0.02, -0.025), Vector3(0.075, 0.07, 0.05), silver)
			add_ball(parent, Vector3(side * 0.53, -0.08, -0.015), Vector3(0.045, 0.045, 0.04), gold)
		"bat_blood_moon":
			for tip in [Vector3(side * 1.34, 0.40, 0.045), Vector3(side * 1.08, -0.24, 0.045), Vector3(side * 0.80, 0.14, 0.045), Vector3(side * 0.58, -0.30, 0.045)]:
				add_bat_rib(parent, root, tip, gold)
			add_ball(parent, Vector3(side * 0.25, -0.04, -0.035), Vector3(0.09, 0.08, 0.06), blood)
			add_ball(parent, Vector3(side * 0.56, 0.02, -0.015), Vector3(0.05, 0.05, 0.04), silver)
			add_bat_rib(parent, Vector3(side * 0.40, -0.04, -0.02), Vector3(side * 1.38, -0.12, 0.04), material(Color("53233b"), 0.5, true))

func make_empty_inventory_slot(slot_size: float) -> Control:
	var slot := PanelContainer.new()
	slot.custom_minimum_size = Vector2(slot_size, slot_size)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("151b19", 0.88)
	style.border_color = Color("596759")
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	slot.add_theme_stylebox_override("panel", style)
	var mark := Label.new()
	mark.text = "·"
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_theme_font_size_override("font_size", 18)
	mark.add_theme_color_override("font_color", Color("667365"))
	slot.add_child(mark)
	return slot

func make_equipped_weapon_slot(slot_size: float) -> Control:
	var weapon_id := get_equipped_weapon_id(selected_character)
	var item: Dictionary = WEAPON_DATA[weapon_id] if not weapon_id.is_empty() and WEAPON_DATA.has(weapon_id) else {}
	var rarity := String(item.get("rarity", ""))
	var border: Color = WEAPON_RARITY_COLORS[rarity] if WEAPON_RARITY_COLORS.has(rarity) else Color("d5c293")
	var slot := PanelContainer.new()
	slot.custom_minimum_size = Vector2(slot_size, slot_size)
	slot.tooltip_text = String(item.get("effect", "Врожденное оружие героя. Предмет можно будет получить с босса."))
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1c211d", 0.96)
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 3
	style.content_margin_right = 3
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	slot.add_theme_stylebox_override("panel", style)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 1)
	slot.add_child(stack)
	var heading := Label.new()
	heading.text = "ОРУЖИЕ"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 8)
	heading.add_theme_color_override("font_color", Color("d5c293"))
	stack.add_child(heading)
	var name := Label.new()
	name.text = String(item.get("name", "Когти" if selected_character == "zombie" else "Крылья"))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.add_theme_font_size_override("font_size", 9)
	name.add_theme_color_override("font_color", border)
	stack.add_child(name)
	return slot

func build_inventory_preview_slots() -> void:
	var old_group := preview_frame.get_node_or_null("InventorySlotsGroup")
	if old_group != null:
		old_group.queue_free()
	var group := Control.new()
	group.name = "InventorySlotsGroup"
	group.position = Vector2.ZERO
	group.size = preview_frame.size
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "ЭКИПИРОВКА · ОРУЖИЕ И ПУСТЫЕ СЛОТЫ"
	title.position = Vector2(32, preview_frame.size.y - 218)
	title.size = Vector2(preview_frame.size.x - 64, 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color("d5c293"))
	group.add_child(title)
	var slots := GridContainer.new()
	slots.columns = 3
	slots.add_theme_constant_override("h_separation", 10)
	slots.add_theme_constant_override("v_separation", 8)
	slots.position = Vector2((preview_frame.size.x - 224) * 0.5, preview_frame.size.y - 194)
	slots.add_child(make_equipped_weapon_slot(68))
	for index in range(5):
		slots.add_child(make_empty_inventory_slot(68))
	group.add_child(slots)
	preview_frame.add_child(group)

func make_claw_area(parent: Node3D, node_name: String, claw_mat: Material, tip_mat: Material) -> Area3D:
	var claw := Area3D.new()
	claw.name = node_name
	claw.monitoring = false
	claw.monitorable = true
	claw.collision_layer = 0
	claw.collision_mask = 3
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	# Generous palm-and-claw volume: enough to register a visible swipe, still
	# physically attached to the hand rather than a distance-based attack.
	# Keep the claw volume low through the strike so it overlaps short enemies
	# like dogs, whose body collision is much lower than a villager's torso.
	shape.size = Vector3(0.96, 0.78, 1.48)
	shape_node.shape = shape
	shape_node.position = Vector3(0, -1.00, -0.60)
	claw.add_child(shape_node)
	parent.add_child(claw)
	add_box(claw, Vector3(0, -0.72, -0.22), Vector3(0.34, 0.27, 0.20), claw_mat)
	# Four distinct digits fan forward from the palm. Each ends in a curved ivory talon.
	for i in range(4):
		var spread := float(i) - 1.5
		var x := spread * 0.105
		var length := 0.31 - absf(spread) * 0.025
		add_ball(claw, Vector3(x, -0.72, -0.34), Vector3(0.095, 0.10, 0.10), claw_mat)
		add_capsule(claw, Vector3(x + spread * 0.018, -0.72, -0.47), 0.052, length, claw_mat)
		var talon := MeshInstance3D.new()
		var claw_mesh := CylinderMesh.new()
		claw_mesh.top_radius = 0.008
		claw_mesh.bottom_radius = 0.050
		claw_mesh.height = 0.25
		talon.mesh = claw_mesh
		talon.material_override = tip_mat
		talon.position = Vector3(x + spread * 0.035, -0.72, -0.75)
		talon.rotation.x = -deg_to_rad(90)
		talon.rotation.y = -spread * 0.12
		claw.add_child(talon)
	claw.area_entered.connect(_on_claw_area_entered.bind(claw))
	claw.body_entered.connect(_on_claw_body_entered.bind(claw))
	return claw

func add_capsule(parent: Node3D, at: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh_key := str(radius, ":", height)
	var mesh := shared_capsule_meshes.get(mesh_key) as CapsuleMesh
	if mesh == null:
		mesh = CapsuleMesh.new()
		mesh.radius = radius
		mesh.height = height
		shared_capsule_meshes[mesh_key] = mesh
	item.mesh = mesh
	item.position = at
	item.material_override = mat
	parent.add_child(item)
	return item

func add_ball(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = get_shared_sphere_mesh()
	item.scale = size * 2.0
	item.position = at
	item.material_override = mat
	parent.add_child(item)
	return item

func get_shared_sphere_mesh() -> SphereMesh:
	if shared_sphere_mesh == null:
		shared_sphere_mesh = SphereMesh.new()
		shared_sphere_mesh.radius = 0.5
		shared_sphere_mesh.height = 1.0
	return shared_sphere_mesh

func add_box(parent: Node3D, at: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	if shared_box_mesh == null:
		shared_box_mesh = BoxMesh.new()
		shared_box_mesh.size = Vector3.ONE
	item.mesh = shared_box_mesh
	item.scale = size
	item.position = at
	item.rotation = rot
	item.material_override = mat
	parent.add_child(item)
	return item

func material(color: Color, rough := 0.85, unshaded := false) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = rough
	if unshaded:
		result.emission_enabled = true
		result.emission = color
	return result

func shared_material(color: Color, rough := 0.85, unshaded := false) -> StandardMaterial3D:
	var key := str(color.to_rgba32(), ":", rough, ":", unshaded)
	if shared_material_cache.has(key):
		return shared_material_cache[key] as StandardMaterial3D
	var result := material(color, rough, unshaded)
	shared_material_cache[key] = result
	return result

func make_interface() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	ui_root = root
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.pivot_offset = get_viewport().get_visible_rect().size * 0.5
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	screen_art = TextureRect.new()
	screen_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	screen_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(screen_art)
	preview_container = SubViewportContainer.new()
	preview_container.stretch = true
	preview_container.mouse_filter = Control.MOUSE_FILTER_STOP
	preview_container.gui_input.connect(_on_preview_gui_input)
	preview_container.visible = false
	preview_viewport = SubViewport.new()
	preview_viewport.size = Vector2i(640, 720)
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	preview_viewport.own_world_3d = true
	preview_container.add_child(preview_viewport)
	root.add_child(preview_container)
	var preview_environment_node := WorldEnvironment.new()
	var preview_environment := Environment.new()
	preview_environment.background_mode = Environment.BG_COLOR
	preview_viewport.transparent_bg = true
	preview_environment.background_color = Color(0.06, 0.09, 0.08, 0.0)
	preview_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	preview_environment.ambient_light_color = Color("d0d5c1")
	preview_environment.ambient_light_energy = 0.8
	preview_environment_node.environment = preview_environment
	preview_viewport.add_child(preview_environment_node)
	var preview_light := DirectionalLight3D.new()
	preview_light.rotation_degrees = Vector3(-35, -25, 0)
	preview_light.light_color = Color("fff1d2")
	preview_light.light_energy = 1.15
	preview_viewport.add_child(preview_light)
	preview_world_root = Node3D.new()
	preview_viewport.add_child(preview_world_root)
	preview_camera = Camera3D.new()
	preview_camera.current = true
	preview_camera.fov = 52.0
	preview_camera.position = Vector3(0, 2.4, -5.0)
	preview_viewport.add_child(preview_camera)
	preview_camera.look_at(Vector3(0, 1.0, 0), Vector3.UP)
	preview_frame = Panel.new()
	preview_frame.position = Vector2(730, 54)
	preview_frame.size = Vector2(520, 610)
	preview_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var preview_style := StyleBoxFlat.new()
	preview_style.bg_color = Color(0.035, 0.05, 0.052, 0.08)
	preview_style.border_color = Color("75816c")
	preview_style.set_border_width_all(1)
	preview_style.set_corner_radius_all(3)
	preview_frame.add_theme_stylebox_override("panel", preview_style)
	var preview_label := Label.new()
	preview_label.position = Vector2(26, 18)
	preview_label.text = "3D-ПРЕДПРОСМОТР"
	preview_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_label.add_theme_font_size_override("font_size", 13)
	preview_label.add_theme_color_override("font_color", Color("d5d9c9"))
	preview_frame.add_child(preview_label)
	preview_drag_hint = Label.new()
	preview_drag_hint.text = "Зажми и тяни мышью, чтобы вращать"
	preview_drag_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_drag_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_drag_hint.add_theme_font_size_override("font_size", 11)
	preview_drag_hint.add_theme_color_override("font_color", Color("aeb6a7"))
	preview_frame.add_child(preview_drag_hint)
	root.add_child(preview_frame)
	preview_container.reparent(preview_frame, false)
	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	panel.custom_minimum_size = Vector2(440, 470)
	panel.position = Vector2(800, 115)
	panel.size = Vector2(440, 470)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.05, 0.052, 0.94)
	style.border_color = Color("71806b")
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 34
	style.content_margin_right = 34
	style.content_margin_top = 30
	style.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(content)
	hint = Label.new()
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.position.y = -48
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color("c4c9bd"))
	root.add_child(hint)
	hud_panel = PanelContainer.new()
	hud_panel.position = Vector2(22, 18)
	hud_panel.custom_minimum_size = Vector2(390, 62)
	hud_panel.visible = false
	root.add_child(hud_panel)
	var hud_box := VBoxContainer.new()
	hud_box.add_theme_constant_override("separation", 3)
	hud_panel.add_child(hud_box)
	health_label = Label.new()
	health_label.add_theme_color_override("font_color", Color("f0eadb"))
	hud_box.add_child(health_label)
	health_bar = ProgressBar.new()
	health_bar.show_percentage = false
	health_bar.custom_minimum_size.y = 14
	var health_bg := StyleBoxFlat.new()
	health_bg.bg_color = Color("55585a")
	health_bg.set_corner_radius_all(2)
	var health_fill := StyleBoxFlat.new()
	health_fill.bg_color = Color("b72d35")
	health_fill.set_corner_radius_all(2)
	health_bar.add_theme_stylebox_override("background", health_bg)
	health_bar.add_theme_stylebox_override("fill", health_fill)
	hud_box.add_child(health_bar)
	xp_label = Label.new()
	xp_label.add_theme_font_size_override("font_size", 12)
	xp_label.add_theme_color_override("font_color", Color("b9c9ee"))
	hud_box.add_child(xp_label)
	xp_bar = ProgressBar.new()
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size.y = 9
	var xp_bg := StyleBoxFlat.new()
	xp_bg.bg_color = Color("4d525d")
	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = Color("4c8ee8")
	xp_bar.add_theme_stylebox_override("background", xp_bg)
	xp_bar.add_theme_stylebox_override("fill", xp_fill)
	hud_box.add_child(xp_bar)
	round_label = Label.new()
	round_label.add_theme_color_override("font_color", Color("f0eadb"))
	hud_box.add_child(round_label)
	boss_panel = PanelContainer.new()
	boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_panel.position = Vector2(-190, 24)
	boss_panel.custom_minimum_size = Vector2(380, 54)
	boss_panel.visible = false
	root.add_child(boss_panel)
	var boss_box := VBoxContainer.new()
	boss_panel.add_child(boss_box)
	boss_health_label = Label.new()
	boss_health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_box.add_child(boss_health_label)
	boss_health_bar = ProgressBar.new()
	boss_health_bar.max_value = 20
	boss_health_bar.show_percentage = false
	boss_box.add_child(boss_health_bar)
	achievement_popup = PanelContainer.new()
	achievement_popup.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	achievement_popup.position = Vector2(-438, -132)
	achievement_popup.custom_minimum_size = Vector2(410, 104)
	achievement_popup.visible = false
	achievement_popup.modulate.a = 0.0
	var popup_style := StyleBoxFlat.new()
	popup_style.bg_color = Color("171b19", 0.96)
	popup_style.border_color = Color("c4a24f")
	popup_style.set_border_width_all(2)
	popup_style.set_corner_radius_all(5)
	popup_style.content_margin_left = 10
	popup_style.content_margin_right = 10
	popup_style.content_margin_top = 8
	popup_style.content_margin_bottom = 8
	achievement_popup.add_theme_stylebox_override("panel", popup_style)
	var popup_row := HBoxContainer.new()
	popup_row.add_theme_constant_override("separation", 10)
	achievement_popup.add_child(popup_row)
	var trophy_image := TextureRect.new()
	trophy_image.texture = load("res://assets/achievement_trophy.svg")
	trophy_image.custom_minimum_size = Vector2(54, 64)
	trophy_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trophy_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	popup_row.add_child(trophy_image)
	var popup_texts := VBoxContainer.new()
	popup_texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	popup_texts.alignment = BoxContainer.ALIGNMENT_CENTER
	popup_row.add_child(popup_texts)
	var popup_title := Label.new()
	popup_title.name = "PopupTitle"
	popup_title.add_theme_font_size_override("font_size", 15)
	popup_title.add_theme_color_override("font_color", Color("e8d18c"))
	popup_texts.add_child(popup_title)
	var popup_description := Label.new()
	popup_description.name = "PopupDescription"
	popup_description.add_theme_font_size_override("font_size", 12)
	popup_description.add_theme_color_override("font_color", Color("e0e3d9"))
	popup_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	popup_texts.add_child(popup_description)
	var reward_image := TextureRect.new()
	reward_image.texture = load("res://assets/achievement_bat.svg")
	reward_image.custom_minimum_size = Vector2(66, 64)
	reward_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	reward_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	popup_row.add_child(reward_image)
	root.add_child(achievement_popup)
	make_level_up_overlay(root)

func make_level_up_overlay(root: Control) -> void:
	level_up_overlay = Control.new()
	level_up_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	level_up_overlay.visible = false
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.025, 0.035, 0.78)
	level_up_overlay.add_child(shade)
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.position = Vector2(-390, -175)
	card.size = Vector2(780, 350)
	card.custom_minimum_size = Vector2(780, 350)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("1d2428")
	card_style.border_color = Color("7892b5")
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(5)
	card_style.content_margin_left = 24
	card_style.content_margin_right = 24
	card.add_theme_stylebox_override("panel", card_style)
	level_up_overlay.add_child(card)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	card.add_child(layout)
	var title := Label.new()
	title.text = "НОВЫЙ УРОВЕНЬ · ВЫБЕРИ НАПРАВЛЕНИЕ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("e4e6d9"))
	layout.add_child(title)
	var subtitle := Label.new()
	subtitle.name = "LevelUpSubtitle"
	subtitle.text = "Выбери одно усиление. Оно действует до конца забега."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", Color("b7c0c2"))
	layout.add_child(subtitle)
	var choices := HBoxContainer.new()
	choices.name = "Choices"
	choices.add_theme_constant_override("separation", 12)
	layout.add_child(choices)
	root.add_child(level_up_overlay)
	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	add_child(music_player)
	music_player.finished.connect(_on_music_finished)
	attack_sfx_player = AudioStreamPlayer.new()
	attack_sfx_player.name = "AttackSfxPlayer"
	add_child(attack_sfx_player)
	for i in range(3):
		attack_sounds_zombie.append(load("res://assets/audio/sfx/zombie_swipe_%d.wav" % i))
		attack_sounds_bat.append(load("res://assets/audio/sfx/bat_attack_%d.wav" % i))
	apply_settings()

func load_settings() -> void:
	if not FileAccess.file_exists("user://game_settings.json"): return
	var data = JSON.parse_string(FileAccess.get_file_as_string("user://game_settings.json"))
	if data is Dictionary:
		settings["volume"] = clampf(float(data.get("volume", 0.72)), 0.0, 1.0)
		settings["ui_scale"] = clampf(float(data.get("ui_scale", 1.0)), 0.75, 1.35)
		settings["show_help"] = bool(data.get("show_help", true))

func save_settings() -> void:
	var file := FileAccess.open("user://game_settings.json", FileAccess.WRITE)
	if file != null: file.store_string(JSON.stringify(settings))

func apply_settings() -> void:
	if is_instance_valid(ui_root):
		ui_root.scale = Vector2.ONE
		ui_root.pivot_offset = get_viewport().get_visible_rect().size * 0.5
		for control in [panel, preview_frame, hud_panel, boss_panel, hint, achievement_popup]:
			if is_instance_valid(control):
				fit_ui_control(control, float(settings["ui_scale"]))
	var master := AudioServer.get_bus_index("Master")
	if master >= 0: AudioServer.set_bus_volume_linear(master, float(settings["volume"]))
	if is_instance_valid(attack_sfx_player): attack_sfx_player.volume_db = -12.0

func fit_ui_control(control: Control, requested_scale: float) -> void:
	# Use the unscaled layout size so repeated slider changes never compound.
	var layout_size := control.size
	if layout_size.x <= 0.0 or layout_size.y <= 0.0: return
	var viewport_size := get_viewport().get_visible_rect().size
	var bounds := Rect2(Vector2(12, 12), viewport_size - Vector2(24, 24))
	if screen in ["character", "inventory"]:
		if control == panel:
			bounds.size.x = viewport_size.x * 0.5 - 24.0
		elif control == preview_frame:
			bounds.position.x = viewport_size.x * 0.5 + 12.0
			bounds.size.x = viewport_size.x * 0.5 - 24.0
	var center := control.position + layout_size * 0.5
	var room_x := maxf(0.0, minf(center.x - bounds.position.x, bounds.end.x - center.x) * 2.0)
	var room_y := maxf(0.0, minf(center.y - bounds.position.y, bounds.end.y - center.y) * 2.0)
	var fit_x := room_x / layout_size.x
	var fit_y := room_y / layout_size.y
	var safe_scale := minf(requested_scale, minf(fit_x, fit_y))
	control.pivot_offset = layout_size * 0.5
	control.scale = Vector2.ONE * maxf(0.1, safe_scale)

func on_volume_changed(value: float) -> void:
	settings["volume"] = value
	apply_settings()
	save_settings()

func on_ui_scale_changed(value: float) -> void:
	settings["ui_scale"] = value
	apply_settings()
	save_settings()

func on_help_toggled(enabled: bool) -> void:
	settings["show_help"] = enabled
	if screen == "game":
		hint.text = "WASD / стрелки — движение · Пробел — рывок · ПКМ + тяни — камера · Esc — меню" if enabled else ""
	save_settings()

func set_music_for_screen(which: String) -> void:
	if not is_instance_valid(music_player): return
	if which == "pause" or (which == "settings" and settings_return_screen == "pause") or (which == "developer" and developer_return_screen == "pause"):
		music_player.stream_paused = true
		return
	var path := "res://assets/audio/music/menu_theme.wav"
	if which == "game" or (which == "developer" and developer_return_screen == "game"):
		path = "res://assets/audio/music/desert_dunes.wav" if selected_map == "desert" else "res://assets/audio/music/gothic_forest.wav"
	if current_music_path == path and music_player.playing:
		music_player.stream_paused = false
		return
	current_music_path = path
	var stream := load(path) as AudioStreamWAV
	if stream == null: return
	# WAV loop_end is measured in sample frames. Leaving it at 0 loops at the
	# beginning and sounds like a click/static instead of the full composition.
	stream.loop_begin = 0
	stream.loop_end = int(stream.data.size() / (2.0 * (2.0 if stream.stereo else 1.0)))
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	music_player.stream = stream
	music_player.stream_paused = false
	music_player.play()

func _on_music_finished() -> void:
	if is_instance_valid(music_player) and music_player.stream != null: music_player.play()

func play_random_attack_sound() -> void:
	var sounds: Array[AudioStream] = attack_sounds_bat if selected_character == "bat" else attack_sounds_zombie
	if sounds.is_empty() or not is_instance_valid(attack_sfx_player): return
	var previous := last_bat_sound if selected_character == "bat" else last_zombie_sound
	var choice := round_rng.randi_range(0, sounds.size() - 1)
	if sounds.size() > 1:
		while choice == previous: choice = round_rng.randi_range(0, sounds.size() - 1)
	if selected_character == "bat": last_bat_sound = choice
	else: last_zombie_sound = choice
	attack_sfx_player.stream = sounds[choice]
	attack_sfx_player.play()

func open_level_up_choice() -> void:
	# Endless runs can exhaust the finite upgrade pool. Convert surplus levels
	# to a small heal so the choice screen never blocks the run.
	while pending_level_choices > 0:
		var available := false
		for card in get_level_upgrade_pool():
			if int(run_upgrade_ranks.get(String(card.id), 0)) < int(card.max_rank):
				available = true
				break
		if available: break
		player_health = mini(player_max_health, player_health + 20)
		pending_level_choices -= 1
	if pending_level_choices <= 0: return
	level_choice_open = true
	level_up_overlay.visible = true
	populate_level_up_choices()

func close_level_up_choice(upgrade_id: String) -> void:
	apply_level_upgrade(upgrade_id)
	level_choice_open = false
	level_up_overlay.visible = false
	if pending_level_choices > 0:
		pending_level_choices -= 1
		if pending_level_choices > 0:
			call_deferred("open_level_up_choice")

func get_level_upgrade_pool() -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for key in Balance.AFFIXES:
		var data: Dictionary = Balance.AFFIXES[key]
		if not is_balance_affix_unlocked(String(key), selected_character): continue
		if int(data["tier"]) == 2 and character_level < 5: continue
		if data.get("tags", []).has("melee") and selected_character != "zombie": continue
		if data.get("tags", []).has("projectile") and selected_character != "bat": continue
		var value := (float(data["min"]) + float(data["max"])) * 0.5
		if String(data["stat"]) in ["health", "armor", "life_on_kill"] or (String(data["stat"]) == "damage" and String(data["type"]) == "flat"):
			value = roundf(value)
		pool.append({"id": String(key), "title": String(data["name"]).to_upper(), "icon": "✦" if String(data["type"]) != "trigger" else "✹", "description": Balance.describe(data, value), "max_rank": 1 if String(data["type"]) == "more" else 3, "value": value})
	pool.append({"id": "field_patch", "title": "ПОЛЕВАЯ ПЕРЕВЯЗКА", "icon": "+", "description": "Восстанавливает 25 HP.", "max_rank": 5, "value": 25.0})
	pool.append({"id": "quick_hands", "title": "БЫСТРЫЕ РЕФЛЕКСЫ", "icon": "✦", "description": "+8% к скорости атак.", "max_rank": 3, "value": 0.08})
	pool.append({"id": "quick_step", "title": "РЫВКОВАЯ ПОХОДКА", "icon": "➤", "description": "+12% к скорости восстановления рывка.", "max_rank": 3, "value": 0.12})
	return pool

func populate_level_up_choices() -> void:
	var choices_box := level_up_overlay.find_child("Choices", true, false) as HBoxContainer
	if not is_instance_valid(choices_box):
		return
	for child in choices_box.get_children():
		child.queue_free()
	var subtitle := level_up_overlay.find_child("LevelUpSubtitle", true, false) as Label
	if is_instance_valid(subtitle):
		subtitle.text = "Уровень %d · выбери одно усиление для этой сборки" % character_level
	var available: Array[Dictionary] = []
	for card in get_level_upgrade_pool():
		if int(run_upgrade_ranks.get(String(card.id), 0)) < int(card.max_rank):
			available.append(card)
	var offered: Array[Dictionary] = []
	if character_level == 2:
		# The first choice introduces the three distinct build directions.
		for wanted in ["precision", "venomous", "blast_seed"]:
			for card in available:
				if String(card.id) == wanted:
					offered.append(card)
					available.erase(card)
					break
	available.shuffle()
	for card in available:
		if offered.size() >= 3:
			break
		offered.append(card)
	current_level_choices = offered
	for card in offered:
		var rank := int(run_upgrade_ranks.get(String(card.id), 0)) + 1
		var tile := Button.new()
		tile.text = "%s\n%s\nРАНГ %d / %d\n\n%s" % [String(card.icon), String(card.title), rank, int(card.max_rank), String(card.description)]
		tile.custom_minimum_size = Vector2(225, 190)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tile.add_theme_font_size_override("font_size", 14)
		tile.add_theme_color_override("font_color", Color("e4e6d9"))
		tile.add_theme_stylebox_override("normal", button_style(Color("29362f")))
		tile.add_theme_stylebox_override("hover", button_style(Color("425541")))
		tile.add_theme_stylebox_override("pressed", button_style(Color("586542")))
		tile.pressed.connect(close_level_up_choice.bind(String(card.id)))
		choices_box.add_child(tile)

func apply_level_upgrade(upgrade_id: String) -> void:
	var card_data: Dictionary = {}
	for card in get_level_upgrade_pool():
		if String(card.id) == upgrade_id:
			card_data = card
			break
	if card_data.is_empty(): return
	var rank := int(run_upgrade_ranks.get(upgrade_id, 0))
	if rank >= int(card_data.max_rank): return
	run_upgrade_ranks[upgrade_id] = rank + 1
	if upgrade_id == "field_patch":
		player_health = mini(player_max_health, player_health + 25)
	elif upgrade_id == "quick_hands":
		run_attack_rate_multiplier = minf(2.0, run_attack_rate_multiplier * 1.08)
	elif upgrade_id == "quick_step":
		add_combat_modifier({"id": "quick_step", "stat": "cooldown", "type": "increased", "value": 0.12, "tags": []})
	else:
		add_combat_modifier(Balance.modifier_from_affix(upgrade_id, float(card_data.value)))
	update_hud()

func refresh_run_attack_shapes() -> void:
	for claw in [left_claw, right_claw]:
		if not is_instance_valid(claw):
			continue
		var shape_node := claw.get_child(0) as CollisionShape3D
		if shape_node != null and shape_node.shape is BoxShape3D:
			var shape := shape_node.shape as BoxShape3D
			shape.size = Vector3(0.96, 0.78, 1.48) * (1.0 + run_claw_reach_bonus)

func show_screen(which: String) -> void:
	if which != "game" and is_instance_valid(player):
		red_flash_timer = 0.0
		set_player_red_flash(false)
	screen = which
	set_music_for_screen(which)
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	content.custom_minimum_size = Vector2.ZERO
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 14)
	panel.scale = Vector2.ONE
	panel.visible = which != "game"
	var developer_shows_run := which == "developer" and developer_return_screen in ["game", "pause"]
	hud_panel.visible = which == "game" or which == "pause" or developer_shows_run
	boss_panel.visible = (which == "game" or which == "pause" or developer_shows_run) and is_instance_valid(boss)
	preview_frame.visible = which == "character" or which == "inventory"
	preview_container.visible = which == "character" or which == "inventory"
	var existing_inventory_slots := preview_frame.get_node_or_null("InventorySlotsGroup") as Control
	if existing_inventory_slots != null:
		existing_inventory_slots.visible = which == "inventory"
	hint.visible = which in ["game", "developer", "debug_start"]
	if which != "game":
		orbiting_camera = false
	var view_size: Vector2 = get_viewport().get_visible_rect().size
	var main_panel_size := Vector2(minf(460.0, view_size.x - 64.0), minf(520.0, view_size.y - 108.0))
	forest_root.visible = false
	desert_root.visible = false
	player.visible = false
	screen_art.visible = false
	match which:
		"checkpoint", "debug_start":
			screen_art.texture = load("res://assets/title_art.svg")
			screen_art.visible = true
			configure_panel(Vector2(32, 54), Vector2(minf(520.0, view_size.x - 64.0), minf(520.0, view_size.y - 108.0)))
		"menu":
			screen_art.texture = load("res://assets/title_art.svg")
			screen_art.visible = true
			configure_panel(Vector2(32, 54), main_panel_size)
		"character":
			screen_art.texture = load("res://assets/character_select.svg")
			screen_art.visible = true
			configure_panel(Vector2(32, 54), main_panel_size)
			preview_frame.position = Vector2(view_size.x * 0.57, 48)
			preview_frame.size = Vector2(view_size.x * 0.40, view_size.y - 96.0)
			preview_container.position = Vector2(12, 40)
			preview_container.size = preview_frame.size - Vector2(24, 80)
			preview_drag_hint.position = Vector2(24, preview_frame.size.y - 34)
			preview_drag_hint.size = Vector2(preview_frame.size.x - 48, 20)
			update_character_preview()
		"inventory":
			screen_art.texture = load("res://assets/inventory_background.svg")
			screen_art.visible = true
			var inventory_panel_size := Vector2(minf(560.0, view_size.x * 0.45), minf(620.0, view_size.y - 108.0))
			configure_panel(Vector2(32, 54), inventory_panel_size)
			preview_frame.position = Vector2(view_size.x * 0.52, 48)
			preview_frame.size = Vector2(view_size.x * 0.46, view_size.y - 96.0)
			preview_container.position = Vector2(12, 40)
			preview_container.size = Vector2(preview_frame.size.x - 24, preview_frame.size.y - 190)
			preview_drag_hint.position = Vector2(24, preview_frame.size.y - 30)
			preview_drag_hint.size = Vector2(preview_frame.size.x - 48, 18)
			build_inventory_preview_slots()
			update_character_preview()
		"map":
			configure_panel(Vector2(view_size.x * 0.48, 34), Vector2(view_size.x * 0.50, minf(600.0, view_size.y - 68.0)))
			set_map_preview(selected_map)
		"achievements":
			screen_art.texture = load("res://assets/achievements_background.svg")
			screen_art.visible = true
			var panel_size := Vector2(minf(495.0, view_size.x * 0.45), minf(490.0, view_size.y - 100.0))
			configure_panel(Vector2(view_size.x - panel_size.x - 32, 50), panel_size)
		"gems":
			screen_art.texture = load("res://assets/inventory_background.svg")
			screen_art.visible = true
			configure_panel(Vector2(32, 54), Vector2(minf(560.0, view_size.x - 64.0), minf(620.0, view_size.y - 108.0)))
		"talents":
			screen_art.texture = load("res://assets/talents_background.svg")
			screen_art.visible = true
			configure_panel(Vector2(32, 24), Vector2(view_size.x - 64.0, view_size.y - 48.0))
		"settings":
			screen_art.texture = load("res://assets/settings_background.svg")
			screen_art.visible = true
			configure_panel(Vector2(32, 54), Vector2(minf(520.0, view_size.x - 64.0), minf(560.0, view_size.y - 108.0)))
		"game":
			screen_art.visible = false
			forest_root.visible = selected_map == "forest"
			desert_root.visible = selected_map == "desert"
			player.visible = true
			set_character_visuals()
			apply_map_environment()
			update_camera()
		"pause":
			configure_panel(Vector2(32, 54), Vector2(460, 420))
			forest_root.visible = selected_map == "forest"
			desert_root.visible = selected_map == "desert"
			player.visible = true
			set_character_visuals()
			apply_map_environment()
			update_camera()
		"developer":
			var developer_panel_size := Vector2(minf(520.0, view_size.x - 64.0), minf(610.0, view_size.y - 80.0))
			configure_panel(Vector2(32, 40), developer_panel_size)
			if developer_return_screen == "game" or developer_return_screen == "pause":
				forest_root.visible = selected_map == "forest"
				desert_root.visible = selected_map == "desert"
				player.visible = true
				set_character_visuals()
				apply_map_environment()
				update_camera()
			elif developer_return_screen == "menu":
				screen_art.texture = load("res://assets/title_art.svg")
				screen_art.visible = true
	set_map_collisions_enabled(forest_root, forest_root.visible)
	set_map_collisions_enabled(desert_root, desert_root.visible)
	match which:
		"menu":
			add_title("ЛЕСНАЯ ТЬМА", 35)
			add_label("АРЕНА НАЧИНАЕТСЯ В ТИШИНЕ", 13, Color("aeb6a7"))
			add_spacer(30)
			add_button("Начать игру", func(): show_screen("character"))
			add_button("Достижения", func(): show_screen("achievements"))
			add_button("Древо талантов", func(): show_talent_tree(selected_character))
			add_button("Инвентарь", func(): open_inventory())
			add_button("Настройки", func(): open_settings_from("menu"))
			add_button("Выход", func(): get_tree().quit())
			hint.text = ""
		"settings":
			add_title("НАСТРОЙКИ", 27)
			add_label("Громкость игры", 15, Color("c4c9bd"))
			var volume_slider := HSlider.new()
			volume_slider.min_value = 0.0
			volume_slider.max_value = 1.0
			volume_slider.step = 0.01
			volume_slider.value = float(settings["volume"])
			volume_slider.value_changed.connect(on_volume_changed)
			content.add_child(volume_slider)
			add_label("Размер интерфейса", 15, Color("c4c9bd"))
			var scale_slider := HSlider.new()
			scale_slider.min_value = 0.75
			scale_slider.max_value = 1.35
			scale_slider.step = 0.05
			scale_slider.value = float(settings["ui_scale"])
			scale_slider.value_changed.connect(on_ui_scale_changed)
			content.add_child(scale_slider)
			var help_toggle := CheckButton.new()
			help_toggle.text = "Показывать подсказки управления"
			help_toggle.button_pressed = bool(settings["show_help"])
			help_toggle.toggled.connect(on_help_toggled)
			content.add_child(help_toggle)
			add_spacer(8)
			add_label("Изменения сохраняются автоматически.", 13, Color("aeb6a7"))
			add_button("Назад", func(): return_from_settings())
			hint.text = "Изменения сохраняются автоматически."
		"gems":
			build_gem_inventory()
		"talents":
			build_talent_tree_screen(view_size)
		"pause":
			add_title("ПАУЗА", 30)
			add_label("Игра приостановлена", 15, Color("b7c0c2"))
			add_label("Крит %.0f%% · Броня %.0f%%" % [100.0 * minf(Balance.MAX_CRIT_CHANCE, Balance.stat_value(Balance.BASE_CRIT_CHANCE, "crit_chance", run_combat_modifiers)), 100.0 * Balance.armor_reduction(run_armor)], 14, Color("d5c293"))
			add_spacer(12)
			add_button("Продолжить", func(): show_screen("game"))
			add_button("Настройки", func(): open_settings_from("pause"))
			add_button("Сдаться и сохранить мета-опыт", func(): finish_run(false))
			add_button("В главное меню · сохранить 50% добычи" if swarm_active else "В главное меню", func(): leave_run_to_menu())
			hint.text = ""
		"developer":
			build_developer_screen()
		"character":
			add_title("ВЫБОР ПЕРСОНАЖА", 23)
			add_label("Выбери героя. Модель появится справа.", 14, Color("aeb6a7"))
			add_spacer(12)
			var zombie_button := add_button("ЗОМБИ     Доступен\nКогтистый боец ближнего боя", func(): select_character("zombie"))
			zombie_button.custom_minimum_size.y = 70
			var bat_text := "ЛЕТУЧАЯ МЫШЬ     Открыта\nВыпускает маленьких летучих мышей" if bool(profile["bat_unlocked"]) else "ЛЕТУЧАЯ МЫШЬ     Заблокирована\nНужно 30 побед в Готическом лесу"
			var bat_button := add_button(bat_text, func(): select_character("bat"))
			bat_button.custom_minimum_size.y = 70
			bat_button.disabled = not bool(profile["bat_unlocked"])
			add_spacer(14)
			add_button("К выбору карты", func(): show_screen("map"))
			add_button("Назад", func(): show_screen("menu"))
			hint.text = "Когти и кисти зомби остаются отдельными заменяемыми деталями."
		"inventory":
			add_title("ИНВЕНТАРЬ", 26)
			add_label("Персональный инвентарь выбранного героя", 13, Color("aeb6a7"))
			var character_picker := HBoxContainer.new()
			character_picker.add_theme_constant_override("separation", 8)
			content.add_child(character_picker)
			var zombie_picker := add_button("ЗОМБИ" if selected_character != "zombie" else "✓ ЗОМБИ", func(): select_inventory_character("zombie"), character_picker)
			zombie_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			zombie_picker.add_theme_stylebox_override("normal", button_style(Color("414b35") if selected_character == "zombie" else Color("29362f")))
			var bat_picker_text := "ЛЕТУЧАЯ МЫШЬ · ЗАКРЫТА" if not bool(profile["bat_unlocked"]) else ("✓ ЛЕТУЧАЯ МЫШЬ" if selected_character == "bat" else "ЛЕТУЧАЯ МЫШЬ")
			var bat_picker := add_button(bat_picker_text, func(): select_inventory_character("bat"), character_picker)
			bat_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bat_picker.disabled = not bool(profile["bat_unlocked"])
			bat_picker.add_theme_stylebox_override("normal", button_style(Color("414b35") if selected_character == "bat" else Color("29362f")))
			# Keep navigation visible even when item descriptions grow.
			var outer_content := content
			outer_content.alignment = BoxContainer.ALIGNMENT_BEGIN
			outer_content.add_theme_constant_override("separation", 8)
			var inventory_body := ScrollContainer.new()
			inventory_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
			inventory_body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			outer_content.add_child(inventory_body)
			var inventory_content := VBoxContainer.new()
			inventory_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			inventory_content.add_theme_constant_override("separation", 8)
			inventory_body.add_child(inventory_content)
			content = inventory_content
			build_personal_weapon_inventory(selected_character)
			content = outer_content
			add_button("Гемы · %d" % profile["gem_inventory"].size(), func(): show_screen("gems"))
			add_button("Назад", func(): show_screen("menu"))
			hint.text = "Оружие и его варианты хранятся отдельно для каждого героя."
		"map":
			add_title("ВЫБОР КАРТЫ", 25)
			add_label("Наведи на картинку для предпросмотра", 14, Color("aeb6a7"))
			add_spacer(12)
			add_map_cards()
			add_spacer(8)
			add_difficulty_selector()
			add_spacer(8)
			var map_name := "Готический лес" if selected_map == "forest" else "Песчаные барханы"
			add_button("Начать · " + String(DIFFICULTY_NAMES[selected_difficulty]) + " · " + map_name, func(): enter_arena())
			add_button("Назад", func(): show_screen("character"))
			hint.text = ""
		"achievements":
			add_title("ДОСТИЖЕНИЯ", 26)
			add_spacer(10)
			add_label("ПЕРВЫЙ ОХОТНИК", 22, Color("d5c293"))
			add_label("Победи 30 врагов на карте\n«Готический лес».", 16, Color("c0c5ba"))
			add_spacer(8)
			add_label("Победы: %d / 30" % mini(int(profile["forest_kills"]), 30), 18, Color("d7dfca"))
			if bool(profile["bat_unlocked"]):
				add_label("Награда принята: Летучая мышь доступна", 14, Color("a9d894"))
			elif bool(profile["bat_achievement_ready"]):
				add_button("Принять награду: Летучая мышь", func(): claim_bat_achievement())
			else:
				var locked := add_button("Награда: Летучая мышь", func(): pass)
				locked.disabled = true
			add_label("Награда откроется после 30 побед и принятия здесь.", 13, Color("aeb6a7"))
			add_spacer(8)
			add_button("Назад", func(): show_screen("menu"))
			hint.text = "Награда откроется после 30 побед и принятия здесь."
		"game":
			var attack_hint := "Мышь выпускает снаряды при приближении врага" if selected_character == "bat" else "Зомби автоматически бьёт врага когтями вблизи"
			hint.text = "WASD / стрелки — движение     Пробел — рывок     ПКМ + тяни мышь — камера     " + attack_hint + "     Esc — меню" if bool(settings["show_help"]) else ""
		"debug_start":
			build_debug_start_screen()
		"checkpoint":
			add_title("РУБЕЖ ПРОЙДЕН", 28)
			add_label("Волна %d · добыча в пути: %d" % [current_round - 1, pending_swarm_loot.size() + pending_swarm_gems.size()], 16, Color("d5c293"))
			add_label("Выйди и сохрани добычу или продолжи. При гибели сохраняется половина предметов.", 14, Color("c4c9bd"))
			add_spacer(10)
			add_button("Забрать добычу и выйти", func(): bank_swarm_loot(1.0); save_profile(); show_screen("menu"))
			add_button("Продолжить SWARM", func(): continue_swarm(false))
			var curse := add_button("Продолжить с проклятием", func(): continue_swarm(true))
			curse.tooltip_text = "Враги быстрее на 20%, шанс добычи выше на 15 п.п."
			curse.disabled = run_curses >= 3
			hint.text = ""
		"victory":
			screen_art.texture = load("res://assets/title_art.svg")
			screen_art.visible = true
			configure_panel(Vector2(32, 54), main_panel_size)
			add_title("ПОБЕДА", 32)
			add_label("Босс повержен", 17, Color("d5c293"))
			add_spacer(10)
			add_label("Урон · %d    Убито · %d" % [run_damage_dealt, run_enemies_killed], 17, Color("e4e6d9"))
			add_label("Опыт · %d    Уровень · %d" % [run_xp_collected, character_level], 17, Color("79baff"))
			add_label("Мета-опыт · +%d    Время · %d:%02d" % [run_meta_xp_earned, int(run_elapsed) / 60, int(run_elapsed) % 60], 15, Color("d5c293"))
			add_spacer(12)
			add_button("Продолжить · SWARM", func(): start_swarm())
			add_button("В главное меню", func(): show_screen("menu"))
			hint.text = ""
		"defeat":
			screen_art.texture = load("res://assets/defeat_art.svg")
			screen_art.visible = true
			configure_panel(Vector2(32, 54), main_panel_size)
			add_title("ГЕРОЙ ПАЛ", 30)
			add_label("Мета-опыт этого забега сохранён: +%d" % run_meta_xp_earned, 16, Color("d5c293"))
			if swarm_active: add_label("Сохранено предметов SWARM: %d" % checkpoint_loot_count, 15, Color("d5c293"))
			add_label("Попробуй пройти арену ещё раз.", 14, Color("c4c9bd"))
			add_spacer(10)
			add_button("В главное меню", func(): show_screen("menu"))
			hint.text = ""
	apply_settings()
	call_deferred("apply_settings")

func open_settings_from(return_to: String) -> void:
	settings_return_screen = return_to
	show_screen("settings")

func open_developer_window() -> void:
	if level_choice_open:
		return
	developer_return_screen = screen
	developer_character = selected_character
	show_screen("developer")

func close_developer_window() -> void:
	show_screen(developer_return_screen)

func build_developer_screen() -> void:
	add_title("ОКНО РАЗРАБОТЧИКА", 25)
	add_label("F1 — закрыть окно · изменения забега временные", 13, Color("aeb6a7"))
	var character_select := OptionButton.new()
	character_select.add_item("Мета-опыт: Зомби")
	character_select.add_item("Мета-опыт: Летучая мышь")
	character_select.select(1 if developer_character == "bat" else 0)
	character_select.item_selected.connect(func(index: int): developer_character = "bat" if index == 1 else "zombie")
	content.add_child(character_select)
	var meta_buttons := HBoxContainer.new()
	meta_buttons.add_theme_constant_override("separation", 10)
	content.add_child(meta_buttons)
	var meta_10 := Button.new()
	meta_10.text = "+10 мета-опыта"
	meta_10.custom_minimum_size = Vector2(0, 40)
	meta_10.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_10.pressed.connect(func(): award_meta_experience(developer_character, 10))
	meta_buttons.add_child(meta_10)
	var meta_100 := Button.new()
	meta_100.text = "+100 мета-опыта"
	meta_100.custom_minimum_size = Vector2(0, 40)
	meta_100.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_100.pressed.connect(func(): award_meta_experience(developer_character, 100))
	meta_buttons.add_child(meta_100)
	add_spacer(3)
	add_button("Добавить обычного крестьянина", func(): debug_spawn_peasant(false))
	add_button("Добавить крестьянина с рогаткой", func(): debug_spawn_peasant(true))
	add_button("Добавить собаку", func(): debug_spawn_dog())
	add_button("Добавить королевского вепря", func(): debug_spawn_boss())
	add_button("Тест волны и сборки", func(): show_screen("debug_start"))
	var invulnerability_toggle := CheckButton.new()
	invulnerability_toggle.text = "Неуязвимость героя"
	invulnerability_toggle.button_pressed = invulnerable
	invulnerability_toggle.toggled.connect(func(enabled: bool): invulnerable = enabled)
	content.add_child(invulnerability_toggle)
	var level_button := add_button("Дать уровень в забеге", func(): debug_grant_level())
	level_button.disabled = current_round < 1
	add_button("Закрыть · F1", func(): close_developer_window())
	hint.text = "Спавн противников и уровни доступны только во время активного забега." if current_round < 1 else "Враги появятся за пределами арены. F1 вернёт тебя туда, откуда открыто окно."

func build_debug_start_screen() -> void:
	add_title("ТЕСТ ЗАБЕГА", 25)
	var wave_picker := SpinBox.new()
	wave_picker.min_value = 1
	wave_picker.max_value = 100
	wave_picker.value = debug_wave
	wave_picker.prefix = "Волна "
	wave_picker.value_changed.connect(func(value: float): debug_wave = int(value))
	content.add_child(wave_picker)
	var build_picker := OptionButton.new()
	for build in ["crit", "poison", "explosion"]:
		build_picker.add_item({"crit": "Криты", "poison": "Яд", "explosion": "Взрывы"}[build])
	build_picker.select(["crit", "poison", "explosion"].find(debug_build))
	build_picker.item_selected.connect(func(index: int): debug_build = ["crit", "poison", "explosion"][index])
	content.add_child(build_picker)
	add_button("Начать тест выбранной волны", func(): debug_start_wave())
	add_button("Назад", func(): show_screen("developer"))
	hint.text = "Тест запускает новый забег с выбранным героем и картой."

func debug_start_wave() -> void:
	show_screen("game")
	enter_arena()
	debug_run = true
	current_round = debug_wave
	round_elapsed = 0.0
	if debug_wave >= 5:
		swarm_active = true
		swarm_elapsed = float(debug_wave - 5) * 60.0
	else:
		swarm_active = false
	var builds := {"crit": ["precision", "precision", "critical_force"], "poison": ["venomous", "venomous", "septic"], "explosion": ["blast_seed", "wide_impact", "volatile"]}
	for id in builds[debug_build]:
		var data: Dictionary = Balance.AFFIXES[id]
		add_combat_modifier(Balance.modifier_from_affix(id, (float(data["min"]) + float(data["max"])) * 0.5))
	if current_round == 4 or (swarm_active and (current_round - 4) % 5 == 0):
		spawn_boss()

func debug_spawn_boss() -> void:
	if is_instance_valid(boss):
		return
	if current_round < 1: return
	if not swarm_active: current_round = 4
	spawn_boss()

func debug_spawn_peasant(use_slingshot: bool) -> void:
	if current_round < 1:
		hint.text = "Сначала начни забег, затем нажми F1 на карте."
		return
	spawn_peasant(use_slingshot, true)

func debug_spawn_dog() -> void:
	if current_round < 1:
		hint.text = "Сначала начни забег, затем нажми F1 на карте."
		return
	spawn_dog(true)

func debug_grant_level() -> void:
	if current_round < 1:
		return
	var needed := maxi(1, experience_to_next_level - experience)
	close_developer_window()
	show_screen("game")
	award_experience(needed)

func grant_debug_meta_experience(amount: int) -> void:
	award_meta_experience(developer_character, amount)

func return_from_settings() -> void:
	show_screen(settings_return_screen)

func configure_panel(at: Vector2, dimensions: Vector2) -> void:
	panel.scale = Vector2.ONE
	panel.pivot_offset = dimensions * 0.5
	panel.position = at
	panel.size = dimensions
	panel.custom_minimum_size = dimensions
	panel.set_deferred("position", at)
	panel.set_deferred("size", dimensions)
	panel.set_deferred("custom_minimum_size", dimensions)
	call_deferred("finalize_panel_geometry", screen, at, dimensions)

func finalize_panel_geometry(expected_screen: String, at: Vector2, dimensions: Vector2) -> void:
	await get_tree().process_frame
	if screen != expected_screen or not is_instance_valid(panel):
		return
	panel.position = at
	panel.size = dimensions
	panel.custom_minimum_size = dimensions
	panel.pivot_offset = dimensions * 0.5
	apply_settings()

func add_map_cards() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	content.add_child(row)
	add_map_card(row, "forest", "ГОТИЧЕСКИЙ ЛЕС", "res://assets/forest_preview.svg")
	add_map_card(row, "desert", "ПЕСЧАНЫЕ БАРХАНЫ", "res://assets/desert_preview.svg")

func add_map_card(row: HBoxContainer, map_id: String, title: String, image_path: String) -> void:
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 6)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(card)
	var image := TextureButton.new()
	image.texture_normal = load(image_path)
	image.ignore_texture_size = true
	image.stretch_mode = TextureButton.STRETCH_SCALE
	image.custom_minimum_size = Vector2(240, 145)
	image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	image.mouse_entered.connect(func(): set_map_preview(map_id))
	image.pressed.connect(func(): choose_map(map_id))
	card.add_child(image)
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color("e4e6d9"))
	card.add_child(label)

func set_map_preview(map_id: String) -> void:
	if screen != "map":
		return
	screen_art.texture = load("res://assets/forest_preview.svg" if map_id == "forest" else "res://assets/desert_preview.svg")
	screen_art.visible = true

func choose_map(map_id: String) -> void:
	selected_map = map_id
	set_map_preview(map_id)
	show_screen("map")

func add_difficulty_selector() -> void:
	add_label("СЛОЖНОСТЬ", 14, Color("c4caa9"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(row)
	var button_group := ButtonGroup.new()
	for difficulty_id in DIFFICULTY_IDS:
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = button_group
		button.text = DIFFICULTY_NAMES[difficulty_id]
		if not is_difficulty_unlocked(difficulty_id):
			button.text += " · ЗАКР."
		button.disabled = not is_difficulty_unlocked(difficulty_id)
		button.button_pressed = difficulty_id == selected_difficulty
		button.custom_minimum_size = Vector2(0, 40)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 11)
		button.add_theme_color_override("font_color", Color("edf0e3"))
		button.add_theme_stylebox_override("normal", button_style(Color("29362f")))
		button.add_theme_stylebox_override("hover", button_style(Color("3b4b3e")))
		button.add_theme_stylebox_override("pressed", button_style(Color("566347")))
		button.pressed.connect(_on_difficulty_selected.bind(difficulty_id))
		row.add_child(button)
	var unlock_hint := "Все сложности открыты." if bool(profile.get("normal_completed", false)) else "Пройди обычную сложность, чтобы открыть остальные."
	add_label(unlock_hint, 12, Color("aeb6a7"))

func _on_difficulty_selected(difficulty_id: String) -> void:
	if not is_difficulty_unlocked(difficulty_id):
		return
	selected_difficulty = difficulty_id
	profile["selected_difficulty"] = difficulty_id
	save_profile()
	show_screen("map")

func is_difficulty_unlocked(difficulty_id: String) -> bool:
	return difficulty_id == "normal" or bool(profile.get("normal_completed", false))

func difficulty_rank() -> int:
	return DIFFICULTY_IDS.find(selected_difficulty) if DIFFICULTY_IDS.has(selected_difficulty) else 0

func enemy_count_multiplier() -> float:
	match selected_difficulty:
		"hard": return 1.5
		"impossible": return 2.0
		"torment": return 2.5
		_: return 1.0

func balance_wave() -> int:
	return maxi(1, current_round)

func enemy_health_multiplier() -> float:
	return Balance.wave_hp(balance_wave(), difficulty_rank())

func enemy_speed_multiplier() -> float:
	var base := [1.0, 1.20, 1.40, 1.60]
	return float(base[difficulty_rank()]) * (1.0 + minf(2.0, 0.035 * swarm_tier())) * (1.0 + 0.20 * run_curses)

func scaled_enemy_health(base_health: int) -> int:
	return maxi(1, roundi(float(base_health * Balance.HEALTH_SCALE) * enemy_health_multiplier()))

func scaled_enemy_damage(base_damage: int) -> int:
	return maxi(1, roundi(float(base_damage * Balance.HEALTH_SCALE) * Balance.wave_damage(balance_wave(), difficulty_rank())))

func rare_enemy_spawn_chances() -> Vector2:
	var base := [Vector2(0.01, 0.04), Vector2(0.025, 0.075), Vector2(0.05, 0.15), Vector2(0.10, 0.30)]
	var chance: Vector2 = base[difficulty_rank()]
	var depth := minf(0.12, float(maxi(0, balance_wave() - 1)) * 0.004)
	return Vector2(minf(0.22, chance.x + depth * 0.25), minf(0.55, chance.y + depth * 0.75))

func select_character(character_id: String) -> void:
	if character_id == "bat" and not bool(profile["bat_unlocked"]):
		return
	selected_character = character_id
	set_character_visuals()
	show_screen("character")

func build_gem_inventory() -> void:
	add_title("ГЕМЫ", 26)
	add_label("Общие для героев. Вставляются в открытые гнёзда древа.", 14, Color("aeb6a7"))
	add_label("Шанс при убийстве · обычный 1,5% · мини-босс 10% · сверхредкий 20% · босс 45%", 12, Color("aeb6a7"))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 260
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if profile["gem_inventory"].is_empty():
		var empty := Label.new()
		empty.text = "Гемов пока нет. Они выпадают в забегах."
		list.add_child(empty)
	for gem in profile["gem_inventory"]:
		var label := Label.new()
		var lines: PackedStringArray = []
		for mod in gem["mods"]:
			lines.append(Balance.describe(mod, float(mod.get("value", 0.0))))
		var state := " · В гнезде" if Gems.used_by(profile["tree_sockets"], String(gem["uid"])) else ""
		label.text = "%s · %s%s\n%s" % [String(gem["name"]), String(Gems.RARITY_NAMES[gem["rarity"]]), state, "\n".join(lines)]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_color", Color("d5c293"))
		list.add_child(label)
		var separator := HSeparator.new()
		list.add_child(separator)
	add_button("Назад", func(): show_screen("inventory"))
	hint.text = ""

func open_inventory() -> void:
	inventory_scroll_position = 0
	inventory_selected_uid = get_equipped_weapon_uid(selected_character)
	show_screen("inventory")

func select_inventory_character(character_id: String) -> void:
	if character_id == "bat" and not bool(profile["bat_unlocked"]):
		return
	selected_character = character_id
	inventory_scroll_position = 0
	inventory_selected_uid = get_equipped_weapon_uid(character_id)
	set_character_visuals()
	show_screen("inventory")

func apply_map_environment() -> void:
	if selected_map == "desert":
		sky_material.sky_top_color = Color("5b7584")
		sky_material.sky_horizon_color = Color("d6a56b")
		sky_material.ground_bottom_color = Color("9d754a")
		sky_material.ground_horizon_color = Color("d6a56b")
		environment.ambient_light_color = Color("d3ad79")
		environment.fog_light_color = Color("c89d68")
		environment.fog_density = 0.025
	else:
		sky_material.sky_top_color = Color("111b24")
		sky_material.sky_horizon_color = Color("283129")
		sky_material.ground_bottom_color = Color("111714")
		sky_material.ground_horizon_color = Color("283129")
		environment.ambient_light_color = Color("78877b")
		environment.fog_light_color = Color("303b35")
		environment.fog_density = 0.012

func load_profile() -> void:
	if not FileAccess.file_exists("user://forest_profile.json"):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("user://forest_profile.json"))
	if parsed is Dictionary:
		profile["forest_kills"] = int(parsed.get("forest_kills", 0))
		profile["bat_achievement_ready"] = bool(parsed.get("bat_achievement_ready", false))
		profile["bat_unlocked"] = bool(parsed.get("bat_unlocked", false))
		profile["normal_completed"] = bool(parsed.get("normal_completed", false))
		var stored_difficulty := String(parsed.get("selected_difficulty", "normal"))
		selected_difficulty = stored_difficulty if DIFFICULTY_IDS.has(stored_difficulty) and (stored_difficulty == "normal" or bool(profile["normal_completed"])) else "normal"
		profile["selected_difficulty"] = selected_difficulty
		profile["zombie_meta_xp"] = int(parsed.get("zombie_meta_xp", 0))
		profile["bat_meta_xp"] = int(parsed.get("bat_meta_xp", 0))
		var zombie_talents: Array = parsed.get("zombie_talents", []) if parsed.get("zombie_talents", []) is Array else []
		var bat_talents: Array = parsed.get("bat_talents", []) if parsed.get("bat_talents", []) is Array else []
		if int(parsed.get("talent_schema", 0)) < 1:
			zombie_talents.erase("rotting_stamina")
			bat_talents.erase("echo_followup")
		profile["zombie_talents"] = zombie_talents
		profile["bat_talents"] = bat_talents
		var zombie_weapons: Array = parsed.get("zombie_weapon_collection", []) if parsed.get("zombie_weapon_collection", []) is Array else []
		var bat_weapons: Array = parsed.get("bat_weapon_collection", []) if parsed.get("bat_weapon_collection", []) is Array else []
		profile["zombie_weapon_collection"] = sanitize_weapon_collection(zombie_weapons, "zombie")
		profile["bat_weapon_collection"] = sanitize_weapon_collection(bat_weapons, "bat")
		profile["zombie_equipped_weapon"] = String(parsed.get("zombie_equipped_weapon", ""))
		profile["bat_equipped_weapon"] = String(parsed.get("bat_equipped_weapon", ""))
		profile["zombie_equipped_weapon"] = migrate_equipped_weapon("zombie", String(profile["zombie_equipped_weapon"]))
		profile["bat_equipped_weapon"] = migrate_equipped_weapon("bat", String(profile["bat_equipped_weapon"]))
		var migrated := TreeProfile.migrate(parsed)
		for key in ["tree_schema", "tree_allocations", "tree_sockets", "gem_inventory"]:
			profile[key] = migrated[key]
		for hero in ["zombie", "bat"]:
			profile[hero + "_meta_xp"] = int(profile[hero + "_meta_xp"]) + int(migrated["refund"][hero])
			profile[hero + "_talents"] = []
		profile["talent_schema"] = 2
		save_profile()

func item_affix_data(id: String) -> Dictionary:
	return Balance.AFFIXES.get(id, WEAPON_AFFIXES.get(id, {}))

func roll_weapon_instance(base_id: String, uid: String = "", previous: Dictionary = {}, item_level: int = 1) -> Dictionary:
	var base: Dictionary = WEAPON_DATA[base_id]
	var rarity := String(base["rarity"])
	var tier := 0 if rarity == "common" else (1 if rarity == "rare" else 2)
	var character_id := String(base["character"])
	var affixes: Array = []
	var used: Array = []
	for slot in range(tier + 1):
		var wanted_tier := mini(slot, clampi(item_level - 1, 0, 2))
		var pool: Array[String] = []
		for key in Balance.AFFIXES:
			var data: Dictionary = Balance.AFFIXES[key]
			if int(data["tier"]) == wanted_tier and not used.has(key) and is_affix_compatible(String(key), character_id):
				pool.append(String(key))
		if pool.is_empty(): continue
		var previous_affixes: Array = previous.get("affixes", [])
		if pool.size() > 1 and slot < previous_affixes.size():
			pool.erase(String(previous_affixes[slot].get("id", "")))
		var key := pool[round_rng.randi_range(0, pool.size() - 1)]
		var data: Dictionary = Balance.AFFIXES[key]
		var value := round_rng.randf_range(float(data["min"]), float(data["max"]))
		if String(data["stat"]) in ["health", "armor", "life_on_kill"] or (String(data["stat"]) == "damage" and String(data["type"]) == "flat"):
			value = roundf(value)
		else: value = snappedf(value, 0.01)
		affixes.append({"id": key, "value": value})
		used.append(key)
	var passive_pool: Array[String] = []
	for key in WEAPON_PASSIVES:
		var data: Dictionary = WEAPON_PASSIVES[key]
		if int(data["tier"]) == tier and String(data.get("character", character_id)) == character_id:
			passive_pool.append(String(key))
	if passive_pool.size() > 1: passive_pool.erase(String(previous.get("passive", "")))
	var passive := passive_pool[round_rng.randi_range(0, passive_pool.size() - 1)] if not passive_pool.is_empty() else "siphon"
	if uid.is_empty():
		weapon_uid_counter += 1
		uid = "%s_%s_%s" % [Time.get_ticks_usec(), round_rng.randi(), weapon_uid_counter]
	return {"uid": uid, "base_id": base_id, "item_level": item_level, "affixes": affixes, "passive": passive}

func sanitize_weapon_collection(items: Array, character_id: String) -> Array:
	var cleaned: Array = []
	var seen: Array = []
	for index in range(items.size()):
		var item = items[index]
		var base_id := String(item.get("base_id", "")) if item is Dictionary else String(item)
		if not WEAPON_DATA.has(base_id) or String(WEAPON_DATA[base_id]["character"]) != character_id: continue
		if item is Dictionary:
			var uid := String(item.get("uid", ""))
			if uid.is_empty() or seen.has(uid): continue
			var valid_affixes: Array = []
			var raw_affixes = item.get("affixes", [])
			if raw_affixes is Array:
				for affix in raw_affixes:
					if affix is Dictionary and not item_affix_data(String(affix.get("id", ""))).is_empty():
						valid_affixes.append({"id": String(affix["id"]), "value": float(affix.get("value", 0.0))})
			var passive := String(item.get("passive", ""))
			if not WEAPON_PASSIVES.has(passive): passive = "siphon"
			cleaned.append({"uid": uid, "base_id": base_id, "item_level": maxi(1, int(item.get("item_level", 1))), "affixes": valid_affixes, "passive": passive})
			seen.append(uid)
		else:
			var uid := "legacy_%s_%d" % [character_id, index]
			cleaned.append(roll_weapon_instance(base_id, uid))
			seen.append(uid)
	return cleaned

func get_weapon_collection(character_id: String) -> Array:
	return profile["zombie_weapon_collection"] if character_id == "zombie" else profile["bat_weapon_collection"]

func find_weapon_instance(character_id: String, uid: String) -> Dictionary:
	for item in get_weapon_collection(character_id):
		if item is Dictionary and String(item.get("uid", "")) == uid: return item
	return {}

func get_equipped_weapon_uid(character_id: String) -> String:
	return String(profile["zombie_equipped_weapon"] if character_id == "zombie" else profile["bat_equipped_weapon"])

func get_equipped_weapon_id(character_id: String) -> String:
	return String(find_weapon_instance(character_id, get_equipped_weapon_uid(character_id)).get("base_id", ""))

func migrate_equipped_weapon(character_id: String, old_id: String) -> String:
	if not find_weapon_instance(character_id, old_id).is_empty(): return old_id
	for item in get_weapon_collection(character_id):
		if String(item["base_id"]) == old_id: return String(item["uid"])
	return ""

func weapon_ids_for_character(character_id: String) -> Array[String]:
	var result: Array[String] = []
	for weapon_id in WEAPON_DATA:
		if String(WEAPON_DATA[weapon_id].character) == character_id:
			result.append(String(weapon_id))
	return result

func get_weapon_display_name(weapon_id: String, include_rarity: bool = true) -> String:
	if weapon_id.is_empty() or not WEAPON_DATA.has(weapon_id):
		return "Врождённые когти" if selected_character == "zombie" else "Врождённые крылья"
	var weapon: Dictionary = WEAPON_DATA[weapon_id]
	if not include_rarity:
		return String(weapon.name)
	return "%s · %s" % [String(WEAPON_RARITY_NAMES[weapon.rarity]), String(weapon.name)]

func equip_character_weapon(character_id: String, uid: String) -> void:
	if character_id not in ["zombie", "bat"]: return
	if not uid.is_empty() and find_weapon_instance(character_id, uid).is_empty(): return
	var equipped_key := "zombie_equipped_weapon" if character_id == "zombie" else "bat_equipped_weapon"
	profile[equipped_key] = uid
	inventory_selected_uid = uid
	save_profile()
	apply_equipped_weapon_visuals(zombie_visual, "zombie")
	apply_equipped_weapon_visuals(bat_visual, "bat")
	show_screen("inventory")

func save_profile() -> void:
	profile_save_pending = false
	profile_save_clock = 0.0
	var file := FileAccess.open("user://forest_profile.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(profile))

func award_meta_experience(character_id: String, amount: int) -> void:
	if amount <= 0 or (character_id != "zombie" and character_id != "bat"):
		return
	var key := "zombie_meta_xp" if character_id == "zombie" else "bat_meta_xp"
	profile[key] = int(profile[key]) + amount
	if current_round >= 1 and (current_round <= 4 or swarm_active):
		run_meta_xp_earned += amount
	profile_save_pending = true
	if screen == "talents" and talent_tree_character == character_id:
		show_screen("talents")
	if screen == "developer":
		show_screen("developer")

func show_talent_tree(character_id: String) -> void:
	talent_tree_character = "bat" if character_id == "bat" else "zombie"
	show_screen("talents")

func build_talent_tree_screen(_view_size: Vector2) -> void:
	tree_screen = TalentScreen.new()
	tree_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree_screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_screen.node_action.connect(handle_tree_node)
	tree_screen.gem_action.connect(set_socket_gem)
	tree_screen.back_requested.connect(func(): show_screen("menu"))
	content.add_child(tree_screen)
	refresh_tree_screen()

func change_tree_hero(hero: String) -> void:
	if hero not in ["zombie", "bat"]: return
	talent_tree_character = hero
	refresh_tree_screen()

func refresh_tree_screen() -> void:
	if not is_instance_valid(tree_screen): return
	var hero := talent_tree_character
	var gems_for_display: Array = []
	for gem in profile["gem_inventory"]:
		var copy: Dictionary = gem.duplicate()
		copy["in_use"] = Gems.used_by(profile["tree_sockets"], String(gem.get("uid", "")))
		gems_for_display.append(copy)
	tree_screen.refresh(hero, profile["tree_allocations"][hero], profile["tree_sockets"][hero], gems_for_display, int(profile[hero + "_meta_xp"]))

func handle_tree_node(id: String, button: int) -> void:
	if not tree_graph["nodes"].has(id): return
	if button == MOUSE_BUTTON_LEFT and id in TalentCatalog.STARTS.values():
		change_tree_hero("zombie" if id == TalentCatalog.STARTS["zombie"] else "bat")
		return
	var hero := talent_tree_character
	var node: Dictionary = tree_graph["nodes"][id]
	if not TalentCatalog.is_allowed(tree_graph["nodes"], TalentCatalog.STARTS[hero], id):
		tree_screen.notice("Этот узел доступен другому герою. Нажми на его начало.")
		return
	var owned: Array = profile["tree_allocations"][hero]
	var start: String = TalentCatalog.STARTS[hero]
	var xp_key := hero + "_meta_xp"
	if button == MOUSE_BUTTON_RIGHT:
		if not TalentCatalog.can_refund(tree_links, start, owned, id):
			if owned.has(id): tree_screen.notice("Нельзя вернуть узел, пока от него зависят другие открытые узлы.")
			return
		owned.erase(id)
		profile["tree_sockets"][hero].erase(id)
		profile[xp_key] = int(profile[xp_key]) + int(node["cost"])
	elif button == MOUSE_BUTTON_LEFT:
		if owned.has(id) and String(node["type"]) == "socket":
			tree_screen.choose_gem(id)
			return
		if not TalentCatalog.can_buy(tree_links, start, owned, id, tree_graph["nodes"]):
			if not owned.has(id) and String(node["type"]) != "start":
				tree_screen.notice("Сначала открой соседний узел на пути от начала.")
			return
		if int(profile[xp_key]) < int(node["cost"]):
			tree_screen.notice("Недостаточно мета-опыта. Нужно %d." % int(node["cost"]))
			return
		owned.append(id)
		profile[xp_key] = int(profile[xp_key]) - int(node["cost"])
	else:
		return
	save_profile()
	refresh_tree_screen()

func set_socket_gem(socket_id: String, uid: String) -> void:
	var hero := talent_tree_character
	if not profile["tree_allocations"][hero].has(socket_id): return
	if String(tree_graph["nodes"][socket_id]["type"]) != "socket": return
	var slots: Dictionary = profile["tree_sockets"][hero]
	if uid.is_empty():
		slots.erase(socket_id)
	else:
		if Gems.find_gem(profile["gem_inventory"], uid).is_empty(): return
		if Gems.used_by(profile["tree_sockets"], uid): return
		slots[socket_id] = uid
	save_profile()
	refresh_tree_screen()

func is_affix_compatible(id: String, character_id: String) -> bool:
	var tags: Array = Balance.AFFIXES[id].get("tags", [])
	if tags.has("melee") and character_id != "zombie": return false
	if tags.has("projectile") and character_id != "bat": return false
	return is_balance_affix_unlocked(id, character_id)

func is_balance_affix_unlocked(id: String, character_id: String) -> bool:
	var requirements := {"plating": "n1" if character_id == "zombie" else "n3"}
	if character_id == "zombie":
		requirements["quickening"] = "d4"
		requirements["wide_impact"] = "n2"
	else:
		requirements["critical_force"] = "n4"
		requirements["focused"] = "f4"
	if not requirements.has(id): return true
	return profile["tree_allocations"][character_id].has(requirements[id])

func register_enemy_defeated(map_id: String) -> void:
	if map_id != "forest" or bool(profile["bat_unlocked"]):
		return
	profile["forest_kills"] = int(profile["forest_kills"]) + 1
	if int(profile["forest_kills"]) >= 30 and not bool(profile["bat_achievement_ready"]):
		profile["bat_achievement_ready"] = true
		show_achievement_popup("ДОСТИЖЕНИЕ ВЫПОЛНЕНО", "Победи 30 селян в Готическом лесу. Летучая мышь ждёт в достижениях!")
	profile_save_pending = true

func claim_bat_achievement() -> void:
	if not bool(profile["bat_achievement_ready"]):
		return
	profile["bat_unlocked"] = true
	save_profile()
	show_achievement_popup("НОВЫЙ ГЕРОЙ ОТКРЫТ", "Летучая мышь теперь доступна в выборе персонажа.")
	show_screen("achievements")

func enter_arena() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy): enemy.queue_free()
	for orb in get_tree().get_nodes_in_group("experience_orbs"):
		if is_instance_valid(orb): orb.queue_free()
	for fire in fire_trails:
		if is_instance_valid(fire): fire.queue_free()
	fire_trails.clear()
	for shot in bat_projectiles:
		if is_instance_valid(shot.node): shot.node.queue_free()
	bat_projectiles.clear()
	for shot in stone_projectiles:
		if is_instance_valid(shot.node): shot.node.queue_free()
	stone_projectiles.clear()
	for shot in hostile_projectiles:
		var hostile_node = shot.get("node")
		if is_instance_valid(hostile_node): hostile_node.queue_free()
	hostile_projectiles.clear()
	for tornado in fire_tornadoes:
		if is_instance_valid(tornado): tornado.queue_free()
	fire_tornadoes.clear()
	poison_ticks_remaining = 0
	poison_tick_clock = 0.0
	boss = null
	player_max_health = 80 if selected_character == "bat" else 100
	player_health = player_max_health
	debug_run = false
	run_upgrade_ranks.clear()
	run_combat_modifiers.clear()
	run_armor = 0.0
	run_life_on_kill = 0
	healing_window = 0.0
	healing_used = 0
	combat_numbers_active = 0
	run_curses = 0
	pending_swarm_loot.clear()
	pending_swarm_gems.clear()
	run_extra_projectiles = 0
	regen_fraction = 0.0
	checkpoint_loot_count = 0
	current_level_choices.clear()
	run_attack_rate_multiplier = 1.0
	run_move_bonus = 0.0
	run_magnet_bonus = 0.0
	run_dash_cooldown_multiplier = 1.0
	run_knockback_multiplier = 1.0
	run_echo_bonus = 0.0
	run_projectile_radius_bonus = 0.0
	run_projectile_life_bonus = 0.0
	run_claw_reach_bonus = 0.0
	zombie_hits_since_burst = 0
	weapon_hits_since_burst = 0
	apply_meta_talents_to_run()
	apply_equipped_weapon_to_run()
	zombie_regen_clock = 0.0
	run_meta_xp_earned = 0
	run_damage_dealt = 0
	run_enemies_killed = 0
	run_xp_collected = 0
	run_xp_fraction = 0.0
	run_elapsed = 0.0
	swarm_active = false
	swarm_elapsed = 0.0
	weapon_siphon_clock = 0.0
	character_level = 1
	experience = 0
	experience_to_next_level = 8
	pending_level_choices = 0
	level_choice_open = false
	level_up_overlay.visible = false
	current_round = 1
	round_spawned = 0
	round_kills = 0
	round_slingshot_spawned = 0
	round_dogs_spawned = 0
	round_elapsed = 0.0
	round_spawn_clock = 1.0
	dash_timer = 0.0
	dash_elapsed = 0.0
	dash_cooldown_timer = 0.0
	dash_serial += 1
	player.position = Vector3.ZERO
	player.rotation.y = 0.0
	camera_yaw = 0.0
	camera_pitch = deg_to_rad(32.0)
	show_screen("game")

func apply_meta_talents_to_run() -> void:
	var hero := selected_character
	for id in profile["tree_allocations"][hero]:
		if not tree_graph["nodes"].has(id): continue
		var node: Dictionary = tree_graph["nodes"][id]
		for mod in node.get("mods", []):
			add_combat_modifier(mod)
	for uid in profile["tree_sockets"][hero].values():
		var gem := Gems.find_gem(profile["gem_inventory"], String(uid))
		for mod in gem.get("mods", []):
			add_combat_modifier(mod)
	if hero == "zombie": refresh_run_attack_shapes()

func add_combat_modifier(modifier: Dictionary) -> void:
	if modifier.is_empty(): return
	var stat := String(modifier.get("stat", ""))
	var value := float(modifier.get("value", 0.0))
	var old_speed := Balance.stat_value(1.0, "attack_speed", run_combat_modifiers)
	var old_move := Balance.stat_value(1.0, "move_speed", run_combat_modifiers)
	var old_reach := Balance.stat_value(1.0, "claw_reach", run_combat_modifiers)
	run_combat_modifiers.append(modifier)
	match stat:
		"health":
			var delta := roundi(value)
			player_max_health += delta
			player_health += delta
		"armor": run_armor += value
		"life_on_kill": run_life_on_kill += roundi(value)
		"attack_speed":
			run_attack_rate_multiplier *= Balance.stat_value(1.0, stat, run_combat_modifiers) / maxf(0.01, old_speed)
		"move_speed":
			run_move_bonus = (1.0 + run_move_bonus) * Balance.stat_value(1.0, stat, run_combat_modifiers) / maxf(0.01, old_move) - 1.0
		"claw_reach":
			run_claw_reach_bonus = (1.0 + run_claw_reach_bonus) * Balance.stat_value(1.0, stat, run_combat_modifiers) / maxf(0.01, old_reach) - 1.0
		"extra_projectiles": run_extra_projectiles += roundi(value)
		"cooldown":
			run_dash_cooldown_multiplier = maxf(1.0 - Balance.MAX_COOLDOWN_REDUCTION, 1.0 / Balance.stat_value(1.0, "cooldown", run_combat_modifiers))

func apply_equipped_weapon_to_run() -> void:
	var instance := get_equipped_weapon_instance(selected_character)
	run_weapon_passive = String(instance.get("passive", ""))
	run_weapon_base_id = get_equipped_weapon_id(selected_character)
	if run_weapon_base_id.is_empty() or not WEAPON_DATA.has(run_weapon_base_id):
		if selected_character == "zombie": refresh_run_attack_shapes()
		return
	var weapon: Dictionary = WEAPON_DATA[run_weapon_base_id]
	run_attack_rate_multiplier *= float(weapon.get("attack_rate", 1.0))
	run_claw_reach_bonus += float(weapon.get("reach", 0.0))
	run_knockback_multiplier *= float(weapon.get("knockback", 1.0))
	run_echo_bonus += float(weapon.get("echo", 0.0))
	run_projectile_radius_bonus += float(weapon.get("projectile_radius", 0.0))
	for affix in instance.get("affixes", []):
		var id := String(affix.get("id", ""))
		var value := float(affix.get("value", 0.0))
		var modifier := Balance.modifier_from_affix(id, value)
		if not modifier.is_empty():
			add_combat_modifier(modifier)
			continue
		var data := item_affix_data(id)
		match String(data.get("stat", "")):
			"rate": run_attack_rate_multiplier *= 1.0 + value
			"knockback": run_knockback_multiplier *= 1.0 + value
			"reach": run_claw_reach_bonus += value
			"radius": run_projectile_radius_bonus += value
			"echo": run_echo_bonus += value
			"health":
				player_max_health += roundi(value * 10.0)
				player_health += roundi(value * 10.0)
			"dash": run_dash_cooldown_multiplier *= 1.0 - value
			"move": run_move_bonus += value
			"magnet": run_magnet_bonus += value
			"flight": run_projectile_life_bonus += value
	# Legendary rules change the attack pattern and carry a damage trade-off.
	if run_weapon_base_id == "bat_blood_moon":
		add_combat_modifier({"stat": "damage", "type": "more", "value": -0.30, "tags": ["projectile"]})
	elif run_weapon_base_id == "zombie_grave_talons":
		add_combat_modifier({"stat": "damage", "type": "more", "value": -0.15, "tags": ["melee"]})
	if selected_character == "zombie": refresh_run_attack_shapes()

func get_equipped_weapon_instance(character_id: String) -> Dictionary:
	return find_weapon_instance(character_id, get_equipped_weapon_uid(character_id))

func equipped_weapon_passive() -> String:
	return run_weapon_passive


func add_title(text: String, size: int) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("e4e6d9"))
	content.add_child(label)

func add_label(text: String, size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	content.add_child(label)

func add_spacer(height: float) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = height
	content.add_child(spacer)

func add_button(text: String, action: Callable, button_parent: Control = null) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 44)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color("edf0e3"))
	button.add_theme_stylebox_override("normal", button_style(Color("29362f")))
	button.add_theme_stylebox_override("hover", button_style(Color("3b4b3e")))
	button.add_theme_stylebox_override("pressed", button_style(Color("566347")))
	button.pressed.connect(action)
	if button_parent == null:
		content.add_child(button)
	else:
		button_parent.add_child(button)
	return button

func weapon_slot_texture(base_id: String) -> Texture2D:
	if weapon_icon_cache.has(base_id): return weapon_icon_cache[base_id]
	var art := {
		"zombie_iron_claws": '<path fill="#646c68" d="M5 19h21v6H5z"/><path fill="#b9c3ba" d="M6 19l1-12 4 9 2 3zm7 0 2-15 4 12 1 3zm7 0 3-13 3 12z"/><path fill="#d2a860" d="M8 21h3v2H8zm11 0h3v2h-3z"/>',
		"zombie_bone_sickles": '<path fill="#927c55" d="M5 20h22v5H5z"/><path fill="#e2d5a9" d="M6 20l-1-8 5-7 5-2-5 7-1 7zm8 0 1-10 5-7 5-1-5 7-3 10zm8 0 2-9 5-5-3 10z"/>',
		"zombie_grave_talons": '<path fill="#49404a" d="M4 19h24v7H4z"/><path fill="#c69b52" d="M5 19l1-9 4-5-2 12zm6 0 2-12 4-5-2 15zm7 0 3-11 5-5-4 14zm6 0 3-8 3-3-3 11z"/><path fill="#d64352" d="M13 21h6v3h-6z"/>',
		"bat_dusk_membranes": '<path fill="#75628b" d="M3 8l11 6 2 12-5-5-4 2-1-7zM29 8l-11 6-2 12 5-5 4 2 1-7z"/><path fill="#c3b4cf" d="M3 8l12 6 1 8-3-7zm26 0-12 6-1 8 3-7z"/>',
		"bat_bone_swarm": '<path fill="#5e526e" d="M2 6l12 7 2 13-5-5-4 2-2-8zm28 0-12 7-2 13 5-5 4 2 2-8z"/><path fill="#d2c3ad" d="M2 6l13 7 1 9-3-8zm28 0-13 7-1 9 3-8zM7 12l5 8-2-7zm18 0-5 8 2-7z"/>',
		"bat_blood_moon": '<path fill="#70334e" d="M2 5l12 7 2 15-5-6-4 2-2-8zm28 0-12 7-2 15 5-6 4 2 2-8z"/><path fill="#dfb66b" d="M2 5l13 7 1 10-3-9zm28 0-13 7-1 10 3-9zM6 12l6 9-2-8zm20 0-6 9 2-8z"/><path fill="#f35d6b" d="M14 13h4v5h-4z"/>'
	}
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32" shape-rendering="crispEdges">' + String(art.get(base_id, "")) + '</svg>'
	var image := Image.new()
	image.load_svg_from_string(svg)
	var texture := ImageTexture.create_from_image(image)
	weapon_icon_cache[base_id] = texture
	return texture

func weapon_instance_name(item: Dictionary) -> String:
	var base: Dictionary = WEAPON_DATA.get(String(item.get("base_id", "")), {})
	var affixes: Array = item.get("affixes", [])
	if affixes.is_empty(): return String(base.get("name", "Оружие"))
	var first: Dictionary = item_affix_data(String(affixes[0].get("id", "")))
	return String(base.get("name", "Оружие")) + " · " + String(first.get("name", ""))

func weapon_affix_text(affix: Dictionary) -> String:
	var id := String(affix.get("id", ""))
	var data := item_affix_data(id)
	if data.is_empty(): return ""
	var value := float(affix.get("value", 0.0))
	if data.has("type"): return Balance.describe(data, value)
	if String(data["stat"]) == "health": return "+%d HP · %s" % [roundi(value * 10.0), String(data["name"])]
	return "+%d%% · %s" % [roundi(value * 100.0), String(data["name"])]

func select_inventory_weapon(uid: String) -> void:
	if is_instance_valid(inventory_scroll): inventory_scroll_position = inventory_scroll.scroll_vertical
	inventory_selected_uid = uid
	show_screen("inventory")

func build_personal_weapon_inventory(character_id: String) -> void:
	add_label("СУМКА ОРУЖИЯ", 15, Color("d5c293"))
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", button_style(Color("18211d")))
	content.add_child(box)
	var scroll := ScrollContainer.new()
	inventory_scroll = scroll
	scroll.custom_minimum_size = Vector2(0, 150)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	scroll.set_deferred("scroll_vertical", inventory_scroll_position)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)
	var innate := Button.new()
	innate.text = "База"
	innate.custom_minimum_size = Vector2(58, 48)
	innate.tooltip_text = "Врождённое оружие"
	if inventory_selected_uid.is_empty(): innate.add_theme_stylebox_override("normal", button_style(Color("414b35")))
	innate.pressed.connect(select_inventory_weapon.bind(""))
	grid.add_child(innate)
	for item in get_weapon_collection(character_id):
		var uid := String(item["uid"])
		var base: Dictionary = WEAPON_DATA[String(item["base_id"])]
		var color: Color = WEAPON_RARITY_COLORS[String(base["rarity"])]
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(58, 48)
		slot.icon = weapon_slot_texture(String(item["base_id"]))
		slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.tooltip_text = weapon_instance_name(item) + (" · Экипировано" if get_equipped_weapon_uid(character_id) == uid else "")
		slot.add_theme_color_override("font_color", color)
		var style := button_style(Color("414b35") if inventory_selected_uid == uid else Color("29362f"))
		style.border_color = color
		style.set_border_width_all(2)
		slot.add_theme_stylebox_override("normal", style)
		slot.pressed.connect(select_inventory_weapon.bind(uid))
		grid.add_child(slot)
	for index in range(maxi(0, 15 - grid.get_child_count())):
		grid.add_child(make_empty_inventory_slot(48))
	var selected := find_weapon_instance(character_id, inventory_selected_uid)
	if selected.is_empty():
		add_label("Врождённые когти" if character_id == "zombie" else "Врождённые крылья", 14, Color("d5c293"))
	else:
		var base: Dictionary = WEAPON_DATA[String(selected["base_id"])]
		add_label("%s · %s" % [String(WEAPON_RARITY_NAMES[String(base["rarity"])]), weapon_instance_name(selected)], 14, WEAPON_RARITY_COLORS[String(base["rarity"])])
		var lines: Array[String] = ["Уровень предмета %d" % int(selected.get("item_level", 1)), "Основа · " + String(base["effect"])]
		for affix in selected["affixes"]: lines.append(weapon_affix_text(affix))
		var passive: Dictionary = WEAPON_PASSIVES[String(selected["passive"])]
		lines.append(String(passive["name"]) + " · " + String(passive["description"]))
		var detail := Label.new()
		detail.text = "\n".join(lines)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		detail.add_theme_font_size_override("font_size", 12)
		content.add_child(detail)
	var equip := add_button("Экипировано" if get_equipped_weapon_uid(character_id) == inventory_selected_uid else "Экипировать", func(): equip_character_weapon(character_id, inventory_selected_uid))
	equip.disabled = get_equipped_weapon_uid(character_id) == inventory_selected_uid

func button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("596b58")
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	return style

func _physics_process(delta: float) -> void:
	if profile_save_pending:
		profile_save_clock += delta
		if profile_save_clock >= 2.0: save_profile()
	update_enemy_hit_feedback(delta)
	update_blood_sprays(delta)
	update_fire_trails(delta)
	if screen != "game":
		return
	if level_choice_open:
		update_hud()
		return
	if red_flash_timer > 0.0:
		red_flash_timer = maxf(0.0, red_flash_timer - delta)
		set_player_red_flash(red_flash_timer > 0.0)
	if selected_character == "zombie":
		zombie_regen_clock += delta
		if zombie_regen_clock >= 4.0 and player_health < player_max_health:
			regen_fraction += 10.0 * delta
			var recovered := floori(regen_fraction)
			if recovered > 0:
				player_health = mini(player_max_health, player_health + recovered)
				regen_fraction -= recovered
	run_elapsed += delta
	healing_window += delta
	if healing_window >= 1.0:
		healing_window = 0.0
		healing_used = 0
	update_combat_status(delta)
	if screen != "game": return
	weapon_siphon_clock = maxf(0.0, weapon_siphon_clock - delta)
	dash_cooldown_timer = maxf(0.0, dash_cooldown_timer - delta)
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move := Basis(Vector3.UP, camera_yaw) * Vector3(input.x, 0, input.y)
	var dash_was_active := dash_timer > 0.0
	if dash_was_active:
		dash_elapsed += delta
		dash_timer = maxf(0.0, dash_timer - delta)
		player.velocity = dash_direction * DASH_SPEED
		update_dash_pose()
	else:
		player.velocity = move * WALK_SPEED * (1.0 + run_move_bonus)
	player.move_and_slide()
	if dash_was_active and dash_timer <= 0.0:
		reset_dash_pose()
	var nearest_target := find_enemy_nearby()
	if dash_was_active:
		pass
	elif attack_busy and nearest_target != null:
		var toward_target: Vector3 = nearest_target.global_position - player.global_position
		if toward_target.length_squared() > 0.001:
			var attack_facing := atan2(-toward_target.x, -toward_target.z)
			player.rotation.y = lerp_angle(player.rotation.y, attack_facing, TURN_SPEED * 1.8 * delta)
	elif move.length() > 0.05:
		var target_rotation := atan2(-move.x, -move.z)
		player.rotation.y = lerp_angle(player.rotation.y, target_rotation, TURN_SPEED * delta)
	if not dash_was_active and not attack_busy:
		if nearest_target != null:
			begin_attack(nearest_target)
	update_camera()
	update_bat_projectiles(delta)
	update_stone_projectiles(delta)
	update_hostile_projectiles(delta)
	update_fire_tornadoes(delta)
	update_player_poison(delta)
	update_experience_orbs(delta)
	poll_active_claw_collisions()
	update_waves(delta)
	update_peasants(delta)
	update_boss(delta)
	update_hud()

func find_enemy_nearby() -> Node3D:
	var nearest: Node3D
	var attack_range := 11.5 if selected_character == "bat" else AUTO_ATTACK_RANGE
	var nearest_distance_squared := (attack_range + 0.001) * (attack_range + 0.001)
	var player_position: Vector3 = player.global_position
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not (candidate is Node3D) or not is_instance_valid(candidate):
			continue
		var distance_squared := player_position.distance_squared_to(candidate.global_position)
		if distance_squared < nearest_distance_squared:
			nearest_distance_squared = distance_squared
			nearest = candidate
	return nearest

func update_camera() -> void:
	if screen == "character":
		var focus := player.global_position + Vector3(4.3, 1.0, 0)
		camera.global_position = focus + Vector3(0, 2.45, -6.7)
		camera.look_at(focus, Vector3.UP)
	else:
		var distance := camera_distance
		var ring := cos(camera_pitch) * distance
		var offset := Vector3(sin(camera_yaw) * ring, sin(camera_pitch) * distance, cos(camera_yaw) * ring)
		camera.global_position = player.global_position + offset
		camera.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)

func start_dash() -> void:
	if screen != "game" or level_choice_open or dash_timer > 0.0 or dash_cooldown_timer > 0.0:
		return
	if is_instance_valid(attack_animation_tween):
		attack_animation_tween.kill()
	attack_animation_tween = null
	attack_busy = false
	left_claw.monitoring = false
	right_claw.monitoring = false
	dash_serial += 1
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move := Basis(Vector3.UP, camera_yaw) * Vector3(input.x, 0, input.y)
	if move.length_squared() > 0.01:
		dash_direction = move.normalized()
	else:
		dash_direction = -player.global_transform.basis.z
	dash_direction.y = 0.0
	dash_direction = dash_direction.normalized()
	player.rotation.y = atan2(-dash_direction.x, -dash_direction.z)
	dash_timer = DASH_DURATION
	dash_elapsed = 0.0
	dash_cooldown_timer = DASH_COOLDOWN * maxf(1.0 - Balance.MAX_COOLDOWN_REDUCTION, run_dash_cooldown_multiplier)

func update_dash_pose() -> void:
	var progress := clampf(dash_elapsed / DASH_DURATION, 0.0, 1.0)
	var impact := sin(progress * PI)
	if selected_character == "zombie":
		var lean := -0.68
		var crouch := -0.34
		var arm_reach := 0.86
		var arm_pump := 0.38
		match ZOMBIE_DASH_VARIANT:
			1:
				# Variant 1: a higher shoulder-led burst.
				lean = -0.40
				crouch = -0.18
				arm_reach = 0.58
				arm_pump = 0.24
			2:
				# Variant 2: a deeper two-claw pounce.
				lean = -0.90
				crouch = -0.40
				arm_reach = 1.02
				arm_pump = 0.52
		var stride := sin(dash_elapsed * 21.0)
		zombie_visual.position = Vector3(0, crouch * impact, 0)
		zombie_visual.rotation = Vector3(lean * impact, 0, sin(dash_elapsed * 11.0) * 0.035 * impact)
		left_arm.rotation = Vector3(arm_reach + stride * arm_pump, -0.08, -0.58)
		right_arm.rotation = Vector3(arm_reach - stride * arm_pump, 0.08, 0.58)
		return
	var dive := -0.68
	var wing_force := 0.88
	var body_drop := -0.11
	match BAT_DASH_VARIANT:
		0:
			# Variant 0: a broad, power-flap charge.
			dive = -0.43
			wing_force = 1.10
			body_drop = -0.04
		1:
			# Variant 1: a flatter, nearly silent glide.
			dive = -0.82
			wing_force = 0.20
			body_drop = -0.10
	var wing_cycle := sin(dash_elapsed * 18.0)
	var wing_spread := 0.16 + wing_force * (0.50 + wing_cycle * 0.50)
	bat_visual.position = Vector3(0, body_drop * impact, 0)
	bat_visual.rotation = Vector3(dive * impact, 0, sin(dash_elapsed * 10.0) * 0.045 * impact)
	bat_left_wing.rotation.z = -wing_spread
	bat_right_wing.rotation.z = wing_spread

func reset_dash_pose() -> void:
	dash_timer = 0.0
	dash_elapsed = 0.0
	zombie_visual.position = Vector3.ZERO
	zombie_visual.rotation = Vector3.ZERO
	left_arm.rotation = Vector3(0, 0, -0.44)
	right_arm.rotation = Vector3(0, 0, 0.44)
	bat_visual.position = Vector3.ZERO
	bat_visual.rotation = Vector3.ZERO
	bat_left_wing.rotation = Vector3.ZERO
	bat_right_wing.rotation = Vector3.ZERO

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		return
	match screen:
		"developer":
			close_developer_window()
		"game":
			show_screen("pause")
		"pause":
			show_screen("game")
		"debug_start":
			show_screen("developer")
		"talents":
			show_screen("menu")
		"inventory":
			show_screen("menu")
		"gems":
			show_screen("inventory")
		_:
			return
	get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			if screen == "developer":
				close_developer_window()
			else:
				open_developer_window()
			return
	if screen != "game": return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		start_dash()
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_distance = maxf(5.5, camera_distance - 1.0)
			update_camera()
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_distance = minf(24.0, camera_distance + 1.0)
			update_camera()
			return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		orbiting_camera = event.pressed
		return
	if event is InputEventMouseMotion and orbiting_camera:
		camera_yaw -= event.relative.x * 0.006
		camera_pitch = clampf(camera_pitch + event.relative.y * 0.005, deg_to_rad(12.0), deg_to_rad(68.0))
		update_camera()
		return

func begin_attack(target: Node3D) -> void:
	if attack_busy or screen != "game":
		return
	attack_busy = true
	attack_target = target
	var facing := target.global_position - player.global_position
	if facing.length_squared() > 0.001:
		player.rotation.y = atan2(-facing.x, -facing.z)
	if selected_character == "bat":
		await perform_bat_flap()
		await get_tree().create_timer(0.62 / run_attack_rate_multiplier).timeout
		attack_busy = false
		return
	var current := attack_index
	attack_index = 1 - attack_index
	await perform_swipe(current)
	await get_tree().create_timer(SWIPE_GAP / run_attack_rate_multiplier).timeout
	await perform_swipe(1 - current)
	await get_tree().create_timer(maxf(0.0, SWIPE_COOLDOWN - SWIPE_GAP) / run_attack_rate_multiplier).timeout
	attack_busy = false

func perform_swipe(which: int) -> void:
	if screen != "game":
		return
	play_random_attack_sound()
	swing_serial += 1
	var serial := swing_serial
	var arm: Node3D = left_arm if which == 0 else right_arm
	var claw: Area3D = left_claw if which == 0 else right_claw
	var start := arm.rotation
	# Three trajectories: uppercut, wide front rake, and direct thrust.
	# The wide front rake keeps both claws in the target lane during follow-through.
	var variant := 1
	var side := -1.0 if which == 0 else 1.0
	var windup: Vector3
	var strike: Vector3
	var follow: Vector3
	match variant:
		0:
			windup = Vector3(0.20, side * 0.65, side * 0.22)
			strike = Vector3(1.42, -side * 0.20, -side * 0.12)
			follow = Vector3(1.25, -side * 0.38, -side * 0.08)
		2:
			windup = Vector3(0.70, side * 0.42, side * 0.15)
			strike = Vector3(0.72, -side * 0.25, -side * 0.10)
			follow = Vector3(0.66, -side * 0.34, -side * 0.08)
		_:
			windup = Vector3(0.76, side * 1.02, side * 0.14)
			strike = Vector3(0.78, -side * 0.88, -side * 0.12)
			follow = Vector3(0.70, -side * 1.02, -side * 0.14)
	var tween := create_tween()
	attack_animation_tween = tween
	var duration_scale := 1.0 / run_attack_rate_multiplier
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(arm, "rotation", windup, 0.18 * duration_scale)
	tween.tween_callback(func(): activate_claw(claw, serial))
	tween.tween_property(arm, "rotation", strike, 0.34 * duration_scale)
	tween.tween_property(arm, "rotation", follow, 0.14 * duration_scale)
	tween.tween_callback(func(): deactivate_claw(claw))
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(arm, "rotation", start, 0.20 * duration_scale)
	await tween.finished

func perform_bat_flap() -> void:
	play_random_attack_sound()
	var flap := create_tween()
	attack_animation_tween = flap
	flap.set_trans(Tween.TRANS_CUBIC)
	flap.set_ease(Tween.EASE_IN_OUT)
	var duration_scale := 1.0 / run_attack_rate_multiplier
	flap.tween_property(bat_left_wing, "rotation:z", -1.05, 0.27 * duration_scale)
	flap.parallel().tween_property(bat_right_wing, "rotation:z", 1.05, 0.27 * duration_scale)
	flap.tween_callback(launch_small_bat)
	flap.tween_property(bat_left_wing, "rotation:z", 0.68, 0.31 * duration_scale)
	flap.parallel().tween_property(bat_right_wing, "rotation:z", -0.68, 0.31 * duration_scale)
	flap.tween_property(bat_left_wing, "rotation:z", 0.0, 0.28 * duration_scale)
	flap.parallel().tween_property(bat_right_wing, "rotation:z", 0.0, 0.28 * duration_scale)
	await flap.finished

func launch_small_bat() -> void:
	var current_dash_serial := dash_serial
	var direction := -player.global_transform.basis.z.normalized()
	var equipped_weapon := run_weapon_base_id
	var base_count := 3 if equipped_weapon_passive() == "blood_flock" else (int(WEAPON_DATA[equipped_weapon].get("volley", 1)) if not equipped_weapon.is_empty() and WEAPON_DATA.has(equipped_weapon) else 1)
	var volley_count := maxi(1, base_count + run_extra_projectiles)
	for i in range(volley_count):
		var angle := (float(i) - float(volley_count - 1) * 0.5) * 0.16
		launch_bat_projectile(direction.rotated(Vector3.UP, angle))
	var echo_chance := 0.15 + run_echo_bonus
	if echo_chance <= 0.0 or round_rng.randf() >= minf(0.45, echo_chance):
		return
	await get_tree().create_timer(0.3).timeout
	if screen != "game" or selected_character != "bat" or dash_serial != current_dash_serial:
		return
	var target := find_bat_followup_target()
	if not is_instance_valid(target):
		return
	var follow_direction: Vector3 = target.global_position + Vector3(0, 0.9, 0) - (player.global_position + Vector3(0, 1.1, 0))
	if follow_direction.length_squared() > 0.001:
		launch_bat_projectile(follow_direction.normalized())

func find_bat_followup_target() -> Node3D:
	var nearest: Node3D
	var nearest_distance_squared := INF
	var player_position: Vector3 = player.global_position
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not (candidate is Node3D) or not is_instance_valid(candidate) or candidate.is_queued_for_deletion():
			continue
		var distance_squared := player_position.distance_squared_to(candidate.global_position)
		if distance_squared > 23.0 * 23.0:
			continue
		if distance_squared < nearest_distance_squared:
			nearest = candidate
			nearest_distance_squared = distance_squared
	return nearest

func launch_bat_projectile(direction: Vector3) -> void:
	var projectile := Node3D.new()
	projectile.name = "SmallBatProjectile"
	var equipped_weapon := run_weapon_base_id
	var projectile_color := Color("252234")
	if not equipped_weapon.is_empty() and WEAPON_DATA.has(equipped_weapon):
		match String(WEAPON_DATA[equipped_weapon].rarity):
			"rare": projectile_color = Color("54496e")
			"legendary": projectile_color = Color("601f37")
	var fur := shared_material(projectile_color, 0.78)
	add_ball(projectile, Vector3.ZERO, Vector3(0.22, 0.16, 0.22), fur)
	add_ball(projectile, Vector3(0, 0.12, -0.12), Vector3(0.14, 0.12, 0.13), fur)
	var projectile_wing_color := projectile_color.lightened(0.18)
	var projectile_wing_material := shared_material(projectile_wing_color, 0.82)
	make_bat_wing(projectile, true, projectile_wing_material).scale = Vector3.ONE * 0.32
	make_bat_wing(projectile, false, projectile_wing_material).scale = Vector3.ONE * 0.32
	var hitbox := Area3D.new()
	hitbox.name = "ProjectileHitbox"
	hitbox.collision_layer = 0
	hitbox.collision_mask = 3
	var shape_node := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	# A slightly wider contact volume follows the small bat's visible body and
	# reaches the low dog collider while still requiring physical overlap.
	shape.radius = 0.45 * (1.0 + run_projectile_radius_bonus)
	shape_node.shape = shape
	hitbox.add_child(shape_node)
	projectile.add_child(hitbox)
	var collision_query := PhysicsShapeQueryParameters3D.new()
	collision_query.shape = shape
	collision_query.collision_mask = hitbox.collision_mask
	collision_query.collide_with_bodies = true
	collision_query.collide_with_areas = true
	collision_query.exclude = [player.get_rid()]
	add_child(projectile)
	projectile.global_position = player.global_position + Vector3(0, 0.88, 0) + direction * 0.9
	projectile.look_at(projectile.global_position + direction, Vector3.UP)
	hitbox.body_entered.connect(_on_projectile_body_entered.bind(projectile))
	hitbox.area_entered.connect(_on_projectile_area_entered.bind(projectile))
	bat_projectiles.append({"node": projectile, "direction": direction, "life": 1.45 * (1.0 + run_projectile_life_bonus), "hits": [], "collision_query": collision_query})

func update_bat_projectiles(delta: float) -> void:
	for i in range(bat_projectiles.size() - 1, -1, -1):
		var shot: Dictionary = bat_projectiles[i]
		var projectile: Node3D = shot.node
		if not is_instance_valid(projectile):
			bat_projectiles.remove_at(i)
			continue
		var previous_position := projectile.global_position
		projectile.global_position += shot.direction * 16.0 * delta
		poll_bat_projectile_collisions(projectile, previous_position, shot.collision_query)
		shot.life -= delta
		if shot.life <= 0.0:
			projectile.queue_free()
			bat_projectiles.remove_at(i)
		else:
			bat_projectiles[i] = shot

func poll_bat_projectile_collisions(projectile: Node3D, previous_position: Vector3, query: PhysicsShapeQueryParameters3D) -> void:
	if query == null or query.shape == null:
		return
	# Sample the same sphere along this frame's travel segment so the fast shot
	# cannot tunnel through the low dog collider between physics updates.
	var current_position := projectile.global_position
	var travel_distance := previous_position.distance_to(current_position)
	var sample_count := maxi(1, ceili(travel_distance / 0.30))
	var space_state := get_world_3d().direct_space_state
	for sample_index in range(sample_count + 1):
		var progress := float(sample_index) / float(sample_count)
		var sample_position := previous_position.lerp(current_position, progress)
		query.transform = Transform3D(Basis.IDENTITY, sample_position)
		for hit in space_state.intersect_shape(query, 24):
			var collider = hit.get("collider")
			if collider is Node and collider.is_in_group("enemies"):
				projectile_hit(collider, projectile)

func _on_projectile_body_entered(body: Node3D, projectile: Node3D) -> void:
	projectile_hit(body, projectile)

func _on_projectile_area_entered(area: Area3D, projectile: Node3D) -> void:
	projectile_hit(area, projectile)

func projectile_hit(target: Node, projectile: Node3D) -> void:
	if not target.is_in_group("enemies"):
		return
	for i in range(bat_projectiles.size()):
		var shot: Dictionary = bat_projectiles[i]
		if shot.node != projectile: continue
		var hits: Array = shot.hits
		if target.get_instance_id() in hits: return
		hits.append(target.get_instance_id())
		shot.hits = hits
		bat_projectiles[i] = shot
		damage_enemy(target, Balance.BASE_HIT, "projectile")
		return

func activate_claw(claw: Area3D, serial: int) -> void:
	if screen == "game" and serial == swing_serial:
		claw.monitoring = true
		# Monitoring starts on the active swipe only; overlaps are physical contacts.
		for area in claw.get_overlapping_areas():
			hit_enemy(area, claw, serial)
		for body in claw.get_overlapping_bodies():
			hit_enemy(body, claw, serial)

func deactivate_claw(claw: Area3D) -> void:
	claw.monitoring = false

func _on_claw_area_entered(area: Area3D, claw: Area3D) -> void:
	if claw.monitoring:
		hit_enemy(area, claw, swing_serial)

func _on_claw_body_entered(body: Node3D, claw: Area3D) -> void:
	if claw.monitoring:
		hit_enemy(body, claw, swing_serial)

func hit_enemy(target: Node, claw: Area3D, serial: int) -> void:
	if not target.is_in_group("enemies"):
		return
	var hit_key := "claw_hit_%d_%d" % [serial, get_instance_id()]
	if target.has_meta(hit_key):
		return
	target.set_meta(hit_key, true)
	damage_enemy(target, Balance.BASE_HIT, "melee")
	if selected_character == "zombie" and int(run_upgrade_ranks.get("rot_burst", 0)) > 0:
		zombie_hits_since_burst += 1
		var burst_rank := int(run_upgrade_ranks.get("rot_burst", 0))
		var hits_per_burst := maxi(2, 6 - burst_rank)
		if zombie_hits_since_burst >= hits_per_burst:
			zombie_hits_since_burst = 0
			trigger_rot_burst(target as Node3D, burst_rank)
	if selected_character == "zombie" and (run_weapon_base_id == "zombie_grave_talons" or equipped_weapon_passive() == "grave_echo"):
		weapon_hits_since_burst += 1
		if weapon_hits_since_burst >= 4:
			weapon_hits_since_burst = 0
			trigger_rot_burst(target as Node3D, 1)

func trigger_rot_burst(origin: Node3D, rank: int) -> void:
	if not is_instance_valid(origin):
		return
	var radius := 1.65 + float(rank - 1) * 0.28
	var pulse := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	pulse.mesh = sphere
	var pulse_material := StandardMaterial3D.new()
	pulse_material.albedo_color = Color(0.65, 0.12, 0.16, 0.34)
	pulse_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pulse_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pulse_material.emission_enabled = true
	pulse_material.emission = Color("9f303b")
	pulse.material_override = pulse_material
	add_child(pulse)
	pulse.global_position = origin.global_position + Vector3(0, 0.9, 0)
	pulse.scale = Vector3(0.25, 0.08, 0.25)
	var pulse_tween := create_tween()
	pulse_tween.tween_property(pulse, "scale", Vector3(radius * 2.0, 0.42, radius * 2.0), 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	pulse_tween.tween_callback(pulse.queue_free)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == origin or not (enemy is Node3D) or not is_instance_valid(enemy):
			continue
		var offset: Vector3 = enemy.global_position - origin.global_position
		offset.y = 0.0
		if offset.length_squared() <= radius * radius:
			damage_enemy(enemy, Balance.BASE_HIT, "area", false)

func update_hud() -> void:
	if screen != "game": return
	health_label.text = "Здоровье: %d / %d" % [player_health, player_max_health]
	health_bar.max_value = player_max_health
	health_bar.value = player_health
	xp_label.text = "УРОВЕНЬ %d · ОПЫТ %d / %d" % [character_level, experience, experience_to_next_level]
	xp_bar.max_value = experience_to_next_level
	xp_bar.value = experience
	var difficulty_label := String(DIFFICULTY_NAMES[selected_difficulty])
	if swarm_active:
		round_label.text = "%s · SWARM · Волна %d · %ds · Проклятия %d" % [difficulty_label, current_round, int(swarm_elapsed), run_curses]
	elif current_round <= 3:
		var remaining := maxi(0, ceili(60.0 - round_elapsed))
		round_label.text = "%s · Раунд %d · %02d:%02d · Убито %d" % [difficulty_label, current_round, remaining / 60, remaining % 60, round_kills]
	else:
		round_label.text = "%s · Босс-волна" % difficulty_label
	boss_panel.visible = is_instance_valid(boss)
	if is_instance_valid(boss):
		boss_health_label.text = "%s · %d / %d" % [boss_title, boss_health, boss_max_health]
		boss_health_bar.max_value = boss_max_health
		boss_health_bar.value = boss_health

func swarm_experience(base: int) -> int:
	var value := float(base) * pow(1.08, maxi(0, balance_wave() - 1))
	var whole := floori(value)
	return maxi(1, whole + (1 if round_rng.randf() < value - float(whole) else 0))

func swarm_tier() -> int:
	return int(floor(swarm_elapsed / 5.0)) if swarm_active else 0

func refresh_enemy_scaling(old_wave: int, old_speed: float) -> void:
	var hp_ratio := Balance.wave_hp(balance_wave(), difficulty_rank()) / Balance.wave_hp(old_wave, difficulty_rank())
	var damage_ratio := Balance.wave_damage(balance_wave(), difficulty_rank()) / Balance.wave_damage(old_wave, difficulty_rank())
	var speed_ratio := enemy_speed_multiplier() / maxf(0.01, old_speed)
	for enemy in get_tree().get_nodes_in_group("peasants"):
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion(): continue
		var old_hp := int(enemy.get_meta("health", 20))
		var old_max := int(enemy.get_meta("max_health", 20))
		enemy.set_meta("health", maxi(1, roundi(float(old_hp) * hp_ratio)))
		enemy.set_meta("max_health", maxi(1, roundi(float(old_max) * hp_ratio)))
		enemy.set_meta("contact_damage", maxi(1, roundi(float(enemy.get_meta("contact_damage", 10)) * damage_ratio)))
		enemy.set_meta("move_speed_multiplier", float(enemy.get_meta("move_speed_multiplier", 1.0)) * speed_ratio)

func spawn_wave_enemy() -> void:
	var roll := round_rng.randf()
	# Dogs arrive in round three. Pitchfork peasants remain the most common.
	var dog_chance := 0.26 if current_round >= 3 and selected_map == "forest" else 0.0
	var sling_chance := 0.20 if current_round >= 3 else (0.28 if current_round == 2 else 0.0)
	if roll < dog_chance:
		spawn_dog()
		round_dogs_spawned += 1
	elif roll < dog_chance + sling_chance:
		spawn_peasant(true)
		round_slingshot_spawned += 1
	else:
		spawn_peasant(false)
	round_spawned += 1

func update_waves(delta: float) -> void:
	if current_round < 1: return
	var old_wave := balance_wave()
	var old_speed := enemy_speed_multiplier()
	var old_tier := swarm_tier()
	if swarm_active:
		swarm_elapsed += delta
		if swarm_tier() != old_tier: refresh_enemy_scaling(old_wave, old_speed)
		if is_instance_valid(boss): return
	elif current_round > 3 or is_instance_valid(boss): return
	round_elapsed += delta
	if round_elapsed >= 60.0:
		round_elapsed = 0.0
		current_round += 1
		round_kills = 0
		round_spawned = 0
		round_slingshot_spawned = 0
		round_dogs_spawned = 0
		round_spawn_clock = 0.5
		refresh_enemy_scaling(old_wave, enemy_speed_multiplier())
		if current_round == 4 or (swarm_active and (current_round - 4) % 5 == 0):
			spawn_boss()
			return
	round_spawn_clock -= delta
	if round_spawn_clock > 0.0:
		return
	var active_enemies := get_tree().get_nodes_in_group("enemies").size()
	if active_enemies >= MAX_ACTIVE_ENEMIES:
		# Drop accumulated spawn debt while the arena is full; don't burst-spawn
		# a backlog after a hitch or a long stretch at the enemy cap.
		round_spawn_clock = 0.2
		return
	var base_interval := 2.5 if current_round == 1 else (2.1 if current_round == 2 else 1.7)
	var pressure := 1.0 + float(run_enemies_killed) * 0.025
	var swarm_pressure := 1.0 + float(swarm_tier()) * 0.12
	var interval := base_interval / (enemy_count_multiplier() * pressure * swarm_pressure)
	var desired_batch := 1 + int(floor(float(run_enemies_killed) / 40.0)) + int(floor(float(swarm_tier()) / 4.0))
	var available_slots := MAX_ACTIVE_ENEMIES - active_enemies
	var batch := mini(available_slots, mini(MAX_WAVE_ENEMIES_PER_BATCH, desired_batch))
	for i in range(batch):
		spawn_wave_enemy()
	# One bounded batch per physics tick. Reset the timer instead of carrying
	# negative time forward, which prevents catch-up bursts after a slow frame.
	round_spawn_clock = maxf(0.3, interval) * round_rng.randf_range(0.85, 1.15)

func spawn_edge_position(min_distance: float) -> Vector3:
	var player_dir := Vector2(player.global_position.x, player.global_position.z)
	if player_dir.length() < 0.1: player_dir = Vector2.RIGHT
	player_dir = player_dir.normalized()
	for attempt in range(32):
		var angle := atan2(player_dir.y, player_dir.x) + PI + round_rng.randf_range(-0.75, 0.75)
		var radius := round_rng.randf_range(22.0, 24.0) if selected_map == "forest" else round_rng.randf_range(25.0, 29.0)
		var point := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		if point.distance_to(player.global_position) >= min_distance:
			return point
	return Vector3(-player_dir.x * 23.0, 0, -player_dir.y * 23.0) if selected_map == "forest" else Vector3(-player_dir.x * 27.0, 0, -player_dir.y * 27.0)

func spawn_peasant(use_slingshot: bool = false, is_debug_spawn: bool = false) -> void:
	if selected_map == "desert":
		var snake_spawn := use_slingshot or round_rng.randf() < 0.38
		spawn_desert_mob(snake_spawn, is_debug_spawn)
		return
	# Debug spawns use the same rare roll as naturally spawned fork peasants.
	var can_spawn_rare := not use_slingshot
	var spawn_roll := round_rng.randf() if can_spawn_rare else 1.0
	var rare_chances := rare_enemy_spawn_chances()
	var super_rare_chance := rare_chances.x
	var rare_miniboss_chance := rare_chances.y
	var is_super_rare := can_spawn_rare and spawn_roll < super_rare_chance
	var is_rare_miniboss := can_spawn_rare and spawn_roll >= super_rare_chance and spawn_roll < super_rare_chance + rare_miniboss_chance
	var is_miniboss := is_super_rare or is_rare_miniboss
	var enemy := CharacterBody3D.new()
	enemy.name = "SlingshotPeasant" if use_slingshot else ("DemonForkBoss" if is_super_rare else ("ForkMiniBoss" if is_rare_miniboss else "ShortPitchforkPeasant"))
	enemy.add_to_group("enemies")
	enemy.add_to_group("peasants")
	if is_rare_miniboss:
		enemy.add_to_group("mini_boss")
		enemy.add_to_group("mini_bosses")
	if is_super_rare:
		enemy.add_to_group("super_boss")
		enemy.add_to_group("super_rare_bosses")
	if use_slingshot:
		enemy.add_to_group("slingshot_peasants")
	var base_health := 8 if is_super_rare else (4 if is_rare_miniboss else 2)
	var health := scaled_enemy_health(base_health)
	var available_traits: Array[String] = ["speed", "resurrection", "fire", "bubble", "armor", "venom_guard", "fire_guard"]
	var rare_traits: Array[String] = []
	var ability_count := 2 if is_super_rare else (1 if is_rare_miniboss else 0)
	for i in range(ability_count):
		var trait_index := round_rng.randi_range(0, available_traits.size() - 1)
		rare_traits.append(available_traits[trait_index])
		available_traits.remove_at(trait_index)
	enemy.set_meta("health", health)
	enemy.set_meta("max_health", health)
	enemy.set_meta("experience_tier", "boss" if is_super_rare else ("mini_boss" if is_rare_miniboss else "common"))
	enemy.set_meta("experience_value", swarm_experience(12 if is_super_rare else (5 if is_rare_miniboss else 1)))
	enemy.set_meta("is_miniboss", is_miniboss)
	enemy.set_meta("is_super_rare", is_super_rare)
	enemy.set_meta("rare_traits", rare_traits)
	enemy.set_meta("resurrected", false)
	enemy.set_meta("contact_damage", scaled_enemy_damage(4 if is_super_rare else (2 if is_rare_miniboss else 1)))
	enemy.set_meta("move_speed_multiplier", (1.5 if rare_traits.has("speed") else 1.0) * enemy_speed_multiplier())
	enemy.set_meta("attack_interval", (0.82 if rare_traits.has("speed") else 1.25) / enemy_speed_multiplier())
	enemy.set_meta("fire_trail_clock", 0.0)
	enemy.set_meta("bubble_shield_charged", rare_traits.has("bubble"))
	enemy.set_meta("bubble_shield_recharge", 0.0)
	enemy.set_meta("attack_clock", round_rng.randf_range(0.2, 0.8) / enemy_speed_multiplier())
	enemy.set_meta("is_slingshot", use_slingshot)
	enemy.set_meta("debug_spawn", is_debug_spawn)
	enemy.set_meta("sling_attacking", false)
	var body_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.55
	body_shape.shape = capsule
	body_shape.position.y = 0.77
	enemy.add_child(body_shape)
	make_peasant_variant(enemy, 2, use_slingshot, is_super_rare, rare_traits)
	if is_rare_miniboss:
		enemy.scale = Vector3.ONE * 1.08
	elif is_super_rare:
		enemy.scale = Vector3.ONE * 1.20
	enemy.position = spawn_edge_position(18.0)
	add_child(enemy)

func spawn_desert_mob(is_snake: bool, is_debug_spawn: bool = false) -> void:
	var spawn_roll := round_rng.randf()
	var chances := rare_enemy_spawn_chances()
	var is_super_rare := spawn_roll < chances.x
	var is_rare_miniboss := spawn_roll >= chances.x and spawn_roll < chances.x + chances.y
	var is_miniboss := is_super_rare or is_rare_miniboss
	var special_trait := "double_spit" if is_snake else "sand_aura"
	var available_traits: Array[String] = ["resurrection", "bubble", "speed", "armor", "venom_guard", "fire_guard"]
	var rare_traits: Array[String] = []
	if is_rare_miniboss or is_super_rare:
		rare_traits.append(special_trait)
	if is_super_rare:
		var trait_index := round_rng.randi_range(0, available_traits.size() - 1)
		rare_traits.append(available_traits[trait_index])
	var base_health := 2 if is_snake else 3
	var health := scaled_enemy_health(base_health * (4 if is_super_rare else (2 if is_rare_miniboss else 1)))
	var enemy := CharacterBody3D.new()
	enemy.name = "DesertSerpentBoss" if is_snake and is_super_rare else ("DesertScorpionBoss" if is_super_rare else ("DesertSerpentMiniBoss" if is_snake and is_rare_miniboss else ("DesertScorpionMiniBoss" if is_rare_miniboss else ("DesertSerpent" if is_snake else "DesertScorpion"))))
	enemy.add_to_group("enemies")
	enemy.add_to_group("peasants")
	enemy.add_to_group("desert_mobs")
	if is_rare_miniboss:
		enemy.add_to_group("mini_boss")
		enemy.add_to_group("mini_bosses")
	if is_super_rare:
		enemy.add_to_group("super_boss")
		enemy.add_to_group("super_rare_bosses")
	enemy.set_meta("is_desert_mob", true)
	enemy.set_meta("desert_type", "snake" if is_snake else "scorpion")
	enemy.set_meta("is_miniboss", is_miniboss)
	enemy.set_meta("is_super_rare", is_super_rare)
	enemy.set_meta("rare_traits", rare_traits)
	enemy.set_meta("health", health)
	enemy.set_meta("max_health", health)
	enemy.set_meta("experience_tier", "boss" if is_super_rare else ("mini_boss" if is_rare_miniboss else "common"))
	enemy.set_meta("experience_value", swarm_experience(12 if is_super_rare else (5 if is_rare_miniboss else 1)))
	enemy.set_meta("contact_damage", scaled_enemy_damage(4 if is_super_rare else (2 if is_rare_miniboss else 1)))
	enemy.set_meta("move_speed_multiplier", (1.5 if rare_traits.has("speed") else 1.0) * enemy_speed_multiplier())
	enemy.set_meta("attack_interval", (0.82 if rare_traits.has("speed") else 1.25) / enemy_speed_multiplier())
	enemy.set_meta("attack_clock", round_rng.randf_range(0.5, 1.2) / enemy_speed_multiplier())
	enemy.set_meta("resurrected", false)
	enemy.set_meta("resurrection_animating", false)
	enemy.set_meta("desert_anim_clock", round_rng.randf_range(0.0, TAU))
	enemy.set_meta("scorpion_attack_side", 0)
	enemy.set_meta("spitting", false)
	enemy.set_meta("debug_spawn", is_debug_spawn)
	enemy.set_meta("bubble_shield_charged", rare_traits.has("bubble"))
	enemy.set_meta("bubble_shield_recharge", 0.0)
	var body_shape := CollisionShape3D.new()
	var body_capsule := CapsuleShape3D.new()
	body_capsule.radius = 0.40 if not is_snake else 0.43
	body_capsule.height = 1.2 if not is_snake else 2.0
	body_shape.shape = body_capsule
	body_shape.position.y = body_capsule.height * 0.5
	enemy.add_child(body_shape)
	if is_snake:
		var snake_parts := make_desert_snake_model(enemy, rare_traits, is_super_rare)
		enemy.set_meta("snake_segments", snake_parts.segments)
		enemy.set_meta("snake_rest_positions", snake_parts.rest_positions)
		enemy.set_meta("snake_sway_phases", snake_parts.sway_phases)
		enemy.set_meta("snake_head", snake_parts.head)
		enemy.set_meta("snake_head_rest_position", snake_parts.head_rest_position)
	else:
		var scorpion_parts := make_desert_scorpion_model(enemy, rare_traits, is_super_rare)
		enemy.set_meta("scorpion_legs", scorpion_parts.legs)
		enemy.set_meta("scorpion_claws", scorpion_parts.claws)
		enemy.set_meta("sand_aura_visual", scorpion_parts.sand_aura)
		if is_instance_valid(scorpion_parts.sand_aura):
			enemy.set_meta("sand_aura_parts", scorpion_parts.sand_aura.get_children())
	if not rare_traits.is_empty():
		var ability_names := {
			"sand_aura": "ПЕСЧАНЫЙ ВИХРЬ",
			"double_spit": "ДВОЙНОЙ ПЛЕВОК",
			"resurrection": "ВОСКРЕШЕНИЕ",
			"bubble": "БАБЛ-ЩИТ",
			"speed": "СКОРОСТЬ",
			"armor": "БРОНЯ",
			"venom_guard": "ЯДОСТОЙКОСТЬ",
			"fire_guard": "ОГНЕСТОЙКОСТЬ"
		}
		var ability_colors := {
			"sand_aura": Color("e4bd5b"),
			"double_spit": Color("a9e85e"),
			"resurrection": Color("d58aff"),
			"bubble": Color("65e8ff"),
			"speed": Color("82e8ff"),
			"armor": Color("b1b8c2"),
			"venom_guard": Color("a9e85e"),
			"fire_guard": Color("ff9a42")
		}
		var ability_text := ""
		for trait_id in rare_traits:
			if not ability_text.is_empty(): ability_text += " · "
			ability_text += String(ability_names.get(trait_id, ""))
		var ability_label := Label3D.new()
		ability_label.name = "DesertRareAbilityLabel"
		ability_label.text = ability_text
		ability_label.position = Vector3(0, 2.12 if is_snake else 1.68, 0)
		ability_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		ability_label.font_size = 26
		ability_label.pixel_size = 0.006
		ability_label.outline_size = 6
		ability_label.outline_modulate = Color("100d14")
		ability_label.modulate = Color("ffe07a") if rare_traits.size() > 1 else ability_colors.get(rare_traits[0], Color.WHITE)
		enemy.add_child(ability_label)
	if rare_traits.has("bubble"):
		var shield_material := material(Color(0.25, 0.78, 0.98, 0.18), 0.2, true)
		shield_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var shield := add_ball(enemy, Vector3(0, 0.85, 0), Vector3(1.05, 1.45, 1.05), shield_material)
		enemy.set_meta("bubble_shield_visual", shield)
		enemy.set_meta("bubble_shield_charged", true)
	if is_rare_miniboss:
		enemy.scale = Vector3.ONE * 1.08
	elif is_super_rare:
		enemy.scale = Vector3.ONE * 1.20
	enemy.position = spawn_edge_position(18.0)
	add_child(enemy)

func make_desert_scorpion_model(parent: Node3D, rare_traits: Array[String], is_super_rare: bool) -> Dictionary:
	var shell := shared_material(Color("6c3e2e") if not is_super_rare else Color("392c3f"), 0.48)
	var shell_light := shared_material(Color("b06c39") if not is_super_rare else Color("743c66"), 0.42)
	var dark := shared_material(Color("33241f"), 0.58)
	var eye_mat := shared_material(Color("ffb23e"), 0.25, true)
	add_ball(parent, Vector3(0, 0.54, 0.05), Vector3(0.48, 0.34, 0.63), shell)
	add_ball(parent, Vector3(0, 0.56, -0.50), Vector3(0.35, 0.26, 0.33), shell_light)
	var legs: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		for i in range(3):
			var leg := Node3D.new()
			leg.position = Vector3(side * 0.30, 0.43, 0.27 - float(i) * 0.27)
			parent.add_child(leg)
			var upper := add_capsule(leg, Vector3(side * 0.19, -0.01, 0.02), 0.055, 0.40, shell_light)
			upper.rotation.z = side * deg_to_rad(58.0)
			var lower := add_capsule(leg, Vector3(side * 0.35, -0.10, -0.02), 0.045, 0.38, dark)
			lower.rotation.z = side * deg_to_rad(105.0)
			legs.append(leg)
	var claws: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var claw := Node3D.new()
		claw.position = Vector3(side * 0.48, 0.46, -0.42)
		parent.add_child(claw)
		var forearm := add_capsule(claw, Vector3(side * 0.12, 0, -0.18), 0.09, 0.42, shell_light)
		forearm.rotation.z = side * deg_to_rad(52.0)
		add_ball(claw, Vector3(side * 0.28, 0.02, -0.36), Vector3(0.20, 0.15, 0.23), shell)
		var inner_tip := add_capsule(claw, Vector3(side * 0.35, 0.02, -0.53), 0.045, 0.26, dark)
		inner_tip.rotation.z = side * deg_to_rad(48.0)
		var outer_tip := add_capsule(claw, Vector3(side * 0.16, 0.02, -0.54), 0.045, 0.24, dark)
		outer_tip.rotation.z = -side * deg_to_rad(48.0)
		claws.append(claw)
	var tail := Node3D.new()
	tail.position = Vector3(0, 0.70, 0.38)
	parent.add_child(tail)
	for i in range(4):
		var segment := add_ball(tail, Vector3(0, float(i) * 0.17, float(i) * 0.14), Vector3(0.22 - i * 0.035, 0.18, 0.20 - i * 0.025), shell_light if i % 2 == 0 else shell)
		segment.rotation.x = deg_to_rad(-15.0)
	var stinger_mesh := CylinderMesh.new()
	stinger_mesh.top_radius = 0.0
	stinger_mesh.bottom_radius = 0.12
	stinger_mesh.height = 0.42
	var stinger := MeshInstance3D.new()
	stinger.mesh = stinger_mesh
	stinger.material_override = dark
	stinger.position = Vector3(0, 0.72, 0.55)
	tail.add_child(stinger)
	add_ball(parent, Vector3(-0.15, 0.67, -0.75), Vector3(0.08, 0.08, 0.06), eye_mat)
	add_ball(parent, Vector3(0.15, 0.67, -0.75), Vector3(0.08, 0.08, 0.06), eye_mat)
	var sand_aura: Node3D
	if rare_traits.has("sand_aura"):
		sand_aura = make_sandstorm_aura(parent)
	return {"legs": legs, "claws": claws, "sand_aura": sand_aura}

func make_sandstorm_aura(parent: Node3D) -> Node3D:
	var aura := Node3D.new()
	aura.name = "ScorpionSandstorm"
	aura.position.y = 0.06
	parent.add_child(aura)
	var haze := material(Color(0.76, 0.53, 0.25, 0.13), 1.0, true)
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.cull_mode = BaseMaterial3D.CULL_DISABLED
	var swirl_materials: Array[StandardMaterial3D] = [
		material(Color(0.91, 0.69, 0.33, 0.56), 1.0, true),
		material(Color(0.77, 0.55, 0.27, 0.48), 1.0, true),
		material(Color(0.98, 0.78, 0.42, 0.42), 1.0, true)
	]
	for swirl_material in swirl_materials:
		swirl_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		swirl_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var funnel_mesh := CylinderMesh.new()
	funnel_mesh.top_radius = 0.38
	funnel_mesh.bottom_radius = 1.24
	funnel_mesh.height = 1.62
	var funnel := MeshInstance3D.new()
	funnel.mesh = funnel_mesh
	funnel.material_override = haze
	funnel.position.y = 0.81
	aura.add_child(funnel)
	for i in range(3):
		var ribbon := make_sandstorm_ribbon(swirl_materials[i], TAU * float(i) / 3.0)
		aura.add_child(ribbon)
	for i in range(12):
		var streak_mesh := CylinderMesh.new()
		streak_mesh.top_radius = 0.008
		streak_mesh.bottom_radius = 0.035
		streak_mesh.height = 0.22 + float(i % 4) * 0.08
		var streak := MeshInstance3D.new()
		streak.mesh = streak_mesh
		streak.material_override = swirl_materials[i % swirl_materials.size()]
		var angle := TAU * float(i) / 12.0
		var height := 0.16 + float(i % 5) * 0.27
		var radius := 0.68 + float(i % 3) * 0.16
		streak.position = Vector3(cos(angle) * radius, height, sin(angle) * radius)
		streak.rotation = Vector3(deg_to_rad(20.0), -angle, deg_to_rad(20.0))
		aura.add_child(streak)
	return aura

func make_sandstorm_ribbon(ribbon_material: StandardMaterial3D, phase: float) -> MeshInstance3D:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var sections := 36
	for i in range(sections + 1):
		var t := float(i) / float(sections)
		var angle := phase + t * TAU * 1.28
		var radius := lerpf(1.13, 0.42, t)
		var center := Vector3(cos(angle) * radius, 0.10 + t * 1.48, sin(angle) * radius)
		var width_axis := Vector3(cos(angle), 0.0, sin(angle))
		var width := (0.20 + sin(t * PI) * 0.11) * (1.0 - t * 0.32)
		vertices.append(center - width_axis * width)
		vertices.append(center + width_axis * width)
		if i < sections:
			var base := i * 2
			indices.append_array(PackedInt32Array([base, base + 2, base + 1, base + 1, base + 2, base + 3]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var ribbon_mesh := ArrayMesh.new()
	ribbon_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ribbon := MeshInstance3D.new()
	ribbon.mesh = ribbon_mesh
	ribbon.material_override = ribbon_material
	return ribbon

func make_desert_snake_model(parent: Node3D, rare_traits: Array[String], is_super_rare: bool) -> Dictionary:
	var body_mat := shared_material(Color("d95d62") if not is_super_rare else Color("8a4c79"), 0.55)
	var body_light := shared_material(Color("f17b77") if not is_super_rare else Color("b66c9a"), 0.5)
	var belly_mat := shared_material(Color("f2bfa0") if not is_super_rare else Color("e0a4bc"), 0.78)
	var snout_mat := shared_material(Color("ed7775") if not is_super_rare else Color("bd6d99"), 0.58)
	var eye_white := shared_material(Color("fff4e8"), 0.28, true)
	var pupil_mat := shared_material(Color("20202c"), 0.2, true)
	var glint_mat := shared_material(Color("ffffff"), 0.15, true)
	var tongue_mat := shared_material(Color("ff6174"), 0.4, true)
	var segments: Array[MeshInstance3D] = []
	var rest_positions: Array[Vector3] = []
	var sway_phases: Array[float] = []
	for i in range(10):
		var angle := TAU * float(i) / 10.0
		var coil_position := Vector3(cos(angle) * 0.58, 0.25, sin(angle) * 0.58 + 0.18)
		var coil_size := Vector3(0.24, 0.22, 0.24)
		var segment := add_ball(parent, coil_position, coil_size, body_mat if i % 2 == 0 else body_light)
		segments.append(segment)
		rest_positions.append(coil_position)
		sway_phases.append(float(i) * 0.48)
	var neck_positions: Array[Vector3] = [
		Vector3(0.00, 0.39, -0.38),
		Vector3(0.04, 0.61, -0.48),
		Vector3(0.14, 0.82, -0.56),
		Vector3(0.18, 1.03, -0.65),
		Vector3(0.10, 1.24, -0.76)
	]
	for i in range(neck_positions.size()):
		var neck_position := neck_positions[i]
		var neck_segment := add_ball(parent, neck_position, Vector3(0.23, 0.22, 0.23), body_light if i % 2 == 0 else body_mat)
		segments.append(neck_segment)
		rest_positions.append(neck_position)
		sway_phases.append(float(i) * 0.38 + 0.7)
		add_ball(parent, neck_position + Vector3(0, -0.04, -0.16), Vector3(0.13, 0.09, 0.055), belly_mat)
	var head := Node3D.new()
	head.position = Vector3(0.02, 1.47, -0.88)
	head.set_meta("rest_position", head.position)
	parent.add_child(head)
	add_ball(head, Vector3(0, 0, 0), Vector3(0.46, 0.40, 0.43), body_mat)
	add_ball(head, Vector3(0, -0.13, -0.27), Vector3(0.35, 0.23, 0.29), snout_mat)
	for side in [-1.0, 1.0]:
		add_ball(head, Vector3(side * 0.19, 0.14, -0.27), Vector3(0.18, 0.20, 0.15), body_light)
		add_ball(head, Vector3(side * 0.19, 0.15, -0.37), Vector3(0.15, 0.165, 0.12), eye_white)
		add_ball(head, Vector3(side * 0.16, 0.15, -0.47), Vector3(0.08, 0.095, 0.055), pupil_mat)
		add_ball(head, Vector3(side * 0.13, 0.19, -0.51), Vector3(0.032, 0.035, 0.02), glint_mat)
		add_ball(head, Vector3(side * 0.09, -0.11, -0.52), Vector3(0.027, 0.022, 0.02), pupil_mat)
	var tongue := Node3D.new()
	tongue.position = Vector3(0, -0.16, -0.48)
	head.add_child(tongue)
	var tongue_stem := add_capsule(tongue, Vector3(0, 0, -0.15), 0.028, 0.36, tongue_mat)
	tongue_stem.rotation.x = -PI * 0.5
	var tongue_left := add_capsule(tongue, Vector3(-0.05, 0, -0.32), 0.018, 0.15, tongue_mat)
	tongue_left.rotation = Vector3(-PI * 0.5, 0, -0.55)
	var tongue_right := add_capsule(tongue, Vector3(0.05, 0, -0.32), 0.018, 0.15, tongue_mat)
	tongue_right.rotation = Vector3(-PI * 0.5, 0, 0.55)
	return {"segments": segments, "rest_positions": rest_positions, "sway_phases": sway_phases, "head": head, "head_rest_position": head.position}

func spawn_dog(is_debug_spawn: bool = false) -> void:
	var dog := CharacterBody3D.new()
	dog.name = "StrayDog"
	dog.add_to_group("enemies")
	dog.add_to_group("peasants")
	dog.add_to_group("dogs")
	var dog_health := scaled_enemy_health(1)
	dog.set_meta("health", dog_health)
	dog.set_meta("max_health", dog_health)
	dog.set_meta("experience_tier", "common")
	dog.set_meta("experience_value", swarm_experience(1))
	dog.set_meta("is_dog", true)
	dog.set_meta("is_slingshot", false)
	dog.set_meta("is_miniboss", false)
	dog.set_meta("is_super_rare", false)
	dog.set_meta("rare_traits", [])
	dog.set_meta("contact_damage", scaled_enemy_damage(1))
	dog.set_meta("move_speed_multiplier", enemy_speed_multiplier())
	dog.set_meta("debug_spawn", is_debug_spawn)
	dog.set_meta("dog_attacking", false)
	dog.set_meta("dog_attack_serial", 0)
	dog.set_meta("dog_attack_clock", round_rng.randf_range(0.35, 0.85) / enemy_speed_multiplier())
	dog.set_meta("dog_attack_interval", 1.25 / enemy_speed_multiplier())
	dog.set_meta("dog_gait_phase", round_rng.randf_range(0.0, TAU))
	var body_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.02
	body_shape.shape = capsule
	body_shape.position.y = 0.51
	dog.add_child(body_shape)
	make_dog_variant(dog, DOG_MODEL_VARIANT)
	dog.position = spawn_edge_position(18.0)
	add_child(dog)

func make_peasant_variant(parent: Node3D, variant: int, use_slingshot: bool = false, is_demon: bool = false, rare_traits: Array[String] = []) -> void:
	# Three readable design directions: 0) broad smock, 1) hooded reaper,
	# 2) compact field worker with vest. Variant 2 is selected for clear limbs/weapon.
	var shirt_colors := [Color("806246"), Color("514956"), Color("7a6342")]
	var trouser_colors := [Color("3b3028"), Color("292b36"), Color("39332c")]
	var shirt := shared_material(Color("261a2c") if is_demon else shirt_colors[variant])
	var pants := shared_material(Color("19151f") if is_demon else trouser_colors[variant])
	var vest := shared_material(Color("351d32") if is_demon else Color("35443a"))
	var skin := shared_material(Color("493747") if is_demon else Color("bb865e"))
	var straw := shared_material(Color("39202c") if is_demon else Color("c7a350"))
	var straw_shadow := shared_material(Color("170f1c") if is_demon else Color("8a6b36"))
	var boot := shared_material(Color("17131a") if is_demon else Color("302721"))
	var shaft := shared_material(Color("3b2633") if is_demon else Color("68452b"))
	var iron := shared_material(Color("8c4052") if is_demon else Color("aaa999"), 0.42)
	# Short proportions: boots, tapered trousers, compact shirt, neck and head.
	add_capsule(parent, Vector3(-0.13, 0.27, 0), 0.105, 0.46, pants)
	add_capsule(parent, Vector3(0.13, 0.27, 0), 0.105, 0.46, pants)
	add_box(parent, Vector3(-0.13, 0.10, -0.045), Vector3(0.22, 0.14, 0.34), boot)
	add_box(parent, Vector3(0.13, 0.10, -0.045), Vector3(0.22, 0.14, 0.34), boot)
	add_capsule(parent, Vector3(0, 0.79, 0.02), 0.27, 0.72, shirt)
	add_box(parent, Vector3(0, 0.79, -0.255), Vector3(0.36, 0.43, 0.055), vest)
	add_box(parent, Vector3(0, 0.58, -0.29), Vector3(0.39, 0.075, 0.07), straw_shadow)
	add_capsule(parent, Vector3(0, 1.22, 0.015), 0.09, 0.22, skin)
	add_ball(parent, Vector3(0, 1.39, -0.015), Vector3(0.25, 0.26, 0.23), skin)
	add_ball(parent, Vector3(0, 1.48, -0.20), Vector3(0.18, 0.07, 0.06), shared_material(Color("453328")))
	add_ball(parent, Vector3(-0.10, 1.42, -0.221), Vector3(0.035, 0.035, 0.025), shared_material(Color("211c19")))
	add_ball(parent, Vector3(0.10, 1.42, -0.221), Vector3(0.035, 0.035, 0.025), shared_material(Color("211c19")))
	if is_demon:
		var horn_mat := shared_material(Color("9c314d"), 0.45, true)
		var left_horn := add_capsule(parent, Vector3(-0.36, 1.68, 0.02), 0.045, 0.30, horn_mat)
		left_horn.rotation.z = deg_to_rad(28.0)
		var right_horn := add_capsule(parent, Vector3(0.36, 1.68, 0.02), 0.045, 0.30, horn_mat)
		right_horn.rotation.z = deg_to_rad(-28.0)
		var eye_glow := shared_material(Color("ff3b64"), 0.25, true)
		add_ball(parent, Vector3(-0.095, 1.42, -0.245), Vector3(0.045, 0.045, 0.025), eye_glow)
		add_ball(parent, Vector3(0.095, 1.42, -0.245), Vector3(0.045, 0.045, 0.025), eye_glow)
	if not rare_traits.is_empty():
		var ability_names := {"speed": "СКОРОСТЬ", "resurrection": "ВОСКРЕШЕНИЕ", "fire": "ПОЖАР", "bubble": "БАБЛ-ЩИТ", "armor": "БРОНЯ", "venom_guard": "ЯДОСТОЙКОСТЬ", "fire_guard": "ОГНЕСТОЙКОСТЬ"}
		var ability_text := ""
		for trait_id in rare_traits:
			if not ability_text.is_empty(): ability_text += " · "
			ability_text += String(ability_names.get(trait_id, ""))
		var ability_label := Label3D.new()
		ability_label.name = "MiniBossAbilityLabel"
		ability_label.text = ability_text
		ability_label.position = Vector3(0, 2.22 if is_demon else 2.08, 0)
		ability_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		ability_label.font_size = 26
		ability_label.pixel_size = 0.006
		ability_label.outline_size = 6
		ability_label.outline_modulate = Color("100d14")
		var trait_colors := {"speed": Color("82e8ff"), "resurrection": Color("d58aff"), "fire": Color("ff9a42"), "bubble": Color("65e8ff"), "armor": Color("b1b8c2"), "venom_guard": Color("a9e85e"), "fire_guard": Color("ff9a42")}
		ability_label.modulate = Color("ffe07a") if rare_traits.size() > 1 else trait_colors.get(rare_traits[0], Color.WHITE)
		parent.add_child(ability_label)
	if rare_traits.has("bubble"):
		var shield_mesh := SphereMesh.new()
		shield_mesh.radius = 0.78
		shield_mesh.height = 1.90
		var shield := MeshInstance3D.new()
		shield.name = "BubbleShield"
		shield.mesh = shield_mesh
		shield.position.y = 0.93
		shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shield_material := material(Color(0.24, 0.78, 1.0, 0.20), 0.2, true)
		shield_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shield_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		shield.material_override = shield_material
		parent.add_child(shield)
		parent.set_meta("bubble_shield_visual", shield)
	# Straw hat has a broad brim, raised crown, woven band and small stitch marks.
	add_ball(parent, Vector3(0, 1.59, 0), Vector3(0.42, 0.075, 0.34), straw)
	add_ball(parent, Vector3(0, 1.69, 0.015), Vector3(0.27, 0.15, 0.24), straw)
	add_box(parent, Vector3(0, 1.63, -0.01), Vector3(0.34, 0.045, 0.25), straw_shadow)
	# The sling hand is built from two adjustable segments so it can visibly
	# reach the pouch without sliding through the torso during the draw.
	if use_slingshot:
		var pull_hand_position := Vector3(-0.40, 0.52, -0.23)
		var pull_upper := add_peasant_arm_segment(parent, Vector3(-0.36, 0.96, -0.06), Vector3(-0.39, 0.70, -0.18), 0.105, shirt)
		var pull_forearm := add_peasant_arm_segment(parent, Vector3(-0.39, 0.70, -0.18), pull_hand_position, 0.085, shirt)
		var pull_hand := Node3D.new()
		pull_hand.name = "SlingshotPullHand"
		pull_hand.position = pull_hand_position
		parent.add_child(pull_hand)
		add_ball(pull_hand, Vector3.ZERO, Vector3(0.095, 0.10, 0.08), skin)
		for finger_x in [-0.045, 0.0, 0.045]:
			add_ball(pull_hand, Vector3(finger_x, -0.018, -0.07), Vector3(0.035, 0.045, 0.045), skin)
		parent.set_meta("slingshot_pull_hand", pull_hand)
		parent.set_meta("slingshot_pull_upper", pull_upper)
		parent.set_meta("slingshot_pull_forearm", pull_forearm)
		parent.set_meta("slingshot_pull_hand_rest", pull_hand_position)
	else:
		add_capsule(parent, Vector3(-0.36, 0.96, -0.06), 0.115, 0.45, shirt)
		add_capsule(parent, Vector3(-0.39, 0.70, -0.18), 0.09, 0.34, shirt)
		add_ball(parent, Vector3(-0.40, 0.52, -0.23), Vector3(0.095, 0.10, 0.08), skin)
	var pitchfork_arm := Node3D.new()
	pitchfork_arm.name = "PitchforkArmPivot"
	pitchfork_arm.position = Vector3(0.36, 0.98, -0.02)
	parent.add_child(pitchfork_arm)
	add_capsule(pitchfork_arm, Vector3.ZERO, 0.115, 0.43, shirt)
	add_capsule(pitchfork_arm, Vector3(0.04, -0.20, -0.16), 0.09, 0.32, shirt)
	add_ball(pitchfork_arm, Vector3(0.06, -0.36, -0.29), Vector3(0.10, 0.11, 0.10), skin)
	if use_slingshot:
		var sling := make_slingshot(parent)
		parent.set_meta("slingshot_weapon", sling)
		return
	# The selected field fork uses a visible crossbar and three separated steel prongs.
	var fork := Node3D.new()
	fork.name = "PitchforkWeapon"
	fork.position = Vector3(0.06, -0.11, -0.34)
	fork.rotation.z = deg_to_rad(-18)
	pitchfork_arm.add_child(fork)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.028
	pole.bottom_radius = 0.045
	pole.height = 1.10
	var pole_mesh := MeshInstance3D.new()
	pole_mesh.mesh = pole
	pole_mesh.material_override = shaft
	fork.add_child(pole_mesh)
	var crossbar := CylinderMesh.new()
	crossbar.top_radius = 0.035
	crossbar.bottom_radius = 0.035
	crossbar.height = 0.42
	var crossbar_mesh := MeshInstance3D.new()
	crossbar_mesh.mesh = crossbar
	crossbar_mesh.material_override = iron
	crossbar_mesh.position.y = 0.58
	crossbar_mesh.rotation.z = deg_to_rad(90)
	fork.add_child(crossbar_mesh)
	for tine_index in range(3):
		var tine_x := (float(tine_index) - 1.0) * 0.14
		var tine := CylinderMesh.new()
		tine.top_radius = 0.012
		tine.bottom_radius = 0.028
		tine.height = 0.35
		var tine_mesh := MeshInstance3D.new()
		tine_mesh.mesh = tine
		tine_mesh.material_override = iron
		tine_mesh.position = Vector3(tine_x, 0.77, 0)
		fork.add_child(tine_mesh)
	# A hidden physics shape follows the fork during the thrust. The strike is
	# checked at the fully extended pose, so damage lands on visible contact.
	var strike_area := Area3D.new()
	strike_area.name = "PitchforkStrikeVolume"
	strike_area.collision_layer = 0
	strike_area.collision_mask = 1
	strike_area.monitoring = false
	strike_area.monitorable = false
	fork.add_child(strike_area)
	var strike_shape := CollisionShape3D.new()
	var strike_capsule := CapsuleShape3D.new()
	strike_capsule.radius = 0.18
	strike_capsule.height = 1.38
	strike_shape.shape = strike_capsule
	strike_shape.position.y = 0.70
	strike_area.add_child(strike_shape)
	parent.set_meta("pitchfork_weapon", fork)
	parent.set_meta("pitchfork_arm", pitchfork_arm)
	parent.set_meta("pitchfork_hit_shape", strike_shape)
	parent.set_meta("pitchfork_attacking", false)
	parent.set_meta("pitchfork_attack_serial", 0)

func make_dog_variant(parent: Node3D, variant: int) -> void:
	# Five silhouettes: stout farm dog, narrow hound, spotted herder, scruffy
	# stray and pale terrier. Variant 3 is selected for a crisp low profile.
	var selected_variant := clampi(variant, 0, 4)
	var coat_colors := [Color("a77b4e"), Color("35373e"), Color("777a78"), Color("79523f"), Color("c4b38f")]
	var shadow_colors := [Color("63452f"), Color("1e2025"), Color("4b4e4d"), Color("402b29"), Color("8b795f")]
	var belly_colors := [Color("d0a774"), Color("686970"), Color("c9c7bc"), Color("b28a68"), Color("e4d4b4")]
	var body_shapes := [Vector3(0.38, 0.27, 0.53), Vector3(0.31, 0.22, 0.62), Vector3(0.36, 0.25, 0.56), Vector3(0.34, 0.24, 0.58), Vector3(0.31, 0.23, 0.50)]
	var coat := shared_material(coat_colors[selected_variant], 0.94)
	var coat_shadow := shared_material(shadow_colors[selected_variant], 0.98)
	var belly := shared_material(belly_colors[selected_variant], 0.92)
	var paw_mat := shared_material(Color("382b27"), 0.98)
	var nose_mat := shared_material(Color("201d20"), 0.40)
	var eye_mat := shared_material(Color("d6a64c"), 0.32, true)
	var pupil_mat := shared_material(Color("181719"), 0.25)
	var tooth_mat := shared_material(Color("e2d7bd"), 0.65)
	var collar_mat := shared_material(Color("425d55"), 0.68)
	var tag_mat := shared_material(Color("c69a50"), 0.35, true)
	var dog_visual := Node3D.new()
	dog_visual.name = "DogModel"
	parent.add_child(dog_visual)
	parent.set_meta("dog_visual", dog_visual)
	# Long torso, forward chest and belly establish a canine horizontal silhouette.
	add_ball(dog_visual, Vector3(0, 0.53, 0.05), body_shapes[selected_variant], coat)
	add_ball(dog_visual, Vector3(0, 0.55, -0.33), Vector3(0.31, 0.28, 0.31), coat)
	add_ball(dog_visual, Vector3(0, 0.40, 0.04), Vector3(0.28, 0.12, 0.39), belly)
	if selected_variant == 2:
		add_ball(dog_visual, Vector3(-0.20, 0.72, 0.12), Vector3(0.13, 0.10, 0.23), belly)
		add_ball(dog_visual, Vector3(0.19, 0.68, 0.28), Vector3(0.12, 0.09, 0.18), belly)
	else:
		add_ball(dog_visual, Vector3(0, 0.74, 0.14), Vector3(0.24, 0.08, 0.27), coat_shadow)
	# Collar is a real band around the neck with a small brass tag.
	var collar_mesh := CylinderMesh.new()
	collar_mesh.top_radius = 0.255
	collar_mesh.bottom_radius = 0.255
	collar_mesh.height = 0.105
	var collar := MeshInstance3D.new()
	collar.mesh = collar_mesh
	collar.material_override = collar_mat
	collar.position = Vector3(0, 0.69, -0.42)
	collar.rotation.x = PI * 0.5
	dog_visual.add_child(collar)
	add_ball(dog_visual, Vector3(0, 0.61, -0.68), Vector3(0.065, 0.08, 0.035), tag_mat)
	# Head pivots slightly as the dog runs; the lower jaw hinges open for the bite.
	var head := Node3D.new()
	head.name = "DogHeadPivot"
	head.position = Vector3(0, 0.77, -0.50)
	dog_visual.add_child(head)
	add_ball(head, Vector3.ZERO, Vector3(0.255, 0.22, 0.28), coat)
	add_ball(head, Vector3(-0.17, -0.07, -0.10), Vector3(0.12, 0.13, 0.17), coat_shadow)
	add_ball(head, Vector3(0.17, -0.07, -0.10), Vector3(0.12, 0.13, 0.17), coat_shadow)
	add_ball(head, Vector3(0, -0.08, -0.27), Vector3(0.18, 0.13, 0.25), belly)
	add_ball(head, Vector3(0, -0.17, -0.36), Vector3(0.13, 0.045, 0.14), shared_material(Color("321a1d"), 0.9))
	add_ball(head, Vector3(0, -0.035, -0.48), Vector3(0.085, 0.07, 0.075), nose_mat)
	for side in [-1.0, 1.0]:
		add_ball(head, Vector3(side * 0.17, 0.065, -0.205), Vector3(0.062, 0.060, 0.045), eye_mat)
		add_ball(head, Vector3(side * 0.17, 0.065, -0.242), Vector3(0.025, 0.033, 0.020), pupil_mat)
		var brow := add_capsule(head, Vector3(side * 0.17, 0.14, -0.20), 0.035, 0.11, coat_shadow)
		brow.rotation.z = side * deg_to_rad(-22.0)
	# Five ear treatments remain available; the selected stray has one pricked
	# ear and one ragged fold so its head reads clearly even at distance.
	if selected_variant == 3:
		var floppy_ear := add_ball(head, Vector3(-0.20, 0.22, 0.01), Vector3(0.085, 0.145, 0.09), coat_shadow)
		floppy_ear.rotation.z = deg_to_rad(-28.0)
		var upright_ear_mesh := CylinderMesh.new()
		upright_ear_mesh.top_radius = 0.012
		upright_ear_mesh.bottom_radius = 0.105
		upright_ear_mesh.height = 0.29
		var upright_ear := MeshInstance3D.new()
		upright_ear.mesh = upright_ear_mesh
		upright_ear.material_override = coat
		upright_ear.position = Vector3(0.17, 0.29, 0.02)
		upright_ear.rotation.z = deg_to_rad(-8.0)
		head.add_child(upright_ear)
	else:
		for side in [-1.0, 1.0]:
			var ear := add_ball(head, Vector3(side * 0.18, 0.25, 0.015), Vector3(0.09, 0.16, 0.08), coat_shadow if selected_variant == 0 or selected_variant == 4 else coat)
			ear.rotation.z = side * deg_to_rad(20.0 if selected_variant == 1 else 28.0)
	# Lower muzzle and little teeth make the bite animation readable.
	var jaw := Node3D.new()
	jaw.name = "DogLowerJaw"
	jaw.position = Vector3(0, -0.105, -0.24)
	head.add_child(jaw)
	add_ball(jaw, Vector3(0, -0.045, -0.105), Vector3(0.155, 0.065, 0.19), coat_shadow)
	add_ball(jaw, Vector3(0, 0.006, -0.13), Vector3(0.060, 0.018, 0.095), shared_material(Color("a64d58"), 0.82))
	for side in [-1.0, 1.0]:
		add_ball(jaw, Vector3(side * 0.09, 0.005, -0.18), Vector3(0.025, 0.035, 0.025), tooth_mat)
		add_ball(head, Vector3(side * 0.09, -0.14, -0.43), Vector3(0.022, 0.035, 0.025), tooth_mat)
	parent.set_meta("dog_head", head)
	parent.set_meta("dog_jaw", jaw)
	# Four compact legs with padded paws; gait pivots are stored for the chase.
	var legs: Array[Node3D] = []
	for leg_index in range(4):
		var side := -1.0 if leg_index % 2 == 0 else 1.0
		var front := leg_index < 2
		var leg := Node3D.new()
		leg.name = "FrontLeg" if front else "RearLeg"
		leg.position = Vector3(side * 0.245, 0.43 if front else 0.40, -0.31 if front else 0.36)
		dog_visual.add_child(leg)
		add_capsule(leg, Vector3(0, -0.15, 0), 0.078 if front else 0.085, 0.34, coat)
		add_ball(leg, Vector3(0, -0.32, -0.035), Vector3(0.095, 0.065, 0.13), paw_mat)
		legs.append(leg)
	parent.set_meta("dog_legs", legs)
	var tail := Node3D.new()
	tail.name = "DogTailPivot"
	tail.position = Vector3(0, 0.62, 0.48)
	dog_visual.add_child(tail)
	var tail_segment := add_capsule(tail, Vector3(0, 0.13, 0.12), 0.065, 0.36, coat)
	tail_segment.rotation.x = deg_to_rad(48.0)
	add_ball(tail, Vector3(0, 0.27, 0.25), Vector3(0.075, 0.08, 0.08), coat_shadow)
	parent.set_meta("dog_tail", tail)
	# The bite volume sits around the moving muzzle and is queried only at contact.
	var bite_area := Area3D.new()
	bite_area.name = "DogBiteVolume"
	bite_area.collision_layer = 0
	bite_area.collision_mask = 1
	bite_area.monitoring = false
	bite_area.monitorable = false
	dog_visual.add_child(bite_area)
	var bite_shape := CollisionShape3D.new()
	var bite_capsule := CapsuleShape3D.new()
	bite_capsule.radius = 0.30
	bite_capsule.height = 0.72
	bite_shape.shape = bite_capsule
	bite_shape.position = Vector3(0, 0.69, -0.82)
	bite_area.add_child(bite_shape)
	parent.set_meta("dog_bite_shape", bite_shape)

func make_slingshot(parent: Node3D) -> Node3D:
	var sling := Node3D.new()
	sling.name = "WoodenSlingshot"
	# The grip sits directly in the right hand; the fork opens above it.
	sling.position = Vector3(0.42, 0.62, -0.31)
	sling.rotation.z = deg_to_rad(-10.0)
	parent.add_child(sling)
	var wood := shared_material(Color("805631"), 0.78)
	var wood_light := shared_material(Color("a87945"), 0.72)
	var dark_wood := shared_material(Color("493021"), 0.92)
	var leather := shared_material(Color("5a3029"), 0.88)
	var elastic := shared_material(Color("341b20"), 0.66)
	# A long leather wrapped handle and two bent, visibly separated wooden forks.
	var grip := add_capsule(sling, Vector3(0, 0.08, 0), 0.064, 0.52, wood)
	grip.rotation.z = deg_to_rad(-3.0)
	for wrap_y in [-0.12, -0.04, 0.04]:
		var wrap := CylinderMesh.new()
		wrap.top_radius = 0.068
		wrap.bottom_radius = 0.068
		wrap.height = 0.035
		var wrap_mesh := MeshInstance3D.new()
		wrap_mesh.mesh = wrap
		wrap_mesh.material_override = leather
		wrap_mesh.position.y = wrap_y
		sling.add_child(wrap_mesh)
	add_sling_rod(sling, Vector3(0, 0.24, 0), Vector3(-0.12, 0.43, 0), 0.052, wood)
	add_sling_rod(sling, Vector3(-0.12, 0.43, 0), Vector3(-0.19, 0.70, 0), 0.042, wood_light)
	add_sling_rod(sling, Vector3(0, 0.24, 0), Vector3(0.12, 0.43, 0), 0.052, wood)
	add_sling_rod(sling, Vector3(0.12, 0.43, 0), Vector3(0.19, 0.70, 0), 0.042, wood_light)
	# Dark ferrules reinforce the fork ends and make the Y silhouette read clearly.
	for side in [-1.0, 1.0]:
		var ferrule := CylinderMesh.new()
		ferrule.top_radius = 0.047
		ferrule.bottom_radius = 0.047
		ferrule.height = 0.09
		var ferrule_mesh := MeshInstance3D.new()
		ferrule_mesh.mesh = ferrule
		ferrule_mesh.material_override = dark_wood
		ferrule_mesh.position = Vector3(side * 0.18, 0.65, 0)
		sling.add_child(ferrule_mesh)
	var pouch := Node3D.new()
	pouch.name = "LeatherPouch"
	pouch.position = Vector3(0, 0.70, 0.025)
	sling.add_child(pouch)
	add_box(pouch, Vector3.ZERO, Vector3(0.14, 0.085, 0.075), leather)
	var loaded_stone := add_ball(pouch, Vector3(0, 0.012, -0.015), Vector3(0.085, 0.07, 0.055), shared_material(Color("5c625e"), 0.94))
	loaded_stone.name = "LoadedStone"
	var left_band := add_sling_rod(sling, Vector3(-0.19, 0.70, 0), pouch.position + Vector3(-0.04, 0, 0.0), 0.016, elastic)
	var right_band := add_sling_rod(sling, Vector3(0.19, 0.70, 0), pouch.position + Vector3(0.04, 0, 0.0), 0.016, elastic)
	sling.set_meta("pouch", pouch)
	sling.set_meta("pouch_rest_position", pouch.position)
	sling.set_meta("pouch_draw_position", Vector3(0, 0.70, 0.49))
	sling.set_meta("left_band", left_band)
	sling.set_meta("right_band", right_band)
	sling.set_meta("left_fork_tip", Vector3(-0.19, 0.70, 0))
	sling.set_meta("right_fork_tip", Vector3(0.19, 0.70, 0))
	sling.set_meta("loaded_stone", loaded_stone)
	return sling

func add_sling_rod(parent: Node3D, from: Vector3, to: Vector3, radius: float, rod_material: Material) -> MeshInstance3D:
	var delta := to - from
	var rod_mesh := CylinderMesh.new()
	rod_mesh.top_radius = radius * 0.82
	rod_mesh.bottom_radius = radius
	rod_mesh.height = maxf(delta.length(), 0.001)
	var rod := MeshInstance3D.new()
	rod.mesh = rod_mesh
	rod.material_override = rod_material
	rod.position = (from + to) * 0.5
	if delta.length_squared() > 0.000001:
		rod.quaternion = Quaternion(Vector3.UP, delta.normalized())
	parent.add_child(rod)
	return rod

func set_sling_rod(rod: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	if not is_instance_valid(rod):
		return
	var delta := to - from
	var mesh := rod.mesh as CylinderMesh
	mesh.height = maxf(delta.length(), 0.001)
	rod.position = (from + to) * 0.5
	if delta.length_squared() > 0.000001:
		rod.quaternion = Quaternion(Vector3.UP, delta.normalized())

func add_peasant_arm_segment(parent: Node3D, from: Vector3, to: Vector3, radius: float, arm_material: Material) -> MeshInstance3D:
	var delta := to - from
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = maxf(radius * 2.0, delta.length() + radius * 2.0)
	var segment := MeshInstance3D.new()
	segment.mesh = capsule
	segment.material_override = arm_material
	segment.position = (from + to) * 0.5
	if delta.length_squared() > 0.000001:
		segment.quaternion = Quaternion(Vector3.UP, delta.normalized())
	parent.add_child(segment)
	return segment

func pose_slingshot_pull_arm(enemy: CharacterBody3D) -> void:
	var hand = enemy.get_meta("slingshot_pull_hand", null)
	var upper = enemy.get_meta("slingshot_pull_upper", null)
	var forearm = enemy.get_meta("slingshot_pull_forearm", null)
	if not is_instance_valid(hand) or not is_instance_valid(upper) or not is_instance_valid(forearm):
		return
	var shoulder := Vector3(-0.36, 0.96, -0.06)
	var wrist: Vector3 = hand.position
	var elbow := shoulder.lerp(wrist, 0.52) + Vector3(-0.035, 0.07, 0.06)
	update_peasant_arm_segment(upper, shoulder, elbow)
	update_peasant_arm_segment(forearm, elbow, wrist)
	var sling = enemy.get_meta("slingshot_weapon", null)
	if not is_instance_valid(sling):
		return
	var pouch = sling.get_meta("pouch", null)
	if not is_instance_valid(pouch):
		return
	var left_band = sling.get_meta("left_band", null)
	var right_band = sling.get_meta("right_band", null)
	if left_band is MeshInstance3D:
		set_sling_rod(left_band, sling.get_meta("left_fork_tip"), pouch.position + Vector3(-0.04, 0, 0))
	if right_band is MeshInstance3D:
		set_sling_rod(right_band, sling.get_meta("right_fork_tip"), pouch.position + Vector3(0.04, 0, 0))

func update_peasant_arm_segment(segment: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var delta := to - from
	var capsule := segment.mesh as CapsuleMesh
	capsule.height = maxf(capsule.radius * 2.0, delta.length() + capsule.radius * 2.0)
	segment.position = (from + to) * 0.5
	if delta.length_squared() > 0.000001:
		segment.quaternion = Quaternion(Vector3.UP, delta.normalized())

func update_peasants(delta: float) -> void:
	if screen != "game": return
	for enemy in get_tree().get_nodes_in_group("peasants"):
		if not is_instance_valid(enemy): continue
		update_bubble_shield(enemy, delta)
		if bool(enemy.get_meta("resurrection_animating", false)):
			enemy.velocity = Vector3.ZERO
			continue
		var knockback_time := float(enemy.get_meta("knockback_time", 0.0))
		if knockback_time > 0.0:
			var impulse: Vector3 = enemy.get_meta("knockback_velocity", Vector3.ZERO)
			impulse.y = 0.0
			enemy.velocity = Vector3(impulse.x, 0.0, impulse.z)
			enemy.move_and_slide()
			impulse = impulse.move_toward(Vector3.ZERO, 20.0 * delta)
			impulse.y = 0.0
			enemy.set_meta("knockback_velocity", impulse)
			enemy.set_meta("knockback_time", maxf(0.0, knockback_time - delta))
			continue
		if bool(enemy.get_meta("is_desert_mob", false)):
			update_desert_mob(enemy, delta)
			continue
		var toward: Vector3 = player.global_position - enemy.global_position
		toward.y = 0
		var distance: float = toward.length()
		if distance > 0.001:
			enemy.rotation.y = atan2(-toward.x, -toward.z)
		if bool(enemy.get_meta("is_dog", false)):
			update_dog(enemy, toward, distance, delta)
			continue
		if bool(enemy.get_meta("is_slingshot", false)):
			update_slingshot_peasant(enemy, toward, distance, delta)
			continue
		if bool(enemy.get_meta("pitchfork_attacking", false)):
			enemy.velocity = Vector3.ZERO
		elif distance > 1.4:
			var rare_speed := float(enemy.get_meta("move_speed_multiplier", 1.0))
			enemy.velocity = toward.normalized() * 3.0 * rare_speed
		else:
			enemy.velocity = Vector3.ZERO
			var attack_clock := float(enemy.get_meta("attack_clock")) - delta
			if attack_clock <= 0.0:
				attack_clock = float(enemy.get_meta("attack_interval", 1.55))
				enemy.set_meta("attack_clock", attack_clock)
				animate_pitchfork_attack(enemy)
			else: enemy.set_meta("attack_clock", attack_clock)
		enemy.move_and_slide()
		update_miniboss_fire_trail(enemy, delta)
	if player_health <= 0: finish_run(false)

func update_desert_mob(enemy: CharacterBody3D, delta: float) -> void:
	var toward: Vector3 = player.global_position - enemy.global_position
	toward.y = 0.0
	var distance := toward.length()
	if distance > 0.001:
		enemy.rotation.y = atan2(-toward.x, -toward.z)
	var clock := float(enemy.get_meta("desert_anim_clock", 0.0)) + delta
	enemy.set_meta("desert_anim_clock", clock)
	var is_snake := String(enemy.get_meta("desert_type", "scorpion")) == "snake"
	var attacking := bool(enemy.get_meta("spitting", false)) if is_snake else bool(enemy.get_meta("scorpion_attacking", false))
	var speed := 2.45 * float(enemy.get_meta("move_speed_multiplier", 1.0))
	if is_snake:
		var head = enemy.get_meta("snake_head", null)
		var segments: Array = enemy.get_meta("snake_segments", [])
		var rest_positions: Array = enemy.get_meta("snake_rest_positions", [])
		var sway_phases: Array = enemy.get_meta("snake_sway_phases", [])
		for i in range(segments.size()):
			var segment = segments[i]
			if is_instance_valid(segment):
				var rest_position: Vector3 = rest_positions[i]
				var sway_phase: float = sway_phases[i]
				segment.position = rest_position + Vector3(sin(clock * 1.8 + sway_phase) * 0.025, sin(clock * 2.2 + sway_phase) * 0.018, 0.0)
		if is_instance_valid(head):
			var head_rest: Vector3 = enemy.get_meta("snake_head_rest_position", head.position)
			if attacking:
				head.position.y = head_rest.y + 0.05
			else:
				head.position = head_rest + Vector3(sin(clock * 1.6) * 0.035, sin(clock * 2.0) * 0.025, 0.0)
		if attacking:
			enemy.velocity = Vector3.ZERO
		elif distance > 10.5:
			enemy.velocity = toward.normalized() * speed
		elif distance < 6.0:
			enemy.velocity = -toward.normalized() * speed * 0.72
		else:
			enemy.velocity = Vector3.ZERO
		var attack_clock := float(enemy.get_meta("attack_clock", 0.6)) - delta
		if not attacking and distance <= 15.0 and attack_clock <= 0.0:
			enemy.set_meta("attack_clock", float(enemy.get_meta("attack_interval", 1.25)))
			animate_desert_snake_spit(enemy)
		else:
			enemy.set_meta("attack_clock", attack_clock)
	else:
		var legs: Array = enemy.get_meta("scorpion_legs", [])
		var claws: Array = enemy.get_meta("scorpion_claws", [])
		var moving := distance > 2.2 and not attacking
		for i in range(legs.size()):
			var leg = legs[i]
			if is_instance_valid(leg):
				leg.rotation.x = sin(clock * 9.0 + float(i) * PI * 0.52) * (0.34 if moving else 0.06)
		if attacking:
			enemy.velocity = Vector3.ZERO
		elif distance > 1.95:
			enemy.velocity = toward.normalized() * speed
		else:
			enemy.velocity = Vector3.ZERO
		var attack_clock := float(enemy.get_meta("attack_clock", 0.6)) - delta
		if not attacking and distance <= 2.65 and attack_clock <= 0.0:
			enemy.set_meta("attack_clock", float(enemy.get_meta("attack_interval", 1.25)))
			animate_desert_scorpion_claw(enemy)
		else:
			enemy.set_meta("attack_clock", attack_clock)
		if claws.size() == 2 and not attacking:
			for claw in claws:
				if is_instance_valid(claw):
					claw.rotation.z = move_toward(claw.rotation.z, 0.0, delta * 1.5)
		var sand_aura = enemy.get_meta("sand_aura_visual", null)
		if is_instance_valid(sand_aura):
			sand_aura.rotation.y = fmod(clock * 1.6, TAU)
			sand_aura.position.y = 0.06 + sin(clock * 3.2) * 0.035
			var storm_parts: Array = enemy.get_meta("sand_aura_parts", [])
			for i in range(storm_parts.size()):
				var storm_part := storm_parts[i] as Node3D
				if is_instance_valid(storm_part):
					storm_part.rotation.y = sin(clock * 2.4 + float(i) * 1.7) * 0.13
			var aura_clock := float(enemy.get_meta("sand_aura_clock", 0.0)) - delta
			if distance <= 2.2 and aura_clock <= 0.0:
				damage_player(int(enemy.get_meta("contact_damage", 10)))
				aura_clock = 0.85
			enemy.set_meta("sand_aura_clock", maxf(aura_clock, 0.0))
	enemy.move_and_slide()

func animate_desert_scorpion_claw(enemy: CharacterBody3D) -> void:
	var claws: Array = enemy.get_meta("scorpion_claws", [])
	if claws.size() != 2:
		return
	var side := int(enemy.get_meta("scorpion_attack_side", 0))
	enemy.set_meta("scorpion_attack_side", 1 - side)
	enemy.set_meta("scorpion_attacking", true)
	var claw = claws[side]
	var base_z := 0.0
	var swing := create_tween()
	swing.set_trans(Tween.TRANS_BACK)
	swing.set_ease(Tween.EASE_OUT)
	swing.tween_property(claw, "rotation:z", deg_to_rad(72.0 if side == 0 else -72.0), 0.16)
	swing.tween_callback(strike_with_desert_scorpion.bind(enemy))
	swing.set_ease(Tween.EASE_IN_OUT)
	swing.tween_property(claw, "rotation:z", base_z, 0.22)
	swing.tween_callback(func():
		if is_instance_valid(enemy): enemy.set_meta("scorpion_attacking", false)
	)

func strike_with_desert_scorpion(enemy: CharacterBody3D) -> void:
	if not is_instance_valid(enemy) or screen != "game":
		return
	if enemy.global_position.distance_to(player.global_position) <= 2.7:
		damage_player(int(enemy.get_meta("contact_damage", 10)))

func animate_desert_snake_spit(enemy: CharacterBody3D) -> void:
	if not is_instance_valid(enemy):
		return
	enemy.set_meta("spitting", true)
	var head = enemy.get_meta("snake_head", null)
	if not is_instance_valid(head):
		enemy.set_meta("spitting", false)
		return
	var head_rest: Vector3 = head.get_meta("rest_position", head.position)
	var rare_traits: Array = enemy.get_meta("rare_traits", [])
	var lunge := create_tween()
	lunge.set_trans(Tween.TRANS_SINE)
	lunge.set_ease(Tween.EASE_OUT)
	lunge.tween_property(head, "position:z", head_rest.z - 0.28, 0.15)
	lunge.tween_callback(launch_desert_snake_spit.bind(enemy))
	if rare_traits.has("double_spit"):
		lunge.tween_interval(0.34)
		lunge.tween_callback(launch_desert_snake_spit.bind(enemy))
	lunge.tween_property(head, "position:z", head_rest.z, 0.16)
	lunge.tween_callback(func():
		if is_instance_valid(enemy):
			enemy.set_meta("spitting", false)
			if is_instance_valid(head): head.position.y = head_rest.y
	)

func launch_desert_snake_spit(enemy: CharacterBody3D) -> void:
	if not is_instance_valid(enemy) or screen != "game":
		return
	var head = enemy.get_meta("snake_head", null)
	var origin: Vector3 = enemy.global_position + Vector3(0, 0.85, 0)
	if is_instance_valid(head): origin = head.global_position + enemy.global_transform.basis * Vector3(0, -0.20, -0.56)
	var direction: Vector3 = player.global_position + Vector3(0, 0.75, 0) - origin
	direction.y *= 0.18
	if direction.length_squared() < 0.001: return
	launch_hostile_projectile(origin, direction.normalized(), "poison", int(enemy.get_meta("contact_damage", 10)), true)

func launch_hostile_projectile(at: Vector3, direction: Vector3, projectile_type: String, damage: int, poison: bool = false) -> void:
	var projectile := Node3D.new()
	projectile.name = "PoisonSpit" if poison else "IfritFireball"
	var color := Color("86d34b") if poison else Color("ff6828")
	var core := Color("d8ff75") if poison else Color("ffe36a")
	add_ball(projectile, Vector3.ZERO, Vector3(0.38, 0.32, 0.42), material(color, 0.25, true))
	add_ball(projectile, Vector3(0, 0.015, -0.04), Vector3(0.19, 0.17, 0.21), material(core, 0.2, true))
	var hitbox := Area3D.new()
	hitbox.collision_layer = 0
	hitbox.collision_mask = 1
	var shape_node := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.32
	shape_node.shape = shape
	hitbox.add_child(shape_node)
	projectile.add_child(hitbox)
	add_child(projectile)
	projectile.global_position = at
	if direction.length_squared() > 0.001: projectile.look_at(at + direction, Vector3.UP)
	hitbox.body_entered.connect(_on_hostile_projectile_body_entered.bind(projectile))
	hostile_projectiles.append({"node": projectile, "direction": direction.normalized(), "type": projectile_type, "damage": damage, "poison": poison, "life": 4.0})

func _on_hostile_projectile_body_entered(body: Node3D, projectile: Node3D) -> void:
	if body != player or not is_instance_valid(projectile) or bool(projectile.get_meta("spent", false)):
		return
	projectile.set_meta("spent", true)
	for i in range(hostile_projectiles.size()):
		var shot: Dictionary = hostile_projectiles[i]
		if shot.get("node") != projectile: continue
		damage_player(int(shot.get("damage", 1)))
		if bool(shot.get("poison", false)): apply_player_poison(1)
		break
	projectile.queue_free()

func update_hostile_projectiles(delta: float) -> void:
	for i in range(hostile_projectiles.size() - 1, -1, -1):
		var shot: Dictionary = hostile_projectiles[i]
		var projectile = shot.get("node")
		if not is_instance_valid(projectile) or projectile.is_queued_for_deletion():
			hostile_projectiles.remove_at(i)
			continue
		projectile.global_position += shot.direction * (10.0 if bool(shot.get("poison", false)) else 8.5) * delta
		projectile.rotate_y(delta * 2.8)
		shot.life = float(shot.get("life", 0.0)) - delta
		if shot.life <= 0.0 or projectile.global_position.distance_squared_to(player.global_position) > 65.0 * 65.0:
			projectile.queue_free()
			hostile_projectiles.remove_at(i)
		else:
			hostile_projectiles[i] = shot

func apply_player_poison(ticks: int) -> void:
	if ticks <= 0: return
	if poison_ticks_remaining == 0: poison_tick_clock = 0.9
	poison_ticks_remaining = maxi(poison_ticks_remaining, ticks)

func update_player_poison(delta: float) -> void:
	if poison_ticks_remaining <= 0: return
	poison_tick_clock -= delta
	if poison_tick_clock <= 0.0:
		poison_ticks_remaining -= 1
		poison_tick_clock = 1.0
		damage_player(scaled_enemy_damage(1))

func update_dog(enemy: CharacterBody3D, toward: Vector3, distance: float, delta: float) -> void:
	if bool(enemy.get_meta("dog_attacking", false)):
		enemy.velocity = Vector3.ZERO
		enemy.move_and_slide()
		return
	var attack_clock := float(enemy.get_meta("dog_attack_clock", 0.5)) - delta
	if distance > DOG_BITE_RANGE:
		enemy.velocity = toward.normalized() * DOG_CHASE_SPEED * float(enemy.get_meta("move_speed_multiplier", 1.0))
		var phase := float(enemy.get_meta("dog_gait_phase", 0.0)) + delta * 14.0
		enemy.set_meta("dog_gait_phase", phase)
		set_dog_run_pose(enemy, phase)
	else:
		enemy.velocity = Vector3.ZERO
		set_dog_idle_pose(enemy)
		if attack_clock <= 0.0:
			enemy.set_meta("dog_attack_clock", float(enemy.get_meta("dog_attack_interval", 1.25)))
			animate_dog_bite(enemy)
		else:
			enemy.set_meta("dog_attack_clock", attack_clock)
			enemy.set_meta("dog_gait_phase", 0.0)
	enemy.move_and_slide()

func set_dog_run_pose(enemy: CharacterBody3D, phase: float) -> void:
	var visual = enemy.get_meta("dog_visual", null)
	if is_instance_valid(visual):
		visual.position.y = absf(sin(phase * 2.0)) * 0.045
		visual.rotation.x = sin(phase) * 0.035
	var legs: Array = enemy.get_meta("dog_legs", [])
	var leg_phases := [0.0, PI, PI, 0.0]
	for i in range(legs.size()):
		var leg = legs[i]
		if is_instance_valid(leg):
			leg.rotation.x = sin(phase + leg_phases[i]) * 0.52
	var tail = enemy.get_meta("dog_tail", null)
	if is_instance_valid(tail):
		tail.rotation.y = sin(phase * 0.65) * 0.42
	var head = enemy.get_meta("dog_head", null)
	if is_instance_valid(head):
		head.rotation.x = sin(phase * 2.0) * 0.045

func set_dog_idle_pose(enemy: CharacterBody3D) -> void:
	var visual = enemy.get_meta("dog_visual", null)
	if is_instance_valid(visual):
		visual.position = Vector3.ZERO
		visual.rotation = Vector3.ZERO
	var legs: Array = enemy.get_meta("dog_legs", [])
	for leg in legs:
		if is_instance_valid(leg):
			leg.rotation = Vector3.ZERO
	var head = enemy.get_meta("dog_head", null)
	if is_instance_valid(head):
		head.rotation = Vector3.ZERO

func animate_dog_bite(enemy: CharacterBody3D) -> void:
	if not is_instance_valid(enemy) or screen != "game" or bool(enemy.get_meta("dog_attacking", false)):
		return
	var visual = enemy.get_meta("dog_visual", null)
	var head = enemy.get_meta("dog_head", null)
	var jaw = enemy.get_meta("dog_jaw", null)
	if not is_instance_valid(visual) or not is_instance_valid(head) or not is_instance_valid(jaw):
		return
	var serial := int(enemy.get_meta("dog_attack_serial", 0)) + 1
	enemy.set_meta("dog_attack_serial", serial)
	enemy.set_meta("dog_attacking", true)
	var legs: Array = enemy.get_meta("dog_legs", [])
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(visual, "position", Vector3(0, -0.035, 0.12), 0.18)
	tween.parallel().tween_property(visual, "rotation:x", deg_to_rad(7.0), 0.18)
	tween.parallel().tween_property(jaw, "rotation:x", deg_to_rad(-38.0), 0.18)
	tween.parallel().tween_property(head, "rotation:x", deg_to_rad(7.0), 0.18)
	if legs.size() >= 4:
		tween.parallel().tween_property(legs[0], "rotation:x", deg_to_rad(18.0), 0.18)
		tween.parallel().tween_property(legs[1], "rotation:x", deg_to_rad(18.0), 0.18)
		tween.parallel().tween_property(legs[2], "rotation:x", deg_to_rad(-12.0), 0.18)
		tween.parallel().tween_property(legs[3], "rotation:x", deg_to_rad(-12.0), 0.18)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(visual, "position", Vector3(0, -0.025, -0.40), 0.10)
	tween.parallel().tween_property(visual, "rotation:x", deg_to_rad(-5.0), 0.10)
	tween.parallel().tween_property(jaw, "rotation:x", deg_to_rad(-2.0), 0.10)
	tween.parallel().tween_property(head, "rotation:x", deg_to_rad(-9.0), 0.10)
	if legs.size() >= 4:
		tween.parallel().tween_property(legs[0], "rotation:x", deg_to_rad(42.0), 0.10)
		tween.parallel().tween_property(legs[1], "rotation:x", deg_to_rad(42.0), 0.10)
		tween.parallel().tween_property(legs[2], "rotation:x", deg_to_rad(-28.0), 0.10)
		tween.parallel().tween_property(legs[3], "rotation:x", deg_to_rad(-28.0), 0.10)
	tween.tween_callback(apply_dog_bite_hit.bind(enemy, serial))
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(visual, "position", Vector3.ZERO, 0.25)
	tween.parallel().tween_property(visual, "rotation", Vector3.ZERO, 0.25)
	tween.parallel().tween_property(jaw, "rotation", Vector3.ZERO, 0.20)
	tween.parallel().tween_property(head, "rotation", Vector3.ZERO, 0.25)
	if legs.size() >= 4:
		for leg in legs:
			tween.parallel().tween_property(leg, "rotation", Vector3.ZERO, 0.20)
	tween.tween_callback(func():
		if is_instance_valid(enemy) and int(enemy.get_meta("dog_attack_serial", -1)) == serial:
			enemy.set_meta("dog_attacking", false)
	)

func apply_dog_bite_hit(enemy: CharacterBody3D, serial: int) -> void:
	if not is_instance_valid(enemy) or screen != "game" or not is_instance_valid(player):
		return
	if int(enemy.get_meta("dog_attack_serial", -1)) != serial:
		return
	var bite_shape = enemy.get_meta("dog_bite_shape", null)
	if not is_instance_valid(bite_shape) or bite_shape.shape == null:
		return
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = bite_shape.shape
	query.transform = bite_shape.global_transform
	query.collision_mask = 1
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [enemy.get_rid()]
	for result in get_world_3d().direct_space_state.intersect_shape(query, 12):
		if result.get("collider") == player:
			damage_player(int(enemy.get_meta("contact_damage", 10)))
			return

func update_bubble_shield(enemy: CharacterBody3D, delta: float) -> void:
	var rare_traits: Array = enemy.get_meta("rare_traits", [])
	if not rare_traits.has("bubble") or bool(enemy.get_meta("bubble_shield_charged", false)):
		return
	var remaining := maxf(0.0, float(enemy.get_meta("bubble_shield_recharge", 0.0)) - delta)
	enemy.set_meta("bubble_shield_recharge", remaining)
	if remaining > 0.0:
		return
	enemy.set_meta("bubble_shield_charged", true)
	var shield = enemy.get_meta("bubble_shield_visual", null)
	if is_instance_valid(shield):
		shield.visible = true
		shield.scale = Vector3.ONE * 0.25
		var recharge_tween := create_tween()
		recharge_tween.set_trans(Tween.TRANS_BACK)
		recharge_tween.set_ease(Tween.EASE_OUT)
		recharge_tween.tween_property(shield, "scale", Vector3.ONE, 0.20)

func break_bubble_shield(enemy: CharacterBody3D) -> void:
	enemy.set_meta("bubble_shield_charged", false)
	enemy.set_meta("bubble_shield_recharge", 3.0)
	var shield = enemy.get_meta("bubble_shield_visual", null)
	if not is_instance_valid(shield):
		return
	shield.visible = true
	shield.scale = Vector3.ONE
	var break_tween := create_tween()
	break_tween.set_trans(Tween.TRANS_SINE)
	break_tween.set_ease(Tween.EASE_OUT)
	break_tween.tween_property(shield, "scale", Vector3.ONE * 1.16, 0.07)
	break_tween.set_ease(Tween.EASE_IN)
	break_tween.tween_property(shield, "scale", Vector3.ONE * 0.02, 0.11)
	break_tween.tween_callback(func():
		if is_instance_valid(shield):
			shield.visible = false
			shield.scale = Vector3.ONE
	)

func update_miniboss_fire_trail(enemy: CharacterBody3D, delta: float) -> void:
	var rare_traits: Array = enemy.get_meta("rare_traits", [])
	if not bool(enemy.get_meta("is_miniboss", false)) or not rare_traits.has("fire"):
		return
	if enemy.velocity.length() < 0.8:
		return
	var fire_clock := float(enemy.get_meta("fire_trail_clock", 0.0)) + delta
	if fire_clock >= 0.5:
		fire_clock = 0.0
		var behind := enemy.global_position + enemy.global_transform.basis.z * 0.75
		spawn_miniboss_fire_trail(behind)
	enemy.set_meta("fire_trail_clock", fire_clock)

func spawn_miniboss_fire_trail(at: Vector3) -> void:
	var fire := Area3D.new()
	fire.name = "DemonFireTrail"
	fire.collision_layer = 0
	fire.collision_mask = 1
	fire.set_meta("age", 0.0)
	fire.set_meta("hit_player", false)
	fire.set_meta("damage", scaled_enemy_damage(1))
	var shape_node := CollisionShape3D.new()
	var fire_shape := BoxShape3D.new()
	fire_shape.size = Vector3(0.95, 0.35, 0.95)
	shape_node.shape = fire_shape
	shape_node.position.y = 0.16
	fire.add_child(shape_node)
	var fire_colors := [Color("ff3929"), Color("ff7a24"), Color("ffd447"), Color("e53a28")]
	var flames: Array[MeshInstance3D] = []
	for i in range(4):
		var cone := CylinderMesh.new()
		cone.top_radius = 0.015
		cone.bottom_radius = round_rng.randf_range(0.12, 0.19)
		cone.height = round_rng.randf_range(0.42, 0.68)
		var flame := MeshInstance3D.new()
		flame.mesh = cone
		flame.material_override = shared_material(fire_colors[i], 0.35, true)
		flame.position = Vector3(round_rng.randf_range(-0.3, 0.3), cone.height * 0.36, round_rng.randf_range(-0.3, 0.3))
		flame.scale = Vector3.ONE * round_rng.randf_range(0.75, 1.15)
		flame.rotation.z = deg_to_rad(round_rng.randf_range(-16.0, 16.0))
		flame.set_meta("base_scale", flame.scale)
		flame.set_meta("phase", round_rng.randf_range(0.0, TAU))
		fire.add_child(flame)
		flames.append(flame)
	fire.set_meta("flames", flames)
	add_child(fire)
	fire.global_position = Vector3(at.x, 0.0, at.z)
	fire.body_entered.connect(_on_miniboss_fire_body_entered.bind(fire))
	fire_trails.append(fire)

func _on_miniboss_fire_body_entered(body: Node3D, fire: Area3D) -> void:
	if screen != "game" or body != player or not is_instance_valid(fire) or bool(fire.get_meta("hit_player", false)):
		return
	fire.set_meta("hit_player", true)
	damage_player(int(fire.get_meta("damage", 10)))

func update_fire_trails(delta: float) -> void:
	for i in range(fire_trails.size() - 1, -1, -1):
		var fire := fire_trails[i]
		if not is_instance_valid(fire):
			fire_trails.remove_at(i)
			continue
		var age := float(fire.get_meta("age", 0.0)) + delta
		fire.set_meta("age", age)
		var flames: Array = fire.get_meta("flames", [])
		for flame in flames:
			if not is_instance_valid(flame): continue
			var phase := float(flame.get_meta("phase", 0.0)) + delta * 9.0
			flame.set_meta("phase", phase)
			var base_scale: Vector3 = flame.get_meta("base_scale", Vector3.ONE)
			var pulse := 0.84 + sin(phase) * 0.16
			flame.scale = Vector3(base_scale.x * pulse, base_scale.y * (0.78 + sin(phase + 0.8) * 0.22), base_scale.z * pulse)
			flame.rotation.y += delta * 2.8
		if age >= 10.0:
			fire.queue_free()
			fire_trails.remove_at(i)

func animate_pitchfork_attack(enemy: CharacterBody3D) -> void:
	if not is_instance_valid(enemy) or screen != "game" or bool(enemy.get_meta("pitchfork_attacking", false)):
		return
	var fork = enemy.get_meta("pitchfork_weapon", null)
	var arm = enemy.get_meta("pitchfork_arm", null)
	if not is_instance_valid(fork) or not is_instance_valid(arm):
		return
	var rest_position := Vector3(0.06, -0.11, -0.34)
	var rest_rotation := Vector3(0.0, 0.0, deg_to_rad(-18.0))
	var windup_position: Vector3
	var windup_rotation: Vector3
	var thrust_position: Vector3
	var thrust_rotation: Vector3
	var windup_arm_rotation: Vector3
	var thrust_arm_rotation: Vector3
	var windup_time: float
	var thrust_time: float
	var recover_time: float
	match PITCHFORK_ATTACK_VARIANT:
		0: # Compact jab: quick, but less readable from a distance.
			windup_position = Vector3(0.06, -0.11, -0.06)
			windup_rotation = Vector3(0.08, 0.0, deg_to_rad(-30.0))
			thrust_position = Vector3(0.06, -0.11, -0.56)
			thrust_rotation = Vector3(-1.34, 0.0, deg_to_rad(-4.0))
			windup_arm_rotation = Vector3(-0.10, 0.0, deg_to_rad(0.10))
			thrust_arm_rotation = Vector3(0.18, 0.0, deg_to_rad(-0.02))
			windup_time = 0.14
			thrust_time = 0.11
			recover_time = 0.18
		1: # Selected: shoulder pull-back, grounded two-handed-feeling drive, clear recoil.
			windup_position = Vector3(0.06, -0.08, 0.07)
			windup_rotation = Vector3(0.22, 0.0, deg_to_rad(-34.0))
			thrust_position = Vector3(0.06, -0.11, -0.80)
			thrust_rotation = Vector3(-1.48, 0.0, deg_to_rad(-2.0))
			windup_arm_rotation = Vector3(-0.20, 0.0, deg_to_rad(0.14))
			thrust_arm_rotation = Vector3(0.28, 0.0, deg_to_rad(-0.04))
			windup_time = 0.22
			thrust_time = 0.15
			recover_time = 0.24
		_:
			windup_position = Vector3(0.06, 0.12, -0.04)
			windup_rotation = Vector3(0.55, 0.0, deg_to_rad(-24.0))
			thrust_position = Vector3(0.06, -0.12, -0.64)
			thrust_rotation = Vector3(-1.18, 0.0, deg_to_rad(3.0))
			windup_arm_rotation = Vector3(-0.22, 0.0, deg_to_rad(0.10))
			thrust_arm_rotation = Vector3(0.22, 0.0, deg_to_rad(-0.02))
			windup_time = 0.24
			thrust_time = 0.17
			recover_time = 0.25
	var serial := int(enemy.get_meta("pitchfork_attack_serial", 0)) + 1
	enemy.set_meta("pitchfork_attack_serial", serial)
	enemy.set_meta("pitchfork_attacking", true)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(fork, "position", windup_position, windup_time)
	tween.parallel().tween_property(fork, "rotation", windup_rotation, windup_time)
	tween.parallel().tween_property(arm, "rotation", windup_arm_rotation, windup_time)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(fork, "position", thrust_position, thrust_time)
	tween.parallel().tween_property(fork, "rotation", thrust_rotation, thrust_time)
	tween.parallel().tween_property(arm, "rotation", thrust_arm_rotation, thrust_time)
	tween.tween_callback(apply_pitchfork_hit.bind(enemy, serial))
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(fork, "position", rest_position, recover_time)
	tween.parallel().tween_property(fork, "rotation", rest_rotation, recover_time)
	tween.parallel().tween_property(arm, "rotation", Vector3.ZERO, recover_time)
	tween.tween_callback(func():
		if is_instance_valid(enemy) and int(enemy.get_meta("pitchfork_attack_serial", -1)) == serial:
			enemy.set_meta("pitchfork_attacking", false)
	)

func apply_pitchfork_hit(enemy: CharacterBody3D, serial: int) -> void:
	if not is_instance_valid(enemy) or screen != "game" or not is_instance_valid(player):
		return
	if int(enemy.get_meta("pitchfork_attack_serial", -1)) != serial:
		return
	var strike_shape = enemy.get_meta("pitchfork_hit_shape", null)
	if not is_instance_valid(strike_shape) or strike_shape.shape == null:
		return
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = strike_shape.shape
	query.transform = strike_shape.global_transform
	query.collision_mask = 1
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [enemy.get_rid()]
	for result in get_world_3d().direct_space_state.intersect_shape(query, 12):
		if result.get("collider") == player:
			damage_player(int(enemy.get_meta("contact_damage", 10)))
			return

func update_slingshot_peasant(enemy: CharacterBody3D, toward: Vector3, distance: float, delta: float) -> void:
	var direction := toward.normalized() if distance > 0.001 else Vector3.FORWARD
	var speed_multiplier := float(enemy.get_meta("move_speed_multiplier", 1.0))
	if distance > 9.5:
		enemy.velocity = direction * 2.55 * speed_multiplier
	elif distance < 5.2:
		enemy.velocity = -direction * 1.14 * speed_multiplier
	else:
		enemy.velocity = Vector3.ZERO
	enemy.move_and_slide()
	var attack_clock := float(enemy.get_meta("attack_clock", 1.0)) - delta
	if attack_clock <= 0.0 and distance >= 2.0 and distance <= 13.5 and not bool(enemy.get_meta("sling_attacking", false)):
		enemy.set_meta("attack_clock", 2.1 / enemy_speed_multiplier())
		animate_slingshot_attack(enemy)
	else:
		enemy.set_meta("attack_clock", maxf(0.0, attack_clock))
	pose_slingshot_pull_arm(enemy)

func animate_slingshot_attack(enemy: CharacterBody3D) -> void:
	if not is_instance_valid(enemy) or screen != "game":
		return
	if bool(enemy.get_meta("sling_attacking", false)):
		return
	enemy.set_meta("sling_attacking", true)
	var sling = enemy.get_meta("slingshot_weapon", null)
	var pull_hand = enemy.get_meta("slingshot_pull_hand", null)
	if not is_instance_valid(sling) or not is_instance_valid(pull_hand):
		enemy.set_meta("sling_attacking", false)
		return
	var pouch = sling.get_meta("pouch", null)
	var loaded_stone = sling.get_meta("loaded_stone", null)
	if not is_instance_valid(pouch) or not is_instance_valid(loaded_stone):
		enemy.set_meta("sling_attacking", false)
		return
	var pouch_rest: Vector3 = sling.get_meta("pouch_rest_position")
	var pouch_draw: Vector3 = sling.get_meta("pouch_draw_position")
	var hand_rest: Vector3 = enemy.get_meta("slingshot_pull_hand_rest")
	var hand_draw := enemy.to_local(sling.to_global(pouch_draw + Vector3(0, 0, 0.10)))
	loaded_stone.visible = true
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(pouch, "position", pouch_draw, 0.32)
	tween.parallel().tween_property(pull_hand, "position", hand_draw, 0.30)
	tween.tween_callback(fire_slingshot_stone.bind(enemy))
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(pouch, "position", pouch_rest, 0.10)
	tween.parallel().tween_property(pull_hand, "position", hand_rest, 0.20)
	tween.tween_interval(0.10)
	tween.tween_callback(func():
		if is_instance_valid(enemy): enemy.set_meta("sling_attacking", false)
	)

func fire_slingshot_stone(enemy: CharacterBody3D) -> void:
	if not is_instance_valid(enemy) or not enemy.is_inside_tree() or screen != "game" or not is_instance_valid(player) or not player.is_inside_tree():
		return
	var sling = enemy.get_meta("slingshot_weapon", null)
	if not is_instance_valid(sling):
		return
	var loaded_stone = sling.get_meta("loaded_stone", null)
	if not is_instance_valid(loaded_stone):
		return
	var origin: Vector3 = loaded_stone.global_position
	loaded_stone.visible = false
	var target := player.global_position + Vector3(0, 0.90, 0)
	var horizontal := target - origin
	horizontal.y = 0.0
	var direction := horizontal.normalized() if horizontal.length_squared() > 0.001 else Vector3.FORWARD
	var rock := Area3D.new()
	rock.name = "SlingshotStone"
	rock.collision_layer = 0
	rock.collision_mask = 1
	var rock_shape_node := CollisionShape3D.new()
	var rock_shape := SphereShape3D.new()
	rock_shape.radius = 0.25
	rock_shape_node.shape = rock_shape
	rock.add_child(rock_shape_node)
	add_ball(rock, Vector3.ZERO, Vector3(0.27, 0.22, 0.25), material(Color("625b50"), 0.97))
	add_child(rock)
	rock.global_position = origin
	rock.set_meta("damage", int(enemy.get_meta("contact_damage", 10)))
	rock.body_entered.connect(_on_stone_projectile_body_entered.bind(rock))
	stone_projectiles.append({"node": rock, "velocity": direction * 12.0 + Vector3(0, 1.0, 0), "life": 2.5})

func update_stone_projectiles(delta: float) -> void:
	for i in range(stone_projectiles.size() - 1, -1, -1):
		var shot: Dictionary = stone_projectiles[i]
		var rock_ref = shot.get("node")
		if not is_instance_valid(rock_ref) or rock_ref.is_queued_for_deletion():
			stone_projectiles.remove_at(i)
			continue
		var rock := rock_ref as Area3D
		var velocity: Vector3 = shot.velocity
		velocity.y -= 4.0 * delta
		rock.global_position += velocity * delta
		rock.rotate_y(delta * 7.0)
		shot.velocity = velocity
		shot.life = float(shot.life) - delta
		if float(shot.life) <= 0.0:
			rock.queue_free()
			stone_projectiles.remove_at(i)
		else:
			stone_projectiles[i] = shot

func _on_stone_projectile_body_entered(body: Node3D, rock: Area3D) -> void:
	if not is_instance_valid(rock) or bool(rock.get_meta("spent", false)):
		return
	# The projectile begins inside its owner's collision capsule while the
	# slingshot snaps forward. Ignore every body except the player so it can
	# leave the shooter cleanly instead of being deleted on the first frame.
	if body != player:
		return
	rock.set_meta("spent", true)
	damage_player(int(rock.get_meta("damage", 10)))
	rock.queue_free()

func heal_from_kill(amount: int) -> void:
	var allowed := mini(maxi(0, 15 - healing_used), maxi(0, amount))
	healing_used += allowed
	player_health = mini(player_max_health, player_health + allowed)

func spawn_combat_number(target: Node3D, amount: int, critical: bool, source: String) -> void:
	if combat_numbers_active >= 45 or not is_instance_valid(target): return
	var label := Label3D.new()
	label.text = ("%d!" if critical else "%d") % amount
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 34 if critical else 26
	label.pixel_size = 0.008
	label.outline_size = 5
	label.modulate = Color("ffd66b") if critical else (Color("90d75d") if source == "poison" else Color("f5e5ce"))
	add_child(label)
	label.global_position = target.global_position + Vector3(round_rng.randf_range(-0.25, 0.25), 1.65, 0)
	combat_numbers_active += 1
	combat_number_labels.append({"node": label, "start_y": label.position.y, "elapsed": 0.0})

func update_combat_numbers(delta: float) -> void:
	for i in range(combat_number_labels.size() - 1, -1, -1):
		var entry: Dictionary = combat_number_labels[i]
		var label: Label3D = entry.node
		if not is_instance_valid(label):
			combat_numbers_active = maxi(0, combat_numbers_active - 1)
			combat_number_labels.remove_at(i)
			continue
		var elapsed := float(entry.elapsed) + delta
		var progress := clampf(elapsed / 0.55, 0.0, 1.0)
		var eased := 1.0 - (1.0 - progress) * (1.0 - progress)
		label.position.y = float(entry.start_y) + 0.85 * eased
		if progress >= 1.0:
			label.queue_free()
			combat_numbers_active = maxi(0, combat_numbers_active - 1)
			combat_number_labels.remove_at(i)
		else:
			entry.elapsed = elapsed
			combat_number_labels[i] = entry

func update_status_label(target: Node, statuses: Dictionary) -> void:
	var label := target.get_node_or_null("CombatStatusLabel") as Label3D
	if statuses.is_empty():
		if is_instance_valid(label): label.queue_free()
		return
	if not is_instance_valid(label):
		label = Label3D.new()
		label.name = "CombatStatusLabel"
		label.position = Vector3(0, 2.45, 0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 24
		label.pixel_size = 0.006
		label.outline_size = 5
		target.add_child(label)
	var names := {"poison": "ЯД", "bleed": "КРОВЬ", "burn": "ОГОНЬ"}
	var parts: Array[String] = []
	for effect in statuses:
		parts.append("%s ×%d" % [String(names.get(effect, effect)), int(statuses[effect]["stacks"])])
	label.text = " · ".join(parts)
	label.modulate = Color("a5e870") if statuses.has("poison") else (Color("ffb454") if statuses.has("burn") else Color("ef7777"))

func apply_enemy_status(target: Node, effect: String) -> void:
	if not is_instance_valid(target) or target.is_queued_for_deletion(): return
	var statuses: Dictionary = target.get_meta("combat_statuses", {})
	var status: Dictionary = statuses.get(effect, {"stacks": 0, "remaining": 0.0, "tick": 1.0})
	status["stacks"] = mini(Balance.MAX_DOT_STACKS, int(status["stacks"]) + 1)
	status["remaining"] = 3.0
	statuses[effect] = status
	target.set_meta("combat_statuses", statuses)
	update_status_label(target, statuses)
	if not target.is_in_group("combat_status_enemies"): target.add_to_group("combat_status_enemies")

func update_combat_status(delta: float) -> void:
	for target in get_tree().get_nodes_in_group("combat_status_enemies"):
		if not is_instance_valid(target) or target.is_queued_for_deletion(): continue
		var statuses: Dictionary = target.get_meta("combat_statuses", {})
		for effect in statuses.keys():
			var status: Dictionary = statuses[effect]
			status["remaining"] = float(status["remaining"]) - delta
			status["tick"] = float(status["tick"]) - delta
			if float(status["tick"]) <= 0.0:
				status["tick"] = float(status["tick"]) + 1.0
				var per_stack := 3 if String(effect) == "poison" else 4
				damage_enemy(target, per_stack * int(status["stacks"]), String(effect), false)
				if not is_instance_valid(target) or target.is_queued_for_deletion(): break
			if float(status["remaining"]) <= 0.0: statuses.erase(effect)
			else: statuses[effect] = status
		if not is_instance_valid(target) or target.is_queued_for_deletion(): continue
		target.set_meta("combat_statuses", statuses)
		update_status_label(target, statuses)
		if statuses.is_empty(): target.remove_from_group("combat_status_enemies")

func trigger_combat_effects(trigger: String, target: Node, at: Vector3) -> void:
	var chances: Dictionary = {}
	for modifier in run_combat_modifiers:
		if String(modifier.get("type", "")) != "trigger" or String(modifier.get("trigger", "")) != trigger: continue
		var effect := String(modifier.get("effect", ""))
		chances[effect] = float(chances.get(effect, 0.0)) + float(modifier.get("value", 0.0))
	for effect in chances:
		if round_rng.randf() >= minf(0.85, float(chances[effect])): continue
		match String(effect):
			"poison", "bleed", "burn": apply_enemy_status(target, String(effect))
			"explode": combat_explosion(at)
			"chain": combat_chain(at, target)

func combat_explosion(at: Vector3) -> void:
	var pulse := MeshInstance3D.new()
	pulse.mesh = get_shared_sphere_mesh()
	if explosion_pulse_material == null:
		explosion_pulse_material = material(Color(1.0, 0.35, 0.07, 0.46), 0.5, true)
		explosion_pulse_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pulse.material_override = explosion_pulse_material
	add_child(pulse)
	pulse.global_position = at + Vector3(0, 0.65, 0)
	pulse.scale = Vector3.ONE * 0.2
	var tween := create_tween()
	tween.tween_property(pulse, "scale", Vector3(5.6, 1.2, 5.6), 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(pulse.queue_free)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is Node3D and is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			var offset: Vector3 = enemy.global_position - at
			offset.y = 0.0
			if offset.length_squared() <= 2.8 * 2.8: damage_enemy(enemy, 8, "explosion", false)

func combat_chain(at: Vector3, origin: Node) -> void:
	var candidates: Array = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == origin or not (enemy is Node3D) or not is_instance_valid(enemy) or enemy.is_queued_for_deletion(): continue
		if enemy.global_position.distance_squared_to(at) <= 4.0 * 4.0: candidates.append(enemy)
	candidates.sort_custom(func(a, b): return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	for i in range(mini(2, candidates.size())):
		damage_enemy(candidates[i], 6, "chain", false)

func damage_enemy(target: Node, amount: int, source: String = "melee", allow_procs: bool = true) -> void:
	if not is_instance_valid(target) or target.is_queued_for_deletion() or screen != "game": return
	if not target.is_in_group("enemies") or bool(target.get_meta("resurrection_animating", false)): return
	if target.is_in_group("boss") and String(target.get_meta("boss_type", "")) == "solar_ifrit":
		var dash_state := String(target.get_meta("ifrit_dash_state", ""))
		if dash_state != "": return
		var evade_cooldown := float(target.get_meta("ifrit_evasion_cooldown", 0.0))
		if evade_cooldown <= 0.0 and round_rng.randf() < 0.32:
			var escape: Vector3 = target.global_position - player.global_position
			escape.y = 0.0
			if escape.length_squared() < 0.001: escape = Vector3.RIGHT
			escape = escape.normalized()
			var side := Vector3(-escape.z, 0.0, escape.x) * (1.0 if round_rng.randf() < 0.5 else -1.0)
			target.set_meta("ifrit_dash_direction", (escape * 0.55 + side * 0.85).normalized())
			target.set_meta("ifrit_dash_state", "windup")
			target.set_meta("ifrit_dash_timer", 0.18)
			target.set_meta("ifrit_evasion_cooldown", 2.8)
			return
	if target.is_in_group("peasants") and bool(target.get_meta("bubble_shield_charged", false)):
		break_bubble_shield(target as CharacterBody3D)
		return
	var tags := Balance.source_tags(source)
	if allow_procs and equipped_weapon_passive() == "fracture" and round_rng.randf() < 0.15: amount += 5
	var raw := Balance.stat_value(float(amount), "damage", run_combat_modifiers, tags)
	var crit_chance := minf(Balance.MAX_CRIT_CHANCE, Balance.stat_value(Balance.BASE_CRIT_CHANCE, "crit_chance", run_combat_modifiers, tags))
	var critical := allow_procs and source in ["melee", "projectile"] and round_rng.randf() < crit_chance
	if critical:
		raw *= Balance.stat_value(Balance.BASE_CRIT_MULTIPLIER, "crit_multiplier", run_combat_modifiers, tags)
	var traits: Array = target.get_meta("rare_traits", [])
	var armor := (20.0 if target.is_in_group("boss") else (35.0 if bool(target.get_meta("is_miniboss", false)) else 0.0)) if tags.has("physical") else 0.0
	if tags.has("physical") and traits.has("armor"): armor += 50.0
	var resistance := (0.25 if target.is_in_group("boss") or traits.has("venom_guard") or String(target.get_meta("desert_type", "")) == "snake" else 0.0) if tags.has("poison") else 0.0
	if tags.has("fire"): resistance = 0.50 if traits.has("fire_guard") else (0.20 if target.is_in_group("boss") else 0.0)
	amount = maxi(1, roundi(raw * (1.0 - Balance.armor_reduction(armor)) * (1.0 - clampf(resistance, 0.0, 0.75))))
	var at: Vector3 = target.global_position
	var hp_before := boss_health if target.is_in_group("boss") else int(target.get_meta("health", 20))
	run_damage_dealt += mini(maxi(0, hp_before), amount)
	show_enemy_hit_feedback(target)
	spawn_combat_number(target as Node3D, amount, critical, source)
	if target.is_in_group("peasants") and source in ["melee", "projectile", "area", "explosion", "chain"]:
		var away: Vector3 = at - player.global_position
		away.y = 0.0
		if away.length_squared() > 0.001:
			target.set_meta("knockback_velocity", away.normalized() * 3.6 * run_knockback_multiplier)
			target.set_meta("knockback_time", 0.16)
	if target.is_in_group("boss"):
		boss_health = maxi(0, boss_health - amount)
		if boss_health <= 0:
			run_enemies_killed += 1
			if not debug_run: award_meta_experience(selected_character, 100)
			spawn_experience_orb(at, 30, "main_boss")
			try_drop_boss_weapon(target)
			target.queue_free()
			if is_instance_valid(boss_charge_line): boss_charge_line.visible = false
			if is_instance_valid(boss_jump_marker): boss_jump_marker.visible = false
			boss = null
			if swarm_active:
				open_swarm_checkpoint()
			else:
				finish_run(true)
			return
		if allow_procs:
			trigger_combat_effects("on_hit", target, at)
			if critical: trigger_combat_effects("on_crit", target, at)
		return
	var hp := int(target.get_meta("health", 20)) - amount
	target.set_meta("health", hp)
	if hp > 0:
		if allow_procs:
			trigger_combat_effects("on_hit", target, at)
			if critical: trigger_combat_effects("on_crit", target, at)
		return
	var rare_traits: Array = target.get_meta("rare_traits", [])
	if bool(target.get_meta("is_miniboss", false)) and rare_traits.has("resurrection") and not bool(target.get_meta("resurrected", false)):
		target.set_meta("resurrected", true)
		target.set_meta("health", int(target.get_meta("max_health", 40)))
		target.set_meta("attack_clock", 0.45)
		target.set_meta("knockback_time", 0.0)
		animate_miniboss_resurrection(target as CharacterBody3D)
		return
	var passive := equipped_weapon_passive()
	if passive in ["siphon", "devour"] and weapon_siphon_clock <= 0.0:
		heal_from_kill(10)
		weapon_siphon_clock = 0.8 if passive == "devour" else 2.0
	elif passive == "momentum":
		dash_cooldown_timer = maxf(0.0, dash_cooldown_timer - 0.15)
	if run_life_on_kill > 0: heal_from_kill(run_life_on_kill)
	if not bool(target.get_meta("debug_spawn", false)):
		round_kills += 1
		run_enemies_killed += 1
	if bool(target.get_meta("is_miniboss", false)) and not bool(target.get_meta("debug_spawn", false)):
		try_drop_boss_weapon(target)
	elif not bool(target.get_meta("debug_spawn", false)):
		try_drop_gem(0.015)
	if not debug_run and not bool(target.get_meta("debug_spawn", false)): award_meta_experience(selected_character, 10)
	var orb_tier := String(target.get_meta("experience_tier", experience_tier_for_enemy(target)))
	var orb_value := int(target.get_meta("experience_value", experience_for_tier(orb_tier)))
	spawn_experience_orb(at, orb_value, orb_tier)
	if not debug_run and not bool(target.get_meta("debug_spawn", false)): register_enemy_defeated(selected_map)
	target.remove_from_group("peasants")
	target.remove_from_group("enemies")
	target.queue_free()
	if source in ["melee", "projectile", "poison", "bleed", "burn"]:
		trigger_combat_effects("on_kill", target, at)
	if allow_procs and source in ["melee", "projectile"]:
		trigger_combat_effects("on_hit", target, at)
		if critical: trigger_combat_effects("on_crit", target, at)

func animate_miniboss_resurrection(enemy: CharacterBody3D) -> void:
	if not is_instance_valid(enemy): return
	enemy.set_meta("resurrection_animating", true)
	enemy.velocity = Vector3.ZERO
	var original_position := enemy.position
	var original_scale := enemy.scale
	var body_shape := enemy.get_child(0) as CollisionShape3D
	if body_shape != null: body_shape.set_deferred("disabled", true)
	var grave := Node3D.new()
	grave.name = "DemonGraveMarker"
	var stone := material(Color("55525d"), 0.95)
	var edge := material(Color("827a83"), 0.9)
	add_box(grave, Vector3(0, 0.57, -0.42), Vector3(0.70, 0.95, 0.20), stone)
	add_ball(grave, Vector3(0, 1.00, -0.42), Vector3(0.70, 0.30, 0.20), stone)
	add_box(grave, Vector3(0, 0.08, -0.42), Vector3(0.94, 0.16, 0.34), edge)
	add_box(grave, Vector3(0, 0.70, -0.535), Vector3(0.09, 0.58, 0.045), edge)
	add_box(grave, Vector3(0, 0.76, -0.535), Vector3(0.36, 0.09, 0.045), edge)
	add_child(grave)
	grave.global_position = enemy.global_position + Vector3(0, -0.55, 0)
	grave.scale = Vector3(0.08, 0.08, 0.08)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(grave, "global_position", enemy.global_position, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(grave, "scale", Vector3.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(enemy, "position:y", original_position.y - 1.15, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(enemy, "scale", original_scale * 0.16, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.set_parallel(false)
	tween.tween_interval(0.28)
	tween.tween_callback(spawn_resurrection_sparks.bind(enemy.global_position + Vector3(0, 0.35, 0)))
	tween.set_parallel(true)
	tween.tween_property(enemy, "position", original_position, 0.62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(enemy, "scale", original_scale, 0.62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(grave, "rotation:y", deg_to_rad(13.0), 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.set_parallel(false)
	tween.tween_property(grave, "scale", Vector3.ZERO, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		if is_instance_valid(enemy):
			enemy.set_meta("resurrection_animating", false)
			if body_shape != null and is_instance_valid(body_shape): body_shape.set_deferred("disabled", false)
		if is_instance_valid(grave): grave.queue_free()
	)

func spawn_resurrection_sparks(at: Vector3) -> void:
	var spark_mesh := get_shared_sphere_mesh()
	var spark_materials: Array[StandardMaterial3D] = [
		shared_material(Color("d36bff"), 0.25, true),
		shared_material(Color("ff72bf"), 0.25, true)
	]
	for i in range(9):
		var spark := MeshInstance3D.new()
		spark.mesh = spark_mesh
		spark.material_override = spark_materials[i % spark_materials.size()]
		spark.scale = Vector3.ONE * 0.14
		add_child(spark)
		spark.global_position = at
		var offset := Vector3(round_rng.randf_range(-0.75, 0.75), round_rng.randf_range(0.45, 1.5), round_rng.randf_range(-0.75, 0.75))
		var burst := create_tween()
		burst.set_parallel(true)
		burst.tween_property(spark, "global_position", at + offset, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		burst.tween_property(spark, "scale", Vector3.ZERO, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		burst.set_parallel(false)
		burst.tween_callback(spark.queue_free)

func show_enemy_hit_feedback(target: Node3D) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree(): return
	if not target.has_meta("hit_feedback_meshes"):
		target.set_meta("hit_feedback_meshes", target.find_children("*", "MeshInstance3D", true, false))
	var hit_meshes: Array = target.get_meta("hit_feedback_meshes", [])
	for mesh in hit_meshes:
		if is_instance_valid(mesh): (mesh as MeshInstance3D).material_overlay = red_flash_material
	if not target.has_meta("hit_feedback_timer"):
		enemy_hit_feedback_targets.append(weakref(target))
	target.set_meta("hit_feedback_timer", 0.11)
	var origin := target.global_position + Vector3(0, 0.95, 0)
	var speck_count := mini(2, maxi(0, MAX_BLOOD_SPRAYS - blood_sprays.size()))
	for i in range(speck_count):
		var speck := Sprite3D.new()
		speck.texture = blood_texture
		speck.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		speck.pixel_size = 0.010
		speck.modulate = Color("d92e38")
		add_child(speck)
		speck.global_position = origin
		var velocity := Vector3(round_rng.randf_range(-2.2, 2.2), round_rng.randf_range(0.7, 2.4), round_rng.randf_range(-2.2, 2.2))
		blood_sprays.append({"node": speck, "velocity": velocity, "life": round_rng.randf_range(0.25, 0.42)})

func update_enemy_hit_feedback(delta: float) -> void:
	for i in range(enemy_hit_feedback_targets.size() - 1, -1, -1):
		var target_ref: WeakRef = enemy_hit_feedback_targets[i]
		var target = target_ref.get_ref()
		if not is_instance_valid(target):
			enemy_hit_feedback_targets.remove_at(i)
			continue
		var remaining := float(target.get_meta("hit_feedback_timer", 0.0)) - delta
		if remaining > 0.0:
			target.set_meta("hit_feedback_timer", remaining)
			continue
		for mesh in target.get_meta("hit_feedback_meshes", []):
			if is_instance_valid(mesh): (mesh as MeshInstance3D).material_overlay = null
		target.remove_meta("hit_feedback_timer")
		enemy_hit_feedback_targets.remove_at(i)

func spawn_experience_orb(at: Vector3, amount: int = 1, tier: String = "common") -> void:
	if amount <= 0: return
	var orb := Area3D.new()
	orb.name = "ExperienceOrb"
	orb.add_to_group("experience_orbs")
	orb.set_meta("experience_value", amount)
	orb.set_meta("experience_tier", tier)
	orb.set_meta("orb_age", 0.0)
	orb.set_meta("collected", false)
	orb.collision_layer = 0
	orb.collision_mask = 1
	var orb_shape_node := CollisionShape3D.new()
	var orb_shape := SphereShape3D.new()
	orb_shape.radius = 0.48
	orb_shape_node.shape = orb_shape
	orb.add_child(orb_shape_node)
	var orb_mesh := MeshInstance3D.new()
	orb_mesh.mesh = get_shared_sphere_mesh()
	orb_mesh.scale = Vector3.ONE * 0.44
	orb_mesh.name = "OrbMesh"
	orb.add_child(orb_mesh)
	orb.position = at + Vector3(0, 0.42, 0)
	add_child(orb)
	update_experience_orb_visual(orb)
	orb.body_entered.connect(_on_experience_orb_body_entered.bind(orb))

func _on_experience_orb_body_entered(body: Node3D, orb: Area3D) -> void:
	if body != player or not is_instance_valid(orb) or bool(orb.get_meta("collected", false)): return
	orb.set_meta("collected", true)
	orb.remove_from_group("experience_orbs")
	orb.queue_free()
	award_experience(int(orb.get_meta("experience_value", 1)))

func update_experience_orbs(delta: float) -> void:
	var orbs := get_tree().get_nodes_in_group("experience_orbs")
	var merge_buckets: Dictionary = {}
	for orb in orbs:
		if not is_instance_valid(orb) or orb.is_queued_for_deletion(): continue
		orb.set_meta("orb_age", float(orb.get_meta("orb_age", 0.0)) + delta)
		if orb.has_meta("merge_partner") or float(orb.get_meta("orb_age", 0.0)) < 4.0: continue
		var bucket_position: Vector3 = orb.global_position
		var bucket_cell := Vector2i(floori(bucket_position.x / EXPERIENCE_ORB_MERGE_DISTANCE), floori(bucket_position.z / EXPERIENCE_ORB_MERGE_DISTANCE))
		var orb_bucket: Array = merge_buckets.get(bucket_cell, [])
		orb_bucket.append(orb)
		merge_buckets[bucket_cell] = orb_bucket
	for orb in orbs:
		if not is_instance_valid(orb) or orb.is_queued_for_deletion(): continue
		if not orb.has_meta("merge_partner") and float(orb.get_meta("orb_age", 0.0)) >= 4.0:
			var orb_position: Vector3 = orb.global_position
			var orb_cell := Vector2i(floori(orb_position.x / EXPERIENCE_ORB_MERGE_DISTANCE), floori(orb_position.z / EXPERIENCE_ORB_MERGE_DISTANCE))
			var found_partner: Area3D
			for cell_x in range(orb_cell.x - 1, orb_cell.x + 2):
				for cell_z in range(orb_cell.y - 1, orb_cell.y + 2):
					var partner_bucket: Array = merge_buckets.get(Vector2i(cell_x, cell_z), [])
					for nearby in partner_bucket:
						if nearby == orb or nearby.has_meta("merge_partner"): continue
						if orb_position.distance_squared_to(nearby.global_position) <= EXPERIENCE_ORB_MERGE_DISTANCE * EXPERIENCE_ORB_MERGE_DISTANCE:
							found_partner = nearby
							break
					if is_instance_valid(found_partner): break
				if is_instance_valid(found_partner): break
			if is_instance_valid(found_partner):
				orb.set_meta("merge_partner", found_partner)
				found_partner.set_meta("merge_partner", orb)
		if orb.has_meta("merge_partner"):
			update_experience_orb_merge_motion(orb, delta)
			continue
		var toward: Vector3 = player.global_position + Vector3(0, 0.55, 0) - orb.global_position
		var distance := toward.length()
		if distance <= 0.65:
			_on_experience_orb_body_entered(player, orb)
			continue
		var pickup_radius := 3.5 * (1.0 + run_magnet_bonus)
		if distance < pickup_radius:
			var strength := 1.0 - distance / pickup_radius
			var speed := lerpf(0.45, 3.2, strength * strength)
			orb.global_position += toward.normalized() * speed * delta

func update_experience_orb_merge_motion(orb: Area3D, delta: float) -> void:
	var partner := orb.get_meta("merge_partner") as Area3D
	if not is_instance_valid(partner) or partner.is_queued_for_deletion():
		orb.remove_meta("merge_partner")
		return
	var distance := orb.global_position.distance_to(partner.global_position)
	if distance <= 0.12:
		merge_experience_orbs(orb, partner)
		return
	var midpoint := (orb.global_position + partner.global_position) * 0.5
	var move_distance := minf(4.5 * delta, distance * 0.5)
	orb.global_position = orb.global_position.move_toward(midpoint, move_distance)

func merge_experience_orbs(orb: Area3D, nearby: Area3D) -> void:
	var total := int(orb.get_meta("experience_value", 1)) + int(nearby.get_meta("experience_value", 1))
	orb.set_meta("experience_value", total)
	orb.set_meta("experience_tier", experience_tier_for_value(total))
	if orb.has_meta("merge_partner"):
		orb.remove_meta("merge_partner")
	if nearby.has_meta("merge_partner"):
		nearby.remove_meta("merge_partner")
	nearby.set_meta("collected", true)
	nearby.remove_from_group("experience_orbs")
	nearby.queue_free()
	update_experience_orb_visual(orb)

func update_experience_orb_visual(orb: Area3D) -> void:
	var amount := int(orb.get_meta("experience_value", 1))
	var tier := experience_tier_for_value(amount)
	var size_scale := experience_orb_size_scale(amount)
	orb.set_meta("experience_tier", tier)
	var orb_mesh := orb.get_node_or_null("OrbMesh") as MeshInstance3D
	if orb_mesh != null:
		orb_mesh.scale = Vector3.ONE * (0.44 * size_scale)
		orb_mesh.material_override = shared_material(experience_tier_color(tier), 0.3, true)
	var shape_node := orb.get_child(0) as CollisionShape3D
	if shape_node != null and shape_node.shape is SphereShape3D:
		(shape_node.shape as SphereShape3D).radius = maxf(0.30, 0.48 * size_scale)

func experience_tier_for_value(amount: int) -> String:
	if amount >= 30: return "main_boss"
	if amount >= 12: return "boss"
	if amount >= 5: return "mini_boss"
	return "common"

func experience_orb_size_scale(amount: int) -> float:
	var common_size := 0.33
	var red_size := common_size * 5.0
	var purple_size := red_size * 1.3
	var yellow_size := purple_size * 1.3
	if amount <= 5:
		return common_size * maxi(1, amount)
	if amount <= 12:
		return lerpf(red_size, purple_size, float(amount - 5) / 7.0)
	if amount <= 30:
		return lerpf(purple_size, yellow_size, float(amount - 12) / 18.0)
	return yellow_size

func experience_tier_color(tier: String) -> Color:
	match tier:
		"mini_boss": return Color("f0444c")
		"boss": return Color("a64dff")
		"main_boss": return Color("ffd447")
		_: return Color("69b8ff")

func experience_for_tier(tier: String) -> int:
	match tier:
		"mini_boss": return 5
		"boss": return 12
		"main_boss": return 30
		_: return 1

func experience_tier_for_enemy(target: Node) -> String:
	if target.is_in_group("main_boss"): return "main_boss"
	if target.is_in_group("super_boss"): return "boss"
	if target.is_in_group("boss"): return "boss"
	if target.is_in_group("mini_boss"): return "mini_boss"
	return "common"

func poll_active_claw_collisions() -> void:
	for claw in [left_claw, right_claw]:
		if not is_instance_valid(claw) or not claw.monitoring: continue
		var shape_node := claw.get_child(0) as CollisionShape3D
		if shape_node == null or shape_node.shape == null: continue
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = shape_node.shape
		query.transform = shape_node.global_transform
		query.collision_mask = claw.collision_mask
		query.collide_with_bodies = true
		query.collide_with_areas = true
		query.exclude = [player.get_rid()]
		for hit in get_world_3d().direct_space_state.intersect_shape(query, 16):
			var collider = hit.get("collider")
			if collider is Node:
				hit_enemy(collider, claw, swing_serial)

func award_experience(amount: int) -> void:
	if amount <= 0: return
	var passive := equipped_weapon_passive()
	if passive in ["harvest", "rich_harvest"]:
		var bonus := 0.35 if passive == "rich_harvest" else 0.20
		run_xp_fraction += float(amount) * bonus
		var extra := floori(run_xp_fraction + 0.00001)
		run_xp_fraction -= float(extra)
		amount += extra
	run_xp_collected += amount
	experience += amount
	while experience >= experience_to_next_level:
		experience -= experience_to_next_level
		character_level += 1
		experience_to_next_level = 8 + (character_level - 1) * 4
		pending_level_choices += 1
	if pending_level_choices > 0 and not level_choice_open:
		open_level_up_choice()

func spawn_boss() -> void:
	if selected_map == "desert":
		spawn_solar_ifrit()
		return
	var pig := CharacterBody3D.new()
	pig.name = "CrownedBoarBoss"
	pig.add_to_group("enemies")
	pig.add_to_group("boss")
	pig.add_to_group("main_boss")
	var shape_node := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 1.15
	shape.height = 2.5
	shape_node.shape = shape
	shape_node.position.y = 1.25
	pig.add_child(shape_node)
	var hide := material(Color("714335"))
	var pink := material(Color("b9786a"))
	var gold := material(Color("c59a37"), 0.30)
	gold.metallic = 0.78
	boss_legs.clear()
	add_ball(pig, Vector3(0, 1.35, 0), Vector3(1.35, 0.95, 1.75), hide)
	add_ball(pig, Vector3(0, 1.65, -1.35), Vector3(0.90, 0.78, 0.80), hide)
	add_ball(pig, Vector3(0, 1.45, -2.02), Vector3(0.48, 0.34, 0.34), pink)
	for side in [-1.0, 1.0]:
		add_ball(pig, Vector3(side * 0.59, 2.25, -1.4), Vector3(0.25, 0.48, 0.18), hide).rotation.z = side * -0.5
		add_ball(pig, Vector3(side * 0.35, 1.92, -1.97), Vector3(0.10, 0.10, 0.07), material(Color("211a16")))
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.76, 0.55, -0.60)
		pig.add_child(leg)
		add_capsule(leg, Vector3(0, -0.12, 0), 0.24, 0.62, hide)
		add_ball(leg, Vector3(0, -0.36, -0.07), Vector3(0.27, 0.19, 0.35), hide)
		boss_legs.append(leg)
		var tusk := MeshInstance3D.new()
		var horn := CylinderMesh.new()
		horn.top_radius = 0.015
		horn.bottom_radius = 0.12
		horn.height = 0.42
		tusk.mesh = horn
		tusk.material_override = material(Color("e7d8b5"))
		tusk.position = Vector3(side * 0.40, 1.28, -2.10)
		tusk.rotation.z = side * -0.5
		pig.add_child(tusk)
	# Crown is built from a substantial metal band, a raised rim and broad points,
	# rather than five isolated spikes that read as a fork.
	var crown_band_mesh := CylinderMesh.new()
	crown_band_mesh.top_radius = 0.69
	crown_band_mesh.bottom_radius = 0.75
	crown_band_mesh.height = 0.17
	var crown_band := MeshInstance3D.new()
	crown_band.mesh = crown_band_mesh
	crown_band.material_override = gold
	crown_band.position = Vector3(0, 2.48, -1.38)
	pig.add_child(crown_band)
	for i in range(5):
		var spike := MeshInstance3D.new()
		var crown_point := CylinderMesh.new()
		crown_point.top_radius = 0.025
		crown_point.bottom_radius = 0.17 if i == 2 else 0.13
		crown_point.height = 0.31 if i == 2 else 0.23
		spike.mesh = crown_point
		spike.material_override = gold
		spike.position = Vector3((float(i) - 2.0) * 0.28, 2.70, -1.38)
		pig.add_child(spike)
	for jewel_x in [-0.42, 0.0, 0.42]:
		add_ball(pig, Vector3(jewel_x, 2.50, -2.05), Vector3(0.09, 0.12, 0.07), material(Color("b5323e"), 0.24))
	pig.position = spawn_edge_position(20.0)
	add_child(pig)
	boss = pig
	boss_max_health = scaled_enemy_health(20)
	boss_health = boss_max_health
	boss_title = "КОРОЛЕВСКИЙ ВЕПРЬ"
	boss_health_bar.max_value = boss_max_health
	boss_health_bar.value = boss_health
	boss_state = "approach"
	boss_state_timer = 2.0 / enemy_speed_multiplier()
	boss_ability_index = 0
	boss_gait_phase = 0.0
	var line_material := material(Color(0.95, 0.04, 0.05, 0.72), 0.45, true)
	line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var line_mesh := BoxMesh.new()
	line_mesh.size = Vector3(0.22, 0.055, 12.0)
	boss_charge_line = MeshInstance3D.new()
	boss_charge_line.mesh = line_mesh
	boss_charge_line.material_override = line_material
	boss_charge_line.visible = false
	add_child(boss_charge_line)
	var marker_material := material(Color(0.95, 0.03, 0.04, 0.33), 0.5, true)
	marker_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var marker_mesh := CylinderMesh.new()
	marker_mesh.top_radius = 1.65
	marker_mesh.bottom_radius = 1.65
	marker_mesh.height = 0.045
	boss_jump_marker = MeshInstance3D.new()
	boss_jump_marker.mesh = marker_mesh
	boss_jump_marker.material_override = marker_material
	boss_jump_marker.visible = false
	add_child(boss_jump_marker)

func spawn_solar_ifrit() -> void:
	var ifrit := CharacterBody3D.new()
	ifrit.name = "SolarIfritBoss"
	ifrit.add_to_group("enemies")
	ifrit.add_to_group("boss")
	ifrit.add_to_group("main_boss")
	ifrit.set_meta("boss_type", "solar_ifrit")
	ifrit.set_meta("ifrit_fire_clock", 1.0)
	ifrit.set_meta("ifrit_tornado_clock", 4.2)
	ifrit.set_meta("ifrit_dash_clock", 5.2)
	ifrit.set_meta("ifrit_dash_state", "")
	ifrit.set_meta("ifrit_dash_timer", 0.0)
	ifrit.set_meta("ifrit_dash_direction", Vector3.ZERO)
	ifrit.set_meta("ifrit_dash_hit", false)
	ifrit.set_meta("ifrit_dash_trail_clock", 0.0)
	ifrit.set_meta("ifrit_evasion_cooldown", 1.0)
	var shape_node := CollisionShape3D.new()
	var body_shape := CapsuleShape3D.new()
	body_shape.radius = 1.0
	body_shape.height = 3.1
	shape_node.shape = body_shape
	shape_node.position.y = 1.55
	ifrit.add_child(shape_node)
	var robe := material(Color("b9431f"), 0.4, true)
	var flame_mat := material(Color("ff8124"), 0.3, true)
	var dark := material(Color("54261d"), 0.52)
	var gold := material(Color("f4bd4c"), 0.25, true)
	var eye_mat := material(Color("fff08a"), 0.15, true)
	add_ball(ifrit, Vector3(0, 1.42, 0), Vector3(1.05, 1.18, 0.78), robe)
	add_ball(ifrit, Vector3(0, 2.20, -0.02), Vector3(0.58, 0.64, 0.55), dark)
	add_ball(ifrit, Vector3(0, 2.22, -0.33), Vector3(0.43, 0.35, 0.31), flame_mat)
	add_ball(ifrit, Vector3(-0.2, 2.27, -0.57), Vector3(0.075, 0.07, 0.045), eye_mat)
	add_ball(ifrit, Vector3(0.2, 2.27, -0.57), Vector3(0.075, 0.07, 0.045), eye_mat)
	for side in [-1.0, 1.0]:
		var horn_mesh := CylinderMesh.new()
		horn_mesh.top_radius = 0.0
		horn_mesh.bottom_radius = 0.17
		horn_mesh.height = 0.8
		var horn := MeshInstance3D.new()
		horn.mesh = horn_mesh
		horn.material_override = gold
		horn.position = Vector3(side * 0.4, 2.68, -0.02)
		horn.rotation.z = deg_to_rad(-side * 30.0)
		ifrit.add_child(horn)
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.76, 1.94, 0.0)
		ifrit.add_child(arm)
		var forearm := add_capsule(arm, Vector3(side * 0.22, -0.22, 0), 0.18, 0.78, robe)
		forearm.rotation.z = side * deg_to_rad(48.0)
		add_ball(arm, Vector3(side * 0.48, -0.46, -0.05), Vector3(0.23, 0.22, 0.23), gold)
		arms.append(arm)
	var flames: Array[MeshInstance3D] = []
	for i in range(9):
		var flame_mesh := CylinderMesh.new()
		flame_mesh.top_radius = 0.01
		flame_mesh.bottom_radius = 0.14 if i % 2 == 0 else 0.11
		flame_mesh.height = 0.52 + float(i % 3) * 0.13
		var flame := MeshInstance3D.new()
		flame.mesh = flame_mesh
		flame.material_override = flame_mat if i % 2 == 0 else gold
		var angle := TAU * float(i) / 9.0
		flame.position = Vector3(cos(angle) * 0.78, 0.72 + float(i % 3) * 0.12, sin(angle) * 0.58)
		ifrit.add_child(flame)
		flames.append(flame)
	ifrit.set_meta("ifrit_arms", arms)
	ifrit.set_meta("ifrit_flames", flames)
	ifrit.position = spawn_edge_position(20.0)
	add_child(ifrit)
	boss = ifrit
	boss_max_health = scaled_enemy_health(48)
	boss_health = boss_max_health
	boss_title = "СОЛНЕЧНЫЙ ИФРИТ"
	boss_state = "ranged"
	boss_state_timer = 0.0
	boss_contact_cooldown = 0.0
	boss_legs.clear()
	if is_instance_valid(boss_charge_line): boss_charge_line.visible = false
	if is_instance_valid(boss_jump_marker): boss_jump_marker.visible = false

func update_solar_ifrit(delta: float) -> void:
	if not is_instance_valid(boss) or screen != "game": return
	var toward: Vector3 = player.global_position - boss.global_position
	toward.y = 0.0
	var distance := toward.length()
	if distance > 0.001: boss.rotation.y = atan2(-toward.x, -toward.z)
	var fire_clock := float(boss.get_meta("ifrit_fire_clock", 0.0)) - delta
	var tornado_clock := float(boss.get_meta("ifrit_tornado_clock", 0.0)) - delta
	var dash_clock := float(boss.get_meta("ifrit_dash_clock", 0.0)) - delta
	boss.set_meta("ifrit_evasion_cooldown", maxf(0.0, float(boss.get_meta("ifrit_evasion_cooldown", 0.0)) - delta))
	var dash_state := String(boss.get_meta("ifrit_dash_state", ""))
	if dash_state == "windup":
		var windup := float(boss.get_meta("ifrit_dash_timer", 0.0)) - delta
		boss.set_meta("ifrit_dash_timer", windup)
		boss.velocity = Vector3.ZERO
		if windup <= 0.0:
			boss.set_meta("ifrit_dash_state", "dash")
			boss.set_meta("ifrit_dash_timer", 0.58)
			boss.set_meta("ifrit_dash_hit", false)
			boss.set_meta("ifrit_dash_trail_clock", 0.0)
	elif dash_state == "dash":
		var dash_time := float(boss.get_meta("ifrit_dash_timer", 0.0)) - delta
		var dash_direction: Vector3 = boss.get_meta("ifrit_dash_direction", Vector3.RIGHT)
		boss.velocity = dash_direction * 12.5
		var trail_clock := float(boss.get_meta("ifrit_dash_trail_clock", 0.0)) + delta
		if trail_clock >= 0.12:
			trail_clock = 0.0
			spawn_miniboss_fire_trail(boss.global_position + Vector3(0, 0.05, 0))
		boss.set_meta("ifrit_dash_trail_clock", trail_clock)
		if not bool(boss.get_meta("ifrit_dash_hit", false)) and boss.global_position.distance_to(player.global_position) < 1.8:
			damage_player(scaled_enemy_damage(3))
			boss.set_meta("ifrit_dash_hit", true)
		boss.set_meta("ifrit_dash_timer", dash_time)
		if dash_time <= 0.0:
			boss.set_meta("ifrit_dash_state", "")
			dash_clock = 5.8
			boss.velocity = Vector3.ZERO
	else:
		if dash_clock <= 0.0:
			var escape := boss.global_position - player.global_position
			escape.y = 0.0
			if escape.length_squared() < 0.001: escape = Vector3.RIGHT
			escape = escape.normalized()
			var side := Vector3(-escape.z, 0.0, escape.x) * (1.0 if round_rng.randf() < 0.5 else -1.0)
			boss.set_meta("ifrit_dash_direction", (escape * 0.55 + side * 0.85).normalized())
			boss.set_meta("ifrit_dash_state", "windup")
			boss.set_meta("ifrit_dash_timer", 0.25)
			dash_clock = 6.0
			boss.velocity = Vector3.ZERO
		else:
			if distance > 11.0: boss.velocity = toward.normalized() * 1.8
			elif distance < 6.2: boss.velocity = -toward.normalized() * 1.65
			else: boss.velocity = Vector3.ZERO
			if fire_clock <= 0.0 and distance < 24.0:
				var origin := boss.global_position + Vector3(0, 2.05, 0) - boss.global_transform.basis.z * 0.5
				var aim: Vector3 = player.global_position + Vector3(0, 0.75, 0) - origin
				launch_hostile_projectile(origin, aim.normalized(), "ifrit_fire", scaled_enemy_damage(2))
				fire_clock = 1.25
			if tornado_clock <= 0.0:
				spawn_ifrit_tornadoes()
				tornado_clock = 7.0
	boss.move_and_slide()
	boss.set_meta("ifrit_fire_clock", fire_clock)
	boss.set_meta("ifrit_tornado_clock", tornado_clock)
	boss.set_meta("ifrit_dash_clock", dash_clock)
	var arms: Array = boss.get_meta("ifrit_arms", [])
	for i in range(arms.size()):
		var arm = arms[i]
		if is_instance_valid(arm): arm.rotation.z = sin(Time.get_ticks_msec() * 0.0025 + float(i) * PI) * 0.15
	var flames: Array = boss.get_meta("ifrit_flames", [])
	for i in range(flames.size()):
		var flame = flames[i]
		if is_instance_valid(flame):
			var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.006 + float(i)) * 0.15
			flame.scale = Vector3(pulse, pulse, pulse)

func spawn_ifrit_tornadoes() -> void:
	var toward: Vector3 = player.global_position - boss.global_position
	toward.y = 0.0
	if toward.length_squared() < 0.001: toward = Vector3.FORWARD
	toward = toward.normalized()
	var side := Vector3(-toward.z, 0.0, toward.x)
	for offset in [-1.0, 1.0]:
		var tornado := Area3D.new()
		tornado.name = "FireSandTornado"
		tornado.collision_layer = 0
		tornado.collision_mask = 1
		tornado.set_meta("age", 0.0)
		tornado.set_meta("life", 4.6)
		tornado.set_meta("velocity", (toward + side * float(offset) * 0.24).normalized() * 3.4)
		tornado.set_meta("hit_player", false)
		var hitbox := CollisionShape3D.new()
		var tornado_shape := SphereShape3D.new()
		tornado_shape.radius = 0.9
		hitbox.shape = tornado_shape
		hitbox.position.y = 0.9
		tornado.add_child(hitbox)
		var visual := Node3D.new()
		tornado.add_child(visual)
		var sand_mat := material(Color("dba13f"), 0.35, true)
		var fire_mat := material(Color("ff5625"), 0.3, true)
		for i in range(5):
			var angle := TAU * float(i) / 5.0
			var cone_mesh := CylinderMesh.new()
			cone_mesh.top_radius = 0.02
			cone_mesh.bottom_radius = 0.28
			cone_mesh.height = 0.8 + float(i % 2) * 0.25
			var swirl := MeshInstance3D.new()
			swirl.mesh = cone_mesh
			swirl.material_override = fire_mat if i % 2 == 0 else sand_mat
			swirl.position = Vector3(cos(angle) * (0.25 + float(i) * 0.10), 0.35 + float(i % 3) * 0.2, sin(angle) * (0.25 + float(i) * 0.10))
			swirl.rotation.z = PI
			visual.add_child(swirl)
		tornado.body_entered.connect(_on_ifrit_tornado_body_entered.bind(tornado))
		add_child(tornado)
		tornado.global_position = boss.global_position + toward * 1.2 + side * float(offset) * 0.75
		fire_tornadoes.append(tornado)

func _on_ifrit_tornado_body_entered(body: Node3D, tornado: Area3D) -> void:
	if body != player or not is_instance_valid(tornado) or bool(tornado.get_meta("hit_player", false)): return
	tornado.set_meta("hit_player", true)
	damage_player(scaled_enemy_damage(2))

func update_fire_tornadoes(delta: float) -> void:
	for i in range(fire_tornadoes.size() - 1, -1, -1):
		var tornado := fire_tornadoes[i]
		if not is_instance_valid(tornado) or tornado.is_queued_for_deletion():
			fire_tornadoes.remove_at(i)
			continue
		var age := float(tornado.get_meta("age", 0.0)) + delta
		tornado.set_meta("age", age)
		var velocity: Vector3 = tornado.get_meta("velocity", Vector3.ZERO)
		tornado.global_position += velocity * delta
		if tornado.get_child_count() > 1:
			var visual := tornado.get_child(1) as Node3D
			visual.rotation.y += delta * 4.0
		if age >= float(tornado.get_meta("life", 4.6)) or tornado.global_position.distance_to(player.global_position) > 60.0:
			tornado.queue_free()
			fire_tornadoes.remove_at(i)

func update_boss(delta: float) -> void:
	if not is_instance_valid(boss) or screen != "game": return
	if String(boss.get_meta("boss_type", "")) == "solar_ifrit":
		update_solar_ifrit(delta)
		return
	var toward: Vector3 = player.global_position - boss.global_position
	toward.y = 0
	var distance: float = toward.length()
	if toward.length() > 0.001: boss.rotation.y = atan2(-toward.x, -toward.z)
	boss_contact_cooldown = maxf(0.0, boss_contact_cooldown - delta)
	boss_state_timer -= delta
	if boss_state == "approach":
		boss.velocity = toward.normalized() * 2.0 * enemy_speed_multiplier() if distance > 2.3 else Vector3.ZERO
		if distance <= 2.3 and boss_contact_cooldown <= 0.0:
			damage_player(scaled_enemy_damage(2))
			boss_contact_cooldown = 1.2 / enemy_speed_multiplier()
		if boss_state_timer <= 0.0:
			boss_ability_index += 1
			if boss_ability_index % 2 == 1:
				boss_state = "charge_windup"
				boss_state_timer = 0.8 / enemy_speed_multiplier()
				boss_charge_direction = toward.normalized()
				boss_charge_hit = false
			else:
				boss_state = "leap_windup"
				boss_state_timer = 0.75 / enemy_speed_multiplier()
				boss_jump_start = boss.global_position
				boss_jump_target = Vector3(player.global_position.x, 0.0, player.global_position.z)
				boss_jump_elapsed = 0.0
	elif boss_state == "charge_windup":
		boss.velocity = Vector3.ZERO
		if boss_state_timer <= 0.0:
			boss_state = "charge"
			boss_state_timer = 0.9 / enemy_speed_multiplier()
	elif boss_state == "charge":
		boss.velocity = boss_charge_direction * 9.0 * enemy_speed_multiplier()
		if not boss_charge_hit and boss.global_position.distance_to(player.global_position) < 2.0:
			damage_player(scaled_enemy_damage(3))
			boss_charge_hit = true
		if boss_state_timer <= 0.0:
			boss_state = "approach"
			boss_state_timer = 1.6 / enemy_speed_multiplier()
	elif boss_state == "leap_windup":
		boss.velocity = Vector3.ZERO
		if boss_state_timer <= 0.0:
			boss_state = "leap"
			boss_state_timer = 0.55 / enemy_speed_multiplier()
	elif boss_state == "leap":
		boss_jump_elapsed += delta
		var t := clampf(boss_jump_elapsed / (0.55 / enemy_speed_multiplier()), 0.0, 1.0)
		boss.global_position = boss_jump_start.lerp(boss_jump_target, t) + Vector3.UP * sin(t * PI) * 3.2
		if t >= 1.0:
			if boss.global_position.distance_to(player.global_position) < 3.0: damage_player(scaled_enemy_damage(3))
			boss_state = "approach"
			boss_state_timer = 1.6 / enemy_speed_multiplier()
			boss.global_position.y = 0.0
	update_boss_telegraphs()
	update_boss_gait(delta)
	if boss_state != "leap": boss.move_and_slide()
	if player_health <= 0: finish_run(false)

func update_boss_telegraphs() -> void:
	if not is_instance_valid(boss): return
	var charging := boss_state == "charge_windup" or boss_state == "charge"
	boss_charge_line.visible = charging
	if charging:
		var run_direction := boss_charge_direction.normalized()
		var run_length := 12.0
		var start := boss.global_position + Vector3(0, 0.07, 0)
		var finish := start + run_direction * run_length
		boss_charge_line.global_position = start.lerp(finish, 0.5)
		boss_charge_line.look_at(finish, Vector3.UP)
	var leaping := boss_state == "leap_windup" or boss_state == "leap"
	boss_jump_marker.visible = leaping
	if leaping:
		boss_jump_marker.global_position = Vector3(boss_jump_target.x, 0.035, boss_jump_target.z)
		var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.012) * 0.04
		boss_jump_marker.scale = Vector3.ONE * pulse

func update_boss_gait(delta: float) -> void:
	if not is_instance_valid(boss): return
	var moving := boss_state == "approach" or boss_state == "charge"
	if moving and boss.velocity.length() > 0.4:
		boss_gait_phase += delta * (24.0 if boss_state == "charge" else 13.0)
		for i in range(boss_legs.size()):
			boss_legs[i].rotation.x = sin(boss_gait_phase + float(i) * PI) * (0.62 if boss_state == "charge" else 0.38)
	else:
		for leg in boss_legs: leg.rotation.x = move_toward(leg.rotation.x, 0.0, delta * 4.0)

func bank_swarm_loot(fraction: float) -> void:
	if debug_run:
		pending_swarm_gems.clear()
		pending_swarm_loot.clear()
		checkpoint_loot_count = 0
		return
	var keep := ceili(float(pending_swarm_loot.size()) * clampf(fraction, 0.0, 1.0))
	checkpoint_loot_count = keep
	# Shuffle before banking so the retained half is not always the oldest loot.
	while pending_swarm_loot.size() > 0:
		var index := round_rng.randi_range(0, pending_swarm_loot.size() - 1)
		var item = pending_swarm_loot[index]
		pending_swarm_loot.remove_at(index)
		if keep > 0:
			get_weapon_collection(selected_character).append(item)
			keep -= 1
	var gem_keep := ceili(float(pending_swarm_gems.size()) * clampf(fraction, 0.0, 1.0))
	checkpoint_loot_count += gem_keep
	while not pending_swarm_gems.is_empty():
		var index := round_rng.randi_range(0, pending_swarm_gems.size() - 1)
		var gem: Dictionary = pending_swarm_gems[index]
		pending_swarm_gems.remove_at(index)
		if gem_keep > 0:
			profile["gem_inventory"].append(gem)
			gem_keep -= 1
	save_profile()

func try_drop_gem(chance: float) -> void:
	if debug_run or round_rng.randf() >= chance: return
	var gem := Gems.roll(round_rng, balance_wave(), difficulty_rank())
	if swarm_active:
		pending_swarm_gems.append(gem)
	else:
		profile["gem_inventory"].append(gem)
		profile_save_pending = true
	show_achievement_popup("ГЕМ · " + String(Gems.RARITY_NAMES[gem["rarity"]]), String(gem["name"]) + ("\nДобыча SWARM" if swarm_active else "\nДобавлен в инвентарь"))

func open_swarm_checkpoint() -> void:
	var old_wave := balance_wave()
	current_round += 1
	round_elapsed = 0.0
	round_spawn_clock = 0.5
	refresh_enemy_scaling(old_wave, enemy_speed_multiplier())
	show_screen("checkpoint")

func continue_swarm(with_curse: bool) -> void:
	if screen != "checkpoint": return
	if with_curse and run_curses < 3:
		var old_speed := enemy_speed_multiplier()
		run_curses += 1
		refresh_enemy_scaling(balance_wave(), old_speed)
	show_screen("game")

func leave_run_to_menu() -> void:
	if swarm_active: bank_swarm_loot(0.5)
	save_profile()
	current_round = 0
	show_screen("menu")

func finish_run(won: bool) -> void:
	if screen not in ["game", "pause", "developer"]: return
	if won and not debug_run and selected_difficulty == "normal":
		profile["normal_completed"] = true
	if not won and swarm_active: bank_swarm_loot(0.5)
	save_profile()
	level_choice_open = false
	level_up_overlay.visible = false
	attack_busy = false
	dash_serial += 1
	if won and not swarm_active:
		show_screen("victory")
	else:
		current_round = 0
		show_screen("defeat")

func start_swarm() -> void:
	if screen != "victory": return
	var old_wave := balance_wave()
	var old_speed := enemy_speed_multiplier()
	swarm_active = true
	swarm_elapsed = 0.0
	current_round = 5
	refresh_enemy_scaling(old_wave, old_speed)
	round_elapsed = 0.0
	round_spawn_clock = 0.5
	round_kills = 0
	show_screen("game")

func try_drop_boss_weapon(source: Node) -> void:
	if debug_run or not is_instance_valid(source): return
	try_drop_gem(0.45 if source.is_in_group("main_boss") else (0.20 if source.is_in_group("super_boss") else 0.10))
	var base_chance := 0.0
	if source.is_in_group("main_boss"):
		base_chance = 0.45 + float(difficulty_rank()) * 0.05
	elif source.is_in_group("super_boss"):
		base_chance = 0.22 + float(difficulty_rank()) * 0.03
	elif source.is_in_group("mini_boss"):
		base_chance = 0.12 + float(difficulty_rank()) * 0.02
	else: return
	var drop_chance := minf(0.90, base_chance + 0.15 * run_curses)
	if round_rng.randf() >= drop_chance:
		show_achievement_popup("ОРУЖИЕ НЕ ВЫПАЛО", "Шанс добычи был %d%%." % roundi(drop_chance * 100.0))
		return
	var step := float(difficulty_rank()) + minf(5.0, float(maxi(0, balance_wave() - 1)) * 0.15)
	var roll := round_rng.randf()
	var legendary_chance := 0.05 + step * 0.02
	var rare_chance := 0.25 + step * 0.02
	var rarity := "legendary" if roll < legendary_chance else ("rare" if roll < legendary_chance + rare_chance else "common")
	var candidates: Array[String] = []
	for base_id in weapon_ids_for_character(selected_character):
		if String(WEAPON_DATA[base_id]["rarity"]) == rarity: candidates.append(base_id)
	if candidates.is_empty(): return
	var base_id := candidates[round_rng.randi_range(0, candidates.size() - 1)]
	var collection := get_weapon_collection(selected_character)
	var recent: Array = collection.duplicate()
	if swarm_active: recent.append_array(pending_swarm_loot)
	var previous: Dictionary = {}
	for index in range(recent.size() - 1, -1, -1):
		if String(recent[index].get("base_id", "")) == base_id:
			previous = recent[index]
			break
	var item := roll_weapon_instance(base_id, "", previous, balance_wave() + difficulty_rank() * 2)
	if swarm_active:
		pending_swarm_loot.append(item)
	else:
		collection.append(item)
		save_profile()
	var base: Dictionary = WEAPON_DATA[base_id]
	show_achievement_popup("ОРУЖИЕ · " + String(WEAPON_RARITY_NAMES[rarity]), weapon_instance_name(item) + ("\nДобыча SWARM. Сохрани на рубеже." if swarm_active else "\nПредмет добавлен в сумку героя."))

func make_blood_effect_assets() -> void:
	var image := Image.create(9, 9, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in range(9):
		for x in range(9):
			var dx := float(x - 4)
			var dy := float(y - 4)
			if dx * dx + dy * dy <= 10.0 or (x == 4 and y <= 4):
				image.set_pixel(x, y, Color("a91d27"))
	blood_texture = ImageTexture.create_from_image(image)
	red_flash_material = material(Color(0.9, 0.05, 0.08, 0.55), 0.75, true)

func damage_player(amount: int) -> void:
	if player_health <= 0 or invulnerable: return
	zombie_regen_clock = 0.0
	regen_fraction = 0.0
	var reduction := Balance.armor_reduction(run_armor)
	player_health = maxi(0, player_health - maxi(1, roundi(float(amount) * (1.0 - reduction))))
	red_flash_timer = 0.16
	set_player_red_flash(true)
	spawn_blood_sprays()
	if player_health <= 0:
		finish_run(false)

func set_player_red_flash(enabled: bool) -> void:
	if not is_instance_valid(player): return
	for item in player.find_children("*", "MeshInstance3D", true, false):
		(item as MeshInstance3D).material_overlay = red_flash_material if enabled else null

func spawn_blood_sprays() -> void:
	if blood_texture == null or not is_instance_valid(player) or not player.is_inside_tree(): return
	var speck_count := mini(8, maxi(0, MAX_BLOOD_SPRAYS - blood_sprays.size()))
	for i in range(speck_count):
		var speck := Sprite3D.new()
		speck.texture = blood_texture
		speck.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		speck.pixel_size = 0.012
		speck.modulate = Color("d92e38")
		var start := player.global_position + Vector3(0, 1.15 + round_rng.randf_range(-0.2, 0.35), 0)
		add_child(speck)
		speck.global_position = start
		var velocity := Vector3(round_rng.randf_range(-3.2, 3.2), round_rng.randf_range(1.0, 3.8), round_rng.randf_range(-3.2, 3.2))
		blood_sprays.append({"node": speck, "velocity": velocity, "life": round_rng.randf_range(0.35, 0.65)})

func update_blood_sprays(delta: float) -> void:
	for i in range(blood_sprays.size() - 1, -1, -1):
		var spray: Dictionary = blood_sprays[i]
		var sprite: Sprite3D = spray.node
		if not is_instance_valid(sprite):
			blood_sprays.remove_at(i)
			continue
		var velocity: Vector3 = spray.velocity
		velocity.y -= 8.0 * delta
		sprite.global_position += velocity * delta
		spray.velocity = velocity
		spray.life -= delta
		if spray.life <= 0.0:
			sprite.queue_free()
			blood_sprays.remove_at(i)
		else:
			blood_sprays[i] = spray
