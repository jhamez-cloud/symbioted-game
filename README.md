# Symbiote Arena

Symbiote Arena is a cross-platform desktop MOBA built with Godot 4.8. The player
controls one hero while 0-4 local-AI co-op counterparts and 1-5 local-AI
opponents are driven by a hybrid controller:

- **Tier 1 tactical engine:** 60 Hz GDScript state machine for movement,
  last-hitting, kiting, dodging, abilities, turret safety, and objectives.
- **Tier 2 strategic brain:** non-blocking Ollama `qwen3:1.7b` requests using
  `/api/chat`, `think: false`, `/no_think`, and strict JSON schema output.
  Deterministic heuristic fallback runs automatically if Ollama is offline,
  disabled, busy, or returns invalid JSON.

The current build includes a symmetrical 3-lane arena, towers/core, waves and
super minions, jungle camps, mid + late bosses, 10 heroes across 5 roles, 26
tiered items, battle spells, emblems, a flexible 1-5 vs 1-5 lobby, a 12-stage
campaign with local saves, and a full keyboard/mouse HUD.

For module boundaries, data flow, AI design, and extension points, see
`architecture.md`.

## Requirements

- Godot Engine 4.8 standard build (Linux, Windows, or macOS)
- Optional: Ollama running locally with `qwen3:1.7b`

## Run

1. Open this folder in Godot 4.8 (`project.godot`).
2. Run `main.tscn` with F5, or launch headless for a quick smoke:

   ```bash
   godot --headless --path . --quit-after 180
   ```

3. For local AI strategy, install Ollama and fetch the model:

   ```bash
   ollama pull qwen3:1.7b
   ollama serve
   ```

   Default endpoint: `http://localhost:11434`. Configure endpoint, model,
   polling interval, and enable/disable in **Settings** in the main menu.

## Controls

Toggle schemes at any time with **F1** or in Settings.

| Action | Classic MOBA | WASD Action |
|---|---|---|
| Move / attack | Right-click ground / enemy | WASD move, Left-click attack |
| Skills | Q / W / E / R | 1 / 2 / 3 / 4 |
| Battle spell | D | Q |
| Recall | F | E |
| Shop | B | B |
| Quick-buy | Z | Z |
| Camera recenter | Space | Space |
| Camera pan/zoom | Edge pan, Middle-mouse drag, Wheel | Same |
| Group / Retreat / Attack ping | G / V / X | G / V / X |
| Ping wheel | C | C |
| Attack-target order | Alt + Click enemy | Alt + Click enemy |
| Toggle control scheme | F1 | F1 |
| Scoreboard | Tab | Tab |
| Pause / cancel | Esc | Esc |

Chat bar recognizes simple team commands such as `group`, `retreat`, `defend`,
`boss`, `push top`, `push mid`, `push bot`, and `attack`. Recognized commands
apply tactical orders immediately and are injected into the AI strategic
context.

## Game Modes

- **Skirmish Lobby:** pick your hero, battle spell, and emblem; choose 0-4 AI
  co-op teammates and 1-5 AI enemies; configure hero, lane, persona, and
  difficulty per slot or use Auto-Fill Balanced Team.
- **Campaign - Arena Conquest:** 12 stages from 1v1 to 5v5, persistent local
  save at `user://campaign_save.json`, persona rewards, and an optional
  per-stage team-count override.

## Battle Spells and Emblems

- **Blink:** short directional teleport.
- **Execute:** true damage to a nearby enemy hero, increased by missing health.
- **Heal:** restores self and nearby allied heroes.
- **Monster Smite:** heavy true damage to a nearby jungle monster or boss.

Six emblem pages provide role-focused stat bonuses (Conquest, Fortitude, Arcana,
Alacrity, Wildheart, Tempo).

## AI Personas

Assign any persona to any AI slot:

- Balanced Tactician
- Aggressive Duelist
- Protective Support
- Objective Hunter
- Split-Pusher

Difficulty (Rookie/Veteran/Master) adjusts tactical scan cadence, projectile
dodge behavior, and strategic polling frequency.

## glTF 2.0 Hero Models

`HeroDefinition.model_scene_path` is the only hook needed for custom models.
`UnitVisualFactory.populate_hero()` loads that scene when present and otherwise
uses the procedural placeholder.

1. Import your `.glb`/`.gltf` into `res://assets/heroes/<hero_id>/`.
2. Keep the model facing `-Z`, grounded at `y = 0`, and roughly 1.8-2.2 m tall.
3. Set `model_scene_path` in the hero builder in
   `data/catalogs/hero_catalog.gd` to the imported scene path.
4. Keep gameplay code free of asset paths; team rings, player ring, and name
   labels are added automatically.

## Tests

```bash
# Import/parse check
godot --headless --path . --editor --quit

# Data + live match + objectives + economy
godot --headless --path . --scene res://tests/headless_smoke.tscn

# UI, modals, shop/HUD, AI orders, all hero kits + battle spells
godot --headless --path . --scene res://tests/ui_integration.tscn
```

Both test scenes disable Ollama so results are deterministic and offline.

## Export

The project targets Linux, Windows, and macOS through Godot 4.8. Install the
official export templates in the editor, then add presets under
**Project > Export** (GL Compatibility renderer, x86_64). Export presets and
template-derived binaries are intentionally not committed until they are
verified on each platform.

## Project Layout

- `autoloads/` - settings, saves, input map, low-frequency event bus
- `data/` - typed definitions and static catalogs
- `gameplay/` - arena, units, combat, abilities, economy, match orchestration
- `ai/` - Ollama client, prompt/schema builder, strategic + tactical brains
- `ui/` - screens, lobby, HUD, shop, overlays, shared theme/widgets
- `scenes/` - reusable unit and structure scenes
- `tests/` - headless gameplay and UI integration smoke suites
