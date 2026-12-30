# Symbiote Arena — Complete Design Reference

**Status:** Current implementation snapshot  
**Engine:** Godot 4.8, GL Compatibility renderer  
**Audience:** Design, art, gameplay, UI, AI, and engineering review  
**Scope:** One source of truth for the implemented game design and visual presentation. This document describes what exists today, with implementation references, and clearly labels future art-direction concepts as proposals.

---

## 1. How To Use This Document

This file is the design companion to `architecture.md`. `architecture.md` explains module ownership, lifecycle, and data flow. This document explains the player-facing experience: visual language, every screen and HUD element, menus, settings, characters, items, AI personality, NPCs, structures, the arena, lighting, environment, and current presentation gaps.

Every implemented UI is referenced to its source file and line. References use repository-relative paths, for example `ui/hud/hud_screen.gd:82`. A reference points to the section where that screen or widget is constructed.

The project currently builds its UI in code rather than `.tscn` files. The only reusable UI scene structure is `main.tscn`, which hosts `main.gd`; the application shell creates a `CanvasLayer` and a full-rect `ScreenRoot` at runtime (`main.gd:24`–`34`). Reusable gameplay scenes live under `scenes/units/` and `scenes/structures/`.

> **Important distinction:** The current build is a functional vertical slice with procedural primitive visuals. The “art direction targets” in this document propose how to replace or extend those primitives with authored glTF characters, VFX, audio, and UI art. They are not implemented assets unless explicitly stated as implemented.

---

## 2. Product Summary & Global Visual Direction

### 2.1 Implemented product shape

- Cross-platform desktop MOBA for Linux, Windows, and macOS, targeting Godot 4.8 with the GL Compatibility renderer (`project.godot:11`, `project.godot:43`–`45`).
- The player controls one hero and can add 0–4 AI co-op teammates while facing 1–5 AI opponents (`ui/screens/lobby_screen.gd:108`–`138`, `ui/lobby/team_builder_model.gd:4`–`5`).
- The match is a symmetrical diagonal three-lane arena with top, mid, and bottom lanes, outer/inner/base turrets, a core crystal, minion waves, jungle camps, a mid-game boss, and a late-game siege boss (`gameplay/arena/arena_layout.gd:4`–`16`, `gameplay/match/structure_manager.gd:20`–`50`).
- There are 10 heroes across five roles, 26 tiered items, four battle spells, six emblems, five AI personas, and a 12-stage campaign (`data/catalogs/hero_catalog.gd:192`–`349`, `data/catalogs/item_catalog.gd:79`–`112`, `data/catalogs/campaign_catalog.gd:10`–`23`).
- Real-time micro is handled by local GDScript at 60 Hz; macro decisions are optionally delegated to local Ollama `qwen3:1.7b` through `/api/chat` with deterministic fallback (`ai/ai_director.gd:35`–`59`, `ai/strategic/ollama_client.gd:46`–`70`, `ai/strategic/strategic_brain.gd:110`–`140`).

### 2.2 Visual language currently implemented

The visual language is a dark, cool-toned sci-fi/arena interface:

- Deep navy and charcoal backgrounds create a command-center mood.
- Cyan/blue is the primary interactive accent; gold marks economy, objectives, and caution; red marks enemies, danger, and forfeits; green marks healing, completion, and confirmation; violet marks magic and utility.
- Panels are translucent dark rectangles with thin blue-gray borders and rounded corners.
- Team identity is carried by blue (`Azure`) versus red (`Crimson`) in the world and minimap, with neutral purple reserved for jungle objectives (`data/types/team_types.gd:37`–`43`).
- Hero identity is carried by a unique accent color per hero; the menu uses that accent on hero buttons, while the world uses the hero accent for the placeholder body/head (`data/catalogs/hero_catalog.gd:137`, `gameplay/visuals/unit_visual_factory.gd:14`–`21`).

### 2.3 Implemented rendering baseline

- Viewport and window: 1280×720 (`project.godot:22`–`25`).
- Stretch mode: `canvas_items`; aspect: `expand` (`project.godot:26`–`27`). This keeps UI crisp at larger windows but there are no authored responsive breakpoints or compact layouts.
- Physics: 60 ticks per second, maximum 4 physics steps per frame (`project.godot:38`–`39`).
- MSAA 3D is disabled for performance (`project.godot:45`).
- Clear color: very dark blue `Color(0.025, 0.035, 0.055)` (`project.godot:46`).
- Physics layers: 1 World, 2 Units, 3 Structures, 4 Interactables (`project.godot:31`–`34`).
- No audio bus, audio player, music, SFX, or voice implementation exists in the current repository even though master volume is stored in settings (`autoloads/game_settings.gd:12`, `ui/screens/settings_overlay.gd:118`–`130`).
- No custom font, icon atlas, illustration set, portrait set, localization table, screen reader support, or color-blind palette exists.
- Focus style for buttons is empty (`ui/theme/ui_theme.gd:34`), and the UI has no visible focus travel indicator.

### 2.4 Art-direction targets for future asset work

These are recommendations for the inevitable glTF/art pass, not claims about current assets:

- Move from capsule/sphere proxies to stylized, readable 1.8–2.2 m hero silhouettes with role-readable posture and silhouette design.
- Preserve faction readability: blue/cyan rim and base rings for Azure, red/crimson for Crimson, violet/gold for neutral objectives.
- Keep lane and base ground contrast legible at the default 27 m camera distance; avoid dark-on-dark scene materials that merge with the floor.
- Build a small, consistent icon language for skills, items, spells, pings, and objective states instead of text-only buttons.
- Add character portraits and small 3D turntable previews to menus if menu load time and memory budget remain acceptable.

---

## 3. Global UI Design System

### 3.1 Theme tokens

The entire UI is generated from `UiTheme` (`ui/theme/ui_theme.gd:4`–`16`):

| Token | RGBA / Hex-like value | Intended use |
|---|---|---|
| `BG` | `(0.025, 0.04, 0.065)` | Full-screen menu background |
| `PANEL` | `(0.06, 0.09, 0.14, 0.96)` | Primary panels |
| `PANEL_ALT` | `(0.09, 0.13, 0.19, 0.96)` | Secondary panels and slot rows |
| `PANEL_RAISED` | `(0.12, 0.17, 0.24, 0.98)` | Default buttons |
| `BORDER` | `(0.18, 0.29, 0.42)` | Strong borders, shop frame, focus-like active edges |
| `BORDER_SOFT` | `(0.14, 0.22, 0.32)` | Default panel outlines |
| `TEXT` | `(0.91, 0.95, 1.0)` | Primary labels |
| `MUTED` | `(0.62, 0.72, 0.84)` | Secondary copy, hints, disabled labels |
| `ACCENT` | `(0.30, 0.78, 1.0)` | Primary action, selection, blue team UI |
| `GOLD` | `(1.0, 0.78, 0.32)` | Gold, rewards, enemy/ally section accents, objectives |
| `DANGER` | `(1.0, 0.34, 0.40)` | Errors, enemies, forfeits, attack pings |
| `SUCCESS` | `(0.40, 0.92, 0.64)` | Confirmations, health, victory, start actions |
| `MAGIC` | `(0.66, 0.45, 1.0)` | Utility and magic accents |

Team colors are separate from UI tokens (`data/types/team_types.gd:37`–`43`): Azure blue `(0.22, 0.64, 1.0)`, Crimson red `(1.0, 0.28, 0.35)`, and neutral purple `(0.62, 0.56, 0.9)`.

### 3.2 Typography and controls

- Default font size is 16 px (`ui/theme/ui_theme.gd:21`).
- No custom font is loaded; Godot's default font is used.
- Buttons use 8 px corner radius, 1 px border, and 14×9 px content padding (`ui/theme/ui_theme.gd:30`–`33`).
- Panels use 10 px corner radius and 14×14 px default padding (`ui/theme/ui_theme.gd:40`–`41`).
- Option buttons use 7 px corners and 12×8 px padding (`ui/theme/ui_theme.gd:35`–`37`).
- Line edits use 6 px corners and cyan 2 px focus borders (`ui/theme/ui_theme.gd:38`–`39`).
- Button focus is intentionally `StyleBoxEmpty` (`ui/theme/ui_theme.gd:34`); this suppresses the default focus ring and is an accessibility gap.
- Hover and pressed buttons are rebuilt per-accent by `UiFactory.button()` (`ui/widgets/ui_factory.gd:20`–`26`), so each accent color has a matching dark tint and colored border.
- Vertical box separation defaults to 10 px; horizontal box separation defaults to 10 px (`ui/theme/ui_theme.gd:44`–`45`).

### 3.3 Shared widget language

`UiFactory` (`ui/widgets/ui_factory.gd`) is the single construction helper for code-built controls:

- `panel()` — rounded panel with a chosen background, border, and padding (`ui/widgets/ui_factory.gd:5`–`8`).
- `label()` — font size, color, and alignment (`ui/widgets/ui_factory.gd:11`–`17`).
- `button()` — minimum height, accent hover/pressed states (`ui/widgets/ui_factory.gd:20`–`26`).
- `vbox()` / `hbox()` — layout helpers (`ui/widgets/ui_factory.gd:29`–`38`).
- `margin()` — explicit outer margins (`ui/widgets/ui_factory.gd:41`–`48`).
- `spacer()` — optional horizontal/vertical expansion (`ui/widgets/ui_factory.gd:51`–`56`).
- `scroll()` — vertical-only scroll container with auto vertical scrolling and disabled horizontal scrolling (`ui/widgets/ui_factory.gd:59`–`66`).
- `progress_bar()` — percentage-hidden bar with custom background/fill (`ui/widgets/ui_factory.gd:69`–`76`).
- `option_button()` — metadata-backed dropdown for stable IDs (`ui/widgets/ui_factory.gd:79`–`91`).
- `separator()` — spacing separator (`ui/widgets/ui_factory.gd:94`–`97`).

`StepperControl` (`ui/widgets/stepper_control.gd`) is the numeric selector used for team sizes:

- Layout: minus button, centered 58 px value label, plus button (`ui/widgets/stepper_control.gd:21`–`34`).
- Minus uses danger accent; plus uses UI accent (`ui/widgets/stepper_control.gd:22`, `ui/widgets/stepper_control.gd:30`).
- End buttons disable at the minimum/maximum (`ui/widgets/stepper_control.gd:68`–`74`).
- `set_interactive(false)` dims the control to 45% alpha and blocks mouse interaction (`ui/widgets/stepper_control.gd:47`–`57`).

### 3.4 Responsive and accessibility notes

- All screens use fixed horizontal sizes and anchor offsets tuned for 1280×720. `canvas_items` + `expand` preserves the composition at other 16:9 sizes, but large 4K or ultrawide layouts will have sparse space, and 720p is the intended reference.
- The main menu hero grid is fixed to five columns (`ui/screens/main_menu_screen.gd:89`–`94`).
- The HUD bottom bar is fixed at 940 px wide (`-470` to `+470`) (`ui/hud/hud_screen.gd:170`–`176`).
- Color is often the only state cue (selected hero, active shop category, completed stage), so color-blind users need icon/weight/pattern reinforcement.
- There are no remapping menus, gamepad glyphs, localization keys, tooltips on most navigation controls, or screen-reader semantics.

---

## 4. Application Shell, Navigation & Modal Lifecycle

### 4.1 Ownership

`main.gd` is the composition root and screen router (`main.gd:1`–`16`):

- Creates a `CanvasLayer` at layer 10, then a full-rect `ScreenRoot` with `mouse_filter = IGNORE` and the generated theme (`main.gd:24`–`34`).
- Holds at most one main screen (`_current_screen`) plus match HUD, shop, pause, result, and settings overlays (`main.gd:5`–`11`).
- Owns runtime player selection continuity: hero defaults to `riftblade`, battle spell to `heal`, emblem to `conquest` (`main.gd:13`–`15`). There is no persistence of hero/loadout across app restarts.

### 4.2 Screen flow

1. `show_main_menu()` destroys any match, swaps the full screen, applies the selected hero, routes to lobby/campaign/settings, and does not restore a saved match (`main.gd:71`–`81`).
2. `show_lobby()` creates a new `LobbyScreen`, builds the model, pushes the selected hero/spell/emblem into it, and listens for start/back intents (`main.gd:84`–`93`).
3. `show_campaign()` creates a new `CampaignScreen`, pushes player selection/loadout, and tracks that results should return to campaign (`main.gd:96`–`105`).
4. `_start_match()` frees the current menu, destroys the prior match, clones config, creates `MatchController`, starts the match, then builds the HUD and connects shop/pause intents (`main.gd:138`–`167`).
5. `_on_match_ended()` pauses the tree, clears HUD/shop/pause/settings, creates the result overlay in `PROCESS_MODE_ALWAYS`, and passes the summary (`main.gd:240`–`255`).

### 4.3 Modal rules currently implemented

- Shop opening blocks the player controller and pauses the tree; closing restores input and unpauses unless another overlay is active (`main.gd:175`–`197`).
- Pause opening blocks player input, creates a pause overlay, and pauses the tree (`main.gd:200`–`216`).
- Settings opened from pause disables pause overlay's unhandled input so Esc closes only Settings (`main.gd:112`–`127`).
- Settings is marked `PROCESS_MODE_ALWAYS`, so it works while the tree is paused (`main.gd:118`).
- Result overlay clears other match UI and pauses the tree (`main.gd:245`–`250`).
- Forfeit ends the match through the same result path (`main.gd:233`–`237`, `gameplay/match/match_controller.gd:77`–`80`).

### 4.4 Current gaps in shell behavior

- No loading screen, async scene transition, or progress indicator during match setup.
- No match pause/leave confirmation beyond the explicit “Forfeit & Return to Menu” button.
- No keyboard focus restoration, controller navigation, or menu transition animation.
- Settings changes emit immediately for mode, edge-pan, Ollama enable, and volume, but endpoint/model/poll fields need the explicit Save button (`ui/screens/settings_overlay.gd:132`–`165`).
- Player hero selection persists only inside the running application; it is not written to `user://settings.cfg`.

---

## 5. Main Menu

**Source:** `ui/screens/main_menu_screen.gd:17`–`209`

### 5.1 Layout

- Full-screen dark background at `UiTheme.BG` (`ui/screens/main_menu_screen.gd:20`–`23`).
- Outer margin: 36 px left/right, 28 px top/bottom (`ui/screens/main_menu_screen.gd:25`).
- Header: 42 px title “SYMBIOTE ARENA” and 15 px subtitle naming the local-AI 3-lane MOBA, Godot 4, and Ollama `qwen3:1.7b` command layer (`ui/screens/main_menu_screen.gd:51`–`60`).
- Settings button: 130×42 px, muted accent, top-right (`ui/screens/main_menu_screen.gd:57`–`60`).

### 5.2 Status strip

The status bar shows the strategy backend and active control scheme (`ui/screens/main_menu_screen.gd:63`–`71`, `195`–`205`):

- Ollama enabled: green text with model, endpoint, and “non-blocking, 2 workers, deterministic fallback armed”.
- Ollama disabled: gold text “Strategy AI: Ollama disabled — deterministic heuristic planner active”.
- Right side: “Control: Classic PC MOBA” or “Control: WASD Action”.

This is informative rather than interactive; status changes refresh when `GlobalEventBus.settings_changed` fires (`ui/screens/main_menu_screen.gd:30`–`31`, `208`–`209`).

### 5.3 Hero selection panel

- Primary left panel fills remaining width and height (`ui/screens/main_menu_screen.gd:81`–`86`).
- Heading “SELECT YOUR HERO” and a one-line description of the 10 heroes / 5 roles / passive + three actives (`ui/screens/main_menu_screen.gd:87`–`88`).
- Hero grid: 5 columns, 8 px gaps; each button is at least 66 px tall with 12 px text (`ui/screens/main_menu_screen.gd:89`–`102`).
- Each card displays hero name and role, with the hero accent applied as the button accent (`ui/screens/main_menu_screen.gd:95`–`101`).
- Selected card: full opacity, 2 px UI accent border, dark blue fill; unselected cards: 72%/82% alpha modulation and soft border (`ui/screens/main_menu_screen.gd:157`–`171`).
- Detail area under a separator: selected hero name and role at 18 px, then wrapped 14 px text containing lore, passive name and description, all skill names (with `[ULT]` on the ultimate), preferred lane, and star difficulty (`ui/screens/main_menu_screen.gd:103`–`109`, `174`–`192`).

Current presentation limitations: no portraits, no model preview, no role filter, no search, no tooltip breakdown of base stats, and no saved selection after restart.

### 5.4 Deploy panel

The right panel has a 350 px minimum width (`ui/screens/main_menu_screen.gd:114`–`117`):

- “Skirmish Lobby” button and summary of the 0–4 allies versus 1–5 opponents model (`ui/screens/main_menu_screen.gd:120`–`125`).
- “Campaign: Arena Conquest” button with a summary of the 12-stage ladder and custom overrides (`ui/screens/main_menu_screen.gd:127`–`132`).
- Controls reference block covering classic MOBA, WASD action, team commands, and camera controls (`ui/screens/main_menu_screen.gd:134`–`146`).

### 5.5 Design opportunities

- Add a featured hero/3D stage preview and role badges to turn selection into a character fantasy moment.
- Persist selected hero, spell, and emblem in settings.
- Add keyboard/gamepad focus order and an explicit selected-state icon, not color alone.
- Surface campaign completion and best times on the menu.

---

## 6. Skirmish Lobby & Flexible Team Builder

**Sources:** `ui/screens/lobby_screen.gd:34`–`283`, `ui/lobby/team_builder_model.gd:1`–`239`, `ui/lobby/team_slot_row.gd:14`–`122`

### 6.1 Purpose and layout

The lobby allows a player to configure a team with 0–4 AI co-op counterparts against 1–5 AI opponents, including each AI slot's hero, starting lane, persona, and difficulty.

- Full-screen background and 28/22 px outer margins (`ui/screens/lobby_screen.gd:40`–`48`).
- Header: 30 px “SKIRMISH LOBBY”, muted subtitle, and “Back to Menu” button (`ui/screens/lobby_screen.gd:65`–`74`).
- Two-column content: a 340 px minimum loadout panel on the left and an expandable team-builder panel on the right (`ui/screens/lobby_screen.gd:76`–`81`, `84`–`86`, `141`–`149`).

### 6.2 Player loadout panel

From top to bottom (`ui/screens/lobby_screen.gd:84`–`138`):

1. “PLAYER LOADOUT” heading.
2. Hero option dropdown populated from all 10 heroes (`ui/screens/lobby_screen.gd:90`–`93`).
3. Battle Spell option dropdown for Blink, Execute, Heal, Monster Smite (`ui/screens/lobby_screen.gd:94`–`97`).
4. Emblem / Talent Page option dropdown for the six emblem pages (`ui/screens/lobby_screen.gd:98`–`101`).
5. Wrapped hero preview label with 108 px minimum height: name/role, lore, passive name, and skill names (`ui/screens/lobby_screen.gd:102`–`105`, `205`–`222`).
6. Team-size section with two `StepperControl`s: co-op teammates 0–4 and AI opponents 1–5 (`ui/screens/lobby_screen.gd:107`–`125`).
7. Gold summary label: “X vs Y • N AI heroes controlled by Tier-1 tactical + Tier-2 strategic brains” (`ui/screens/lobby_screen.gd:126`–`127`, `225`–`232`).
8. “Auto-Fill Balanced Team” gold button (`ui/screens/lobby_screen.gd:129`–`131`).
9. “Start Match” success button (`ui/screens/lobby_screen.gd:132`–`134`).
10. Red wrapped validation error label (`ui/screens/lobby_screen.gd:135`–`137`).

### 6.3 Team-builder rows

The right panel scrolls the active slots (`ui/screens/lobby_screen.gd:141`–`162`):

- Section heading “TEAM BUILDER” with a short explanation that each AI slot has hero, lane, persona, and difficulty (`ui/screens/lobby_screen.gd:147`–`148`).
- Ally section in gold text; enemy section in danger red (`ui/screens/lobby_screen.gd:155`–`160`).
- Each row is a compact `PanelContainer` with dark `PANEL_ALT` fill and 10×8 padding (`ui/lobby/team_slot_row.gd:25`–`27`).
- Row label: “Ally N” in accent or “Enemy N” in gold (`ui/lobby/team_slot_row.gd:28`–`31`).
- Controls: expanding Hero option, Lane option 150 px, Persona option 185 px, Difficulty option 118 px; each has a tooltip (`ui/lobby/team_slot_row.gd:32`–`51`).
- Changing any row mutates the model slot and clears the validation error (`ui/lobby/team_slot_row.gd:92`–`122`, `ui/screens/lobby_screen.gd:268`–`269`).

When `ally_count == 0`, the lobby inserts the explicit text “Solo queue — no AI counterparts assigned.” (`ui/screens/lobby_screen.gd:190`–`202`).

### 6.4 Team builder model rules

`TeamBuilderModel` (`ui/lobby/team_builder_model.gd:4`–`16`):

- Max 4 ally slots and 5 enemy slots; defaults are 2 allies and 2 enemies (`ui/lobby/team_builder_model.gd:4`–`5`, `10`–`11`).
- Default player loadout: Riftblade, Heal, Conquest (`ui/lobby/team_builder_model.gd:7`–`9`).
- Slot defaults use hero preferred lane and lane-default persona (`ui/lobby/team_builder_model.gd:233`–`239`).
- Auto-fill role order is Tank, Marksman, Mage, Fighter, Assassin, alternating variants via `HeroCatalog.auto_balanced_team()` (`data/catalogs/hero_catalog.gd:40`–`63`, `ui/lobby/team_builder_model.gd:74`–`83`).
- Difficulty IDs: 0 Rookie, 1 Veteran, 2 Master (`ui/lobby/team_builder_model.gd:169`–`174`).
- Ally personae in campaign mode are filtered by `CampaignStore.get_unlocked_personas()` (`ui/lobby/team_builder_model.gd:155`–`166`).
- `build_match_config()` clones active slots into a `MatchConfig` and includes player loadout (`ui/lobby/team_builder_model.gd:118`–`135`).

### 6.5 Validation and edge cases

`MatchConfig.validate()` checks valid player hero/spell/emblem, ally size ≤4, enemy size 1–5, valid slot hero/lane/persona/difficulty, and valid campaign stage index (`data/definitions/match_config.gd:24`–`56`). Start Match validates only when pressed; malformed values are reported in the red error label (`ui/screens/lobby_screen.gd:277`–`283`).

### 6.6 Design opportunities

- Add role and lane coverage indicators, warnings for duplicate heroes, and a one-click reset to a balanced state.
- Show an explicit team-power estimate or archetype summary.
- Add persona tooltips with aggression, cohesion, objective focus, and risk bars instead of name only.
- Support saved loadouts and team presets.

---

## 7. Campaign — Arena Conquest

**Sources:** `ui/screens/campaign_screen.gd:27`–`318`, `data/catalogs/campaign_catalog.gd:10`–`95`, `autoloads/campaign_store.gd:3`–`97`

### 7.1 Layout

- Full-screen background; 28/22 px outer margins (`ui/screens/campaign_screen.gd:32`–`40`).
- Header: “ARENA CONQUEST” at 30 px, campaign explanation at 14 px, progress label `Progress X / 12 stages` in gold, and Back button (`ui/screens/campaign_screen.gd:63`–`76`).
- Left stage list: 330 px minimum width, vertically scrollable VBox inside a panel (`ui/screens/campaign_screen.gd:80`–`88`).
- Right detail panel: expandable width and height, 18 px padding (`ui/screens/campaign_screen.gd:92`–`97`).

### 7.2 Stage list

Each stage button is 38 px tall and left-aligned (`ui/screens/campaign_screen.gd:162`–`181`):

- Prefix `✓` for completed, `◆` for selected, `•` otherwise.
- Displays `NN  Title   XvY`, where X is 1 + ally count and Y is enemy count.
- Completed stages use success color; others use accent color.
- Locked stages are disabled and cannot be selected.

Selection always starts at the first unlocked incomplete stage, or the last stage if all are complete (`ui/screens/campaign_screen.gd:155`–`160`).

### 7.3 Stage detail panel

The detail panel shows:

- 24 px title `Stage NN — Title` (`ui/screens/campaign_screen.gd:98`–`99`, `188`).
- Wrapped 15 px description (`ui/screens/campaign_screen.gd:100`–`102`, `189`).
- Accent line `Default matchup: X vs Y • Enemy difficulty: Rookie/Veteran/Master` (`ui/screens/campaign_screen.gd:103`–`104`, `190`–`194`).
- Gold completion + reward line (`ui/screens/campaign_screen.gd:105`–`106`, `195`–`196`).

Player loadout row (`ui/screens/campaign_screen.gd:108`–`122`): Hero dropdown (expanding), Battle Spell dropdown 160 px, Emblem dropdown 180 px. The note says the loadout uses the hero from the Skirmish Lobby and campaign stages unlock personae as you win (`ui/screens/campaign_screen.gd:146`–`148`).

Custom stage override section (`ui/screens/campaign_screen.gd:124`–`144`):

- Checkbox: “Override co-op ally and opponent counts for this stage”.
- Ally stepper 0–4.
- Opponent stepper 1–5.
- Steppers are dimmed and non-interactive unless override is checked (`ui/screens/campaign_screen.gd:211`–`213`).

Footer: expanding spacer, wrapped player note, and 48 px “Deploy to Stage” button (`ui/screens/campaign_screen.gd:145`–`151`). The button is disabled for locked stages (`ui/screens/campaign_screen.gd:208`).

### 7.4 Campaign rules and persistence

- 12 stages are stored in `CampaignCatalog` (`data/catalogs/campaign_catalog.gd:10`–`23`).
- Default matchup is one player + stage allies versus stage enemies; enemy difficulty is 0/1/2; all stages allow custom overrides (`data/catalogs/campaign_catalog.gd:26`–`52`).
- Campaign save path: `user://campaign_save.json` (`autoloads/campaign_store.gd:3`).
- Saved data: completed stage indexes, unlocked persona IDs, best clear times (`autoloads/campaign_store.gd:39`–`49`).
- Starting unlocked persona is `balanced` (`autoloads/campaign_store.gd:6`).
- Stage completion unlocks the stage's reward persona and emits `GlobalEventBus.campaign_progress_changed` (`autoloads/campaign_store.gd:62`–`77`).
- Stage N is unlocked when stage N-1 is completed; stage 0 is always unlocked (`autoloads/campaign_store.gd:52`–`56`).
- The campaign UI shows completion, reward, and team counts but not best clear times, even though they are saved.

### 7.5 Campaign stage catalog

| # | Title | Default teams | Enemy lineup / personas | Difficulty | Reward text |
|---|---|---|---|---|---|
| 01 | First Blood | 1v1 | Riftblade / Duelist | Rookie | Unlocks Protective Support persona |
| 02 | Twin Blades | 2v2 | Nightshade, Ember Sage / Duelist, Hunter | Rookie | Unlocks Objective Hunter persona |
| 03 | Frozen Lane | 2v2 | Frostweaver, Hawkeye / Hunter, Splitter | Veteran | Unlocks Split-Pusher persona |
| 04 | River Skirmish | 3v3 | Ironhide, Riftblade, Ember Sage / Balanced, Duelist, Hunter | Veteran | Campaign reward cache |
| 05 | Jungle Pressure | 3v3 | Aegis, Nightshade, Stormshot / Support, Duelist, Splitter | Veteran | Unlocks Aggressive Duelist persona |
| 06 | Outnumbered | 3v4 | Ironhide, Frostweaver, Hawkeye, Nightshade / Balanced, Hunter, Splitter, Duelist | Veteran | Campaign reward cache |
| 07 | Siege Lines | 4v4 | Aegis, Dawnbreaker, Ember Sage, Stormshot / Support, Duelist, Hunter, Splitter | Master | Campaign reward cache |
| 08 | Broken Vanguard | 4v5 | Ironhide, Riftblade, Nightshade, Ember Sage, Hawkeye / Balanced, Duelist, Duelist, Hunter, Splitter | Master | Campaign reward cache |
| 09 | Twin Bosses | 4v5 | Aegis, Dawnbreaker, Frostweaver, Stormshot, Voidstep / Support, Duelist, Hunter, Splitter, Duelist | Master | Campaign reward cache |
| 10 | Championship Qualifier | 5v5 | Ironhide, Riftblade, Voidstep, Ember Sage, Hawkeye / Balanced, Duelist, Hunter, Hunter, Support | Master | Campaign reward cache |
| 11 | Arena Elite | 5v5 | Aegis, Dawnbreaker, Nightshade, Frostweaver, Stormshot / Support, Duelist, Duelist, Hunter, Splitter | Master | Campaign reward cache |
| 12 | Arena Conquest Final | 5v5 | Aegis, Dawnbreaker, Voidstep, Ember Sage, Hawkeye / Support, Duelist, Hunter, Hunter, Splitter | Master | Arena Conquest completed |

### 7.6 Campaign design opportunities

- Surface best times and best team compositions per stage.
- Add stage preview cards with enemy hero portraits and boss timer shifts.
- Make reward caches concrete (gold/emblem unlocks) or rename the placeholder copy.
- Add a campaign reset/confirmation UI; `CampaignStore.reset_progress()` exists but no UI button calls it (`autoloads/campaign_store.gd:80`–`85`).

---

## 8. Settings

**Sources:** `ui/screens/settings_overlay.gd:17`–`177`, `autoloads/game_settings.gd:3`–`87`

### 8.1 Modal construction

- Full-screen stop-filtering overlay with a black dim at 72% alpha (`ui/screens/settings_overlay.gd:18`–`23`).
- Centered panel with 620 px minimum width and 20 px padding (`ui/screens/settings_overlay.gd:24`–`29`).
- Header: 24 px “SETTINGS” and 36 px Close button (`ui/screens/settings_overlay.gd:32`–`38`).

### 8.2 Controls section

- Control Scheme dropdown: “Classic PC MOBA” / “WASD Action” (`ui/screens/settings_overlay.gd:40`–`53`).
- Edge-panning checkbox (`ui/screens/settings_overlay.gd:54`–`58`).
- Changes are applied immediately and saved to `user://settings.cfg` (`ui/screens/settings_overlay.gd:142`–`145`, `autoloads/game_settings.gd:46`–`56`, `71`–`75`).

### 8.3 Local AI backend section

- Enable checkbox: “Enable Ollama strategic brains (automatic deterministic fallback if offline)” (`ui/screens/settings_overlay.gd:61`–`66`).
- Endpoint URL field with default `http://localhost:11434` (`ui/screens/settings_overlay.gd:67`–`75`).
- Model field with default `qwen3:1.7b` (`ui/screens/settings_overlay.gd:77`–`85`).
- Poll interval min/max SpinBoxes: 1.5–8.0 s and 1.5–10.0 s, 0.1 s steps (`ui/screens/settings_overlay.gd:87`–`107`).
- Explanatory note: `/api/chat`, JSON schema format, `think=false`, streaming off, two pooled `HTTPRequest` workers, and 60 Hz tactical micro (`ui/screens/settings_overlay.gd:108`–`115`).
- URL/model/poll settings are validated and saved only by “Save AI Settings”; empty fields fall back to defaults and a non-http(s) URL shows an error (`ui/screens/settings_overlay.gd:153`–`165`).

### 8.4 Audio and footer

- Master Volume slider 0.0–1.0, step 0.05, 240×24 px (`ui/screens/settings_overlay.gd:118`–`130`). The value is persisted and emitted on change, but no audio bus listens to it yet (`autoloads/game_settings.gd:84`–`87`).
- Footer status label: “Changes save automatically to user://settings.cfg” (`ui/screens/settings_overlay.gd:132`–`134`).
- “Save AI Settings” success button (`ui/screens/settings_overlay.gd:136`–`138`).
- Esc closes Settings and marks input handled (`ui/screens/settings_overlay.gd:174`–`177`).

### 8.5 Persistence defaults

`GameSettings` defaults (`autoloads/game_settings.gd:5`–`12`):

- Classic MOBA control mode
- Edge pan on
- Ollama enabled
- Endpoint `http://localhost:11434`
- Model `qwen3:1.7b`
- Poll range 2.5–4.0 seconds
- Master volume 0.8

Saved values are clamped on load (`autoloads/game_settings.gd:19`–`30`). The AI settings note promises pooled workers and compact polling, matching `OllamaClient` (`ai/strategic/ollama_client.gd:6`–`7`, `18`–`33`).

### 8.6 Settings design opportunities

- Separate Gameplay, Audio, Video, Controls, and AI tabs; the single panel will become dense as more options arrive.
- Add resolution, window mode, VSync, quality presets, camera sensitivity, key rebinding, and color-blind settings.
- Show a live Ollama connection test/status and model availability check.
- Add an explanation of what `think=false` and `format` do for users unfamiliar with Ollama.

---

## 9. In-Match HUD

**Sources:** `ui/hud/hud_screen.gd:37`–`591`, `ui/hud/minimap_control.gd:1`–`158`, `ui/hud/ping_wheel.gd:1`–`80`, `ui/hud/callout_feed.gd:1`–`29`

### 9.1 HUD composition and update cadence

`HudScreen` is a full-rect, mouse-ignoring overlay (`ui/hud/hud_screen.gd:37`–`53`) connecting match signals for timer, score, callouts, pings, team gold, respawn, and team orders (`ui/hud/hud_screen.gd:56`–`65`), and hero signals for gold, level, inventory, recall state, health, and mana (`ui/hud/hud_screen.gd:68`–`79`).

It builds seven blocks: top scoreboard, minimap, objective/hero panel, callout feed, bottom status/skill/inventory strip, respawn banner, and chat bar (`ui/hud/hud_screen.gd:42`–`48`). Dynamic labels refresh at 10 Hz; skill cooldowns refresh every frame while the player is alive (`ui/hud/hud_screen.gd:300`–`309`).

### 9.2 Top-center scoreboard

- Anchored center-top, fixed 600 px wide, 12–66 px from the top (`ui/hud/hud_screen.gd:82`–`89`).
- Left block: blue-tinted panel with “AZURE”, the 22 px score `0 — 0`, and “CRIMSON” (`ui/hud/hud_screen.gd:90`–`100`).
- Center timer: 96 px panel, 20 px gold `MM:SS` (`ui/hud/hud_screen.gd:101`–`106`).
- Right block: 126 px panel showing “GOLD” and the player's current gold in 18 px gold text (`ui/hud/hud_screen.gd:107`–`115`).

The scoreboard displays team kill score and match timer; there is no dedicated Tab scoreboard UI found even though the `scoreboard` action is registered (`autoloads/input_actions.gd:15`, `ui/hud/hud_screen.gd:584`–`591`).

### 9.3 Minimap

The minimap sits in the top-left corner in a 214×214 px anchor with a 198×186 px draw surface (`ui/hud/hud_screen.gd:118`–`134`, `ui/hud/minimap_control.gd:58`–`68`):

- Dark navy map background with a 1.5 px UI border.
- Lane paths drawn as 2 px blue-gray polylines (`ui/hud/minimap_control.gd:71`–`78`).
- Active structures: team-colored squares; cores are 10×10 px, turrets 6×6 px (`ui/hud/minimap_control.gd:81`–`95`).
- Jungle camp snapshots: green 2.4 px dots; boss snapshots: gold 4.6 px dots (`ui/hud/minimap_control.gd:98`–`111`).
- Hero snapshots: team-colored markers for living heroes (`ui/hud/minimap_control.gd:114`–`126`).
- Pings: stored for 3.2 s, capped at 12, with fading/expiry each process tick (`ui/hud/minimap_control.gd:19`–`40`, `ui/hud/minimap_control.gd:128`–`142`).
- Clicking the minimap sends an attack ping at the converted world coordinate and calls camera `focus_on_world()` (`ui/hud/minimap_control.gd:43`–`55`, `149`–`158`).

The world-to-minimap projection assumes `MAP_HALF = 56.0`, matching the playable half-extent (`ui/hud/minimap_control.gd:4`, `gameplay/arena/arena_layout.gd:4`–`5`).

### 9.4 Hero/objective stack

Below the minimap is a 214 px wide panel at top-left (`ui/hud/hud_screen.gd:137`–`154`):

- Hero name and role, 14 px.
- Level and hero name at 12 px gold (`ui/hud/hud_screen.gd:149`–`150`).
- Objective timer label at 12 px muted, wrapping across lines (`ui/hud/hud_screen.gd:151`–`153`).
- Every 0.1 s, the label resolves mid-boss and late-boss state: `ALIVE`, countdown `M:SS`, `DEFEATED`, or “All major objectives resolved” (`ui/hud/hud_screen.gd:327`–`345`).
- Team-gold differential is currently exposed only as a tooltip on the objective label (`ui/hud/hud_screen.gd:448`–`451`).

### 9.5 Callout feed

The top-right callout feed is a right-aligned 360 px minimum-width VBox (`ui/hud/hud_screen.gd:157`–`166`, `ui/hud/callout_feed.gd:7`–`10`):

- Each row is a dark rounded `PanelContainer` with 12 px wrapped text.
- Format: `speaker: message`.
- Maximum 6 rows; oldest is removed beyond 6 (`ui/hud/callout_feed.gd:4`, `22`–`25`).
- Each row auto-expires after 7 seconds (`ui/hud/callout_feed.gd:13`–`29`).
- Used for AI chat callouts, team commands, quick-buy confirmations, and order echoes (`ui/hud/hud_screen.gd:434`–`436`, `499`–`518`).

### 9.6 Bottom-center player strip

The whole bottom strip is fixed 940 px wide, bottom-anchored with a 146 px height (`ui/hud/hud_screen.gd:169`–`176`). It contains three panels:

**Status panel** (`ui/hud/hud_screen.gd:178`–`198`):

- Minimum width 262 px.
- HP row: green “HP” label, 16 px progress bar, numeric `current / max` label right-aligned.
- MP row: blue “MP” label, 11 px progress bar, numeric `current / max` label.

**Skill panel** (`ui/hud/hud_screen.gd:200`–`230`):

- Four 66×58 px skill buttons in a row, 11 px clipped text.
- Each button shows the key and skill name, or a countdown such as `3.2s` when cooling down (`ui/hud/hud_screen.gd:353`–`376`, `379`–`393`).
- Tooltip includes skill name, cooldown, mana cost, and wrapped description (`ui/hud/hud_screen.gd:388`–`393`).
- Keys adapt to the active control mode: Q/W/E/R in Classic, 1/2/3/4 in WASD (`ui/hud/hud_screen.gd:396`–`408`).
- Utility row: Battle Spell button (D in Classic, Q in WASD), Recall button (F in Classic, E in WASD), and Quick-Buy Z (`ui/hud/hud_screen.gd:213`–`229`, `411`–`417`).
- Clicking any skill or spell casts at the cursor; Recall calls the hero recall; Quick-Buy asks the match controller for the next recommended item (`ui/hud/hud_screen.gd:419`–`437`).

**Inventory panel** (`ui/hud/hud_screen.gd:232`–`260`):

- Header “ITEMS” and a 28 px “Shop B” button.
- 3 columns × 2 rows of 74×40 px item slots, 10 px clipped text.
- Empty slots show `—` and a tooltip directing the player to press B; filled slots show the item name and a tooltip with bonus summary (`ui/hud/hud_screen.gd:477`–`492`).
- Clicking an item slot or the Shop button emits `shop_requested` (`ui/hud/hud_screen.gd:243`–`246`, `252`–`259`).

### 9.7 Respawn banner

Centered 360×90 px dark red panel, normally hidden (`ui/hud/hud_screen.gd:263`–`275`):

- Appears when the player's respawn timer is greater than 0.05 s.
- Text: `You were defeated` and `Respawning in X.Xs` (`ui/hud/hud_screen.gd:526`–`531`).

### 9.8 Chat bar

Bottom-left 420×46 px panel (`ui/hud/hud_screen.gd:278`–`297`):

- Single-line `LineEdit` with placeholder `Team command: group / retreat / defend / boss / attack top`.
- 66×30 px Send button.
- On submit, `ChatCommandParser.parse()` converts recognized commands into an immediate team order; the raw text is also forwarded to AI strategic context (`ui/hud/hud_screen.gd:566`–`575`).
- Recognized order echoes appear in the callout feed through `_on_team_order_issued()` (`ui/hud/hud_screen.gd:499`–`513`).

### 9.9 HUD key bindings

`HudScreen._unhandled_input()` handles Esc as pause and B as shop (`ui/hud/hud_screen.gd:584`–`591`). The remaining common actions are registered globally in `InputActions` (`autoloads/input_actions.gd:6`–`16`) and handled by the player controller or camera rig.

### 9.10 HUD design opportunities

- Add floating world-space health bars and player indicators; the current HUD only shows the player's own numbers.
- Add a real Tab scoreboard, team composition panel, and objective status icons.
- Replace text-only skill/item buttons with icon + keycap + cooldown sweep.
- Add a ping legend, map zoom, camp timers on the minimap, and a ping marker in the world.
- Surface team gold difference visually, not only in a tooltip.
- Add off-screen objective/ally indicators and a camera-lock indicator.
- Add an explicit “press Enter to chat” state to avoid capturing gameplay keys accidentally.

---

## 10. Ping Wheel & Team Commands

**Source:** `ui/hud/ping_wheel.gd:1`–`80`

### 10.1 Presentation

- Full-screen overlay with 38% black dim (`ui/hud/ping_wheel.gd:18`–`25`).
- Centered panel 430 px minimum width, 18 px padding (`ui/hud/ping_wheel.gd:26`–`31`).
- Title “QUICK PING WHEEL” at 20 px and a 13 px muted subtitle explaining that co-op counterparts receive the order immediately at high priority (`ui/hud/ping_wheel.gd:34`–`35`).
- 2×2 grid of 58 px buttons (`ui/hud/ping_wheel.gd:36`–`46`):
  - ATTACK — danger red
  - GROUP — UI accent blue
  - RETREAT — gold
  - BOSS — success green
- Cancel button labeled “Cancel (C / Esc)” (`ui/hud/ping_wheel.gd:47`–`49`).

### 10.2 Behavior

- Opened from the player controller at the cursor's projected world position; the wheel stores that position (`ui/hud/ping_wheel.gd:53`–`55`, `ui/hud/hud_screen.gd:534`–`547`).
- Clicking a quadrant emits `ping_chosen(type, world_position)` (`ui/hud/ping_wheel.gd:58`–`60`).
- Clicking outside the panel dismisses the wheel (`ui/hud/ping_wheel.gd:63`–`65`).
- C or Esc dismisses it (`ui/hud/ping_wheel.gd:77`–`80`).
- Dismissal is idempotent, hides the overlay, emits `dismissed`, and frees the node (`ui/hud/ping_wheel.gd:68`–`74`).
- Opening the wheel blocks player controller input until it dismisses (`ui/hud/hud_screen.gd:546`–`553`).
- Choosing a ping calls both `issue_team_order()` and `issue_ping()` so AI agents and the minimap both receive it (`ui/hud/hud_screen.gd:556`–`558`).

The wheel is a centered modal rather than a radial ring around the cursor; a true radial wheel would reduce mouse travel and feel closer to a MOBA quick-ping wheel.

---

## 11. Item Shop

**Source:** `ui/menus/shop_panel.gd:23`–`257`

### 11.1 Layout

- Full-screen stop-filtering overlay with a 62% black dim and 48/44 px outer margins (`ui/menus/shop_panel.gd:23`–`33`).
- Large panel with 18 px padding and a strong `BORDER` outline (`ui/menus/shop_panel.gd:42`–`47`).
- Header: 26 px “ITEM SHOP”, expanding spacer, 20 px gold total, 38 px “Close (B / Esc)” button (`ui/menus/shop_panel.gd:48`–`56`).
- Category row: equal-width buttons for Physical, Magic, Defense, Movement, Jungle / Roam, each using `ItemCategories.accent_color()` (`ui/menus/shop_panel.gd:58`–`65`, `data/types/item_categories.gd:26`–`38`).
- Three-column content: scrollable catalog, detail panel minimum 310 px, inventory panel minimum 250 px (`ui/menus/shop_panel.gd:67`–`81`, `84`–`88`, `112`–`116`).

### 11.2 Catalog list

- Each item is a 54 px left-aligned button with 12 px text (`ui/menus/shop_panel.gd:147`–`162`).
- Line one: item name.
- Line two: bonus summary and effective craft cost (`ui/menus/shop_panel.gd:151`–`155`).
- Button accent uses the item accent color.
- Selected item is full opacity; other items are 92% modulated (`ui/menus/shop_panel.gd:159`–`162`).
- Changing category selects the first item in that category (`ui/menus/shop_panel.gd:208`–`214`).

### 11.3 Detail panel

Shows selected item name, gold price, description, bonus summary in success color, build components and owned-component discount status (`ui/menus/shop_panel.gd:84`–`109`, `165`–`188`):

- `Tier N • No components required` when no build path exists.
- `Builds from: ...` plus either “Components owned — upgrade discount applied.” or “Components not owned — buying standalone price.”
- Button label switches between `Buy — N gold` and `Upgrade — N gold` depending on whether a component discount applies (`ui/menus/shop_panel.gd:187`).
- Buy button disables when `InventoryModel.can_buy()` rejects the purchase (`ui/menus/shop_panel.gd:188`).

### 11.4 Inventory and selling

- Heading “YOUR 6 SLOTS” and the 70% sell-price hint (`ui/menus/shop_panel.gd:118`–`119`).
- Six full-width 42 px slot buttons (`ui/menus/shop_panel.gd:120`–`125`).
- Empty slots show slot number + “Empty” and are disabled.
- Filled slots show slot number, item name, and sell value `(+N)` (`ui/menus/shop_panel.gd:191`–`205`).
- Clicking a filled slot sells it and emits `sell_requested` (`ui/menus/shop_panel.gd:235`–`238`).

### 11.5 Shop rules implemented elsewhere

- Six slots, duplicate-item rejection, full-inventory upgrade using owned components, component discount, and 70% sell value (`gameplay/inventory/inventory_model.gd:8`–`119`).
- Shop pauses the match and blocks player input while open (`main.gd:175`–`197`).

### 11.6 Shop design opportunities

- Replace text item names with icon, stat bars, and item recipe tree visualization.
- Add a recommended-items tab based on hero and enemy composition.
- Add an undo/confirm sell step or hold-to-sell to prevent accidental sales.
- Add item search, “affordable” filtering, and a persistent quick-buy target queue.
- Show why a purchase is blocked (gold, duplicate, full inventory).

---

## 12. Pause Menu

**Source:** `ui/menus/match_menu_overlay.gd:9`–`44`

### 12.1 Layout

- Full-screen stop-filtering overlay with 70% black dim (`ui/menus/match_menu_overlay.gd:9`–`15`).
- Centered 440 px minimum-width panel with 22 px padding and strong border (`ui/menus/match_menu_overlay.gd:16`–`21`).
- 28 px centered “PAUSED” title and 13 px subtitle “Tactical simulation is paused while this menu is open.” (`ui/menus/match_menu_overlay.gd:24`–`25`).

### 12.2 Actions

- 46 px success “Resume Match” button (`ui/menus/match_menu_overlay.gd:26`–`28`).
- 44 px accent “Settings” button (`ui/menus/match_menu_overlay.gd:29`–`31`).
- 44 px danger “Forfeit & Return to Menu” button (`ui/menus/match_menu_overlay.gd:32`–`34`).
- Esc resumes the match and marks input handled (`ui/menus/match_menu_overlay.gd:41`–`44`).

### 12.3 Design opportunities

- Add a confirmation step for forfeit, since it ends the match immediately.
- Add scoreboard, objectives, and current team orders while paused.
- Add audio sliders and graphics quick settings without leaving the pause flow.

---

## 13. Match Result Overlay

**Source:** `ui/menus/match_result_overlay.gd:11`–`83`

### 13.1 Presentation

- Full-screen stop-filtering overlay with 74% black dim (`ui/menus/match_result_overlay.gd:13`–`21`).
- Centered 560 px minimum-width panel with 24 px padding; border and headline are success green for victory or danger red for defeat (`ui/menus/match_result_overlay.gd:22`–`27`).
- 38 px “VICTORY” or “DEFEAT” headline (`ui/menus/match_result_overlay.gd:30`).
- Winner display name and match time (`ui/menus/match_result_overlay.gd:31`–`43`).

### 13.2 Stat blocks and actions

- Three equal-width stat blocks (`ui/menus/match_result_overlay.gd:45`–`53`, `76`–`83`):
  - Kills: blue — red team kills
  - Team Gold: blue — red total gold
  - Your K / D / A: player kills, deaths, assists
- Campaign victory shows “Campaign reward: <stage reward text>” (`ui/menus/match_result_overlay.gd:54`–`58`).
- Campaign victory adds a 46 px gold “Next Stage” button (`ui/menus/match_result_overlay.gd:60`–`64`).
- Always available: “Rematch” accent button and “Campaign / Main Menu” muted button (`ui/menus/match_result_overlay.gd:65`–`72`).

### 13.3 Design opportunities

- Add a full team scoreboard, damage graphs, objective damage, tower damage, and MVP presentation.
- Show campaign best-time delta and newly unlocked personas.
- Add a clean rematch/return transition and suppress the main menu click during the transition.

---

## 14. Controls, Camera & Input Presentation

**Sources:** `autoloads/input_actions.gd:1`–`101`, `gameplay/input/player_controller.gd:1`–`227`, `gameplay/camera/camera_rig.gd:1`–`167`

### 14.1 Dual PC schemes

Runtime input registration keeps all bindings in `InputActions` (`autoloads/input_actions.gd:3`–`44`). F1 toggles control mode at any time from `GameSettings.toggle_control_mode()` (`autoloads/game_settings.gd:54`–`56`).

| Action | Classic PC MOBA | WASD Action |
|---|---|---|
| Move | Right-click ground | W / A / S / D |
| Basic attack | Left-click enemy | Left-click enemy and hold |
| Skills | Q / W / E / R | 1 / 2 / 3 / 4 |
| Battle spell | D | Q |
| Recall | F | E |
| Shop | B | B |
| Quick-buy | Z | Z |
| Group / Retreat / Attack ping | G / V / X | G / V / X |
| Ping wheel | C | C |
| Attack-target order | Alt + Click enemy | Alt + Click enemy |
| Recenter camera | Space | Space |
| Camera pan | Edge pan or middle-mouse drag | Same |
| Camera zoom | Mouse wheel | Mouse wheel |
| Scoreboard action | Tab | Tab |
| Control-mode toggle | F1 | F1 |
| Pause / cancel | Esc | Esc |

### 14.2 Controller behavior

`PlayerController` (`gameplay/input/player_controller.gd:1`–`227`):

- Classic mode uses right-click move/attack and left-click basic attack; left-click on an enemy issues an attack command (`gameplay/input/player_controller.gd:142`–`170`).
- WASD mode uses camera-relative directional movement from `Input.get_vector()`; basic attack can be held with a 0.2 s retry (`gameplay/input/player_controller.gd:118`–`140`).
- Skill aim is always the cursor's ground projection (`gameplay/input/player_controller.gd:201`–`208`).
- Team-order hotkeys issue the order and a matching ping (`gameplay/input/player_controller.gd:187`–`198`).
- Alt+Click prioritizes the enemy under the cursor, otherwise pings the ground position (`gameplay/input/player_controller.gd:173`–`185`).
- Player controller can be disabled or input-blocked by modal UI (`gameplay/input/player_controller.gd:1`–`20`, `ui/hud/hud_screen.gd:546`–`553`).

### 14.3 Camera rig

`CameraRig` (`gameplay/camera/camera_rig.gd`):

- Pitch −55°, FOV 50°, near 0.5, far 240 (`gameplay/camera/camera_rig.gd:4`–`9`, `20`–`27`).
- Follows the player with a 10×delta lerp and clamps to the playable arena (`gameplay/camera/camera_rig.gd:55`–`61`).
- Default zoom distance 27, range 16–40, wheel step 2.5 (`gameplay/camera/camera_rig.gd:5`–`6`, `15`, `108`–`115`).
- Edge pan activates within a 10 px viewport margin, at speed 28 scaled by zoom (`gameplay/camera/camera_rig.gd:7`–`8`, `64`–`86`).
- Middle-mouse drag pans with 0.055 speed scaled by zoom (`gameplay/camera/camera_rig.gd:9`, `94`–`107`).
- Space recenters on the player (`gameplay/camera/camera_rig.gd:41`–`47`, `89`–`93`).
- `screen_to_ground()` raycasts the camera ray onto the y=0 plane and clamps to the playable rectangle (`gameplay/camera/camera_rig.gd:118`–`129`).

### 14.4 Design opportunities

- Add input rebinding UI and gamepad support.
- Add aim indicators, ground range circles, cast previews, and skillshot direction feedback.
- Add camera look-ahead toward the cursor and a short recenter tween.
- Add an on-screen control hint strip during the first match.

---

## 15. Character Design — Hero Roster

**Sources:** `data/catalogs/hero_catalog.gd:66`–`349`, `data/definitions/hero_definition.gd:1`–`43`, `gameplay/visuals/unit_visual_factory.gd:5`–`36`

### 15.1 Shared hero rules

- Ten heroes across Tank, Fighter, Assassin, Mage, and Marksman (`data/types/hero_roles.gd:4`–`8`).
- Each hero has one passive, three active skills, and one ultimate (active 3 / R) (`data/catalogs/hero_catalog.gd:192`–`349`, `data/types/ability_types.gd:4`–`13`).
- Level cap is 15; experience is earned from minions, jungle, kills, assists, and structures (`gameplay/progression/progression_model.gd:7`, `gameplay/match/economy_manager.gd:128`–`252`).
- Starting gold is 500; six inventory slots (`gameplay/units/hero_unit.gd:12`, `gameplay/inventory/inventory_model.gd:8`).
- Base stats scale per level; passive, emblem, inventory, and active buffs are applied in one centralized recalculation path (`gameplay/units/hero_unit.gd:233`–`255`).
- Ability damage formula: `(definition.damage + scaling_stat * scaling_ratio) * (1 + 0.06 * (level - 1))`; physical uses AD, magic uses AP (`gameplay/abilities/ability_executor.gd:16`–`146`).
- Cooldown reduction is capped at 40%; execute abilities gain up to 45% bonus missing-health damage (`gameplay/units/unit_stats.gd:84`, `gameplay/abilities/ability_executor.gd:95`–`110`).
- Role lanes: Tank/Fighter top (EXP), Assassin/Mage mid, Marksman bottom (Gold) as defaults (`data/types/hero_roles.gd:26`–`33`).

### 15.2 Current hero visual representation

All ten heroes currently use procedural placeholder geometry:

- Capsule body radius 0.42, height 1.8, centered at y=0.95; sphere head radius 0.28 at y=1.95 (`gameplay/visuals/unit_visual_factory.gd:16`–`21`).
- Body and head use the hero accent color (`gameplay/visuals/unit_visual_factory.gd:14`–`20`).
- Team torus ring at y=0.08; player-only gold torus ring at y=0.1 (`gameplay/visuals/unit_visual_factory.gd:22`–`27`, `gameplay/visuals/visual_library.gd:94`–`99`).
- Billboard `Label3D` with hero name at y=2.65, font 28, outline 7, pixel size 0.005 (`gameplay/visuals/unit_visual_factory.gd:28`–`36`).
- `HeroDefinition.model_scene_path` is the glTF replacement hook; it is empty for all current heroes (`data/definitions/hero_definition.gd:37`–`39`, `gameplay/visuals/unit_visual_factory.gd:7`–`13`).
- No skeleton, animation state machine, hit reactions, attack windup, cast pose, idle, death, or locomotion animation exists.

### 15.3 Ironhide — Tank

**Identity:** A living rampart; difficulty 1; preferred top lane; accent `(0.38, 0.68, 0.95)` (`data/catalogs/hero_catalog.gd:192`–`206`).

**Lore:** “A living rampart who anchors the front line and punishes overextension.”

**Base stats:** HP 1280 (+135/lvl), mana 320 (+35), HP regen 10, mana regen 4.5, AD 62 (+5.5), armor 46 (+4), MR 34 (+3), move speed 5.25, range 2.2, attack interval 1.05 (`data/catalogs/hero_catalog.gd:203`–`205`).

| Slot | Ability | Effect and numbers |
|---|---|---|
| Passive | Bulwark | +140 HP, +12 armor. |
| Q | Shield Slam | Area burst, 90 + 0.7 AD physical, 6 range, 3 radius, 7 s cooldown, 50 mana. |
| W | Fortify | Heal/shield, 60 heal + 150 shield, 4 s, 12 s cooldown, 60 mana. |
| R (Ult) | Earthbreaker | Area burst, 260 + 1.0 AD physical, 7 range, 5 radius, 50 s cooldown, 100 mana. |

**Recommended items:** Bastion Plate, Guard Boots, Warden's Aegis (`data/catalogs/hero_catalog.gd:202`).

### 15.4 Aegis Colossus — Tank

**Identity:** An ancient shield engine for space control and area denial; difficulty 2; top lane; accent `(0.72, 0.85, 0.98)` (`data/catalogs/hero_catalog.gd:208`–`222`).

**Base stats:** HP 1350 (+145), mana 300 (+30), HP regen 11, mana regen 4, AD 58 (+5), armor 50 (+4.5), MR 36 (+3), move speed 5.15, range 2.2, interval 1.1.

| Slot | Ability | Effect and numbers |
|---|---|---|
| Passive | Colossus Frame | +160 HP, +10 MR. |
| Q | Aegis Line | Line shot, 85 + 0.6 AD physical, 7.5 range, 1.3 radius, 8 s cooldown, 55 mana. |
| W | Guardian's Oath | Heal/shield for self and nearest wounded ally, 80 heal + 190 shield, 4 s, 14 s cooldown, 70 mana. |
| R (Ult) | Cataclysm Gate | Area burst, 240 + 0.9 AP magic, 7 range, 5.5 radius, 55 s cooldown, 110 mana. |

**Recommended items:** Bastion Plate, Warden's Aegis, Guard Boots (`data/catalogs/hero_catalog.gd:218`).

### 15.5 Riftblade — Fighter

**Identity:** A duelist who converts short trades into lethal dives; difficulty 1; top lane; accent `(1.0, 0.46, 0.36)` (`data/catalogs/hero_catalog.gd:224`–`238`).

**Base stats:** HP 1080 (+115), mana 330 (+35), HP regen 8, mana regen 5, AD 72 (+7), armor 32 (+3.2), MR 30 (+2.8), move speed 5.65, range 2.0, interval 0.9.

| Slot | Ability | Effect and numbers |
|---|---|---|
| Passive | Blood Tempo | +8 AD, +5% lifesteal; basic attacks trigger lifesteal. |
| Q | Rift Step | Dash and cleave, 95 + 0.75 AD physical, 6 range, 1.6 radius, 7 s cooldown, 45 mana. |
| W | Whirl Cleave | Area burst, 120 + 0.8 AD physical, 4.5 range, 3.2 radius, 9 s cooldown, 55 mana. |
| R (Ult) | Sunder | Execute, 250 + 1.1 AD physical, 6.5 range, 1.8 radius, 48 s cooldown, 100 mana. |

**Recommended items:** Titan Cleaver, Berserker Edge, Swift Boots (`data/catalogs/hero_catalog.gd:234`).

### 15.6 Dawnbreaker — Fighter

**Identity:** A disciplined frontline fighter who creates engage windows; difficulty 2; top lane; accent `(1.0, 0.8, 0.35)` (`data/catalogs/hero_catalog.gd:240`–`254`).

**Base stats:** HP 1140 (+120), mana 340 (+38), HP regen 8.5, mana regen 5.5, AD 68 (+6.5), AP 10 (+1), armor 35 (+3.4), MR 32 (+3), move speed 5.6, range 2.1, interval 0.92.

| Slot | Ability | Effect and numbers |
|---|---|---|
| Passive | Dawn Guard | +110 HP, +8 armor. |
| Q | Solar Lash | Line shot, 90 + 0.7 AD physical, 7 range, 1.2 radius, 6.5 s cooldown, 45 mana. |
| W | Radiant Surge | Self buff for 4 s: +25 AD, +0.8 move speed; 12 s cooldown, 50 mana. |
| R (Ult) | Daybreak | Area burst, 235 + 1.0 AD physical, 6 range, 4.5 radius, 50 s cooldown, 100 mana. |

**Recommended items:** Titan Cleaver, Berserker Edge, Bastion Plate (`data/catalogs/hero_catalog.gd:250`).

### 15.7 Nightshade — Assassin

**Identity:** A high-mobility assassin built to punish isolated targets; difficulty 2; mid lane; accent `(0.66, 0.38, 1.0)` (`data/catalogs/hero_catalog.gd:256`–`270`).

**Base stats:** HP 930 (+98), mana 300 (+30), HP regen 6.5, mana regen 4.5, AD 78 (+8), armor 24 (+2.6), MR 26 (+2.4), move speed 6.0, range 1.9, interval 0.82.

| Slot | Ability | Effect and numbers |
|---|---|---|
| Passive | Predator | +10% crit chance, +6 AD. |
| Q | Umbral Lunge | Dash, 105 + 0.85 AD physical, 6.5 range, 1.5 radius, 6 s cooldown, 40 mana. |
| W | Venom Knife | Projectile, 115 + 0.75 AD physical, 8 range, 0.9 radius, projectile speed 22, 5.5 s cooldown, 45 mana. |
| R (Ult) | Death Mark | Execute, 300 + 1.2 AD physical, 5.5 range, 1.6 radius, 45 s cooldown, 90 mana. |

**Recommended items:** Hunter's Fang, Titan Cleaver, Swift Boots (`data/catalogs/hero_catalog.gd:266`).

### 15.8 Voidstep — Assassin

**Identity:** A slippery hybrid assassin who bends space to finish fleeing targets; difficulty 3; mid lane; accent `(0.35, 0.92, 0.95)` (`data/catalogs/hero_catalog.gd:272`–`286`).

**Base stats:** HP 900 (+95), mana 330 (+35), HP regen 6, mana regen 5.5, AD 72 (+7.5), AP 20 (+2), armor 22 (+2.5), MR 28 (+2.6), move speed 6.1, range 1.9, interval 0.84.

| Slot | Ability | Effect and numbers |
|---|---|---|
| Passive | Phase Shift | +0.6 move speed, +8% CDR; on-hit speed trigger. |
| Q | Phase Cut | Dash, 90 + 0.8 AD physical, 7 range, 2.2 radius, 5.5 s cooldown, 40 mana. |
| W | Entropy Pulse | Area burst, 110 + 0.7 AP magic, 5 range, 2.8 radius, 8 s cooldown, 50 mana. |
| R (Ult) | Collapse | Long-range projectile, 285 + 1.0 AP magic, 11 range, 1.1 radius, speed 24, 46 s cooldown, 100 mana. |

**Recommended items:** Void Staff, Hunter's Fang, Swift Boots (`data/catalogs/hero_catalog.gd:282`).

### 15.9 Ember Sage — Mage

**Identity:** A burst mage whose area control decides river fights; difficulty 2; mid lane; ranged; accent `(1.0, 0.48, 0.2)` (`data/catalogs/hero_catalog.gd:288`–`302`).

**Base stats:** HP 850 (+88), mana 480 (+55), HP regen 5.5, mana regen 7.5, AD 50 (+4), AP 35 (+8), armor 20 (+2.2), MR 28 (+2.8), move speed 5.4, range 6.2, interval 1.05, projectile speed 18.

| Slot | Ability | Effect and numbers |
|---|---|---|
| Passive | Ignite | +15 AP. |
| Q | Cinder Bolt | Projectile, 105 + 0.7 AP magic, 9 range, 1.2 radius, speed 18, 5 s cooldown, 45 mana. |
| W | Flame Nova | Area burst, 135 + 0.65 AP magic, 8 range, 3.2 radius, 9 s cooldown, 65 mana. |
| R (Ult) | Inferno Crown | Area burst, 310 + 0.95 AP magic, 10 range, 5.2 radius, 55 s cooldown, 120 mana. |

**Recommended items:** Void Staff, Arcane Codex, Arcane Boots (`data/catalogs/hero_catalog.gd:298`).

### 15.10 Frostweaver — Mage

**Identity:** A control mage who turns long sightlines into kill zones; difficulty 2; mid lane; ranged; accent `(0.52, 0.86, 1.0)` (`data/catalogs/hero_catalog.gd:304`–`318`).

**Base stats:** HP 880 (+90), mana 460 (+52), HP regen 5.8, mana regen 7.0, AD 52 (+4.2), AP 30 (+7.5), armor 21 (+2.3), MR 30 (+3.0), move speed 5.35, range 6.0, interval 1.0, projectile speed 18.

| Slot | Ability | Effect and numbers |
|---|---|---|
| Passive | Frost Affinity | +12 AP, +8% CDR, 6% spell vamp. |
| Q | Shard Lance | Projectile, 95 + 0.65 AP magic, 8.5 range, 1.3 radius, speed 16, 5.5 s cooldown, 45 mana. |
| W | Glacier Line | Line shot, 125 + 0.6 AP magic, 9 range, 1.5 radius, 10 s cooldown, 60 mana. |
| R (Ult) | Absolute Zero | Area burst, 285 + 0.9 AP magic, 9.5 range, 4.6 radius, 52 s cooldown, 115 mana. |

**Recommended items:** Void Staff, Sage's Crown, Arcane Boots (`data/catalogs/hero_catalog.gd:314`).

### 15.11 Hawkeye — Marksman

**Identity:** A patient marksman who rewards positioning and precise focus; difficulty 2; bottom lane; ranged; accent `(0.55, 0.95, 0.55)` (`data/catalogs/hero_catalog.gd:320`–`334`).

**Base stats:** HP 840 (+86), mana 300 (+30), HP regen 5, mana regen 4.5, AD 70 (+7.5), armor 22 (+2.4), MR 24 (+2.2), move speed 5.55, range 6.8, interval 0.78, projectile speed 24.

| Slot | Ability | Effect and numbers |
|---|---|---|
| Passive | Steady Aim | +10% crit chance, +6 AD. |
| Q | Piercing Shot | Projectile, 90 + 0.85 AD physical, 9.5 range, 1.0 radius, speed 26, 4.5 s cooldown, 35 mana. |
| W | Longbow Volley | Line shot, 105 + 0.8 AD physical, 10 range, 1.0 radius, 8 s cooldown, 45 mana. |
| R (Ult) | Horizon Breaker | Ultra-long projectile, 265 + 1.1 AD physical, 14 range, 1.1 radius, speed 30, 46 s cooldown, 90 mana. |

**Recommended items:** Titan Cleaver, Berserker Edge, Swift Boots (`data/catalogs/hero_catalog.gd:330`).

### 15.12 Stormshot — Marksman

**Identity:** A mobile marksman who keeps firing while repositioning around objectives; difficulty 1; bottom lane; ranged; accent `(1.0, 0.88, 0.32)` (`data/catalogs/hero_catalog.gd:336`–`349`).

**Base stats:** HP 860 (+88), mana 320 (+32), HP regen 5.2, mana regen 4.8, AD 68 (+7.2), AP 10 (+1.5), armor 23 (+2.5), MR 25 (+2.4), move speed 5.7, range 6.4, interval 0.8, projectile speed 22.

| Slot | Ability | Effect and numbers |
|---|---|---|
| Passive | Charged Bolts | +8 AD, +0.25 move speed. |
| Q | Arc Bolt | Projectile, 85 + 0.75 AD physical, 8.8 range, 1.0 radius, speed 24, 4.5 s cooldown, 35 mana. |
| W | Voltaic Line | Line shot, 110 + 0.75 AD physical, 8 range, 1.2 radius, 8.5 s cooldown, 45 mana. |
| R (Ult) | Tempest Barrage | Area burst, 250 + 1.05 AD physical, 12 range, 3.8 radius, 50 s cooldown, 95 mana. |

**Recommended items:** Titan Cleaver, Berserker Edge, Wayfarer Boots (`data/catalogs/hero_catalog.gd:345`).

### 15.13 Hero design opportunities

- Approve one visual archetype per hero: silhouette, primary/secondary colors, material language, weapon/prop, animation set, and VFX color ramp.
- Make the passive visible with a persistent buff indicator or subtle body effect.
- Add cast bars/telegraphs for long cooldowns and ultimates.
- Differentiate tanks by silhouette (Ironhide = broad stone/iron rampart; Aegis = floating shield engine), mages by spell geometry, and marksmen by weapon posture.
- Add hero-specific voice/UI callout lines only after an audio system exists.

---

## 16. Progression, Economy, Items & Loadout Systems

### 16.1 In-match economy

**Source:** `gameplay/match/economy_manager.gd:1`–`319`

- Starts every hero at 500 gold (`gameplay/units/hero_unit.gd:12`).
- Rewards gold/EXP for last-hit minions, jungle camps, hero kills, assists, and structure takedowns (`gameplay/match/economy_manager.gd:128`–`252`).
- Nearby allies share 35% of minion EXP within a 10 m radius (`gameplay/match/economy_manager.gd:11`–`12`, `189`–`194`).
- Assist window is 10 seconds; assist gold is 65 and assist EXP is 55 (`gameplay/match/economy_manager.gd:10`, `13`–`14`, `165`–`173`).
- Comeback multiplier increases rewards for the team behind in total gold (`gameplay/match/economy_manager.gd:311`–`317`).
- Level cap 15; experience curve is `180 + 110 * (level - 1) + 18 * (level - 1)^2` (`gameplay/progression/progression_model.gd:7`, `13`–`17`).
- Respawn time is `8.0 + level * 1.15` seconds (`gameplay/units/hero_unit.gd:210`–`211`).
- Recall is a 3-second channel that restores 65% HP and full mana at the team spawn (`gameplay/units/hero_unit.gd:158`–`173`, `282`–`289`).

### 16.2 Item shop catalog — 26 items

**Source:** `data/catalogs/item_catalog.gd:79`–`112`

| Category | Item | Tier | Cost | Bonuses | Builds from |
|---|---|---:|---:|---|---|
| Physical | Iron Sword | 1 | 300 | +12 AD | — |
| Physical | Swift Dagger | 1 | 420 | +8 AD, +12% AS, +0.2 speed | — |
| Physical | Steel Blade | 2 | 850 | +28 AD | Iron Sword |
| Physical | Berserker Edge | 2 | 1100 | +32 AD, +15% AS | Swift Dagger + Iron Sword |
| Physical | Titan Cleaver | 3 | 2100 | +60 AD, +200 HP, +15% AS | Steel Blade |
| Magic | Apprentice Tome | 1 | 300 | +20 AP | — |
| Magic | Mana Crystal | 1 | 380 | +180 mana, +1.5 regen | — |
| Magic | Arcane Codex | 2 | 900 | +55 AP, +10% CDR | Apprentice Tome |
| Magic | Sage's Crown | 2 | 1350 | +65 AP, +250 mana, +2 regen | Mana Crystal + Apprentice Tome |
| Magic | Void Staff | 3 | 2200 | +110 AP, +20% CDR | Arcane Codex |
| Defense | Cloth Armor | 1 | 280 | +18 armor | — |
| Defense | Null Mantle | 1 | 300 | +18 MR | — |
| Defense | Chain Vest | 2 | 850 | +40 armor, +80 HP | Cloth Armor |
| Defense | Aegis Cloak | 2 | 1250 | +42 MR, +100 HP | Null Mantle |
| Defense | Bastion Plate | 3 | 2100 | +70 armor, +350 HP, +10% damage reduction | Chain Vest |
| Defense | Warden's Aegis | 3 | 2050 | +65 MR, +300 HP, +10% CDR | Aegis Cloak |
| Movement | Travel Boots | 1 | 300 | +0.5 speed | — |
| Movement | Swift Boots | 2 | 850 | +0.8 speed, +10% AS | Travel Boots |
| Movement | Arcane Boots | 2 | 800 | +0.6 speed, +10% CDR | Travel Boots |
| Movement | Guard Boots | 2 | 850 | +0.6 speed, +15 armor | Travel Boots |
| Movement | Wayfarer Boots | 3 | 1500 | +1.0 speed, +20% CDR | Swift Boots + Scout Charm |
| Jungle / Roam | Hunter Knife | 1 | 350 | +10 AD, +15% jungle damage | — |
| Jungle / Roam | Scout Charm | 1 | 420 | +0.3 speed, +10% CDR | — |
| Jungle / Roam | Fang Dagger | 2 | 1100 | +28 AD, +15% jungle damage, +5% lifesteal | Hunter Knife |
| Jungle / Roam | Wayfinder Compass | 2 | 1200 | +0.5 speed, +15% CDR, +20% gold rate | Scout Charm |
| Jungle / Roam | Hunter's Fang | 3 | 1950 | +45 AD, +20% jungle damage, +10% lifesteal | Fang Dagger |

Item tier accent colors map to category accent colors; duplicate items cannot be held; crafting consumes owned components and applies their full cost as a discount; selling returns 70% (`gameplay/inventory/inventory_model.gd:40`–`119`).

### 16.3 Battle Spells

**Source:** `data/catalogs/battle_spell_catalog.gd:11`–`14`

| Spell | Cooldown | Range | Power | Behavior |
|---|---:|---:|---:|---|
| Blink | 75 s | 7 | 0 | Teleport toward cursor, clamped to playable arena. |
| Execute | 60 s | 5 | 180 | True damage to nearest enemy hero; increases with missing health and level. |
| Heal | 60 s | 5 | 180 | Heal self and nearby allied heroes. |
| Monster Smite | 35 s | 6 | 450 | True damage to nearest neutral jungle monster or boss. |

Execution details live in `gameplay/abilities/battle_spell_controller.gd:38`–`93`; cooldown is reduced by CDR, capped at a minimum 1 s.

### 16.4 Emblems / Talent Pages

**Source:** `data/catalogs/emblem_catalog.gd:10`–`15`

| Emblem | Bonuses | Primary / secondary talent labels | Accent |
|---|---|---|---|
| Conquest | +12 AD, +8 AP | Gold Hunter / Sharp Edge | Orange |
| Fortitude | +180 HP, +15 armor | Tenacity / Aegis | Green |
| Arcana | +18 AP, +8% CDR | Mystic Flow / Focus | Violet |
| Alacrity | +12% AS, +0.4 speed | Rapid Fire / Fleet Foot | Blue |
| Wildheart | +15% jungle damage, +100 HP | Beast Slayer / Trailblazer | Gold |
| Tempo | +10% CDR, +0.5 speed | Quick Step / Flow State | Blue |

The primary/secondary talent strings are presentation metadata; current stat effects come from the emblem bonus dictionary, with no separate talent tree selection UI yet.

### 16.5 Loadout flow

- Main menu selects the player hero (`ui/screens/main_menu_screen.gd:9`–`14`, `150`–`154`).
- Lobby selects hero, battle spell, and emblem (`ui/screens/lobby_screen.gd:84`–`105`).
- Campaign repeats the same loadout controls in the detail panel (`ui/screens/campaign_screen.gd:108`–`122`).
- Match spawn applies the selected loadout for the player; AI heroes receive hero-appropriate default spell/emblem choices (`gameplay/match/match_controller.gd:350`–`410`).

### 16.6 Progression design opportunities

- Add a pre-match item build planner and per-hero saved loadouts.
- Make jungle buffs visible as timed status icons and body auras.
- Add item icons, recipe trees, and a “next component” highlight.
- Add optional last-hit gold numbers and XP pops in the world.
- Decide whether emblems are cosmetic pages or true talent trees; today only their stat bonuses are applied.

---

## 17. AI Personas & Hybrid Agent Design

**Sources:** `data/catalogs/ai_persona_catalog.gd:10`–`73`, `ai/ai_director.gd:15`–`127`, `ai/strategic/strategic_brain.gd:28`–`141`, `ai/strategic/prompt_builder.gd:4`–`131`, `ai/strategic/ollama_client.gd:6`–`167`, `ai/tactical/tactical_brain.gd:39`–`500`, `ai/tactical/lane_balancer.gd:5`–`102`

### 17.1 Persona roster

Each persona exposes four normalized behavioral weights (aggression, cohesion, objective focus, risk tolerance), a lane preference, preferred strategic actions, two chat lines, and an accent color (`data/catalogs/ai_persona_catalog.gd:10`–`44`).

| Persona | Aggression / Cohesion / Objective / Risk | Lane | Preferred actions | Accent |
|---|---|---|---|---|
| Balanced Tactician | 0.55 / 0.65 / 0.60 / 0.50 | Adaptive | PUSH_MID, GANK_ENEMY, CONTEST_BOSS, DEFEND_BASE | Blue `(0.55, 0.8, 1.0)` |
| Aggressive Duelist | 0.95 / 0.40 / 0.45 / 0.85 | Top | PUSH_TOP, GANK_ENEMY, PUSH_MID | Red-orange `(1.0, 0.48, 0.34)` |
| Protective Support | 0.35 / 0.95 / 0.60 / 0.35 | Bottom | DEFEND_BASE, PUSH_BOT, CONTEST_BOSS, RECALL_HEAL | Green `(0.42, 0.92, 0.68)` |
| Objective Hunter | 0.65 / 0.60 / 0.95 / 0.55 | Mid | CONTEST_BOSS, FARM_JUNGLE, GANK_ENEMY, PUSH_MID | Gold `(0.92, 0.74, 0.3)` |
| Split-Pusher | 0.55 / 0.25 / 0.80 / 0.45 | Bottom | PUSH_BOT, PUSH_TOP, DEFEND_BASE | Violet `(0.78, 0.62, 1.0)` |

Lane-default personas: Top → Duelist, Bottom → Support, Mid → Balanced (`data/catalogs/ai_persona_catalog.gd:65`–`73`). Campaign unlocks Support, Hunter, Splitter, and Duelist through stages 1, 2, 3, and 5 respectively (`autoloads/campaign_store.gd:69`–`70`, `data/catalogs/campaign_catalog.gd:11`–`15`).

### 17.2 Tier 1 — Tactical micro engine (60 Hz)

`AIDirector` creates one `TacticalBrain` and one `StrategicBrain` per AI hero and wires strategic decisions into tactical execution (`ai/ai_director.gd:35`–`59`).

Tactical behaviors (`ai/tactical/tactical_brain.gd:39`–`500`):

- Scan interval depends on difficulty: Rookie 0.45 s, Veteran 0.3 s, Master 0.2 s (`ai/tactical/tactical_brain.gd:50`–`57`).
- Target scanning, last-hit/lowest-HP minion selection, hero ganks, tower safety, kiting, projectile dodging, ability use, battle-spell use, recall/heal, and objective movement.
- Team orders override normal decisions for 8 seconds (`ai/tactical/tactical_brain.gd:80`–`87`, `102`–`113`).
- Lane reassignment avoids heroes in combat, recalling, or under an active forced order (`ai/tactical/lane_balancer.gd:5`–`40`, `98`–`102`).
- Lane distribution by team size: 1 → mid only; 2 → mid + bottom; 3 → all lanes; 4 → 2/1/1; 5 → 2/2/1 (`ai/tactical/lane_balancer.gd:42`–`53`).
- Lane rebalance runs every 15 seconds (`ai/ai_director.gd:11`, `62`–`68`).

### 17.3 Tier 2 — Strategic brain (Ollama / fallback)

`StrategicBrain` polls every `ai_poll_min_seconds` to `ai_poll_max_seconds`, interpolated by difficulty (Rookie slower, Master faster) (`ai/strategic/strategic_brain.gd:56`–`63`). If Ollama is disabled, the request is not started, or HTTP/JSON fails, `HeuristicPlanner` supplies a deterministic decision (`ai/strategic/strategic_brain.gd:110`–`141`).

The prompt state is compact JSON with hero, role, lane, HP%, mana%, level, gold, gold difference, tower counts, mid/late boss timers and state, nearby enemy count, lowest enemy HP%, persona, optional team order/position, and optional chat order (`ai/strategic/prompt_builder.gd:36`–`88`). The system prompt includes `/no_think`, action/priority enums, and “do not contest a dead or resolved boss” (`ai/strategic/prompt_builder.gd:11`–`20`).

The strict JSON schema returns:

```json
{
  "action": "PUSH_MID",
  "target_priority": "MINIONS",
  "chat_callout": "Rotating mid to gank, engage now!"
}
```

Allowed actions: `PUSH_TOP`, `PUSH_MID`, `PUSH_BOT`, `FARM_JUNGLE`, `GANK_ENEMY`, `CONTEST_BOSS`, `DEFEND_BASE`, `RECALL_HEAL`. Allowed priorities: `MINIONS`, `TOWER`, `LOWEST_HP_HERO`, `BOSS` (`data/types/ai_actions.gd:4`–`24`, `data/types/target_priorities.gd:4`–`18`, `ai/strategic/prompt_builder.gd:4`–`33`).

### 17.4 Ollama transport and resource behavior

`OllamaClient` uses at most 2 concurrent `HTTPRequest` workers and a queue capped at 16 requests (`ai/strategic/ollama_client.gd:6`–`7`, `18`–`33`). Each request posts to `/api/chat` with:

- `stream: false`
- `think: false`
- `format: <JSON schema>`
- `options.temperature: 0.2`
- `options.num_predict: 120`
- `options.num_ctx: 2048`

Timeout is 2.5 s by default, clamped 0.5–8 s per request (`ai/strategic/ollama_client.gd:46`–`70`). Responses are parsed for `message.content`, legacy `response`, or direct JSON; errors invoke deferred failure callbacks and drain the queue (`ai/strategic/ollama_client.gd:116`–`167`).

This is intentionally transparent to the 60 Hz tactical simulation: the game never waits on Ollama for movement, combat, or collision.

### 17.5 Co-op orders and callouts

- Quick-ping keys and the ping wheel issue blue-team orders (`ai/ai_director.gd:71`–`80`).
- Chat input applies a parsed tactical order immediately and sets a 12-second chat context window in each strategic brain (`ai/ai_director.gd:83`–`97`, `ai/strategic/strategic_brain.gd:81`–`89`).
- Callouts are throttled to one per hero every 6 seconds and sanitized to 120 characters (`ai/ai_director.gd:113`–`124`, `ai/strategic/prompt_builder.gd:127`–`131`).
- Team orders are visible in the HUD callout feed as “Co-op counterparts: …” (`ui/hud/hud_screen.gd:499`–`513`).

### 17.6 AI design opportunities

- Add a readable “why” debug overlay for each AI's current action, target priority, and tactical target.
- Add more persona differentiation beyond weighted action choice: positioning, item purchase, and recall thresholds.
- Batch strategic requests across heroes or stagger them with jitter to reduce local queue spikes.
- Add a visible connection indicator for Ollama and automatic model warm-up outside the match.
- Add a co-op command wheel for precise ally targeting and “follow me” behavior.

---

## 18. Arena, Environment & 3D World Design

**Sources:** `gameplay/arena/arena_layout.gd:1`–`174`, `gameplay/arena/arena_builder.gd:1`–`206`, `gameplay/visuals/visual_library.gd:1`–`99`

### 18.1 World scale and orientation

- Map half extent: 62; playable half extent: 56 (`gameplay/arena/arena_layout.gd:4`–`5`).
- Ground: 124×124 m box, 1 m thick, centered at y=-0.5 (`gameplay/arena/arena_builder.gd:4`, `40`–`58`).
- Blue base: `(-45, 0, 45)`; Blue spawn: `(-50, 0, 50)` (`gameplay/arena/arena_layout.gd:11`–`12`).
- Red base: `(45, 0, -45)`; Red spawn: `(50, 0, -50)` (`gameplay/arena/arena_layout.gd:13`–`14`).
- The map is diagonally symmetric around the center; Blue advances toward +X/-Z and Red toward -X/+Z.
- The river is a 162×0.04×6 box rotated -45° at y=0.03, dark teal (`gameplay/arena/arena_builder.gd:60`–`67`).

### 18.2 Lane geometry

Lanes are polylines (`gameplay/arena/arena_layout.gd:27`–`48`):

- **Top (EXP/solo) lane:** `(-45,45) → (-50,40) → (-50,-48) → (-42,-50) → (45,-45)`. It hugs the western edge and bends around the top edge.
- **Mid lane:** direct diagonal `(-45,45) → (45,-45)`.
- **Bottom (Gold/carry) lane:** `(-45,45) → (-40,50) → (48,50) → (50,42) → (45,-45)`. It hugs the southern edge and bends around the bottom edge.

Each lane is rendered as 5.2 m wide dark-gray box strips at y=0.025 (`gameplay/arena/arena_builder.gd:100`–`121`). The lane strips do not visually differentiate Top, Mid, and Bottom; lane identity is mostly inferred from position and minimap layout.

### 18.3 Bases and structures

- Each base has an 8.5 m radius dark team-colored cylinder platform at y=0.05 (`gameplay/arena/arena_builder.gd:124`–`132`).
- A team-colored torus ring with radii 7.7–8.2 sits above the platform at y=0.14 (`gameplay/arena/arena_builder.gd:133`–`140`).
- Each team gets three turrets per lane at lane progress `0.08` (Base), `0.18` (Inner), `0.32` (Outer), plus one Main Core Crystal at the base (`gameplay/arena/arena_layout.gd:6`–`9`, `67`–`76`, `gameplay/match/structure_manager.gd:20`–`50`).
- Four boundary walls are 124 m long, 3.2 m high, 2 m thick, with collision on layer 1 (`gameplay/arena/arena_builder.gd:5`, `70`–`97`).

### 18.4 Jungle and objectives

Six neutral camps are placed in the two halves (`gameplay/arena/arena_layout.gd:79`–`87`):

- Blue half: cooldown/mana camp `(-24, 20)`, slow/burn camp `(-20, 34)`, minor camp `(-34, 12)`.
- Red half: cooldown/mana camp `(20, -24)`, slow/burn camp `(34, -20)`, minor camp `(12, -34)`.
- Mid boss **Arena Behemoth** spawns at `(-18, -18)` at 2:00 and respawns every 180 s if killed (`gameplay/arena/arena_layout.gd:15`, `gameplay/arena/jungle_manager.gd:7`–`9`, `73`–`93`).
- Late boss **Ancient Siege Titan** spawns once at `(18, 18)` at 8:00 (`gameplay/arena/arena_layout.gd:16`, `gameplay/arena/jungle_manager.gd:8`, `118`–`119`).

On death, the late boss chooses the enemy's weakest lane and spawns a friendly Siege Boss down that lane (`gameplay/match/economy_manager.gd:210`–`218`, `gameplay/arena/lane_manager.gd:51`–`67`).

### 18.5 Lighting and environment

`ArenaBuilder._build_environment()` (`gameplay/arena/arena_builder.gd:19`–`37`):

- Background: flat color `(0.025, 0.035, 0.055)`.
- Ambient light: color `(0.42, 0.5, 0.68)`, energy 0.85.
- Tonemap: filmic.
- Sun: warm `(1.0, 0.95, 0.86)` directional light, energy 1.15, rotation `(-55, -32, 0)`, shadows enabled with 75 m max distance.
- No skybox, fog, volumetric light, terrain height, water shader, brush, grass, lane decals, ambient particles, or cover obstacles.
- The ground is a single flat dark plane with a dark teal river strip; lane strips are flat dark gray; base platforms add team-colored rings.

### 18.6 Perimeter decoration

To reduce draw calls, perimeter scenery uses `MultiMesh` (`gameplay/arena/arena_builder.gd:143`–`186`):

- 52 abstract tree spheres (0.75 m radius) around the perimeter, deterministic seed 1337, 1.2–2.2 m height, scaled 0.8–1.5, dark green material.
- 34 rock spheres (0.55 m radius) ringed around the perimeter at 58–61 m radius, scaled 0.6–1.3, dark gray material.
- Both MultiMeshes cast shadows off.
- `VisualLibrary` caches materials and primitive meshes (`sphere`, `capsule`, `box`, `cylinder`, `torus`) to reduce allocations (`gameplay/visuals/visual_library.gd:4`–`84`).
- Standard material roughness is 0.62; emission is optional (`gameplay/visuals/visual_library.gd:8`–`20`). Unit and decoration instances disable shadow casting by default (`gameplay/visuals/visual_library.gd:86`–`91`).

### 18.7 Navigation

`ArenaBuilder._build_navigation_region()` creates one `NavigationRegion3D` with a single 112×112 quad at y=0.08 (`gameplay/arena/arena_builder.gd:189`–`206`):

- Agent radius 0.65
- Agent height 1.8
- Max climb 0.5
- Cell size 0.5
- Cell height 0.25

Because there are no obstacles, the nav mesh is effectively one open polygon. If cover, walls, or destructible obstacles are added, the nav mesh must be regenerated or baked.

### 18.8 World design opportunities

- Replace tree/rock spheres with authored glTF props and MultiMesh decals/instances.
- Differentiate Top, Mid, and Bottom lane surfacing and add readable river banks, brush, and jungle entrances.
- Add skybox, horizon silhouettes, fog, ambient particles, and base illumination to establish place and depth.
- Add walkable cover, walls, and jungle choke points only after navmesh regeneration and pathing tests.
- Add neutral objective pit visuals, boss portals, and a visible “shield gained” effect.

---

## 19. Structures, Turrets & Core Crystals

**Sources:** `gameplay/structures/structure_unit.gd:1`–`121`, `gameplay/structures/turret_combat_component.gd:1`–`99`, `gameplay/match/structure_manager.gd:1`–`143`, `gameplay/visuals/unit_visual_factory.gd:69`–`93`

### 19.1 Structure stats

`StructureUnit.setup_structure()` defines (`gameplay/structures/structure_unit.gd:26`–`78`):

| Structure | HP | AD | Range | Armor / MR | Behavior |
|---|---:|---:|---:|---|---|
| Outer Turret | 2400 | 145 | 11 | 35 / 35 | Fires at 1.05 s intervals, projectile speed 26. |
| Inner Turret | 3200 | 170 | 11.5 | 42 / 42 | Same cadence; hidden/unregistered until Outer falls. |
| Base Turret | 4200 | 200 | 12 | 50 / 50 | Same cadence; unlocks super minions and core when destroyed. |
| Main Core Crystal | 6500 | 0 | 0 | 60 / 60 | No attack; 25% damage reduction; match win condition. |

Turret combat prioritizes enemy minions, then enemy heroes; if an enemy hero damages an allied hero inside turret range, that hero is forced as the target for 3 seconds (`gameplay/structures/turret_combat_component.gd:40`–`57`, `88`–`99`).

### 19.2 Tier activation rules

`StructureManager` creates all structures at match start but activates only the Outer turrets; Inner, Base, and Core start hidden and unregistered from combat (`gameplay/match/structure_manager.gd:20`–`50`). On destruction (`gameplay/match/structure_manager.gd:113`–`143`):

- Outer destroyed → Inner activates.
- Inner destroyed → Base activates.
- Base destroyed → Core activates and the attacking team's super minions are unlocked for that lane.
- Core destroyed → match ends in favor of the other team.

### 19.3 Structure visuals

`UnitVisualFactory.populate_structure()` (`gameplay/visuals/unit_visual_factory.gd:69`–`92`):

- Common base: dark team-colored cylinder, top radius 1.2, bottom 1.55, height 0.55 at y=0.3.
- Turret pillar: tapered cylinder, radius 0.35/0.65, height `2.2 + tier * 0.35`; team-colored with emission 0.3.
- Turret crown: lightened team-colored sphere 0.58 at top, emission 0.8.
- Core crystal: team-colored sphere radius 1.45 scaled `(0.85, 1.35, 0.85)` at y=2.1, emission 0.8, plus two tilted torus rings at radii 1.5–1.7 and 1.85–2.05.
- No health bars, damage states, destruction debris, construction in/out animation, or turret range indicator.

### 19.4 Structure design opportunities

- Establish distinct silhouettes for Outer, Inner, Base, and Core, with cyan/red faction glow and a readable “active” state.
- Add a turret aggro warning beam and range ring for heroes.
- Add crack, smoke, collapse, and rebuild/destruction effects.
- Add a world-space health bar and minimap health shading.

---

## 20. Minions, Jungle Monsters & Siege NPCs

**Sources:** `gameplay/arena/lane_manager.gd:1`–`162`, `gameplay/units/minion_unit.gd:1`–`94`, `gameplay/arena/jungle_manager.gd:1`–`186`, `gameplay/units/jungle_monster.gd:1`–`87`, `gameplay/ai/tactical/minion_brain.gd:1`–`122`, `gameplay/ai/tactical/jungle_brain.gd:1`–`97`

### 20.1 Lane wave rules

- First wave at 5 s, then one wave every 30 s (`gameplay/arena/lane_manager.gd:6`–`7`).
- Each wave spawns 3 melee + 3 ranged per lane for each team (`gameplay/arena/lane_manager.gd:117`–`143`).
- Every third wave adds an extra ranged cannon at 1.45× scale (`gameplay/arena/lane_manager.gd:144`–`147`).
- After the Base Turret falls, that team's lane wave also includes one Super Minion (`gameplay/arena/lane_manager.gd:148`–`151`).
- Global active minion cap is 180; when reached, new waves are skipped (`gameplay/arena/lane_manager.gd:8`, `105`–`107`).
- Team-size deficit gives the smaller team reward multiplier `1 + 0.1 * deficit` and unit stat scale `1 + 0.04 * deficit` (`gameplay/arena/lane_manager.gd:26`–`36`).

### 20.2 Minion stat profiles

`MinionUnit` (`gameplay/units/minion_unit.gd:16`–`84`):

| Unit | HP | AD | Armor / MR | Speed | Range | Interval | Gold / EXP |
|---|---:|---:|---|---:|---:|---:|---|
| Melee Minion | 500 | 25 | 18 / 16 | 4.45 | 1.9 | 1.2 | 20 / 32 |
| Ranged Minion | 340 | 27 | 12 / 12 | 4.35 | 5.2 | 1.35 | 22 / 34 |
| Super Minion | 1150 | 58 | 34 / 30 | 4.8 | 2.3 | 1.05 | 38 / 55 |
| Siege Boss | 3200 | 120 | 50 / 50 | 4.6 | 3.0 | 1.2 | 0 / 0 |

Melee and ranged projectile speed is 18 (`gameplay/units/minion_unit.gd:76`–`77`). Combat radii: 0.45 normal, 0.7 super, 1.5 siege (`gameplay/units/minion_unit.gd:87`–`94`).

### 20.3 Minion AI

`MinionBrain` (`gameplay/ai/tactical/minion_brain.gd`):

- Scan interval 0.25–0.3 s (`ui` line reference: `gameplay/ai/tactical/minion_brain.gd:44`–`47`).
- Scan range 6.5 normal, 8 super, 9 siege (`gameplay/ai/tactical/minion_brain.gd:66`–`70`).
- Normal/super prioritize enemy heroes and minions, then structures; Siege prioritizes structures first (`gameplay/ai/tactical/minion_brain.gd:70`–`87`).
- Marches along the team-oriented lane polyline; when waypoints are exhausted, moves toward the nearest enemy structure (`gameplay/ai/tactical/minion_brain.gd:90`–`108`).

### 20.4 Minion visuals

`UnitVisualFactory.populate_minion()` (`gameplay/visuals/unit_visual_factory.gd:39`–`66`):

- Normal body: team-colored capsule radius 0.3, height 1.05 at y=0.55.
- Ranged focus: lightened team-colored sphere radius 0.16 at y=1.35, emission 0.8.
- Super crest: gold box 0.55×0.12×0.55 at y=1.35, emission 0.7.
- Siege body: team-colored capsule radius 0.85, height 3.0 at y=1.55, emission 0.45, with a gold torus crown at y=2.9.
- Team ring radius 0.4 normal, 0.58 super.
- No walk animation, attack animation, health bar, or projectile-specific minion model.

### 20.5 Jungle camps and bosses

`JungleMonster` (`gameplay/units/jungle_monster.gd:16`–`87`):

| Unit | HP | AD | Armor / MR | Speed | Range | Interval | Respawn |
|---|---:|---:|---|---:|---:|---:|---|
| Buff Camp | 1500 | 60 | 28 / 28 | 4.0 | 2.2 | 1.2 | 60 s |
| Minor Jungle Camp | 900 | 45 | 20 / 20 | 4.0 | 2.2 | 1.2 | 75 s |
| Arena Behemoth (Mid Boss) | 5200 | 130 | 42 / 42 | 4.2 | 2.6 | 1.3 | 180 s when killed |
| Ancient Siege Titan (Late Boss) | 9000 | 190 | 55 / 55 | 4.0 | 2.9 | 1.25 | One-time at 8:00 |

Boss spawn/status rules live in `JungleManager` (`gameplay/arena/jungle_manager.gd:7`–`136`). Camp respawns are scheduled when a camp dies (`gameplay/arena/jungle_manager.gd:66`–`70`). The late boss must not be contested after resolution; this is exposed as `late_resolved` so tactical heuristics stop moving to the resolved pit (`gameplay/arena/jungle_manager.gd:122`–`136`, `ai/strategic/heuristic_planner.gd:13`–`37`).

Jungle aggro/leash (`gameplay/ai/tactical/jungle_brain.gd`):

- Leash radius 16 for bosses, 12 for camps; aggro radius 12 for bosses, 8 for camps (`gameplay/units/jungle_monster.gd:77`).
- Hero damage pulls aggro (`gameplay/ai/tactical/jungle_brain.gd:29`–`37`).
- Exceeding leash makes the monster return home, gain invulnerability during the return, and full-heal on arrival (`gameplay/ai/tactical/jungle_brain.gd:49`–`83`).

### 20.6 Jungle visuals

`UnitVisualFactory.populate_jungle()` (`gameplay/visuals/unit_visual_factory.gd:95`–`115`):

- Camp: green capsule radius 0.75, height 2.295, body at y=1.215.
- Mid boss: violet `(0.58, 0.36, 0.85)` capsule radius 1.5, height 4.25, body at y=2.25.
- Late boss: orange `(0.9, 0.45, 0.22)` capsule radius 1.85, height 5.44, body at y=2.88.
- Bosses add a gold ground torus ring (`gameplay/visuals/unit_visual_factory.gd:111`–`115`).
- No distinct boss anatomy, camp creature silhouette, spawn portal, or boss cast telegraph.

### 20.7 NPC design opportunities

- Author distinct minion models for melee, ranged, super, and siege classes; use a shared skeleton and team-material swap.
- Author four jungle creature archetypes: cooldown/mana camp, slow/burn camp, minor camp, and the two bosses.
- Add spawn/idle/attack/hit/death animations and periodic boss ability telegraphs.
- Add boss phase markers, arena hazards, and a visible team shield on mid-boss death.

---

## 21. Combat Feedback, Projectiles & Visual Effects

**Sources:** `gameplay/combat/projectile_manager.gd:1`–`66`, `gameplay/combat/projectile.gd:1`–`129`, `gameplay/visuals/effect_pool.gd:1`–`57`, `gameplay/abilities/ability_executor.gd:16`–`146`

### 21.1 Implemented combat presentation

- `ProjectileManager` preallocates 24 projectiles, grows to a maximum of 72, and recycles the oldest slot when full (`gameplay/combat/projectile_manager.gd:4`–`5`, `18`–`34`).
- A projectile is a single 0.22-radius sphere with an emissive material; no trail, glow shell, or impact decal (`gameplay/combat/projectile.gd:19`–`24`, `29`–`45`).
- Homing projectiles track a target up to 32 m, hit radius 0.65, and fly at the configured speed (`gameplay/combat/projectile.gd:29`–`45`, `94`–`111`).
- Linear skillshots travel up to the ability range, hit the first hostile target, and deactivate (`gameplay/combat/projectile.gd:47`–`72`, `113`–`129`).
- `EffectPool` preallocates 24 flat cylinders radius 0.5, height 0.06; a burst expands from 0.25× to twice the target radius over its duration (`gameplay/visuals/effect_pool.gd:4`–`18`, `21`–`35`, `42`–`57`).
- Default burst duration is 0.28 s; impact duration is 0.16 s; emission energy 1.1 (`gameplay/visuals/effect_pool.gd:21`–`40`).
- Ability colors are defined per ability in the hero catalog and used for projectiles/bursts; dash, area, heal/shield, buff, line, execute, and impact all reuse the pooled burst (`gameplay/abilities/ability_executor.gd:16`–`146`, `gameplay/visuals/effect_pool.gd`).

### 21.2 What is not yet implemented

- No floating damage numbers, healing numbers, crit feedback, shield bars, status icons, or hit flashes.
- No ground telegraphs or range indicators before a skill is cast.
- No cast bars, stun/slow/root visualization, screen shake, camera recoil, hit stop, or motion trails.
- No ability impact decals, rings that persist for area zones, or beam visual for line shots.
- No audio or voice feedback of any kind.
- No kill feed, assist toast, objective banner, or “first blood” moment.

### 21.3 VFX design opportunities

- Establish one readable color and shape language: physical = warm/white slash, magic = violet/blue arcane, support = green/gold, danger = red.
- Add ground telegraphs for area and line abilities, especially the 1.0 s+ enemies-only danger zones.
- Add a pooled floating text system for damage/heal/crit numbers, capped by screen-space density rather than raw damage count.
- Add short camera shake and hit-stop only for ultimates and boss kills; keep normal combat crisp.
- Add impact sparks, projectile trails, and a distinct model/material for each major projectile family.

---

## 22. 3D Art Production Briefs

This section converts the implemented data and palette into concrete asset briefs for the planned glTF pass. These are design targets, not existing assets.

### 22.1 Hero model briefs

| Hero | Role / silhouette target | Visual motif | Primary / secondary color | Animation + VFX notes |
|---|---|---|---|---|
| Ironhide | Broad, low, immovable tank; heavy shoulders and thick forearms | Living rampart, stone/iron carapace, shield-like back plates | Steel blue / charcoal | Slow weighty walk, ground-slam windup, dust/blue shockwave on Q/R; Fortify green-gold shell. |
| Aegis Colossus | Taller ancient construct, floating shield segments around torso | Ancient shield engine, rune-etched plates, geometric halo | Pale ice blue / gold | Hovering idle, rotating shield segments; Aegis Line emits a straight cyan wall; Cataclysm Gate opens a gold/violet gate. |
| Riftblade | Lean duelist, forward-leaning stance, long curved blade | Rift energy along blade edge, torn-space scarf/ribbon | Ember red / dark steel | Fast lunge dash with red afterimage; Sunder is a high-commitment downward cleave with a red execute ring. |
| Dawnbreaker | Disciplined armored fighter, upright, cape or tabard | Solar crest, polished plate, golden sun disc | Warm gold / ivory | Commanding stride; Solar Lash is a bright gold line; Radiant Surge adds gold body aura; Daybreak drops a radiant sun field. |
| Nightshade | Compact, sharp assassin silhouette with hood and twin blades | Shadow wisps, violet venom glow | Deep violet / black | Low crouch idle; Umbral Lunge leaves a violet streak; Death Mark paints a violet glyph on the target. |
| Voidstep | Slight, asymmetrical hybrid assassin with floating void anchors | Fractured space, cyan/violet rifts around hands | Cyan / black-violet | Phase-shift stutter idle; Phase Cut teleports through a cyan slit; Collapse is a cyan singularity projectile with dark halo. |
| Ember Sage | Robed/armored spellcaster with floating ember motes and staff/orb | Controlled fire, cinder crown, molten seams | Orange / dark basalt | Floating idle embers; Cinder Bolt is a hot orange projectile; Inferno Crown forms a wide molten crown/field. |
| Frostweaver | Slender control mage with crystalline mantle and long casting focus | Ice shards, frozen lattice, cold mist | Ice blue / white | Calm casting stance; Shard Lance is a sharp blue spike; Absolute Zero expands as a crystalline freeze field. |
| Hawkeye | Long-limbed marksman with longbow/rifle silhouette and cape | Precision optics, leaf-green wind trails | Sage green / leather brown | Stable aim pose; Piercing Shot is a thin green ray; Horizon Breaker is a long, bright line shot with a distant impact flash. |
| Stormshot | Mobile marksman with compact storm-carbine and wind-swept coat | Charged steel, lightning arcs, yellow energy cells | Electric gold / navy | Light jog and quick shoulder-fire; Arc Bolt is a yellow bolt; Tempest Barrage drops a cluster of storm strikes. |

### 22.2 NPC and structure model briefs

- **Melee minion:** compact armored pawn, team-colored plate, clear forward weapon silhouette.
- **Ranged minion:** light caster/archer silhouette with a bright focus orb or bow; team-colored emissive core.
- **Super minion:** larger melee chassis with gold crest and heavier armor plates.
- **Siege boss:** large siege-engine/ram form with a gold crown and heavy forward ram; prioritize structure targeting with a visible forward-facing cannon.
- **Turrets:** distinct Outer (simple), Inner (fortified), and Base (large, crowned) profiles; bright team crystal at top, readable attack direction.
- **Core:** large floating crystal with two orbiting rings and a pulsing faction light; a clear “exposed/vulnerable” visual state after Base falls.
- **Jungle camps:** three readable creature families — blue cooldown/mana spirit, red slow/burn beast, green minor beast — with shield/buff icons or aura colors.
- **Arena Behemoth:** violet, bulky mid boss with a central glowing weak point and a team-shield reward burst.
- **Ancient Siege Titan:** orange, towering late boss with a massive siege silhouette; death should visibly transition into the lane-pushing Siege Boss.

### 22.3 Environment production briefs

- **Ground:** layered dark stone/asphalt with subtle team-neutral lane wear, river-bank wetness, and emissive rune accents near bases.
- **Lanes:** distinguish Top (EXP) with warm/light rune edging, Mid with neutral center inlay, and Bottom (Gold) with gold-thread trim without losing the overall dark palette.
- **River:** stylized shallow teal water strip with a simple scrolling normal map or emissive caustic, not a flat box.
- **Jungle:** darker terrain pockets, small rock walls or root arches that do not block navmesh unless intentionally tested, and colored camp markers.
- **Bases:** circular command deck with stronger team-colored ring, spawn pads, and a clear path toward each lane.
- **Perimeter:** replace tree/rock spheres with stylized biome props (dead trees, monoliths, crystals, wreckage) using MultiMesh to keep draw calls low.
- **Lighting:** cool ambient with warm key light, team-colored base rim lights, subtle emissive objective markers, and a skybox/horizon silhouette to remove the flat void.

### 22.4 VFX production briefs

- **Projectile families:** physical = warm white/orange streak; magic = violet/cyan orb; support = green/gold pulse; neutral boss = violet/gold.
- **Ground telegraphs:** thin bright edge + translucent fill, color-coded by damage type, always visible over dark terrain.
- **Hit feedback:** brief white hit flash, impact ring, and floating number; crits use a larger gold number and sharper sound.
- **Buffs/debuffs:** ring color + icon above the unit; red buff = ember ring, blue buff = cyan ring, mid-boss shield = gold/violet shell.
- **Objective events:** spawn portal, boss health banner, team-reward pulse, and a lane-wide siege warning when the Siege Boss spawns.

---

## 23. Cross-Cutting Design Decisions & Constraints

### 23.1 Decisions that are already implemented

1. **Code-built UI with a tiny scene surface.** All menus, HUD, shop, and overlays are constructed in GDScript through `UiFactory`. This makes layout easy to diff and avoids editor scene churn, but it means there is no visual scene editor preview and every layout change requires code review.
2. **One shared theme.** `UiTheme.make_theme()` owns colors, spacing, fonts, rounded corners, and button states. Keep new screens on `UiTheme`/`UiFactory` rather than introducing ad-hoc colors.
3. **Presentation emits intent, orchestration owns mutations.** Screens emit `*_requested` signals; `main.gd` owns screen changes, modal creation, tree pause, and result transitions (`main.gd:37`–`255`). This is the intended boundary for future UI work.
4. **A match is a disposable subtree.** `MatchController` owns all gameplay objects for one match and `shutdown()` stops lane/jungle/AI/input/camera/combat/projectile work (`gameplay/match/match_controller.gd:96`–`115`). Future features should attach to that lifecycle rather than global singletons.
5. **Data-first rosters.** Heroes, items, spells, emblems, personas, and campaign stages live in typed `Resource` definitions and static catalogs (`data/`). Runtime hero definitions are duplicated per unit to prevent cross-match mutation (`gameplay/units/hero_unit.gd:54`).
6. **Two-tier AI for latency reasons.** Micro never blocks on network; only macro strategy polls Ollama. The deterministic heuristic fallback is mandatory for offline or invalid responses (`ai/strategic/strategic_brain.gd:110`–`141`).
7. **Graceful asset fallback.** Every hero has a procedural placeholder; a valid `model_scene_path` automatically replaces only the body/head while team rings and name labels remain (`gameplay/visuals/unit_visual_factory.gd:5`–`36`). Preserve this fallback when adding glTF models.
8. **Pooling where it affects gameplay smoothness.** Projectiles (24 initial / 72 max), visual bursts (24), shared materials/meshes, and MultiMesh perimeter decoration are deliberate resource optimizations (`gameplay/combat/projectile_manager.gd:4`–`34`, `gameplay/visuals/effect_pool.gd:4`–`18`, `gameplay/visuals/visual_library.gd:4`–`84`, `gameplay/arena/arena_builder.gd:143`–`186`).
9. **No forced dependence on Ollama or external assets.** The project runs standalone with deterministic AI and primitive visuals. Any new art or audio must preserve a working fallback or be included in the export.
10. **Fixed 1280×720 reference UI.** The current layout is tuned for a desktop window and `canvas_items`/`expand`; responsive work needs explicit requirements before changing sizes.

### 23.2 Decisions that are deliberately deferred

- No persistence for hero/spell/emblem selection; only campaign progress and settings are saved.
- No dedicated scoreboard overlay, hero portraits, item icons, localization, or accessibility options.
- No audio implementation even though the master volume setting exists.
- No 3D health bars, damage numbers, ability telegraphs, or animation state machines.
- No destructible terrain, brush mechanics, cover obstacles, or patrolling neutral camps outside their fixed homes.
- No hero-specific passive visual on the avatar beyond stat effects and generic team/player rings.
- No custom export presets committed; README documents the intended Linux/Windows/macOS targets but Godot export presets still need platform verification.

### 23.3 Coupling and extensibility notes

- `HudScreen.panel_build_inventory()` is currently a public method with a typo-like name (`ui/hud/hud_screen.gd:237`); future inventory work can safely wrap or rename it as part of a dedicated inventory widget.
- `HudScreen` uses `get`/`call` for camera and player controller access in some places (for example `ui/hud/hud_screen.gd:534`–`558`); a typed event/command interface would reduce stringly coupling.
- `main.gd` knows the concrete overlay classes; if settings or pause flows grow, introduce a modal manager with a stack and explicit escape/focus policy rather than adding more null checks.
- `TeamBuilderModel` is shared by lobby and campaign; campaign-specific loadout rules are pushed into the model, which keeps screens thin but means campaign state must remain explicit in tests and future UI.
- The current `PlayerController` (`gameplay/input/player_controller.gd:1`–`227`) is 227 lines and mixes aiming, input binding, team orders, and UI-block state; any input overhaul should split input translation from command dispatch.

---

## 24. Current Gaps & Prioritized Improvement Backlog

Use this list to decide what to improve next. Priority is a recommendation, not an implementation commitment.

### 24.1 P0 — Playability and clarity

- **World health feedback:** add floating health bars for heroes, minions, towers, bosses, and the core; add hit flashes and damage numbers.
- **Targeting feedback:** ground range circles, skillshot direction preview, cast bars, and turret range/aggro warning.
- **Real scoreboard:** implement the registered `scoreboard` action (Tab) with team K/D/A, gold, tower counts, core health, and objective timers.
- **Object clarity:** replace capsule silhouettes with role-readable glTF heroes and distinct turret/minion/boss models.
- **Input feedback:** visible keycaps, a short first-match control hint, and clear disabled/pressed states.

### 24.2 P1 — Core product completeness

- **Audio system:** create real buses, music, SFX, announcer/voice hooks, and connect `GameSettings.master_volume` to `AudioServer`.
- **Menu character art:** portraits, role icons, selected hero preview, saved hero/loadout selection.
- **Map readability:** lane differentiation, base lighting, river material, jungle entrances, and boss pit silhouettes.
- **Visual effects:** projectile trails, impact rings, buff auras, objective despawn/team-shield effects, and screen-space damage numbers.
- **HUD hierarchy:** objective icons, minimap camp timers, team gold diff chip, ping icons, and ally/off-screen indicators.

### 24.3 P2 — Depth and retention

- **Campaign shell:** best times, reward caches, unlock cards, stage previews, and reset/continue flow.
- **Item system UX:** icons, recipe trees, recommended build tab, undo sell, search/filter, and saved per-hero builds.
- **AI legibility:** debug overlay, persona weight bars, ping/chat confirmations, and visible Ollama status inside matches.
- **Accessibility:** focus rings, keyboard navigation, color-blind palette, text size, subtitle/caption support, and control remapping.
- **Responsive UI:** dedicated layouts for 16:10, 21:9, and 1440p+; current fixed widths are a known limitation.

### 24.4 P3 — Polish and expansion

- Hero progression/meta unlocks, achievements, and daily skirmish modifiers.
- More heroes, items, jungle objectives, and map variants; keep data-driven catalogs and tests updated.
- Replay/spectator mode and a post-match timeline.
- Export presets, platform-specific input/device checks, and build-size/performance profiling per OS.

### 24.5 Per-feature review checklist

| Feature | What to review first | Main source |
|---|---|---|
| Main menu | Hero selection fantasy, role readability, saved state | `ui/screens/main_menu_screen.gd` |
| Lobby | Team-size clarity, persona explanation, slot coverage, validation | `ui/screens/lobby_screen.gd`, `ui/lobby/team_builder_model.gd` |
| Campaign | Locked/unlocked clarity, reward copy, best times | `ui/screens/campaign_screen.gd`, `data/catalogs/campaign_catalog.gd` |
| Settings | Grouping, validation feedback, rebind/audio/video options | `ui/screens/settings_overlay.gd` |
| HUD | World readability, health/targeting, scoreboard, objective timers | `ui/hud/hud_screen.gd`, `ui/hud/minimap_control.gd` |
| Ping wheel | Radial interaction, cursor travel, wheel legend | `ui/hud/ping_wheel.gd` |
| Shop | Iconography, recipes, sell protection, purchase reasons | `ui/menus/shop_panel.gd` |
| Pause/results | Forfeit safety, stats depth, transitions | `ui/menus/match_menu_overlay.gd`, `ui/menus/match_result_overlay.gd` |
| Heroes | Silhouette, ability clarity, passive feedback, balance | `data/catalogs/hero_catalog.gd` |
| World | Lane readability, lighting, cover/navmesh, decoration | `gameplay/arena/arena_builder.gd`, `gameplay/arena/arena_layout.gd` |
| Structures/NPCs | Model silhouette, attack telegraphs, death/impact feedback | `gameplay/structures/`, `gameplay/units/` |
| VFX | Telegraphs, impacts, buff indicators, audio | `gameplay/combat/projectile.gd`, `gameplay/visuals/effect_pool.gd` |

---

## 25. Implementation Reference Index

Every current UI and presentation implementation is indexed below. Line numbers point to the main construction or behavior block in the repository snapshot described at the top of this document.

### 25.1 App shell and global UI

| Responsibility | File and line | Design section |
|---|---|---|
| App shell, CanvasLayer, ScreenRoot | `main.gd:24`–`34` | 4.1 |
| Screen routing | `main.gd:37`–`105` | 4.2 |
| Match creation and HUD setup | `main.gd:138`–`167` | 4.2 |
| Shop/pause modal lifecycle | `main.gd:175`–`230` | 4.3 |
| Match result lifecycle | `main.gd:240`–`289` | 4.3 |
| Theme tokens | `ui/theme/ui_theme.gd:4`–`16` | 3.1 |
| Generated Theme and style boxes | `ui/theme/ui_theme.gd:19`–`76` | 3.2 |
| Panel/button/label factory | `ui/widgets/ui_factory.gd:5`–`97` | 3.3 |
| Stepper control | `ui/widgets/stepper_control.gd:14`–`78` | 3.3 |

### 25.2 Screens and meta-progression UI

| User-facing screen | File and line | Design section |
|---|---|---|
| Main menu root/layout | `ui/screens/main_menu_screen.gd:17`–`78` | 5.1 |
| Main menu hero selection | `ui/screens/main_menu_screen.gd:81`–`111`, `157`–`192` | 5.3 |
| Main menu deploy/actions/controls | `ui/screens/main_menu_screen.gd:114`–`147` | 5.4 |
| Main menu status strip | `ui/screens/main_menu_screen.gd:63`–`71`, `195`–`205` | 5.2 |
| Skirmish lobby layout/header | `ui/screens/lobby_screen.gd:34`–`81` | 6.1 |
| Lobby player loadout/team sizes/actions | `ui/screens/lobby_screen.gd:84`–`138` | 6.2 |
| Lobby team-builder panel | `ui/screens/lobby_screen.gd:141`–`162`, `190`–`202` | 6.3 |
| Lobby slot row controls | `ui/lobby/team_slot_row.gd:14`–`51`, `92`–`122` | 6.3 |
| Team builder data/rules | `ui/lobby/team_builder_model.gd:4`–`239` | 6.4 |
| Campaign header/progress | `ui/screens/campaign_screen.gd:63`–`89` | 7.1 |
| Campaign stage list | `ui/screens/campaign_screen.gd:162`–`181` | 7.2 |
| Campaign stage detail/loadout/override | `ui/screens/campaign_screen.gd:92`–`152`, `184`–`213` | 7.3 |
| Campaign save data | `autoloads/campaign_store.gd:3`–`97` | 7.4 |
| Settings modal shell | `ui/screens/settings_overlay.gd:17`–`38` | 8.1 |
| Settings controls/AI/audio | `ui/screens/settings_overlay.gd:40`–`139` | 8.2–8.4 |
| Settings persistence/defaults | `autoloads/game_settings.gd:3`–`87` | 8.5 |

### 25.3 In-match HUD and overlays

| User-facing element | File and line | Design section |
|---|---|---|
| HUD construction/signal wiring | `ui/hud/hud_screen.gd:37`–`79` | 9.1 |
| Top scoreboard/timer/gold | `ui/hud/hud_screen.gd:82`–`115` | 9.2 |
| Minimap panel | `ui/hud/hud_screen.gd:118`–`134` | 9.3 |
| Minimap drawing/input/pings | `ui/hud/minimap_control.gd:11`–`158` | 9.3 |
| Hero + objective panel | `ui/hud/hud_screen.gd:137`–`154`, `327`–`345` | 9.4 |
| Callout feed placement | `ui/hud/hud_screen.gd:157`–`166` | 9.5 |
| Callout rows/lifetime | `ui/hud/callout_feed.gd:4`–`29` | 9.5 |
| Bottom HUD strip | `ui/hud/hud_screen.gd:169`–`234` | 9.6 |
| Health/mana/skill/utility | `ui/hud/hud_screen.gd:178`–`230` | 9.6 |
| Inventory slots/shop button | `ui/hud/hud_screen.gd:237`–`260` | 9.6 |
| Respawn banner | `ui/hud/hud_screen.gd:263`–`275` | 9.7 |
| Chat bar | `ui/hud/hud_screen.gd:278`–`297` | 9.8 |
| HUD refresh cadence | `ui/hud/hud_screen.gd:300`–`309` | 9.1 |
| HUD Esc/B handling | `ui/hud/hud_screen.gd:584`–`591` | 9.9 |
| Ping wheel layout/options | `ui/hud/ping_wheel.gd:18`–`50` | 10.1 |
| Ping wheel invoke/dismiss/choose | `ui/hud/ping_wheel.gd:53`–`80`, `ui/hud/hud_screen.gd:534`–`558` | 10.2 |
| Shop modal shell/categories | `ui/menus/shop_panel.gd:23`–`81` | 11.1 |
| Shop catalog/detail | `ui/menus/shop_panel.gd:84`–`188` | 11.2–11.3 |
| Shop inventory/sell | `ui/menus/shop_panel.gd:112`–`126`, `191`–`238` | 11.4 |
| Pause overlay | `ui/menus/match_menu_overlay.gd:9`–`44` | 12.1–12.2 |
| Result overlay | `ui/menus/match_result_overlay.gd:11`–`83` | 13.1–13.2 |
| Input action registration | `autoloads/input_actions.gd:6`–`101` | 14.1 |
| Player controller | `gameplay/input/player_controller.gd:1`–`227` | 14.2 |
| Camera rig | `gameplay/camera/camera_rig.gd:1`–`167` | 14.3 |

### 25.4 Gameplay content and world references

| Domain | File and line | Design section |
|---|---|---|
| Hero roster and kits | `data/catalogs/hero_catalog.gd:192`–`349` | 15 |
| Hero schema | `data/definitions/hero_definition.gd:1`–`43` | 15.1 |
| Ability schema/types | `data/definitions/ability_definition.gd:1`–`27`, `data/types/ability_types.gd:1`–`36` | 15.1 |
| Item catalog | `data/catalogs/item_catalog.gd:79`–`112` | 16.2 |
| Inventory crafting/selling | `gameplay/inventory/inventory_model.gd:1`–`136` | 16.2 |
| Battle spells | `data/catalogs/battle_spell_catalog.gd:11`–`14`, `gameplay/abilities/battle_spell_controller.gd:38`–`93` | 16.3 |
| Emblems | `data/catalogs/emblem_catalog.gd:10`–`15` | 16.4 |
| Camera/world coordinates | `gameplay/arena/arena_layout.gd:4`–`100` | 18.1–18.2 |
| Arena build/lighting/decor/nav | `gameplay/arena/arena_builder.gd:9`–`206` | 18.3–18.7 |
| Shared materials/meshes/team rings | `gameplay/visuals/visual_library.gd:8`–`99` | 18.6 |
| Hero/NPC/structure placeholder visuals | `gameplay/visuals/unit_visual_factory.gd:5`–`122` | 15.2, 19.3, 20.4, 20.6 |
| Structures/stats/activation | `gameplay/structures/structure_unit.gd:26`–`121`, `gameplay/match/structure_manager.gd:20`–`143` | 19 |
| Turret targeting/aggro | `gameplay/structures/turret_combat_component.gd:24`–`99` | 19.1 |
| Lane waves/scaling | `gameplay/arena/lane_manager.gd:6`–`162` | 20.1 |
| Minion stats/brain/visuals | `gameplay/units/minion_unit.gd:16`–`94`, `gameplay/ai/tactical/minion_brain.gd:25`–`122` | 20.2–20.4 |
| Jungle/boss spawning/timers | `gameplay/arena/jungle_manager.gd:7`–`186` | 20.5 |
| Jungle/boss stats/leash | `gameplay/units/jungle_monster.gd:16`–`87`, `gameplay/ai/tactical/jungle_brain.gd:15`–`97` | 20.5 |
| Projectile pooling/firing | `gameplay/combat/projectile_manager.gd:4`–`66`, `gameplay/combat/projectile.gd:19`–`129` | 21.1 |
| Effect burst pool | `gameplay/visuals/effect_pool.gd:4`–`57` | 21.1 |
| Ability execution/damage | `gameplay/abilities/ability_executor.gd:16`–`146` | 15.1, 21.1 |
| AI personas | `data/catalogs/ai_persona_catalog.gd:10`–`73` | 17.1 |
| AI director/tactical/strategic | `ai/ai_director.gd:15`–`127`, `ai/tactical/tactical_brain.gd:39`–`500`, `ai/strategic/strategic_brain.gd:28`–`141` | 17.2–17.5 |
| Ollama HTTP pooling/payload | `ai/strategic/ollama_client.gd:6`–`167` | 17.4 |
| Prompt/schema/parsing | `ai/strategic/prompt_builder.gd:4`–`131` | 17.3 |
| Lane balancing | `ai/tactical/lane_balancer.gd:5`–`102` | 17.2 |

### 25.5 UI lifecycle invariant summary

If you change any UI file, keep these invariants intact:

1. Screens and overlays emit intent signals; `main.gd` remains the owner of screen swaps and `get_tree().paused` (`main.gd:37`–`255`).
2. Only one modal owns Esc at a time; Settings opened from Pause disables the pause overlay's input until closed (`main.gd:112`–`127`).
3. The HUD is presentation-only; it reads snapshots or emits requests, and it never mutates match state directly (`ui/hud/hud_screen.gd:37`–`591`).
4. The shop and pause overlay must restore player-controller input and only unpause when no other blocking modal/result overlay exists (`main.gd:175`–`227`).
5. Every new screen should use `UiTheme`/`UiFactory`, respect the 1280×720 reference layout, and include a keyboard/Esc path.
6. Any new art asset must preserve the procedural fallback path and the team/player ring readability (`gameplay/visuals/unit_visual_factory.gd:5`–`36`).

---

*End of design reference.*
