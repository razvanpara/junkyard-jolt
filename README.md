# Junkyard Jolt

You are a small magnetic robot stuck in a junkyard. Collect bolts, blast the scrap monsters
away, and jump into the exit hatch before time runs out. Six levels, a boss and an endless mode.

![The magnetic shockwave](docs/shockwave.png)

## Run it

1. Install [Godot 4.7](https://godotengine.org/download) or newer, standard edition (no .NET needed).
2. In the Project Manager choose **Import** and pick `project.godot`.
3. Press **F5**.

From a terminal: `godot --path .` (on a fresh copy, run `godot --headless --path . --import` once
first; font and theme errors during that first import are harmless).

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | WASD or arrows | Left stick or D-pad |
| Magnetic shockwave | Space | A / Cross |
| Pause | Esc | Start |
| Fullscreen | F11 | |

On touchscreens, a joystick (touch anywhere on the left), a magnet button and a pause button appear
on screen. To try them on a computer, run `godot --path . -- --touch` with
**Project Settings > Input Devices > Pointing > Emulate Touch From Mouse** turned on.

## How it plays

- **Shockwave:** throws back and stuns everything within 150 px, and pulls nearby bolts to you. Recharges in 2 seconds.
- **Slams:** enemies thrown into a fence or obstacle get crushed for points. Speedy Cans need one slam, Scrap Gremlins two. Flying enemies knock over others.
- **Streaks:** quick pickups in a row are worth up to 5x. Every fourth one drops a golden bolt.
- **Score:** leftover time and health add a bonus when you escape. Best score and fastest escape are saved.

## Levels

| Level | Twist |
|---|---|
| 1 The Junkyard | The basics |
| 2 Oil Alley | Oil makes everyone slide; Bolt Bandits steal bolts |
| 3 Boom Yard | Shockwaves light explosive barrels; Fuse Bombers walk up and explode |
| 4 Belt Chaos | Conveyor belts carry bolts, monsters and you |
| 5 Blackout | Only your headlight and red eyes in the dark |
| 6 King Crusher | Boss: make him ram something, then blast him while he's dizzy |
| Scrap Storm | Endless. Every 10 bolts, pick an upgrade. Unlocks after level 3 |

Each level has three stars: escape, keep two batteries, beat the target time.
Power-ups appear during a run: Overdrive, Shield, Turbo, Freeze and Repair.

## Project layout

| Path | Contents |
|---|---|
| `scripts/game_manager.gd` | Menu, play, pause and results flow |
| `scripts/level.gd` | Rules of one run: score, timer, streak, win and lose |
| `scripts/stage.gd` | Data for every level: layout, hazards, enemies, goals. Add levels here |
| `scripts/spawn_manager.gd` | Spawning and the `DIFFICULTY` table |
| `scripts/player.gd`, `enemy_base.gd`, `shockwave.gd` | Core gameplay |
| `scripts/*_visual.gd`, `fx.gd` | Animation and effects, separate from the rules |
| `scenes/`, `shaders/`, `assets/` | Scenes, shaders, art and sound |
| `tests/`, `tools/` | Automated tests and dev tools; not needed to play |

Tuning values are named constants at the top of each script.

## Tests

```bash
tests/run_tests.sh
```

Set `GODOT=/path/to/godot` if the binary isn't found. Other tools in `tests/`: `balance.tscn`
(a bot plays full runs and prints results), `capture.tscn` (screenshots), `perf.tscn` (frame times).

## Credits

See [ASSET_CREDITS.md](ASSET_CREDITS.md).
