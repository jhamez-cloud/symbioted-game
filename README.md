# SymbioteD Game

SymbioteD is an open-world voxel co-op prototype built with Godot 4.8. You
explore Aurelia, gather materials, build structures, and coordinate with a
flying fairy that can receive orders and execute them in the world.

## Features

- Procedural terrain, coasts, biomes, rivers, and mountainous regions
- Streaming 16x16 voxel chunks and a limited render distance
- Mining and placing blocks
- A 10-slot inventory shared between the player and interface
- Player and fairy movement with obstacle-aware pathfinding
- A UDP-linked AI partner with rules and optional local LLM planning
- Ready-made structures, custom designs, and saved blueprints

## Requirements

- Godot 4.8 (standard editor)
- Python 3 for the companion agent
- Ollama only if you want optional model-based planning

## Run

1. Open this directory in Godot using `project.godot`.
2. Run the project scene (`main.tscn`) with F5 or the editor Play button.
3. Start the companion agent from the parent directory that contains both
   projects:

   ```bash
   cd ..
   ln -sfn symbioted-agent symbioted_agent
   cd symbioted_agent
   python3 -m symbioted_agent
   ```

The game connects to the agent over UDP at `127.0.0.1:9999`. The partner still
shows follow behavior locally if the Python service is not running.

## Controls

| Input | Action |
|---|---|
| W/A/S/D | Move |
| Mouse | Look |
| Q/E or Left/Right arrows | Turn the camera |
| Space | Jump or swim |
| Left click | Mine the aimed-at block |
| Right click | Place the selected inventory item |
| 0-9 or mouse wheel | Select an inventory slot |
| C | Craft 4 planks from 1 wood |
| T | Open the partner chat |
| Escape | Release/cancel chat or mouse capture |

## Partner chat

Press T, enter a request, and press Enter. Examples:

- `gather 16 wood`
- `mine that`
- `place a plank`
- `build a stone house 7x4x5`
- `move to that`
- `follow`
- `stop`
- `give`
- `save tower_base`

Use `then` to request a chain of rule-mode actions:
`gather wood then build a wall then follow`.

The fairy receives the player's and fairy's current positions, the block at the
crosshair, inventory contents, and nearby materials. It will not use an aimed
block that belongs to the player when mining.

## Crafting and inventory

Wood can be gathered from nearby surface wood or tree trunks. Press C to craft
four planks from one wood. The inventory has 10 slots and stacks up to 64 items.

The dock at the bottom of the screen shows the player's held item and the
fairy's inventory.

## World and execution model

`main.gd` owns terrain generation, world streaming, the player, and block
editing. `symbiote.gd` queues partner actions and performs navigation.
`navigator.gd` calculates voxel-column paths. `actions.gd` validates reach,
inventory, and block state for mining, placing, and crafting.

Changes are local to the running game and are stored in memory. No world save,
multiplayer networking, or settlement progression system is implemented in this
prototype.
