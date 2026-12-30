# Forest Darkness

Godot 4.8, 3D arena survival prototype.

## Open and run

Open this folder in the Godot Project Manager, then run `main.tscn` (F6) or the project (F5).

## Code map

`main.gd` is currently the scene coordinator. It owns shared game state and calls systems in the order shown below. Keep changes local to the section that owns the feature; avoid adding unrelated behavior to `_physics_process`.

| Section in `main.gd` | Responsibility | Main entry points |
| --- | --- | --- |
| World and arenas | Lighting, terrain, forest/desert scenery | `make_world`, `make_forest`, `make_desert` |
| Character models | Player body, zombie, bat, claws and model helpers | `make_player`, `make_bat_visual`, `make_claw_area` |
| Menus and HUD | Screen layout, character/map selection, health and round display | `make_interface`, `show_screen`, `update_hud` |
| Profile and talents | Per-hero meta XP, locked passive nodes, bat unlock achievement | `load_profile`, `award_meta_experience`, `unlock_talent`, `register_enemy_defeated` |
| Player controls and attacks | Movement, camera, auto attacks and bat projectiles | `_physics_process`, `_unhandled_input`, `begin_attack` |
| Enemies and rounds | Enemy spawning, difficulty, SWARM and combat | `update_waves`, `spawn_wave_enemy`, `swarm_tier`, `spawn_peasant`, `spawn_dog`, `damage_enemy` |
| Balance | Affix catalog, tags, modifier arithmetic and wave curves | `scripts/balance/combat_balance.gd`, `BALANCE.md`, `tests/balance_test.gd` |
| Weapons and inventory | Rolled item instances, per-hero collections, equipment and item slots | `roll_weapon_instance`, `sanitize_weapon_collection`, `equip_character_weapon`, `build_personal_weapon_inventory`, `apply_equipped_weapon_to_run` |
| Run results | Victory, statistics and endless continuation | `finish_run`, `start_swarm`, `award_experience` |
| Boss | Crowned boar model and ability state machine | `spawn_boss`, `update_boss` |

## Current play and debug controls

- Kill: +10 persistent meta XP for the selected hero. Boss: +100. The center passive costs 100 XP to unlock.
- Bat passive: 15% chance to fire a follow-up projectile 0.3 seconds after the main shot, aimed at the second-closest enemy when available.
- Each of the first three rounds lasts 60 seconds. Round 2 introduces slingshot villagers and round 3 introduces dogs in the forest. The boss appears after round 3.
- Spawning has no population or kill quota. More kills accelerate spawning and increase batch sizes. After the boss, the victory screen offers the menu or endless SWARM. SWARM increases speed and density every five seconds, with HP and damage scaling by wave. Every fifth wave offers a loot checkpoint after its boss.
- Boss drops can repeat. Each drop has an independent ID, one passive and one, two or three rolled affixes for common, rare or legendary rarity. Open the inventory, select a slot and equip it. Old collections are migrated when the profile loads.
- Dogs have low health, chase at 6.2 base movement speed, and use a telegraphed bite with contact checked at the lunge.
- `Esc` opens the pause menu; **Сдаться и сохранить мета-опыт** ends the run and keeps earned profile XP.
- `Space` performs a short dash with a hero-specific animation; it has a 1.55-second cooldown.
- `F1` opens the developer panel. It can grant meta XP, spawn enemies or the boss, toggle invulnerability, grant a run level and start a temporary test at a chosen wave with a crit, poison or explosion build.
- Pitchfork peasants telegraph a shoulder-led thrust. The attack checks a capsule volume along the extended fork and deals damage only when that volume touches the player.

## Working in parallel

Use a separate Git branch for each task, named by feature, for example `feature/inventory`, `feature/models`, or `feature/menu`. Keep commits focused and merge through pull requests. Avoid editing the same section of `main.gd` in parallel; coordinate shared-state or scene changes first.

## Planned script boundaries

As systems grow, move each responsibility into a component under `scripts/`:

```text
scripts/
  game_controller.gd
  world/arena_builder.gd
  characters/player_controller.gd
  characters/character_models.gd
  combat/combat_system.gd
  enemies/enemy_director.gd
  enemies/peasant.gd
  enemies/crowned_boar.gd
  ui/menu_controller.gd
  ui/game_hud.gd
  inventory/inventory_data.gd
```

Keep the controller responsible for connecting components and passing signals/data. Components should expose small, named methods and signals instead of reaching into unrelated systems. Put reusable scenes and models under `scenes/` and `assets/`; keep save/profile data separate from scene logic.
