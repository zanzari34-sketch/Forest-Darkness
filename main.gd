extends Node3D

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
const DIFFICULTY_IDS := ["normal", "hard", "impossible", "torment"]
const DIFFICULTY_NAMES := {"normal": "ОБЫЧНАЯ", "hard": "СЛОЖНАЯ", "impossible": "НЕВОЗМОЖНАЯ", "torment": "ИСТЯЗАНИЕ"}

const WEAPON_DATA := {
	"zombie_iron_claws": {"character": "zombie", "name": "Стальные костяшки", "rarity": "common", "effect": "+10% к скорости атак.", "attack_rate": 1.10, "reach": 0.0, "knockback": 1.0, "echo": 0.0, "projectile_radius": 0.0, "volley": 1, "special": ""},
	"zombie_bone_sickles": {"character": "zombie", "name": "Костяные серпы", "rarity": "rare", "effect": "+18% к досягаемости когтей и +18% к отталкиванию.", "attack_rate": 1.0, "reach": 0.18, "knockback": 1.18, "echo": 0.0, "projectile_radius": 0.0, "volley": 1, "special": ""},
	"zombie_grave_talons": {"character": "zombie", "name": "Когти Пожирателя", "rarity": "legendary", "effect": "+8% к скорости атаки и гнилой всплеск по соседям через каждые 4 попадания.", "attack_rate": 1.08, "reach": 0.10, "knockback": 1.12, "echo": 0.0, "projectile_radius": 0.0, "volley": 1, "special": "grave_burst"},
	"bat_dusk_membranes": {"character": "bat", "name": "Сумрачные перепонки", "rarity": "common", "effect": "+10% к скорости взмаха и +8% к размеру снаряда.", "attack_rate": 1.10, "reach": 0.0, "knockback": 1.0, "echo": 0.0, "projectile_radius": 0.08, "volley": 1, "special": ""},
	"bat_bone_swarm": {"character": "bat", "name": "Стая костяных крыльев", "rarity": "rare", "effect": "+12 процентных пунктов к шансу эхо-атаки и +10% к размеру снаряда.", "attack_rate": 1.0, "reach": 0.0, "knockback": 1.0, "echo": 0.12, "projectile_radius": 0.10, "volley": 1, "special": ""},
	"bat_blood_moon": {"character": "bat", "name": "Крылья Кровавой Луны", "rarity": "legendary", "effect": "Выпускает веер из 3 летучих мышей; +8% к скорости атак.", "attack_rate": 1.08, "reach": 0.0, "knockback": 1.0, "echo": 0.08, "projectile_radius": 0.05, "volley": 3, "special": "blood_moon_volley"}
}
const WEAPON_RARITY_NAMES := {"common": "ОБЫЧНОЕ", "rare": "РЕДКОЕ", "legendary": "ЛЕГЕНДАРНОЕ"}
const WEAPON_RARITY_COLORS := {"common": Color("c4c7c1"), "rare": Color("71b9ff"), "legendary": Color("f0c45e")}

var player: CharacterBody3D
var camera: Camera3D
var forest_root: Node3D
var desert_root: Node3D
var environment: Environment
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
var profile := {"forest_kills": 0, "bat_achievement_ready": false, "bat_unlocked": false, "normal_completed": false, "selected_difficulty": "normal", "zombie_meta_xp": 0, "bat_meta_xp": 0, "zombie_talents": [], "bat_talents": [], "zombie_weapon_collection": [], "bat_weapon_collection": [], "zombie_equipped_weapon": "", "bat_equipped_weapon": "", "talent_schema": 1}
var selected_difficulty := "normal"
var player_health := 10
var player_max_health := 10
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
var boss_health := 20
var boss_max_health := 20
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
	var border := WEAPON_RARITY_COLORS[rarity] if WEAPON_RARITY_COLORS.has(rarity) else Color("d5c293")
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
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	item.mesh = mesh
	item.position = at
	item.material_override = mat
	parent.add_child(item)
	return item

func add_ball(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	item.mesh = mesh
	item.scale = size * 2.0
	item.position = at
	item.material_override = mat
	parent.add_child(item)
	return item

func add_box(parent: Node3D, at: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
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
	preview_environment.background_color = Color("26332f")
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
		for control in [panel, preview_frame, preview_container, hud_panel, boss_panel, hint, achievement_popup]:
			if is_instance_valid(control):
				fit_ui_control(control, float(settings["ui_scale"]))
	var master := AudioServer.get_bus_index("Master")
	if master >= 0: AudioServer.set_bus_volume_linear(master, float(settings["volume"]))
	if is_instance_valid(attack_sfx_player): attack_sfx_player.volume_db = -12.0

func fit_ui_control(control: Control, requested_scale: float) -> void:
	var rect := control.get_global_rect()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0: return
	var viewport_size := get_viewport().get_visible_rect().size
	var center := rect.position + rect.size * 0.5
	var room_x := minf(center.x, viewport_size.x - center.x) * 2.0
	var room_y := minf(center.y, viewport_size.y - center.y) * 2.0
	var fit_x := room_x / rect.size.x if rect.size.x > 0 else 1.0
	var fit_y := room_y / rect.size.y if rect.size.y > 0 else 1.0
	var safe_scale := minf(requested_scale, minf(fit_x, fit_y))
	control.pivot_offset = control.size * 0.5
	control.scale = Vector2.ONE * maxf(0.55, safe_scale)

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
	if pending_level_choices <= 0:
		return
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
	var pool: Array[Dictionary] = [
		{"id": "thick_hide", "title": "ПЛОТНАЯ ШКУРА", "icon": "✚", "description": "+1 к максимальному здоровью и сразу +1 HP.", "max_rank": 3},
		{"id": "field_patch", "title": "ПОЛЕВАЯ ПЕРЕВЯЗКА", "icon": "+", "description": "Восстанавливает 1 HP прямо сейчас.", "max_rank": 5},
		{"id": "quick_step", "title": "РЫВКОВАЯ ПОХОДКА", "icon": "➤", "description": "Перезарядка рывка короче на 10%.", "max_rank": 2},
		{"id": "quick_hands", "title": "БЫСТРЫЕ РЕФЛЕКСЫ", "icon": "✦", "description": "Цикл атаки короче на 8%; урон не меняется.", "max_rank": 3}
	]
	if selected_character == "zombie":
		pool.append_array([
			{"id": "wide_sweep", "title": "ШИРОКИЙ ЗАМAХ", "icon": "╱", "description": "Объём когтей и их вылет вперед увеличиваются на 10%.", "max_rank": 3},
			{"id": "rot_burst", "title": "ГНИЛОЙ ВСПЛЕСК", "icon": "✹", "description": "Каждые 5 попаданий когтем наносят 1 урон соседним врагам. Ранг сокращает интервал.", "max_rank": 3},
			{"id": "brutal_momentum", "title": "ТЯЖЁЛЫЙ ИМПУЛЬС", "icon": "↗", "description": "Отталкивание от попаданий сильнее на 20%.", "max_rank": 3}
		])
	else:
		pool.append_array([
			{"id": "echo_swarm", "title": "ЭХО СТАИ", "icon": "✦", "description": "+10 процентных пунктов к шансу выпустить вторую летучую мышь.", "max_rank": 3},
			{"id": "broad_wings", "title": "ШИРОКИЕ КРЫЛЬЯ", "icon": "◇", "description": "Коллизия летучей мыши-снаряда увеличивается на 10%.", "max_rank": 3},
			{"id": "long_flight", "title": "ДОЛГИЙ ПОЛЁТ", "icon": "➤", "description": "Снаряд летит на 15% дольше и дальше.", "max_rank": 3}
		])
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
	var guaranteed_id := "rot_burst" if selected_character == "zombie" else "echo_swarm"
	var offered: Array[Dictionary] = []
	if character_level == 2 and int(run_upgrade_ranks.get(guaranteed_id, 0)) == 0:
		for card in available:
			if String(card.id) == guaranteed_id:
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
	if card_data.is_empty():
		return
	var rank := int(run_upgrade_ranks.get(upgrade_id, 0))
	if rank >= int(card_data.max_rank):
		return
	run_upgrade_ranks[upgrade_id] = rank + 1
	match upgrade_id:
		"thick_hide":
			player_max_health += 1
			player_health = mini(player_max_health, player_health + 1)
		"field_patch":
			player_health = mini(player_max_health, player_health + 1)
		"quick_step":
			run_dash_cooldown_multiplier *= 0.90
		"quick_hands":
			run_attack_rate_multiplier = minf(1.26, run_attack_rate_multiplier * 1.08)
		"wide_sweep":
			run_claw_reach_bonus += 0.10
			refresh_run_attack_shapes()
		"rot_burst":
			zombie_hits_since_burst = 0
		"brutal_momentum":
			run_knockback_multiplier *= 1.20
		"echo_swarm":
			run_echo_bonus += 0.10
		"broad_wings":
			run_projectile_radius_bonus += 0.10
		"long_flight":
			run_projectile_life_bonus += 0.15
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
	hint.visible = which != "talents"
	if which != "game":
		orbiting_camera = false
	var view_size: Vector2 = get_viewport().get_visible_rect().size
	var main_panel_size := Vector2(minf(460.0, view_size.x - 64.0), minf(520.0, view_size.y - 108.0))
	forest_root.visible = false
	desert_root.visible = false
	player.visible = false
	screen_art.visible = false
	match which:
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
			preview_container.position = preview_frame.position
			preview_container.size = preview_frame.size
			preview_viewport.size = Vector2i(int(preview_frame.size.x), int(preview_frame.size.y))
			preview_drag_hint.position = Vector2(24, preview_frame.size.y - 34)
			preview_drag_hint.size = Vector2(preview_frame.size.x - 48, 20)
			update_character_preview()
		"inventory":
			screen_art.texture = load("res://assets/character_select.svg")
			screen_art.visible = true
			var inventory_panel_size := Vector2(minf(560.0, view_size.x * 0.45), minf(620.0, view_size.y - 108.0))
			configure_panel(Vector2(32, 54), inventory_panel_size)
			preview_frame.position = Vector2(view_size.x * 0.52, 48)
			preview_frame.size = Vector2(view_size.x * 0.46, view_size.y - 96.0)
			preview_container.position = preview_frame.position + Vector2(12, 40)
			preview_container.size = Vector2(preview_frame.size.x - 24, preview_frame.size.y - 190)
			preview_viewport.size = Vector2i(maxi(1, int(preview_container.size.x)), maxi(1, int(preview_container.size.y)))
			preview_drag_hint.position = Vector2(24, preview_frame.size.y - 30)
			preview_drag_hint.size = Vector2(preview_frame.size.x - 48, 18)
			build_inventory_preview_slots()
			update_character_preview()
		"map":
			configure_panel(Vector2(view_size.x * 0.48, 34), Vector2(view_size.x * 0.50, minf(600.0, view_size.y - 68.0)))
			set_map_preview(selected_map)
		"achievements":
			screen_art.texture = load("res://assets/title_art.svg")
			screen_art.visible = true
			var panel_size := Vector2(minf(495.0, view_size.x * 0.45), minf(490.0, view_size.y - 100.0))
			configure_panel(Vector2(view_size.x - panel_size.x - 32, 50), panel_size)
		"talents":
			configure_panel(Vector2(32, 24), Vector2(view_size.x - 64.0, view_size.y - 48.0))
		"settings":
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
			add_button("Инвентарь", func(): show_screen("inventory"))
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
			add_button("Назад", func(): return_from_settings())
			hint.text = "Изменения сохраняются автоматически."
		"talents":
			build_talent_tree_screen(view_size)
		"pause":
			add_title("ПАУЗА", 30)
			add_label("Игра приостановлена", 15, Color("b7c0c2"))
			add_spacer(12)
			add_button("Продолжить", func(): show_screen("game"))
			add_button("Настройки", func(): open_settings_from("pause"))
			add_button("Сдаться и сохранить мета-опыт", func(): finish_run(false))
			add_button("В главное меню", func(): show_screen("menu"))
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
			build_personal_weapon_inventory(selected_character)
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
			add_spacer(8)
			add_button("Назад", func(): show_screen("menu"))
			hint.text = "Награда откроется после 30 побед и принятия здесь."
		"game":
			var attack_hint := "Мышь выпускает снаряды при приближении врага" if selected_character == "bat" else "Зомби автоматически бьёт врага когтями вблизи"
			hint.text = "WASD / стрелки — движение     Пробел — рывок     ПКМ + тяни мышь — камера     " + attack_hint + "     Esc — меню" if bool(settings["show_help"]) else ""
		"victory":
			configure_panel(Vector2(32, 54), main_panel_size)
			add_title("ВЫ ПРОШЛИ УРОВЕНЬ", 30)
			add_label("Королевский вепрь повержен.", 17, Color("d5c293"))
			hint.text = ""
		"defeat":
			screen_art.texture = load("res://assets/defeat_art.svg")
			screen_art.visible = true
			configure_panel(Vector2(32, 54), main_panel_size)
			add_title("ГЕРОЙ ПАЛ", 30)
			add_label("Мета-опыт этого забега сохранён: +%d" % run_meta_xp_earned, 16, Color("d5c293"))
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
	var invulnerability_toggle := CheckButton.new()
	invulnerability_toggle.text = "Неуязвимость героя"
	invulnerability_toggle.button_pressed = invulnerable
	invulnerability_toggle.toggled.connect(func(enabled: bool): invulnerable = enabled)
	content.add_child(invulnerability_toggle)
	var level_button := add_button("Дать уровень в забеге", func(): debug_grant_level())
	level_button.disabled = current_round < 1 or current_round > 4
	add_button("Закрыть · F1", func(): close_developer_window())
	hint.text = "Спавн противников и уровни доступны только во время активного забега." if current_round < 1 else "Враги появятся за пределами арены. F1 вернёт тебя туда, откуда открыто окно."

func debug_spawn_boss() -> void:
	if is_instance_valid(boss):
		return
	if current_round < 1 or current_round > 4:
		return
	current_round = 4
	spawn_boss()

func debug_spawn_peasant(use_slingshot: bool) -> void:
	if current_round < 1 or current_round > 4:
		hint.text = "Сначала начни забег, затем нажми F1 на карте."
		return
	spawn_peasant(use_slingshot, true)

func debug_spawn_dog() -> void:
	if current_round < 1 or current_round > 4:
		hint.text = "Сначала начни забег, затем нажми F1 на карте."
		return
	spawn_dog(true)

func debug_grant_level() -> void:
	if current_round < 1 or current_round > 4:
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

func enemy_health_multiplier() -> float:
	match selected_difficulty:
		"hard": return 1.35
		"impossible": return 1.75
		"torment": return 2.25
		_: return 1.0

func enemy_speed_multiplier() -> float:
	match selected_difficulty:
		"hard": return 1.20
		"impossible": return 1.40
		"torment": return 1.60
		_: return 1.0

func scaled_enemy_health(base_health: int) -> int:
	return maxi(1, ceili(float(base_health) * enemy_health_multiplier()))

func scaled_enemy_damage(base_damage: int) -> int:
	return base_damage + difficulty_rank()

func rare_enemy_spawn_chances() -> Vector2:
	# x = super rare, y = rare miniboss. Keep today's rates on Torment and
	# progressively thin them out on the lower difficulties.
	match selected_difficulty:
		"hard": return Vector2(0.025, 0.075)
		"impossible": return Vector2(0.05, 0.15)
		"torment": return Vector2(0.10, 0.30)
		_: return Vector2(0.01, 0.04)

func round_enemy_quota(round_number: int) -> int:
	if round_number < 1 or round_number > 3:
		return 0
	var base_quotas := [0, 20, 3, 30]
	return ceili(float(base_quotas[round_number]) * enemy_count_multiplier())

func select_character(character_id: String) -> void:
	if character_id == "bat" and not bool(profile["bat_unlocked"]):
		return
	selected_character = character_id
	set_character_visuals()
	show_screen("character")

func select_inventory_character(character_id: String) -> void:
	if character_id == "bat" and not bool(profile["bat_unlocked"]):
		return
	selected_character = character_id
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
		if not profile["zombie_weapon_collection"].has(profile["zombie_equipped_weapon"]):
			profile["zombie_equipped_weapon"] = ""
		if not profile["bat_weapon_collection"].has(profile["bat_equipped_weapon"]):
			profile["bat_equipped_weapon"] = ""
		profile["talent_schema"] = 1
		save_profile()

func sanitize_weapon_collection(items: Array, character_id: String) -> Array:
	var cleaned: Array = []
	for item in items:
		var weapon_id := String(item)
		if WEAPON_DATA.has(weapon_id) and String(WEAPON_DATA[weapon_id].character) == character_id and not cleaned.has(weapon_id):
			cleaned.append(weapon_id)
	return cleaned

func get_weapon_collection(character_id: String) -> Array:
	return profile["zombie_weapon_collection"] if character_id == "zombie" else profile["bat_weapon_collection"]

func get_equipped_weapon_id(character_id: String) -> String:
	return String(profile["zombie_equipped_weapon"] if character_id == "zombie" else profile["bat_equipped_weapon"])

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

func equip_character_weapon(character_id: String, weapon_id: String) -> void:
	if character_id != "zombie" and character_id != "bat":
		return
	if not weapon_id.is_empty():
		if not WEAPON_DATA.has(weapon_id) or String(WEAPON_DATA[weapon_id].character) != character_id or not get_weapon_collection(character_id).has(weapon_id):
			return
	var equipped_key := "zombie_equipped_weapon" if character_id == "zombie" else "bat_equipped_weapon"
	profile[equipped_key] = weapon_id
	save_profile()
	apply_equipped_weapon_visuals(zombie_visual, "zombie")
	apply_equipped_weapon_visuals(bat_visual, "bat")
	show_screen("inventory")

func save_profile() -> void:
	var file := FileAccess.open("user://forest_profile.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(profile))

func award_meta_experience(character_id: String, amount: int) -> void:
	if amount <= 0 or (character_id != "zombie" and character_id != "bat"):
		return
	var key := "zombie_meta_xp" if character_id == "zombie" else "bat_meta_xp"
	profile[key] = int(profile[key]) + amount
	if current_round >= 1 and current_round <= 4:
		run_meta_xp_earned += amount
	save_profile()
	if screen == "talents" and talent_tree_character == character_id:
		show_screen("talents")
	if screen == "developer":
		show_screen("developer")

func show_talent_tree(character_id: String) -> void:
	talent_tree_character = "bat" if character_id == "bat" else "zombie"
	show_screen("talents")

func unlock_talent(character_id: String, talent_id: String, cost: int) -> void:
	var xp_key := "zombie_meta_xp" if character_id == "zombie" else "bat_meta_xp"
	var talents_key := "zombie_talents" if character_id == "zombie" else "bat_talents"
	var owned: Array = profile[talents_key]
	var core_id := "rotting_stamina" if character_id == "zombie" else "echo_followup"
	if talent_id != core_id and not owned.has(core_id):
		return
	if owned.has(talent_id):
		return
	if int(profile[xp_key]) < cost:
		return
	profile[xp_key] = int(profile[xp_key]) - cost
	owned.append(talent_id)
	profile[talents_key] = owned
	save_profile()
	show_talent_tree(character_id)

func refund_talent(character_id: String, talent_id: String) -> void:
	if character_id != "zombie" and character_id != "bat":
		return
	var core_id := "rotting_stamina" if character_id == "zombie" else "echo_followup"
	var xp_key := "zombie_meta_xp" if character_id == "zombie" else "bat_meta_xp"
	var talents_key := "zombie_talents" if character_id == "zombie" else "bat_talents"
	var owned: Array = profile[talents_key]
	if not owned.has(talent_id):
		return
	var refund_cost := 0
	if talent_id == core_id:
		refund_cost = 100
		for data in get_meta_talent_data(character_id):
			var branch_id := String(data.get("id", ""))
			if owned.has(branch_id):
				owned.erase(branch_id)
				refund_cost += int(data.get("cost", 0))
		owned.erase(core_id)
	else:
		for data in get_meta_talent_data(character_id):
			if String(data.get("id", "")) == talent_id:
				refund_cost = int(data.get("cost", 0))
				break
		if refund_cost <= 0:
			return
		owned.erase(talent_id)
	profile[talents_key] = owned
	profile[xp_key] = int(profile[xp_key]) + refund_cost
	save_profile()
	show_talent_tree(character_id)

func get_talent_refund_value(character_id: String, talent_id: String) -> int:
	if character_id != "zombie" and character_id != "bat":
		return 0
	var core_id := "rotting_stamina" if character_id == "zombie" else "echo_followup"
	var talents_key := "zombie_talents" if character_id == "zombie" else "bat_talents"
	var owned: Array = profile[talents_key]
	if talent_id == core_id:
		var total := 100
		for data in get_meta_talent_data(character_id):
			if owned.has(String(data.get("id", ""))):
				total += int(data.get("cost", 0))
		return total if owned.has(core_id) else 0
	for data in get_meta_talent_data(character_id):
		if String(data.get("id", "")) == talent_id and owned.has(talent_id):
			return int(data.get("cost", 0))
	return 0

func build_talent_tree_screen(view_size: Vector2) -> void:
	add_title("ДРЕВО ТАЛАНТОВ", 27)
	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", 12)
	hero_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(hero_row)
	var zombie_tab := Button.new()
	zombie_tab.text = "ЗОМБИ"
	zombie_tab.custom_minimum_size = Vector2(170, 38)
	zombie_tab.pressed.connect(func(): show_talent_tree("zombie"))
	hero_row.add_child(zombie_tab)
	var bat_tab := Button.new()
	bat_tab.text = "ЛЕТУЧАЯ МЫШЬ" if bool(profile["bat_unlocked"]) else "ЛЕТУЧАЯ МЫШЬ · ЗАКРЫТАЯ"
	bat_tab.custom_minimum_size = Vector2(210, 38)
	bat_tab.pressed.connect(func(): show_talent_tree("bat"))
	hero_row.add_child(bat_tab)
	for tab in [zombie_tab, bat_tab]:
		tab.add_theme_color_override("font_color", Color("edf0e3"))
		tab.add_theme_stylebox_override("normal", button_style(Color("29362f")))
		tab.add_theme_stylebox_override("hover", button_style(Color("3b4b3e")))
	var graph := Control.new()
	graph.name = "TalentTreeGraph"
	var graph_size := Vector2(maxf(500.0, minf(1100.0, view_size.x - 140.0)), maxf(240.0, minf(400.0, view_size.y - 230.0)))
	graph.custom_minimum_size = graph_size
	graph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(graph)
	talent_tree_canvas = graph
	var graph_back := Panel.new()
	graph_back.name = "GraphBackground"
	graph_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var graph_style := StyleBoxFlat.new()
	graph_style.bg_color = Color("111816", 0.88)
	graph_style.border_color = Color("53604d")
	graph_style.set_border_width_all(1)
	graph_style.set_corner_radius_all(4)
	graph_back.add_theme_stylebox_override("panel", graph_style)
	graph.add_child(graph_back)
	graph.resized.connect(func(): layout_talent_tree(graph))
	call_deferred("layout_talent_tree", graph)
	add_button("Назад", func(): show_screen("menu"))

func layout_talent_tree(graph: Control) -> void:
	if not is_instance_valid(graph):
		return
	var background := graph.get_node_or_null("GraphBackground")
	for child in graph.get_children():
		if child != background:
			child.queue_free()
	if background == null:
		return
	var width := graph.size.x
	var height := graph.size.y
	if width < 100.0 or height < 100.0:
		return
	var center := Vector2(width * 0.5, height * 0.54)
	var top := Vector2(width * 0.5, height * 0.16)
	var upper_left := Vector2(width * 0.29, height * 0.32)
	var upper_right := Vector2(width * 0.71, height * 0.32)
	var lower_left := Vector2(width * 0.29, height * 0.72)
	var lower_right := Vector2(width * 0.71, height * 0.72)
	var left_outer := Vector2(width * 0.08, height * 0.54)
	var right_outer := Vector2(width * 0.92, height * 0.54)
	var bottom := Vector2(width * 0.5, height * 0.91)
	for edge in [[center, top], [center, upper_left], [center, upper_right], [center, lower_left], [center, lower_right], [upper_left, left_outer], [upper_right, right_outer], [lower_left, bottom], [lower_right, bottom]]:
		add_talent_link(graph, edge[0], edge[1])
	for socket_center in [(upper_left + left_outer) * 0.5, (upper_right + right_outer) * 0.5, (lower_right + bottom) * 0.5]:
		add_talent_gem_socket(graph, socket_center)
	var talent_id := "rotting_stamina" if talent_tree_character == "zombie" else "echo_followup"
	var talents_key := "zombie_talents" if talent_tree_character == "zombie" else "bat_talents"
	var is_unlocked: bool = profile[talents_key].has(talent_id)
	var passive_name := "ГНИЮЩАЯ СТОЙКОСТЬ" if talent_tree_character == "zombie" else "ЭХО КРЫЛА"
	var passive_effect := "Восстанавливает 1 HP каждые 12 секунд." if talent_tree_character == "zombie" else "15% шанс: через 0,3 с атаковать второго по близости."
	var passive_cost := 100
	var passive_status := ("ПКМ: вернуть %d мета-опыта, включая вложенные ноды." % get_talent_refund_value(talent_tree_character, talent_id)) if is_unlocked else "Цена открытия: 100 мета-опыта."
	add_talent_node(graph, center, Vector2(66, 66), "✦" if is_unlocked else "◇", is_unlocked, true, func(): unlock_talent(talent_tree_character, talent_id, passive_cost), passive_name, passive_effect + "\n" + passive_status)
	var core_label := Label.new()
	core_label.text = passive_name
	core_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	core_label.position = Vector2(center.x - 115.0, center.y + 38.0)
	core_label.size = Vector2(230.0, 20.0)
	core_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	core_label.add_theme_font_size_override("font_size", 10)
	core_label.add_theme_color_override("font_color", Color("f1dfa0") if is_unlocked else Color("bcc2b7"))
	graph.add_child(core_label)
	var active_slots := [top, upper_left, lower_left] if talent_tree_character == "zombie" else [top, upper_right, lower_right]
	for index in range(3):
		var data: Dictionary = get_meta_talent_data(talent_tree_character)[index]
		add_meta_talent_node(graph, active_slots[index], data, is_unlocked, int(profile["zombie_meta_xp"] if talent_tree_character == "zombie" else profile["bat_meta_xp"]))
	var inactive_slots: Array[Vector2] = []
	for node_center in [top, upper_left, upper_right, lower_left, lower_right, left_outer, right_outer, bottom]:
		if not active_slots.has(node_center):
			inactive_slots.append(node_center)
	for node_center in inactive_slots:
		add_talent_node(graph, node_center, Vector2(38, 38), "◇", false, false, Callable(), "БУДУЩАЯ НОДА", "Этот узел пока недоступен.")
	for node_center in inactive_slots:
		var node_label := Label.new()
		node_label.text = "СКОРО"
		node_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node_label.position = node_center + Vector2(-26, 20)
		node_label.size = Vector2(52, 16)
		node_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		node_label.add_theme_font_size_override("font_size", 9)
		node_label.add_theme_color_override("font_color", Color("859184"))
		graph.add_child(node_label)
	add_talent_info_window(graph)

func get_meta_talent_data(character_id: String) -> Array[Dictionary]:
	if character_id == "zombie":
		return [
			{"id": "iron_hide", "name": "КОСТЯНАЯ ШКУРА", "effect": "+1 стартовое здоровье.", "cost": 60},
			{"id": "quickstep", "name": "МЕРТВЫЙ ШАГ", "effect": "Перезарядка рывка короче на 10%.", "cost": 75},
			{"id": "grave_sweep", "name": "ШИРОКИЕ КОГТИ", "effect": "Объём когтей больше на 8%.", "cost": 90}
		]
	return [
		{"id": "tough_membrane", "name": "ПЛОТНАЯ ПЕРЕПОНКА", "effect": "+1 стартовое здоровье.", "cost": 60},
		{"id": "echo_resonance", "name": "РЕЗОНАНС ЭХА", "effect": "Шанс второй атаки выше на 5%.", "cost": 75},
		{"id": "keen_hunt", "name": "НОЧНОЙ ПРИЦЕЛ", "effect": "Коллизия снаряда больше на 8%.", "cost": 90}
	]

func add_meta_talent_node(parent: Control, center: Vector2, data: Dictionary, core_unlocked: bool, meta_xp: int) -> void:
	var talents_key := "zombie_talents" if talent_tree_character == "zombie" else "bat_talents"
	var owned: Array = profile[talents_key]
	var talent_id := String(data.id)
	var is_owned := owned.has(talent_id)
	var can_unlock := core_unlocked and not is_owned and meta_xp >= int(data.cost)
	var node := Button.new()
	node.position = center - Vector2(23, 23)
	node.size = Vector2(46, 46)
	node.text = "✦" if is_owned else "◇"
	node.focus_mode = Control.FOCUS_NONE
	var action_hint := "ПКМ: вернуть %d мета-опыта" % int(data.cost) if is_owned else ("Сначала открой центральный пассив." if not core_unlocked else "Цена: %d мета-опыта." % int(data.cost))
	node.tooltip_text = "%s\n%s\n%s" % [String(data.name), String(data.effect), action_hint]
	node.add_theme_font_size_override("font_size", 19)
	node.add_theme_color_override("font_color", Color("ffe8a0") if is_owned else Color("bcc4b6"))
	var style := StyleBoxFlat.new()
	style.bg_color = Color("38321d") if is_owned else Color("252a26")
	style.border_color = Color("e2c36d") if is_owned else (Color("9b9f82") if can_unlock else Color("566257"))
	style.set_border_width_all(2 if is_owned else 1)
	style.set_corner_radius_all(23)
	if is_owned:
		style.shadow_color = Color(0.93, 0.69, 0.22, 0.68)
		style.shadow_size = 12
		style.shadow_offset = Vector2.ZERO
	node.add_theme_stylebox_override("normal", style)
	node.add_theme_stylebox_override("hover", style)
	node.add_theme_stylebox_override("pressed", style)
	node.add_theme_stylebox_override("disabled", style)
	# Keep closed nodes hoverable so the info panel can explain their effect and cost.
	node.disabled = false
	if can_unlock:
		node.pressed.connect(unlock_talent.bind(talent_tree_character, talent_id, int(data.cost)))
	var info_title := String(data.name)
	var info_details := String(data.effect) + "\n" + action_hint
	node.mouse_entered.connect(func(): set_talent_info(parent, info_title, info_details))
	node.mouse_exited.connect(func(): reset_talent_info_window(parent))
	if is_owned:
		var node_character := talent_tree_character
		node.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
				refund_talent(node_character, talent_id)
				node.accept_event()
		)
	parent.add_child(node)
	var label := Label.new()
	label.text = String(data.name)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(center.x - 74, center.y + 22)
	label.size = Vector2(148, 18)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", Color("e6ce85") if is_owned else Color("b8c0b5"))
	parent.add_child(label)
	var status := Label.new()
	status.text = "ОТКРЫТ" if is_owned else ("%d МЕТА" % int(data.cost) if core_unlocked else "ЗАКРЫТ")
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.position = Vector2(center.x - 52, center.y + 35)
	status.size = Vector2(104, 14)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 8)
	status.add_theme_color_override("font_color", Color("9ccc84") if is_owned else Color("879286"))
	parent.add_child(status)

func add_talent_gem_socket(parent: Control, center: Vector2) -> void:
	var socket := Button.new()
	socket.position = center - Vector2(15, 15)
	socket.size = Vector2(30, 30)
	socket.text = ""
	socket.focus_mode = Control.FOCUS_NONE
	socket.disabled = false
	socket.tooltip_text = "Пустое гнездо. Позже сюда можно будет вставить предмет."
	var socket_style := StyleBoxFlat.new()
	socket_style.bg_color = Color("101512")
	socket_style.border_color = Color("9b80b5")
	socket_style.set_border_width_all(2)
	socket_style.set_corner_radius_all(15)
	socket_style.anti_aliasing = true
	socket.add_theme_stylebox_override("normal", socket_style)
	socket.add_theme_stylebox_override("hover", socket_style)
	socket.add_theme_stylebox_override("pressed", socket_style)
	socket.add_theme_stylebox_override("disabled", socket_style)
	var socket_hole := Panel.new()
	socket_hole.position = Vector2(9, 9)
	socket_hole.size = Vector2(12, 12)
	socket_hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hole_style := StyleBoxFlat.new()
	hole_style.bg_color = Color("090d0b")
	hole_style.border_color = Color("554763")
	hole_style.set_border_width_all(1)
	hole_style.set_corner_radius_all(6)
	socket_hole.add_theme_stylebox_override("panel", hole_style)
	socket.add_child(socket_hole)
	socket.mouse_entered.connect(func(): set_talent_info(parent, "ПУСТОЕ ГНЕЗДО", "Позже сюда можно будет вставить предмет. Сейчас гнездо ни на что не влияет."))
	socket.mouse_exited.connect(func(): reset_talent_info_window(parent))
	parent.add_child(socket)
	var socket_label := Label.new()
	socket_label.text = "ГЕМ"
	socket_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	socket_label.position = Vector2(center.x - 24, center.y + 13)
	socket_label.size = Vector2(48, 12)
	socket_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	socket_label.add_theme_font_size_override("font_size", 8)
	socket_label.add_theme_color_override("font_color", Color("a594bb"))
	parent.add_child(socket_label)

func add_talent_link(parent: Control, from: Vector2, to: Vector2) -> void:
	var line := ColorRect.new()
	line.color = Color("697454", 0.72)
	var direction := to - from
	line.size = Vector2(direction.length(), 2.0)
	line.position = (from + to) * 0.5 - Vector2(direction.length() * 0.5, 1.0)
	line.pivot_offset = Vector2(direction.length() * 0.5, 1.0)
	line.rotation = direction.angle()
	parent.add_child(line)

func add_talent_node(parent: Control, center: Vector2, node_size: Vector2, title: String, unlocked: bool, is_core: bool, action: Callable, info_title: String = "", info_details: String = "") -> void:
	var node := Button.new()
	node.position = center - node_size * 0.5
	node.size = node_size
	node.text = title
	node.focus_mode = Control.FOCUS_NONE
	node.add_theme_font_size_override("font_size", 22 if is_core else 13)
	node.add_theme_color_override("font_color", Color("ffe8a0") if unlocked else Color("aab3a4"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("36311f") if unlocked else Color("252723")
	normal.border_color = Color("e2c36d") if unlocked else (Color("b49b59") if is_core else Color("59665c"))
	normal.set_border_width_all(3 if is_core else 1)
	normal.set_corner_radius_all(int(node_size.x * 0.5))
	if unlocked:
		normal.shadow_color = Color(0.93, 0.69, 0.22, 0.70)
		normal.shadow_size = 16
		normal.shadow_offset = Vector2.ZERO
		normal.anti_aliasing = true
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("4d472d") if unlocked else Color("33362f")
	node.add_theme_stylebox_override("normal", normal)
	node.add_theme_stylebox_override("hover", hover)
	node.add_theme_stylebox_override("pressed", hover)
	node.add_theme_stylebox_override("disabled", normal)
	node.add_theme_color_override("font_disabled_color", Color("a1aaa0"))
	if is_core:
		var core_character := talent_tree_character
		var core_talent_id := "rotting_stamina" if core_character == "zombie" else "echo_followup"
		node.tooltip_text = ("Открытый пассив\nПКМ: вернуть %d мета-опыта" % get_talent_refund_value(core_character, core_talent_id)) if unlocked else "Открыть за 100 мета-опыта"
		node.pressed.connect(action)
		if unlocked:
			node.gui_input.connect(func(event: InputEvent) -> void:
				if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
					refund_talent(core_character, core_talent_id)
					node.accept_event()
			)
	else:
		node.disabled = false
	if not info_title.is_empty():
		node.mouse_entered.connect(func(): set_talent_info(parent, info_title, info_details))
		node.mouse_exited.connect(func(): reset_talent_info_window(parent))
	parent.add_child(node)

func add_talent_info_window(graph: Control) -> void:
	var info := PanelContainer.new()
	info.name = "TalentInfoWindow"
	info.position = Vector2(graph.size.x - 300.0, 12.0)
	info.size = Vector2(296.0, 104.0)
	info.custom_minimum_size = info.size
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1b211e", 0.97)
	style.border_color = Color("6e7957")
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	info.add_theme_stylebox_override("panel", style)
	var info_box := VBoxContainer.new()
	info_box.name = "InfoBox"
	info_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_box.add_theme_constant_override("separation", 2)
	info.add_child(info_box)
	var title := Label.new()
	title.name = "InfoTitle"
	title.text = "НАВЕДИ НА НОД"
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color("e6ce85"))
	info_box.add_child(title)
	var details := Label.new()
	details.name = "InfoDetails"
	details.text = "Наведи курсор на узел, чтобы увидеть его эффект."
	details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.add_theme_font_size_override("font_size", 9)
	details.add_theme_color_override("font_color", Color("c4cbbd"))
	info_box.add_child(details)
	graph.add_child(info)

func set_talent_info(graph: Control, title_text: String, details_text: String) -> void:
	var info := graph.get_node_or_null("TalentInfoWindow") as PanelContainer
	if info == null:
		return
	var title := info.get_node_or_null("InfoBox/InfoTitle") as Label
	var details := info.get_node_or_null("InfoBox/InfoDetails") as Label
	if title != null:
		title.text = title_text
	if details != null:
		details.text = details_text

func reset_talent_info_window(graph: Control) -> void:
	set_talent_info(graph, "НАВЕДИ НА НОД", "Наведи курсор на узел, чтобы увидеть его эффект.")

func register_enemy_defeated(map_id: String) -> void:
	if map_id != "forest" or bool(profile["bat_unlocked"]):
		return
	profile["forest_kills"] = int(profile["forest_kills"]) + 1
	if int(profile["forest_kills"]) >= 30 and not bool(profile["bat_achievement_ready"]):
		profile["bat_achievement_ready"] = true
		show_achievement_popup("ДОСТИЖЕНИЕ ВЫПОЛНЕНО", "Победи 30 селян в Готическом лесу. Летучая мышь ждёт в достижениях!")
	save_profile()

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
	player_max_health = 8 if selected_character == "bat" else 10
	player_health = player_max_health
	run_upgrade_ranks.clear()
	current_level_choices.clear()
	run_attack_rate_multiplier = 1.0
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
	var owned: Array = profile["zombie_talents"] if selected_character == "zombie" else profile["bat_talents"]
	if selected_character == "zombie":
		if owned.has("iron_hide"):
			player_max_health += 1
			player_health += 1
		if owned.has("quickstep"):
			run_dash_cooldown_multiplier *= 0.90
		if owned.has("grave_sweep"):
			run_claw_reach_bonus += 0.08
			refresh_run_attack_shapes()
	else:
		if owned.has("tough_membrane"):
			player_max_health += 1
			player_health += 1
		if owned.has("echo_resonance"):
			run_echo_bonus += 0.05
		if owned.has("keen_hunt"):
			run_projectile_radius_bonus += 0.08

func apply_equipped_weapon_to_run() -> void:
	var weapon_id := get_equipped_weapon_id(selected_character)
	if weapon_id.is_empty() or not WEAPON_DATA.has(weapon_id):
		return
	var weapon: Dictionary = WEAPON_DATA[weapon_id]
	run_attack_rate_multiplier *= float(weapon.get("attack_rate", 1.0))
	run_claw_reach_bonus += float(weapon.get("reach", 0.0))
	run_knockback_multiplier *= float(weapon.get("knockback", 1.0))
	run_echo_bonus += float(weapon.get("echo", 0.0))
	run_projectile_radius_bonus += float(weapon.get("projectile_radius", 0.0))
	if selected_character == "zombie" and float(weapon.get("reach", 0.0)) > 0.0:
		refresh_run_attack_shapes()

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

func build_personal_weapon_inventory(character_id: String) -> void:
	add_label("ОРУЖИЕ · %s" % ("ЗОМБИ" if character_id == "zombie" else "ЛЕТУЧАЯ МЫШЬ"), 15, Color("d5c293"))
	var weapon_list := VBoxContainer.new()
	weapon_list.add_theme_constant_override("separation", 6)
	weapon_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(weapon_list)
	add_weapon_inventory_entry(weapon_list, character_id, "")
	for weapon_id in get_weapon_collection(character_id):
		add_weapon_inventory_entry(weapon_list, character_id, String(weapon_id))
	if get_weapon_collection(character_id).is_empty():
		add_label("Уникальное оружие выпадает с боссов и сохраняется только у этого героя.", 11, Color("879286"))

func add_weapon_inventory_entry(parent: Control, character_id: String, weapon_id: String) -> void:
	var equipped := get_equipped_weapon_id(character_id) == weapon_id
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 55)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	if weapon_id.is_empty():
		var innate_name := "ВРОЖДЁННЫЕ КОГТИ" if character_id == "zombie" else "ВРОЖДЁННЫЕ КРЫЛЬЯ"
		button.text = ("✓ " if equipped else "") + innate_name + "\nБазовое оружие героя"
		button.add_theme_color_override("font_color", Color("d5c293"))
		button.tooltip_text = "Вернуться к врождённому оружию."
	else:
		var item: Dictionary = WEAPON_DATA[weapon_id]
		var rarity := String(item.rarity)
		button.text = ("✓ " if equipped else "") + get_weapon_display_name(weapon_id) + "\n" + String(item.effect)
		button.add_theme_color_override("font_color", WEAPON_RARITY_COLORS[rarity])
		button.tooltip_text = String(item.effect)
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_stylebox_override("normal", button_style(Color("414b35") if equipped else Color("29362f")))
	button.add_theme_stylebox_override("hover", button_style(Color("4b5943")))
	button.pressed.connect(equip_character_weapon.bind(character_id, weapon_id))
	parent.add_child(button)

func button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("596b58")
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	return style

func _physics_process(delta: float) -> void:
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
	if selected_character == "zombie" and profile["zombie_talents"].has("rotting_stamina"):
		if player_health < player_max_health:
			zombie_regen_clock += delta
			if zombie_regen_clock >= 12.0:
				player_health = mini(player_max_health, player_health + 1)
				zombie_regen_clock = 0.0
		else:
			zombie_regen_clock = 0.0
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
		player.velocity = move * WALK_SPEED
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
	var nearest_distance := attack_range + 0.001
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not (candidate is Node3D) or not is_instance_valid(candidate):
			continue
		var distance := player.global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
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
	dash_cooldown_timer = DASH_COOLDOWN * run_dash_cooldown_multiplier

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
		"talents":
			show_screen("menu")
		"inventory":
			show_screen("menu")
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
	var equipped_weapon := get_equipped_weapon_id("bat")
	var volley_count := int(WEAPON_DATA[equipped_weapon].get("volley", 1)) if not equipped_weapon.is_empty() and WEAPON_DATA.has(equipped_weapon) else 1
	if volley_count > 1:
		for angle in [-0.16, 0.0, 0.16]:
			launch_bat_projectile(direction.rotated(Vector3.UP, float(angle)))
	else:
		launch_bat_projectile(direction)
	var echo_chance := (0.15 if profile["bat_talents"].has("echo_followup") else 0.0) + run_echo_bonus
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
	var second_nearest: Node3D
	var nearest_distance := INF
	var second_distance := INF
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not (candidate is Node3D) or not is_instance_valid(candidate) or candidate.is_queued_for_deletion():
			continue
		var distance: float = player.global_position.distance_to(candidate.global_position)
		if distance > 23.0:
			continue
		if distance < nearest_distance:
			second_nearest = nearest
			second_distance = nearest_distance
			nearest = candidate
			nearest_distance = distance
		elif distance < second_distance:
			second_nearest = candidate
			second_distance = distance
	return second_nearest if is_instance_valid(second_nearest) else nearest

func launch_bat_projectile(direction: Vector3) -> void:
	var projectile := Node3D.new()
	projectile.name = "SmallBatProjectile"
	var equipped_weapon := get_equipped_weapon_id("bat")
	var projectile_color := Color("252234")
	if not equipped_weapon.is_empty() and WEAPON_DATA.has(equipped_weapon):
		match String(WEAPON_DATA[equipped_weapon].rarity):
			"rare": projectile_color = Color("54496e")
			"legendary": projectile_color = Color("601f37")
	var fur := material(projectile_color, 0.78)
	add_ball(projectile, Vector3.ZERO, Vector3(0.22, 0.16, 0.22), fur)
	add_ball(projectile, Vector3(0, 0.12, -0.12), Vector3(0.14, 0.12, 0.13), fur)
	var projectile_wing_color := projectile_color.lightened(0.18)
	make_bat_wing(projectile, true, material(projectile_wing_color, 0.82)).scale = Vector3.ONE * 0.32
	make_bat_wing(projectile, false, material(projectile_wing_color, 0.82)).scale = Vector3.ONE * 0.32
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
	add_child(projectile)
	projectile.global_position = player.global_position + Vector3(0, 0.88, 0) + direction * 0.9
	projectile.look_at(projectile.global_position + direction, Vector3.UP)
	hitbox.body_entered.connect(_on_projectile_body_entered.bind(projectile))
	hitbox.area_entered.connect(_on_projectile_area_entered.bind(projectile))
	bat_projectiles.append({"node": projectile, "direction": direction, "life": 1.45 * (1.0 + run_projectile_life_bonus), "hits": []})

func update_bat_projectiles(delta: float) -> void:
	for i in range(bat_projectiles.size() - 1, -1, -1):
		var shot: Dictionary = bat_projectiles[i]
		var projectile: Node3D = shot.node
		if not is_instance_valid(projectile):
			bat_projectiles.remove_at(i)
			continue
		var previous_position := projectile.global_position
		projectile.global_position += shot.direction * 16.0 * delta
		poll_bat_projectile_collisions(projectile, previous_position)
		shot.life -= delta
		if shot.life <= 0.0:
			projectile.queue_free()
			bat_projectiles.remove_at(i)
		else:
			bat_projectiles[i] = shot

func poll_bat_projectile_collisions(projectile: Node3D, previous_position: Vector3) -> void:
	var hitbox := projectile.get_node_or_null("ProjectileHitbox") as Area3D
	if hitbox == null:
		return
	var shape_node := hitbox.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape_node == null or shape_node.shape == null:
		return
	# Sample the same sphere along this frame's travel segment so the fast shot
	# cannot tunnel through the low dog collider between physics updates.
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape_node.shape
	query.collision_mask = hitbox.collision_mask
	query.collide_with_bodies = true
	query.collide_with_areas = true
	query.exclude = [player.get_rid()]
	var current_position := projectile.global_position
	var travel_distance := previous_position.distance_to(current_position)
	var sample_count := maxi(1, ceili(travel_distance / 0.30))
	for sample_index in range(sample_count + 1):
		var progress := float(sample_index) / float(sample_count)
		var sample_position := previous_position.lerp(current_position, progress)
		query.transform = Transform3D(Basis.IDENTITY, sample_position)
		for hit in get_world_3d().direct_space_state.intersect_shape(query, 24):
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
		damage_enemy(target, 1)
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
	damage_enemy(target, 1)
	if selected_character == "zombie" and int(run_upgrade_ranks.get("rot_burst", 0)) > 0:
		zombie_hits_since_burst += 1
		var burst_rank := int(run_upgrade_ranks.get("rot_burst", 0))
		var hits_per_burst := maxi(2, 6 - burst_rank)
		if zombie_hits_since_burst >= hits_per_burst:
			zombie_hits_since_burst = 0
			trigger_rot_burst(target as Node3D, burst_rank)
	if selected_character == "zombie" and get_equipped_weapon_id("zombie") == "zombie_grave_talons":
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
		if offset.length() <= radius:
			damage_enemy(enemy, 1)

func update_hud() -> void:
	if screen != "game": return
	health_label.text = "Здоровье: %d / %d" % [player_health, player_max_health]
	health_bar.max_value = player_max_health
	health_bar.value = player_health
	xp_label.text = "УРОВЕНЬ %d · ОПЫТ %d / %d" % [character_level, experience, experience_to_next_level]
	xp_bar.max_value = experience_to_next_level
	xp_bar.value = experience
	if current_round <= 3:
		var quota := round_enemy_quota(current_round)
		var difficulty_label := String(DIFFICULTY_NAMES[selected_difficulty])
		var clock_text := ""
		if current_round == 1:
			if round_elapsed < 60.0:
				var remaining := int(ceil(60.0 - round_elapsed))
				clock_text = " · %02d:%02d" % [remaining / 60, remaining % 60]
			else:
				var overtime := round_elapsed - 60.0
				clock_text = " · ПЕРЕРАБОТКА +%dс · x%.1f" % [int(overtime), 1.0 + overtime * 0.10]
		round_label.text = "%s · Раунд %d · %d / %d%s" % [difficulty_label, current_round, round_kills, quota, clock_text]
	else:
		round_label.text = "%s · Босс-волна" % String(DIFFICULTY_NAMES[selected_difficulty])
	boss_panel.visible = is_instance_valid(boss)
	if is_instance_valid(boss):
		boss_health_label.text = "%s · %d / %d" % [boss_title, boss_health, boss_max_health]
		boss_health_bar.max_value = boss_max_health
		boss_health_bar.value = boss_health

func update_waves(delta: float) -> void:
	if current_round < 1 or current_round > 3 or is_instance_valid(boss): return
	var durations := [0.0, 60.0, 0.0, 0.0]
	var quota := round_enemy_quota(current_round)
	if current_round == 1: round_elapsed += delta
	round_spawn_clock -= delta
	if round_spawned < quota and round_spawn_clock <= 0.0:
		var use_slingshot := false
		var use_dog := false
		if current_round == 2 or current_round == 3:
			# Preserve each round's enemy mix as the total spawn count grows.
			var remaining_spawns := quota - round_spawned
			var slingshot_quota := maxi(1, roundi(float(quota) / 3.0)) if current_round == 2 else roundi(float(quota) * 0.20)
			var dog_quota := 0 if current_round == 2 or selected_map == "desert" else roundi(float(quota) * (8.0 / 30.0))
			var slingshots_left := maxi(0, slingshot_quota - round_slingshot_spawned)
			var dogs_left := maxi(0, dog_quota - round_dogs_spawned)
			var spawn_roll := round_rng.randi_range(0, remaining_spawns - 1)
			use_slingshot = spawn_roll < slingshots_left
			use_dog = not use_slingshot and spawn_roll < slingshots_left + dogs_left
		if use_slingshot:
			round_slingshot_spawned += 1
		elif use_dog:
			round_dogs_spawned += 1
		if use_dog:
			spawn_dog()
		else:
			spawn_peasant(use_slingshot)
		round_spawned += 1
		var spawn_rate := enemy_count_multiplier()
		if current_round == 1:
			round_spawn_clock = round_rng.randf_range(2.4, 3.1) / spawn_rate
		elif current_round == 2:
			round_spawn_clock = round_rng.randf_range(3.0, 5.0) / spawn_rate
		else:
			round_spawn_clock = round_rng.randf_range(1.2, 2.0) / spawn_rate
	if round_kills >= quota and round_spawned >= quota and (durations[current_round] <= 0.0 or round_elapsed >= durations[current_round]):
		current_round += 1
		round_spawned = 0
		round_kills = 0
		round_slingshot_spawned = 0
		round_dogs_spawned = 0
		round_elapsed = 0.0
		round_spawn_clock = 1.0
		if current_round == 4: spawn_boss()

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
	var available_traits: Array[String] = ["speed", "resurrection", "fire", "bubble"]
	var rare_traits: Array[String] = []
	var ability_count := 2 if is_super_rare else (1 if is_rare_miniboss else 0)
	for i in range(ability_count):
		var trait_index := round_rng.randi_range(0, available_traits.size() - 1)
		rare_traits.append(available_traits[trait_index])
		available_traits.remove_at(trait_index)
	enemy.set_meta("health", health)
	enemy.set_meta("max_health", health)
	enemy.set_meta("experience_tier", "boss" if is_super_rare else ("mini_boss" if is_rare_miniboss else "common"))
	enemy.set_meta("experience_value", 12 if is_super_rare else (5 if is_rare_miniboss else 1))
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
	var is_super_rare := spawn_roll < 0.10
	var is_rare_miniboss := spawn_roll >= 0.10 and spawn_roll < 0.40
	var is_miniboss := is_super_rare or is_rare_miniboss
	var special_trait := "double_spit" if is_snake else "sand_aura"
	var available_traits: Array[String] = ["resurrection", "bubble", "speed"]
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
	enemy.set_meta("experience_value", 12 if is_super_rare else (5 if is_rare_miniboss else 1))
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
		enemy.set_meta("snake_head", snake_parts.head)
	else:
		var scorpion_parts := make_desert_scorpion_model(enemy, rare_traits, is_super_rare)
		enemy.set_meta("scorpion_legs", scorpion_parts.legs)
		enemy.set_meta("scorpion_claws", scorpion_parts.claws)
		enemy.set_meta("sand_aura_visual", scorpion_parts.sand_aura)
	if not rare_traits.is_empty():
		var ability_names := {
			"sand_aura": "ПЕСЧАНЫЙ ВИХРЬ",
			"double_spit": "ДВОЙНОЙ ПЛЕВОК",
			"resurrection": "ВОСКРЕШЕНИЕ",
			"bubble": "БАБЛ-ЩИТ",
			"speed": "СКОРОСТЬ"
		}
		var ability_colors := {
			"sand_aura": Color("e4bd5b"),
			"double_spit": Color("a9e85e"),
			"resurrection": Color("d58aff"),
			"bubble": Color("65e8ff"),
			"speed": Color("82e8ff")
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
	var shell := material(Color("6c3e2e") if not is_super_rare else Color("392c3f"), 0.48)
	var shell_light := material(Color("b06c39") if not is_super_rare else Color("743c66"), 0.42)
	var dark := material(Color("33241f"), 0.58)
	var eye_mat := material(Color("ffb23e"), 0.25, true)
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
	var body_mat := material(Color("d95d62") if not is_super_rare else Color("8a4c79"), 0.55)
	var body_light := material(Color("f17b77") if not is_super_rare else Color("b66c9a"), 0.5)
	var belly_mat := material(Color("f2bfa0") if not is_super_rare else Color("e0a4bc"), 0.78)
	var snout_mat := material(Color("ed7775") if not is_super_rare else Color("bd6d99"), 0.58)
	var eye_white := material(Color("fff4e8"), 0.28, true)
	var pupil_mat := material(Color("20202c"), 0.2, true)
	var glint_mat := material(Color("ffffff"), 0.15, true)
	var tongue_mat := material(Color("ff6174"), 0.4, true)
	var segments: Array[MeshInstance3D] = []
	for i in range(10):
		var angle := TAU * float(i) / 10.0
		var coil_position := Vector3(cos(angle) * 0.58, 0.25, sin(angle) * 0.58 + 0.18)
		var coil_size := Vector3(0.24, 0.22, 0.24)
		var segment := add_ball(parent, coil_position, coil_size, body_mat if i % 2 == 0 else body_light)
		segment.set_meta("rest_position", coil_position)
		segment.set_meta("sway_phase", float(i) * 0.48)
		segments.append(segment)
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
		neck_segment.set_meta("rest_position", neck_position)
		neck_segment.set_meta("sway_phase", float(i) * 0.38 + 0.7)
		segments.append(neck_segment)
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
	return {"segments": segments, "head": head}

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
	dog.set_meta("experience_value", 1)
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
	var shirt := material(Color("261a2c") if is_demon else shirt_colors[variant])
	var pants := material(Color("19151f") if is_demon else trouser_colors[variant])
	var vest := material(Color("351d32") if is_demon else Color("35443a"))
	var skin := material(Color("493747") if is_demon else Color("bb865e"))
	var straw := material(Color("39202c") if is_demon else Color("c7a350"))
	var straw_shadow := material(Color("170f1c") if is_demon else Color("8a6b36"))
	var boot := material(Color("17131a") if is_demon else Color("302721"))
	var shaft := material(Color("3b2633") if is_demon else Color("68452b"))
	var iron := material(Color("8c4052") if is_demon else Color("aaa999"), 0.42)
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
	add_ball(parent, Vector3(0, 1.48, -0.20), Vector3(0.18, 0.07, 0.06), material(Color("453328")))
	add_ball(parent, Vector3(-0.10, 1.42, -0.221), Vector3(0.035, 0.035, 0.025), material(Color("211c19")))
	add_ball(parent, Vector3(0.10, 1.42, -0.221), Vector3(0.035, 0.035, 0.025), material(Color("211c19")))
	if is_demon:
		var horn_mat := material(Color("9c314d"), 0.45, true)
		var left_horn := add_capsule(parent, Vector3(-0.36, 1.68, 0.02), 0.045, 0.30, horn_mat)
		left_horn.rotation.z = deg_to_rad(28.0)
		var right_horn := add_capsule(parent, Vector3(0.36, 1.68, 0.02), 0.045, 0.30, horn_mat)
		right_horn.rotation.z = deg_to_rad(-28.0)
		var eye_glow := material(Color("ff3b64"), 0.25, true)
		add_ball(parent, Vector3(-0.095, 1.42, -0.245), Vector3(0.045, 0.045, 0.025), eye_glow)
		add_ball(parent, Vector3(0.095, 1.42, -0.245), Vector3(0.045, 0.045, 0.025), eye_glow)
	if not rare_traits.is_empty():
		var ability_names := {"speed": "СКОРОСТЬ", "resurrection": "ВОСКРЕШЕНИЕ", "fire": "ПОЖАР", "bubble": "БАБЛ-ЩИТ"}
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
		var trait_colors := {"speed": Color("82e8ff"), "resurrection": Color("d58aff"), "fire": Color("ff9a42"), "bubble": Color("65e8ff")}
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
	var coat := material(coat_colors[selected_variant], 0.94)
	var coat_shadow := material(shadow_colors[selected_variant], 0.98)
	var belly := material(belly_colors[selected_variant], 0.92)
	var paw_mat := material(Color("382b27"), 0.98)
	var nose_mat := material(Color("201d20"), 0.40)
	var eye_mat := material(Color("d6a64c"), 0.32, true)
	var pupil_mat := material(Color("181719"), 0.25)
	var tooth_mat := material(Color("e2d7bd"), 0.65)
	var collar_mat := material(Color("425d55"), 0.68)
	var tag_mat := material(Color("c69a50"), 0.35, true)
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
	add_ball(head, Vector3(0, -0.17, -0.36), Vector3(0.13, 0.045, 0.14), material(Color("321a1d"), 0.9))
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
	add_ball(jaw, Vector3(0, 0.006, -0.13), Vector3(0.060, 0.018, 0.095), material(Color("a64d58"), 0.82))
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
	var wood := material(Color("805631"), 0.78)
	var wood_light := material(Color("a87945"), 0.72)
	var dark_wood := material(Color("493021"), 0.92)
	var leather := material(Color("5a3029"), 0.88)
	var elastic := material(Color("341b20"), 0.66)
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
	var loaded_stone := add_ball(pouch, Vector3(0, 0.012, -0.015), Vector3(0.085, 0.07, 0.055), material(Color("5c625e"), 0.94))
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
			var overtime_speedup := 1.0 + maxf(0.0, round_elapsed - 60.0) * 0.10 if current_round == 1 else 1.0
			var rare_speed := float(enemy.get_meta("move_speed_multiplier", 1.0))
			enemy.velocity = toward.normalized() * 3.0 * overtime_speedup * rare_speed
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
		for i in range(segments.size()):
			var segment = segments[i]
			if is_instance_valid(segment):
				var rest_position: Vector3 = segment.get_meta("rest_position", segment.position)
				var sway_phase := float(segment.get_meta("sway_phase", float(i) * 0.4))
				segment.position = rest_position + Vector3(sin(clock * 1.8 + sway_phase) * 0.025, sin(clock * 2.2 + sway_phase) * 0.018, 0.0)
		if is_instance_valid(head):
			var head_rest: Vector3 = head.get_meta("rest_position", head.position)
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
			for i in range(sand_aura.get_child_count()):
				var storm_part := sand_aura.get_child(i) as Node3D
				if is_instance_valid(storm_part):
					storm_part.rotation.y = sin(clock * 2.4 + float(i) * 1.7) * 0.13
			var aura_clock := float(enemy.get_meta("sand_aura_clock", 0.0)) - delta
			if distance <= 2.2 and aura_clock <= 0.0:
				damage_player(int(enemy.get_meta("contact_damage", 1)))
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
		damage_player(int(enemy.get_meta("contact_damage", 1)))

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
	launch_hostile_projectile(origin, direction.normalized(), "poison", int(enemy.get_meta("contact_damage", 1)), true)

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
		if shot.life <= 0.0 or projectile.global_position.distance_to(player.global_position) > 65.0:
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
		damage_player(1)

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
			damage_player(int(enemy.get_meta("contact_damage", 1)))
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
	for i in range(4):
		var cone := CylinderMesh.new()
		cone.top_radius = 0.015
		cone.bottom_radius = round_rng.randf_range(0.12, 0.19)
		cone.height = round_rng.randf_range(0.42, 0.68)
		var flame := MeshInstance3D.new()
		flame.mesh = cone
		flame.material_override = material(fire_colors[i], 0.35, true)
		flame.position = Vector3(round_rng.randf_range(-0.3, 0.3), cone.height * 0.36, round_rng.randf_range(-0.3, 0.3))
		flame.scale = Vector3.ONE * round_rng.randf_range(0.75, 1.15)
		flame.rotation.z = deg_to_rad(round_rng.randf_range(-16.0, 16.0))
		flame.set_meta("base_scale", flame.scale)
		flame.set_meta("phase", round_rng.randf_range(0.0, TAU))
		fire.add_child(flame)
	add_child(fire)
	fire.global_position = Vector3(at.x, 0.0, at.z)
	fire.body_entered.connect(_on_miniboss_fire_body_entered.bind(fire))
	fire_trails.append(fire)

func _on_miniboss_fire_body_entered(body: Node3D, fire: Area3D) -> void:
	if screen != "game" or body != player or not is_instance_valid(fire) or bool(fire.get_meta("hit_player", false)):
		return
	fire.set_meta("hit_player", true)
	damage_player(int(fire.get_meta("damage", 1)))

func update_fire_trails(delta: float) -> void:
	for i in range(fire_trails.size() - 1, -1, -1):
		var fire := fire_trails[i]
		if not is_instance_valid(fire):
			fire_trails.remove_at(i)
			continue
		var age := float(fire.get_meta("age", 0.0)) + delta
		fire.set_meta("age", age)
		for child in fire.get_children():
			if not (child is MeshInstance3D): continue
			var flame := child as MeshInstance3D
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
			damage_player(int(enemy.get_meta("contact_damage", 1)))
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
	rock.set_meta("damage", int(enemy.get_meta("contact_damage", 1)))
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
	damage_player(int(rock.get_meta("damage", 1)))
	rock.queue_free()

func damage_enemy(target: Node, amount: int) -> void:
	if not is_instance_valid(target): return
	if bool(target.get_meta("resurrection_animating", false)): return
	if target.is_in_group("boss") and String(target.get_meta("boss_type", "")) == "solar_ifrit":
		var dash_state := String(target.get_meta("ifrit_dash_state", ""))
		if dash_state != "": return
		var evade_cooldown := float(target.get_meta("ifrit_evasion_cooldown", 0.0))
		if dash_state == "" and evade_cooldown <= 0.0 and round_rng.randf() < 0.32:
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
	if target.is_in_group("enemies"):
		show_enemy_hit_feedback(target)
	if target.is_in_group("peasants"):
		var away: Vector3 = target.global_position - player.global_position
		away.y = 0.0
		if away.length_squared() > 0.001:
			away = away.normalized()
			target.set_meta("knockback_velocity", away * 3.6 * run_knockback_multiplier)
			target.set_meta("knockback_time", 0.16)
	if target.is_in_group("boss"):
		boss_health = maxi(0, boss_health - amount)
		if boss_health <= 0:
			award_meta_experience(selected_character, 100)
			spawn_experience_orb(target.global_position, 30, "main_boss")
			try_drop_boss_weapon(target)
			finish_run(true)
		return
	var hp := int(target.get_meta("health", 2)) - amount
	target.set_meta("health", hp)
	if hp <= 0:
		var rare_traits: Array = target.get_meta("rare_traits", [])
		if bool(target.get_meta("is_miniboss", false)) and rare_traits.has("resurrection") and not bool(target.get_meta("resurrected", false)):
			target.set_meta("resurrected", true)
			target.set_meta("health", int(target.get_meta("max_health", 4)))
			target.set_meta("attack_clock", 0.45)
			target.set_meta("knockback_time", 0.0)
			animate_miniboss_resurrection(target as CharacterBody3D)
			return
		if not bool(target.get_meta("debug_spawn", false)):
			round_kills += 1
		if bool(target.get_meta("is_miniboss", false)) and not bool(target.get_meta("debug_spawn", false)):
			try_drop_boss_weapon(target)
		award_meta_experience(selected_character, 10)
		var orb_tier := String(target.get_meta("experience_tier", experience_tier_for_enemy(target)))
		var orb_value := int(target.get_meta("experience_value", experience_for_tier(orb_tier)))
		spawn_experience_orb(target.global_position, orb_value, orb_tier)
		register_enemy_defeated(selected_map)
		target.remove_from_group("peasants")
		target.remove_from_group("enemies")
		target.queue_free()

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
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.07
	spark_mesh.height = 0.14
	for i in range(9):
		var spark := MeshInstance3D.new()
		spark.mesh = spark_mesh
		spark.material_override = material(Color("d36bff") if i % 2 == 0 else Color("ff72bf"), 0.25, true)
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
	var flash_id := int(target.get_meta("hit_flash_id", 0)) + 1
	target.set_meta("hit_flash_id", flash_id)
	for mesh in target.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_overlay = red_flash_material
	var fade := create_tween()
	fade.tween_interval(0.11)
	fade.tween_callback(func():
		if not is_instance_valid(target) or int(target.get_meta("hit_flash_id", -1)) != flash_id: return
		for mesh in target.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).material_overlay = null
	)
	var origin := target.global_position + Vector3(0, 0.95, 0)
	for i in range(5):
		var speck := Sprite3D.new()
		speck.texture = blood_texture
		speck.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		speck.pixel_size = 0.010
		speck.modulate = Color("d92e38")
		add_child(speck)
		speck.global_position = origin
		var velocity := Vector3(round_rng.randf_range(-2.2, 2.2), round_rng.randf_range(0.7, 2.4), round_rng.randf_range(-2.2, 2.2))
		blood_sprays.append({"node": speck, "velocity": velocity, "life": round_rng.randf_range(0.25, 0.42)})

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
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	orb_mesh.mesh = sphere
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
	for orb in orbs:
		if not is_instance_valid(orb) or orb.is_queued_for_deletion(): continue
		orb.set_meta("orb_age", float(orb.get_meta("orb_age", 0.0)) + delta)
		if orb.has_meta("merge_partner"):
			update_experience_orb_merge_motion(orb, delta)
			continue
		if float(orb.get_meta("orb_age", 0.0)) >= 4.0:
			for nearby in orbs:
				if nearby == orb or not is_instance_valid(nearby) or nearby.is_queued_for_deletion(): continue
				if nearby.has_meta("merge_partner"): continue
				if float(nearby.get_meta("orb_age", 0.0)) < 4.0: continue
				if orb.global_position.distance_to(nearby.global_position) <= 3.5:
					orb.set_meta("merge_partner", nearby)
					nearby.set_meta("merge_partner", orb)
					break
		if orb.has_meta("merge_partner"):
			update_experience_orb_merge_motion(orb, delta)
			continue
		var toward: Vector3 = player.global_position + Vector3(0, 0.55, 0) - orb.global_position
		var distance := toward.length()
		if distance <= 0.65:
			_on_experience_orb_body_entered(player, orb)
			continue
		if distance < 3.5:
			var strength := 1.0 - distance / 3.5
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
		orb_mesh.scale = Vector3.ONE * size_scale
		orb_mesh.material_override = material(experience_tier_color(tier), 0.3, true)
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

func finish_run(won: bool) -> void:
	if screen not in ["game", "pause", "developer"]: return
	if won and selected_difficulty == "normal":
		profile["normal_completed"] = true
	save_profile()
	level_choice_open = false
	level_up_overlay.visible = false
	attack_busy = false
	current_round = 0
	if won:
		show_screen("victory")
		await get_tree().create_timer(2.8).timeout
		if screen == "victory": show_screen("menu")
	else:
		show_screen("defeat")

func try_drop_boss_weapon(source: Node) -> void:
	if not is_instance_valid(source):
		return
	var base_chance := 0.0
	if source.is_in_group("main_boss"):
		base_chance = 0.45 + float(difficulty_rank()) * 0.05
	elif source.is_in_group("super_boss"):
		base_chance = 0.22 + float(difficulty_rank()) * 0.03
	elif source.is_in_group("mini_boss"):
		base_chance = 0.12 + float(difficulty_rank()) * 0.02
	else:
		return
	var drop_chance := minf(0.60, base_chance)
	if round_rng.randf() >= drop_chance:
		show_achievement_popup("ОРУЖИЕ НЕ ВЫПАЛО", "Шанс добычи был %d%%. Побеждай боссов снова." % roundi(drop_chance * 100.0))
		return
	var collection := get_weapon_collection(selected_character)
	var available: Array[String] = []
	for weapon_id in weapon_ids_for_character(selected_character):
		if not collection.has(weapon_id):
			available.append(weapon_id)
	if available.is_empty():
		award_meta_experience(selected_character, 40)
		show_achievement_popup("ДУБЛИКАТ РАЗОБРАН", "Все оружия героя уже собраны. Получено 40 мета-опыта.")
		return
	var difficulty_step := float(difficulty_rank())
	var legendary_chance := 0.05 + difficulty_step * 0.02
	var rare_chance := 0.25 + difficulty_step * 0.02
	var rarity_roll := round_rng.randf()
	var wanted_rarity := "legendary" if rarity_roll < legendary_chance else ("rare" if rarity_roll < legendary_chance + rare_chance else "common")
	var matching: Array[String] = []
	for weapon_id in available:
		if String(WEAPON_DATA[weapon_id].rarity) == wanted_rarity:
			matching.append(weapon_id)
	if matching.is_empty():
		matching = available
	var weapon_id := matching[round_rng.randi_range(0, matching.size() - 1)]
	collection.append(weapon_id)
	var collection_key := "zombie_weapon_collection" if selected_character == "zombie" else "bat_weapon_collection"
	profile[collection_key] = collection
	var equipped_key := "zombie_equipped_weapon" if selected_character == "zombie" else "bat_equipped_weapon"
	if String(profile[equipped_key]).is_empty():
		profile[equipped_key] = weapon_id
		apply_equipped_weapon_visuals(zombie_visual, "zombie")
		apply_equipped_weapon_visuals(bat_visual, "bat")
	save_profile()
	var weapon: Dictionary = WEAPON_DATA[weapon_id]
	var rarity_name := String(WEAPON_RARITY_NAMES[weapon.rarity])
	var equipped_text := "Оружие сразу экипировано." if String(profile[equipped_key]) == weapon_id else "Оно ждёт в инвентаре героя."
	show_achievement_popup("ОРУЖИЕ · " + rarity_name, "%s\n%s\n%s" % [String(weapon.name), String(weapon.effect), equipped_text])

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
	player_health = maxi(0, player_health - amount)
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
	for i in range(8):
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
