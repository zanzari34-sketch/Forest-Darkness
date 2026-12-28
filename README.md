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
| Enemies and rounds | Fork and slingshot villagers, dogs, projectiles, round progression | `update_waves`, `spawn_peasant`, `spawn_dog`, `make_dog_variant`, `update_dog`, `animate_dog_bite`, `damage_enemy` |
| Boss | Crowned boar model and ability state machine | `spawn_boss`, `update_boss` |

## Current play and debug controls

- Kill: +10 persistent meta XP for the selected hero. Boss: +100. The center passive costs 100 XP to unlock.
- Bat passive: 15% chance to fire a follow-up projectile 0.3 seconds after the main shot, aimed at the second-closest enemy when available.
- Round 2 guarantees two pitchfork peasants and one slingshot peasant. Round 3 has 16 fork villagers, 8 dogs, and 6 slingshot peasants.
- Dogs have one health, chase at 6.2 movement speed, and use a telegraphed bite with contact checked at the lunge.
- `Esc` opens the pause menu; **Сдаться и сохранить мета-опыт** ends the run and keeps earned profile XP.
- `Space` performs a short dash with a hero-specific animation; it has a 1.55-second cooldown.
- `F1` opens the developer panel. It can grant meta XP, spawn enemies or the boss, toggle invulnerability, and grant a run level.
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
