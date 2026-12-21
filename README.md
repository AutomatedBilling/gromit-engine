# Gromit Engine

**Gromit Engine** is a Factorio 2.1 locomotive that lays its own track while you drive. It is an early-game construction engine: slower than a vanilla locomotive, limited to rails and landfill, and meant to make the first long railway easier to build.

Internal name: `gromit-engine`.

Target game: Factorio **2.1** (base `2.1.25` on this machine). Ground rails only. No Space Age dependency, and no elevated-rail support.

Source: [github.com/AutomatedBilling/gromit-engine](https://github.com/AutomatedBilling/gromit-engine)

---

## Player fantasy

In *The Wrong Trousers*, Gromit lays toy track in front of a moving train so it never runs out of path. This mod is that scene, played from the cab.

You still ride rails. The train stays on the path it is given. What changes is the end of the line: instead of stopping, a Gromit Engine can keep building the railway in front of itself, one piece at a time.

This is a first-railway tool. It is not a fast multi-track printer, and it does not place poles, signals, or stations.

---

## What the player does

1. Unlock the Gromit Engine immediately after the locomotive.
2. Place it on rails and couple a cargo wagon loaded with **rails** and, if you expect water, **landfill**.
3. Enter the engine and drive in manual mode. Track laying works only while a player is in the cab, driving by hand.
4. Press **G** to cycle Off → Lay → Ghost. A floating popup names the new mode.
5. Drive. The engine spends rails and landfill from coupled cargo wagons and builds the next piece ahead of the train.

The engine itself has no cargo bay. Fuel stays in the normal locomotive fuel slots. Rails and landfill come from cargo wagons on the train.

---

## Modes

**G** cycles the engine through three modes. The binding is rebindable in Factorio’s control settings. Each press shows a floating text popup, the same kind of on-screen notice as “this building can't be flipped,” naming the mode you just entered.

| Mode | What driving does |
|---|---|
| **Off** | Vanilla locomotive. The train stops at the end of the track. |
| **Lay** | At the end of the track, place the next rail in the direction of travel. **A** / **D** choose a left or right curve. Neither A nor D means straight. |
| **Ghost** | If a rail ghost sits ahead, within about one tile of the engine, place that rail. Signals, stations, poles, and other ghosts stay ghosts. |

Cycle order: **Off → Lay → Ghost → Off**.

Lay mode is the Wrong Trousers mode: no blueprint required. Ghost mode is the planned-line mode: stamp rail ghosts, drive the engine along them, and the track appears.

The engine starts in Off. Without a laying mode selected, the train behaves like a vanilla locomotive.

---

## Materials

The engine pulls only two items from cargo wagons:

| Item | Use |
|---|---|
| Rail | Every placed rail piece. 2.1 curves and half-diagonals cost more than one rail. |
| Landfill | Water under the next rail footprint. |

Trees and rocks in that footprint are destroyed. Nothing is harvested. Power poles, rail signals, stations, and other blueprint items are ignored.

The engine may pull from **any cargo wagon on the train**. Fluid wagons and artillery wagons are skipped.

If the wagons run out of rails, or water is ahead and landfill is gone, the engine stops placing and the train stops at the end of the current track. With no cargo wagon on the train, the engine cannot lay track.

---

## Obstacles

| Obstacle | V1 behavior |
|---|---|
| Trees | Destroyed. No wood collected. |
| Rocks | Destroyed. No stone collected. |
| Water | Landfill is taken from cargo and placed under the rail. |
| Cliffs | Stop. |
| Buildings | Stop. |
| Conflicting rails | Stop. |
| Biters and spawners | Stop. |

V1 clearing is instant. V2 can make trees, rocks, and water cost speed or extra materials.

---

## Speed, art, and sound

**Speed.** Slower than a vanilla locomotive. Vanilla `locomotive.max_speed` is `1.2`. A starting playtest value is about one quarter of that.

**Art.** V1 uses stock locomotive graphics, possibly with a tint. Custom art is V2.

**Sound.** A repeating tick or clack while rails go down, plus a chop or impact when trees and rocks are cleared. Placeholder vanilla sounds are enough for V1.

---

## Related mods and reuse

These mods solve nearby problems. Gromit Engine is a new 2.1 mod with a smaller early-game scope. We write original code.

| Mod | Status | License | Reuse |
|---|---|---|---|
| [Auto Track Laying](https://mods.factorio.com/mod/auto-track-laying) by TheOddler | Portal release **2.0.2** (16 Dec 2025). Factorio 2.0, not 2.1. Source: [GitHub](https://github.com/TheOddler/factorio-auto-track-laying), [Codeberg](https://codeberg.org/TheOddler/factorio-auto-track-laying). | Mod Portal: **GNU GPLv3**. The source tree has no `LICENSE` file. | Reading the public source is allowed. Copying it would put this mod under GPL. We will not copy it. |
| [Rail Layer](https://mods.factorio.com/mod/rail-layer) by Thaui | Portal release **0.0.8** (14 Oct 2025). Factorio 2.0, not 2.1. Source: [GitHub](https://github.com/YPetremann/rail-layer). Closest existing ghost-laying locomotive. | **MIT NON-AI**. Copying is allowed for people, with the copyright notice. The license forbids use in AI training datasets. | This project is being written with AI assistance, so Rail Layer source is not being copied or used as implementation text. Public Mod Portal behavior is fair reference. |
| [FARL](https://mods.factorio.com/mod/FARL) | Last updated for Factorio 1.1. | — | Ignored. |
| [Space Age Railway Expansion: Rail Layer / FARL](https://mods.factorio.com/mod/Space-Age-Railway-Expansion-Rail-Layer) | Current 2.1, Space Age, multi-track, poles, signals, high speed. | — | Out of scope. Too broad and too strong for this early-game engine. |

Auto Track Laying builds ghosts you walk or drive over, including from a train. Rail Layer is a slow locomotive that builds ghost rails and signals from cargo wagons. Gromit Engine keeps the slow locomotive and the cargo-wagon supply, adds a no-blueprint Lay mode, and stays limited to rails and landfill.

---

## Settled decisions

1. **Name.** Gromit Engine.
2. **Controls.** **G** cycles modes. A / D steer curves in Lay mode. Each mode change shows a floating text popup.
3. **Driver.** Manual driving, player in the cab.
4. **Cargo.** Any cargo wagon on the train. Rails and landfill only. No engine cargo GUI. No wagon means no laying.
5. **Landfill.** Consume landfill items from cargo in V1.
6. **Modes.** Off, Lay, and Ghost. Cycle: Off → Lay → Ghost → Off.
7. **Unlock.** Immediately after the locomotive. Recipe: **1 locomotive + 1 fast inserter**.
8. **Blockers.** Stop for cliffs, buildings, conflicting rails, and biters.
9. **Scope.** Forward only. Ground rails only. Not a Space Age mod.
10. **Git host.** GitHub, `AutomatedBilling/gromit-engine`.

---

## V1 — playable Wrong Trousers engine

Goal: get in, select a laying mode, and drive a new railway across open ground, forest, rock, and water, using rails and landfill from cargo wagons.

### In scope

- New locomotive prototype, cloned from the base locomotive, with its own name, item, recipe, and technology.
- Unlock immediately after the locomotive. Recipe: 1 locomotive + 1 fast inserter.
- Stock art. Tint optional.
- Lower top speed than a vanilla locomotive.
- Manual driving only.
- **G** cycles Off → Lay → Ghost → Off, with a floating text popup for the new mode.
- Lay mode: place straight rail, or a curve when A or D is held.
- Ghost mode: revive a rail ghost within about one tile of the engine.
- Pull rails and landfill from any cargo wagon on the train.
- Consume the correct rail count for each 2.1 piece.
- Destroy trees and rocks in the placement footprint. Collect nothing.
- Place landfill on water, spending landfill from cargo.
- Stop when rails run out, landfill runs out, or a blocker is in the way.
- Placeholder placement and clearing sounds.
- Locale strings, `info.json`, changelog, and the existing Factorio mods junction.

### Out of scope for V1

- Custom locomotive art.
- Slowdown from dense trees or rocks.
- Harvesting wood or stone.
- Building signals, stations, poles, or non-rail ghosts.
- Elevated rails, ramps, and rail supports.
- Automatic mode, remote driving, or laying with no player in the cab.
- Reverse track laying.
- Space Age features.
- Multiplayer polish beyond “does not crash.”

### V1 tasks

1. **Scaffold.** `info.json`, `data.lua`, `control.lua`, locale, changelog. Confirm the mod loads in Factorio 2.1.
2. **Prototype.** Clone the base locomotive. Set speed, fuel, and health. No cargo inventory on the engine.
3. **Item, recipe, technology.** Unlock immediately after the locomotive. Recipe: 1 locomotive + 1 fast inserter.
4. **Drive detection.** Know when a player is manually driving this engine, which way it faces, and whether it is at or near the end of the rails.
5. **Mode input.** **G** cycles Off / Lay / Ghost. Show a floating text popup for the new mode. Read A / D while driving.
6. **Rail placement.** Choose the correct 2.1 rail piece: `straight-rail`, `half-diagonal-rail`, `curved-rail-a`, or `curved-rail-b`. Place it on the rail grid so the train can enter it without stopping.
7. **Wagon supply.** Find rails and landfill in any cargo wagon on the train. Spend the right counts. Refuse to place when short or when no cargo wagon is coupled.
8. **Ghost mode.** Find a nearby rail ghost, revive it, spend rails, leave other ghosts alone.
9. **Clearing.** Destroy trees and rocks. Place landfill on water. Stop for cliffs, buildings, conflicting rails, and biters.
10. **Audio.** Tick while placing. Chop or impact while clearing.
11. **Playtest loop.** Console spawn command, a short checklist, and a first speed pass.
12. **Failure messages.** Tell the player why the engine stopped: no rails, no landfill, blocked, or invalid curve.

V1 is done when a new save can unlock the engine, couple a wagon of rails and landfill, and drive a continuous line that includes a straight run, a left curve, a right curve, trees, a rock, a water gap, a short ghost-rail blueprint, and a clean stop at a cliff or building.

---

## V2 — balance, art, and a stricter world

V2 starts only after V1 is fun to drive.

- Custom graphics so the engine reads as a track-layer.
- Slow down when clearing many trees or rocks.
- Revisit water: landfill may become more expensive, or unavailable.
- Optional harvest of wood and stone.
- Stronger placement audio.
- Map settings for speed and landfill.
- Multiplayer and save migration.

Still out of scope unless playtesting asks: poles, signals, stations, parallel tracks, elevated rails, reverse laying, and unattended automatic mode.

---

## How to develop this

Work in this folder. Factorio loads the mod through a directory junction:

`%APPDATA%\Factorio\mods\gromit-engine` → `C:\Users\eric1\dev\factorio\mods\gromit-engine`

```
Edit Lua / JSON / locale
        ↓
Restart Factorio after prototype changes
        ↓
Load a test save
        ↓
Read factorio-current.log
        ↓
Drive the engine and check placement, inventory, and stops
```

### Suggested build order

1. **Scaffold.** Mod loads. A slower locomotive can be placed on existing rails and driven. No laying yet.
2. **Mode toggle.** **G** cycles Off / Lay / Ghost while driving, with a floating text popup. Off stays vanilla.
3. **Straight Lay.** Reach the end of a straight track and one new straight rail appears. Spend rails from the wagon.
4. **Continuous straight.** Keep driving in Lay mode and the engine lays a long straight line without hitching to a stop.
5. **Curves.** A and D place a legal 2.1 curve and the train follows it.
6. **Obstacles.** Trees, then rocks, then water + landfill. Stop at a cliff and a building.
7. **Ghost mode.** Drive over a short ghost-rail blueprint and watch those ghosts become real rails.
8. **Sound and stop reasons.** The engine feels like it is working, and a failed place is obvious.
9. **Balance pass.** Speed first. Recipe and unlock are already set. Then V1 playtest.

### Technical notes

Checked against the local Factorio **2.1.25** install.

- A vanilla locomotive has fuel slots and no cargo inventory. V1 does not add one. Supply comes from cargo wagons.
- Rails in 2.1 are `straight-rail`, `half-diagonal-rail`, `curved-rail-a`, and `curved-rail-b`. Placement has to emit the piece the train can enter from the current heading.
- The train must receive the next rail **before** it reaches the end and stops. Placement is a look-ahead.
- Rail ghosts are revived in place. The engine spends the rail items the ghost needs.
- Trees and rocks can be destroyed from script. Landfill is a tile placement and spends landfill items.
- Control state belongs in `storage`. Driving logic should run only while a Gromit Engine is moving.

### Playtest commands

These land with the first prototype.

```
/c -- spawn a fueled Gromit Engine on nearby rails, couple a cargo wagon with rails and landfill, put the player in the cab
```

---

## Open questions

1. **Ghost mode driving.** In Ghost mode, does the engine follow the ghosts automatically while you hold W, ignoring A / D? Or can A / D still override a ghost?

---

## Status

Project plan settled. GitHub repo is the next setup step. No prototypes, scripts, or art yet.
