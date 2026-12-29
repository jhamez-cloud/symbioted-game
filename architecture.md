# Symbiote Arena Architecture

## 1. Purpose and Design Principles

Symbiote Arena is a Godot 4.8, cross-platform desktop MOBA with a local-AI hybrid
controller. The player controls one hero while 0-4 AI co-op counterparts and 1-5
AI opponents are driven by:

1. **Tier 1 - Tactical engine (60 Hz, local GDScript):** movement, targeting,
   last-hitting, kiting, dodging, turret aggro, ability usage, and lane waves.
2. **Tier 2 - Strategic brain (Ollama `qwen3:1.7b`, configurable 1.5-10 s polling):** strict
   JSON macro decisions (`PUSH_*`, `FARM_JUNGLE`, `CONTEST_BOSS`, `DEFEND_BASE`,
   `RECALL_HEAL`) with automatic deterministic heuristic fallback.

The codebase follows a presentation -> orchestration -> gameplay -> data ->
infrastructure layering:

- **Presentation:** `ui/` screens, HUD, HUD widgets, and overlays.
- **Orchestration:** `main.gd` owns app navigation and modal lifecycles;
  `gameplay/match/match_controller.gd` owns one live match.
- **Gameplay:** units, combat, structures, abilities, inventory, arena, AI.
- **Data:** typed `Resource` definitions and static catalogs under `data/`.
- **Infrastructure:** `autoloads/` settings, input bindings, event bus, saves.

Rules enforced across modules:

- Runtime mutability stays in gameplay instances; catalogs return runtime
  duplicates where hero/ability data is mutated per unit.
- Presentation emits intent signals; it does not start or stop the match.
- A single owner controls each modal overlay and `get_tree().paused`.
- Cross-cutting notifications use `GlobalEventBus`; match-local notifications
  use signals on `MatchController`, `HeroUnit`, `CombatService`, etc.
- AI is non-blocking and bounded; Ollama failure never blocks gameplay.

## 2. Directory Ownership

```text
symbioted-game/
├── main.gd / main.tscn          # App shell, screen routing, modal ownership
├── project.godot                # Godot 4.8 config, autoloads, input/rendering
├── architecture.md              # This document
├── README.md                    # Setup, controls, AI/glTF/export guide
├── autoloads/
│   ├── global_event_bus.gd      # Low-frequency cross-cutting signals
│   ├── game_settings.gd         # user://settings.cfg persistence
│   ├── campaign_store.gd        # user://campaign_save.json persistence
│   └── input_actions.gd         # Runtime InputMap + control-scheme swap
├── data/
│   ├── types/                   # Enums/helpers: teams, lanes, roles, etc.
│   ├── definitions/             # Resource schemas (hero, item, stage, ...)
│   └── catalogs/                # 10 heroes, 26 items, spells, emblems, stages
├── gameplay/
│   ├── arena/                   # ArenaLayout, ArenaBuilder, LaneManager, JungleManager
│   ├── structures/              # StructureUnit + TurretCombatComponent
│   ├── units/                   # UnitActor, HeroUnit, MinionUnit, JungleMonster
│   ├── units/components/        # Movement, Combat, Status components
│   ├── combat/                  # CombatService, HealthComponent, projectiles
│   ├── abilities/               # AbilityController/Executor/Runtime + BattleSpell
│   ├── inventory/               # InventoryModel (6 slots, crafting, selling)
│   ├── progression/             # ProgressionModel (level cap 15)
│   ├── match/                   # MatchController + economy/respawn/orders
│   ├── input/                   # PlayerController (Classic MOBA + WASD)
│   ├── camera/                  # CameraRig (follow, edge pan, drag, zoom)
│   ├── visuals/                 # UnitVisualFactory, VisualLibrary, EffectPool
│   └── ai/tactical/             # MinionBrain, JungleBrain
├── ai/
│   ├── ai_director.gd           # Owns per-hero strategic/tactical pairs
│   ├── strategic/               # OllamaClient, PromptBuilder, StrategicBrain, HeuristicPlanner
│   └── tactical/                # TacticalBrain, LaneBalancer
├── scenes/                      # Unit/structure scenes (reused via UnitFactory)
├── ui/
│   ├── screens/                 # Main menu, lobby, campaign, settings
│   ├── lobby/                   # TeamBuilderModel + TeamSlotRow
│   ├── hud/                     # HudScreen, MinimapControl, PingWheel, CalloutFeed
│   ├── menus/                   # ShopPanel, MatchMenuOverlay, MatchResultOverlay
│   ├── theme/                   # Shared colors/styles
│   └── widgets/                 # UI factory and stepper control
└── tests/
    ├── headless_smoke.tscn/.gd  # Data, match loop, objectives, economy
    └── ui_integration.tscn/.gd  # Menus, modals, shop, HUD, AI orders, kits
```

`symbioted-agent/` in the parent workspace is unrelated and untouched.

## 3. Application Shell and Lifecycle

`main.gd` is the composition root. It creates a `CanvasLayer`/`ScreenRoot`, then
routes between:

- `MainMenuScreen`: hero preview, Skirmish/Campaign entry, Settings.
- `LobbyScreen`: custom 1-5 vs 1-5 team builder.
- `CampaignScreen`: 12-stage Arena Conquest and optional team-count override.
- `MatchController` + `HudScreen`: a live match.

Modal ownership is centralized in `main.gd`:

- `_open_shop()` creates one `ShopPanel` and pauses the tree.
- `_open_pause_menu()` creates one `MatchMenuOverlay`, closes the shop, and
  pauses the tree.
- Pause settings emit `settings_requested`; `main.gd` creates one
  `SettingsOverlay`. `MatchMenuOverlay` never creates its own settings overlay.
- `_on_match_ended()` clears HUD/shop/pause/settings UI, then creates one
  `MatchResultOverlay`.
- `_destroy_match()` unpauses, clears UI, calls `MatchController.shutdown()`,
  and frees the controller.

Player continuity: `main.gd` stores the selected hero, battle spell, and emblem;
`LobbyScreen` and `CampaignScreen` accept them before `setup()`. Campaign
"Next Stage" preserves the current loadout and builds the next stage config.

## 4. Match Orchestration

`MatchController.start_match(config)` validates `MatchConfig`, builds roots and
services, then emits `match_started`. Its service graph is:

```text
MatchController
├── ArenaBuilder        -> static arena, lanes, nav polygon, MultiMesh decor
├── CombatService       -> registered units, damage, targeting queries
│   ├── ProjectileManager (pooled projectiles)
│   └── EffectPool        (pooled visual bursts)
├── StructureManager    -> 2 cores, 3 lanes x 3 turret tiers
├── LaneManager         -> 30 s waves, asymmetric scaling, super minions
├── JungleManager       -> camps, 2:00 mid boss, 8:00 late boss
├── EconomyManager      -> last-hit/shared EXP, kills/assists, boss rewards
├── RespawnManager      -> hero respawn timers
├── AIDirector          -> strategic + tactical brains per AI hero
├── CameraRig           -> follow/edge-pan/middle-drag/zoom
└── PlayerController    -> dual control schemes
```

`MatchController._physics_process()` advances match time and emits timer ticks.
The match ends when a core dies or a side forfeits; `_end_match()` stops lane,
jungle, AI, and player systems before emitting `match_ended`.

## 5. Arena, Lanes, Structures, and Objectives

### Arena

`ArenaLayout` is the single source of truth for geometry:

- Blue base `(-45, 0, 45)`, red base `(45, 0, -45)`; diagonal symmetry.
- Three lanes built from polylines: Top (EXP), Mid, Bottom (Gold).
- Six jungle camps (three per half) with cooldown/mana or slow/burn buffs.
- Mid boss at 2:00; late Siege Titan at 8:00.

`ArenaBuilder` creates a shared-material floor, walls, lane strips, bases, and
MultiMesh decorations. A single `NavigationRegion3D` polygon covers the
playable area; `MovementComponent` directs `NavigationAgent3D` while the arena
is still starting.

### Structures

Each team has Outer -> Inner -> Base turret per lane plus a Main Core Crystal.
`StructureManager` starts only outer turrets and cores inactive/unregistered.
Destroying a tier activates the next tier; destroying a base turret exposes the
core and tells `LaneManager` to unlock super minions for the attacking team.

`TurretCombatComponent` prioritizes enemy minions, but `CombatService.hero_damaged`
can force an enemy hero target for 3 seconds when that hero damages an allied
hero inside turret range.

### Minions and dynamic scaling

`LaneManager` spawns 3 melee + 3 ranged per lane every 30 seconds, capped at
180 active minions. It computes per-team deficit from team sizes:

- Reward multiplier: `1.0 + 0.1 * numeric_deficit`.
- Stat scale: `1.0 + 0.04 * numeric_deficit`.

The TeamBuilder/LaneBalancer also assigns AI lanes according to team size
(1 -> Mid, 2 -> Mid+Bot, 3 -> all lanes, 4 -> 2/1/1, 5 -> 2/2/1).

### Jungle and bosses

`JungleManager` owns six camps, a respawning mid boss (180 s), and a one-time
late Siege Titan. `EconomyManager` grants team gold/EXP, a 12 s mid-boss team
shield, and when the late boss dies selects the enemy's weakest lane via
`StructureManager.get_weakest_lane()` and calls `LaneManager.spawn_siege_boss()`.
`get_boss_status()` exports `late_resolved` so AI heuristics never keep
contesting a late boss after it has been defeated.

The late `SIEGE_BOSS` is a lane-pushing minion subclass with high health and
damage that prioritizes enemy structures in `MinionBrain`.

## 6. Combat, Units, Abilities, and Progression

### Unit model

`UnitActor` (CharacterBody3D) composes:

- `HealthComponent`: health, mana, shields, regen, damage/death effects.
- `MovementComponent`: `NavigationAgent3D` pathing + direct WASD movement.
- `CombatComponent`: range checks, attack cadence, auto-attacks.
- `StatusComponent`: timed buffs aggregated into stat bonuses.

`UnitFactory` instantiates shared scenes from `scenes/units/` and
`scenes/structures/`, so new units do not duplicate scene logic.

### Hero runtime

`HeroUnit` owns:

- duplicated `HeroDefinition` (prevents cross-match mutation),
- `ProgressionModel` (level cap 15),
- `InventoryModel` (6 slots, build paths, component discounts, sell at 70%),
- `AbilityController` (3 actives + passive definition),
- `BattleSpellController` (Blink/Execute/Heal/Smite).

`_recalculate_stats()` is the single recalculation path: base hero stats ->
passive -> emblem -> inventory -> active buffs -> health/movement/combat
components. Level-ups, item changes, and buff expiry all route here.

### Abilities

`AbilityExecutor` maps `AbilityTypes.Effect` to combat operations:
projectile, dash, area burst, heal/shield, buff, line shot, execute. Damage
scales from attack damage or ability power plus level growth.
`AbilityController` validates cooldown/mana/cast conditions and supports
cooldown reduction capped by stat scaling.

### Economy and combat flow

`CombatService` is the sole damage entry point:

1. Apply mitigation/amp/shield/lifesteal through `CombatMath` and
   `HealthComponent`.
2. Emit `damage_applied` and `hero_damaged` (turret aggro + passives + economy
   damage tracking consume this).
3. On death, emit `unit_killed`; `EconomyManager` resolves last hits, shared EXP,
   kills, assists, comeback multiplier, jungle buffs, and boss rewards.

Passives are centralized in `HeroUnit` triggers (`lifesteal`, `low_hp_shield`,
`spell_vamp`, `move_speed_on_hit`, stat bonuses for crit/etc.).

## 7. AI Architecture

### Tier 1: TacticalBrain (60 Hz local)

`ai/tactical/tactical_brain.gd` runs per AI hero and executes:

- target scanning at 0.2-0.45 s depending on difficulty,
- last-hit/lowest-HP minion selection,
- hero ganks, tower safety checks, kiting, projectile dodging,
- recall/heal at base, ability and battle-spell usage,
- objective/push movement from the latest strategic decision.

`LaneBalancer` periodically reassigns out-of-combat, non-ordered AI heroes to
cover underfilled lanes. `TacticalBrain` consumes forced team orders for 8 s
before clearing them.

### Tier 2: StrategicBrain + OllamaClient

`StrategicBrain` polls inside the `GameSettings.ai_poll_min_seconds` to
`ai_poll_max_seconds` range, interpolated by difficulty (Rookie uses the slower
end and Master the faster end) and refreshed on `settings_changed`.
`PromptBuilder` builds a compact state dictionary (HP/mana, gold diff, tower
counts, boss timers/resolution, nearby threats, persona, team order, chat
order) and a strict JSON schema for:

```json
{"action":"PUSH_MID","target_priority":"MINIONS","chat_callout":"Rotate mid."}
```

`OllamaClient` uses `/api/chat` with:

- `stream: false`, `think: false`, `/no_think` system prompt,
- JSON schema `format`, low temperature, `num_predict: 120`, `num_ctx: 2048`,
- two pooled `HTTPRequest` workers (`use_threads = true`), queue cap 16,
  timeout clamped to 0.5-8 s.

Requests never block the scene tree. If Ollama is disabled, offline, busy, or
returns invalid JSON, `HeuristicPlanner.decide()` supplies a deterministic
decision immediately. Chat-to-callout output is throttled per hero (6 s).

### Team orders and chat

- Quick keys: `G` group, `V` retreat, `X` attack ping, `C` ping wheel,
  `Alt+Click` attack-target order.
- Chat bar sends text through `ChatCommandParser`; recognized commands apply a
  tactical team order first, then inject the text into the strategic prompt.
- `LaneBalancer` does not override heroes with forced orders, recall, or active
  combat.

### Personas and difficulty

`data/catalogs/ai_persona_catalog.gd` defines five personas (Balanced,
Aggressive Duelist, Protective Support, Objective Hunter, Split-Pusher) with
aggression/cohesion/objective/risk and lane preferences. Difficulty 0/1/2
changes scan interval, reaction to projectiles, and strategic poll cadence.
Settings persists the poll range and validates endpoint/model values before
applying them.

## 8. Data Catalogs and Content

All runtime catalogs are static, lazy-built, and read-only by convention:

- `HeroCatalog`: 10 heroes across 5 roles, each with passive + 3 actives (one
  ultimate). IDs: `ironhide`, `aegis`, `riftblade`, `dawnbreaker`,
  `nightshade`, `voidstep`, `embersage`, `frostweaver`, `hawkeye`, `stormshot`.
- `ItemCatalog`: 26 items across Physical, Magic, Defense, Movement, Jungle/Roam,
  with tier upgrades and component build paths.
- `BattleSpellCatalog`: Blink, Execute, Heal, Monster Smite.
- `EmblemCatalog`: 6 pages with primary/secondary talents and bonuses.
- `AIPersonaCatalog`: 5 personas with lane preferences and chat lines.
- `CampaignCatalog`: 12 stages from 1v1 skirmish to 5v5 finals, with persona
  rewards and optional team-count override.

`Resource.duplicate(true)` (hero abilities/passives, slots, match config) is
used whenever runtime code could mutate shared catalog data.

## 9. UI Layer and Controls

### Control schemes

`InputActions` registers reusable actions and swaps key bindings:

- Classic MOBA: RMB move/attack, Q/W/E/R skills, D spell, F recall,
  Space center camera, edge-pan/middle-drag camera, B shop, Z quick-buy,
  G/V/X/C team commands, F1 toggle scheme, Tab scoreboard.
- WASD Action: WASD move, LMB attack, 1/2/3/4 skills, Q spell, E recall,
  same camera/team/shop bindings.

`InputMap` remains the single input contract; gameplay uses actions rather than
raw key checks. Settings changes emit `GlobalEventBus.settings_changed`, which
refreshes bindings, HUD key labels, and AI endpoints.

### HUD

`HudScreen` owns top score/timer/gold, minimap, boss timers, hero panel,
callout feed, health/mana, skill buttons with cooldowns, battle spell, recall,
quick-buy, 6 item slots, chat input, respawn banner, and ping wheel. Updates
are throttled to 10 Hz for dynamic labels; cooldowns are refreshed per frame
only for the living player hero.

`MinimapControl` draws arena geometry, units, structures, and temporary pings;
clicking recenters the camera. `PingWheel` is guarded against duplicate open
state and idempotent dismissal. `CalloutFeed` caps entries at 6 and removes
stale rows safely.

### Shop and lobby

`ShopPanel` lists items by category, shows build plans and component discounts,
supports buy/sell, and reflects inventory/gold signals. `InventoryModel` rejects
duplicate copies of the same item ID while allowing upgrades that consume
components. `LobbyScreen` and `TeamBuilderModel` support 0-4 co-op allies,
1-5 opponents, per-slot hero/lane/persona/difficulty, and auto-fill.

## 10. glTF 2.0 Hero Asset Integration

Every `HeroDefinition` exposes `model_scene_path`. `UnitVisualFactory.populate_hero()`
checks it at spawn:

- If the path exists and loads as a `PackedScene`, it instantiates the glTF
  scene under `VisualRoot`, then adds the team ring, player ring, and name
  label.
- Otherwise it builds the procedural capsule placeholder.

Recommended workflow:

1. Import each `.glb`/`.gltf` into `res://assets/heroes/<hero_id>/`.
2. Ensure the model root is oriented toward `-Z`, scaled to roughly 1.8-2.2 m,
   and grounded at `y = 0`.
3. Save or wrap the imported scene as a `.tscn` if animations/materials need
   overrides; keep animation names documented.
4. Set `model_scene_path` in the hero's catalog builder
   (`data/catalogs/hero_catalog.gd`) to `res://assets/heroes/<hero_id>/<file>.tscn`.

No other code should hardcode hero model resource paths; this keeps swaps
catalog-driven and avoids coupling gameplay to presentation assets.

## 11. Performance and Resource Budgets

- **Physics:** 60 ticks/s; `max_physics_steps_per_frame = 4`; no per-frame
  scene-tree searches in hot combat paths.
- **Rendering:** GL Compatibility renderer, MSAA off, shared materials/meshes
  via `VisualLibrary`, MultiMesh for arena decorations.
- **Pooling:** projectiles and visual bursts are pooled; minion count capped at
  180; lane wave spawning stops at cap.
- **AI:** tactical scans are staggered per brain (0.2-0.45 s + random offset);
  strategic requests are pooled to 2 concurrent HTTP workers with a 16-item
  queue and hard timeout; heuristic fallback is synchronous and lightweight.
- **HUD:** dynamic labels update at 10 Hz; minimap redraws only when signals or
  pings change.
- **Data:** catalogs are static lazy caches; runtime definitions are duplicated
  only where mutation is possible.
- **Save I/O:** settings and campaign progress write small local files on user
  actions only (not every frame).

## 12. Testing and Validation

Run from `symbioted-game/` with the Godot 4.8 binary:

```bash
# Editor/import parse check
godot --headless --path . --editor --quit

# Core data + live match + objective/economy simulation
godot --headless --path . --scene res://tests/headless_smoke.tscn

# UI, modal ownership, shop/HUD, AI orders, all hero kits + battle spells
godot --headless --path . --scene res://tests/ui_integration.tscn

# Windowed/headless main scene smoke (short auto-quit)
godot --headless --path . --quit-after 180
```

Current validation result: `SMOKE_TEST_OK checks=111` and
`UI_INTEGRATION_OK checks=36`. Tests run with `GameSettings.ollama_enabled = false`
so they are deterministic and never contact the network.

## 13. Known Limitations and Extension Points

- Hero models are procedural placeholders until glTF assets are supplied and
  wired through `model_scene_path`; no animation state machine is attached yet.
- Audio playback is not implemented; `GameSettings.master_volume` is persisted
  and ready for an audio bus layer.
- Export presets/templates for Linux, Windows, and macOS are not committed;
  verify locally with `godot --headless --export-release` once templates are
  installed.
- The strategic layer uses polling rather than streaming, intentionally keeping
  requests bounded and deterministic for `qwen3:1.7b`.

To add content without coupling:

- **New hero:** add a builder + `_register` entry in `HeroCatalog`, add a glTF
  path, optionally add recommended item IDs; no UI changes needed.
- **New item:** add to `ItemCatalog` with category, tier, bonuses, build paths.
- **New ability effect:** add enum value in `AbilityTypes` and a match branch in
  `AbilityExecutor`; keep validation in `AbilityController`.
- **New AI action:** add enum/string mapping in `AIActions`, schema enum in
  `PromptBuilder`, heuristic handling in `HeuristicPlanner`, and tactical
  execution in `TacticalBrain`.
- **New screen/modal:** route it through `main.gd` and make it emit intent
  signals; do not add new autoloads unless state is truly app-global.
