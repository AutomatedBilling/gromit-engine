# Gromit Engine retrospective

## Where we stopped

Phases 1–5 are accepted as a first pass. The installed mod still identifies itself as 0.0.6 for Factorio 2.1. This is a record of the playtest and ideas for a future polish pass. No redesign or release decision is implied.

**Keep the joke and its timing.** At full speed the dog appears to pull a paw out of the crate and slap down track just in time. That was the point of combining the train, the two dog poses and the rail robot investigation. It works. The main opportunity is to make the vehicle look as though it has spent years working on a Factorio railway.

## Playtest notes

### What to preserve

- The fake roboport at the front lines up convincingly with the awake dog's crate. The simple white clay ball, quick outward arc and return sell the Wallace and Gromit gag. No visible cargo, charging pause or mechanical hatch is needed.
- The selected mode tells the story even when the cab is empty. Off sleeps. Lay and Ghost hold the crate ready. Only the awake crate needs a fixed launch point. The sleeping box can sit casually beside the dog.
- The current dog size reads well. Keep it as the reference. A roughly 20% larger version is an optional side-by-side experiment, not a requested change.
- The silhouette communicates the essentials. The pump suggests early-game machinery, the cab gives the engineer somewhere to ride, and the open front platform gives the dog the stage. The wood grain and individual slats are worth keeping.

### Where the art falls short

Compare the engine directly beside a vanilla locomotive at normal gameplay zoom. The vanilla machine looks as though rain and occasional cleaning have worn the exposed surfaces while dirt has accumulated in seams and corners. Fine mechanical details break up the larger forms. Our vehicle still reads as several large, clean geometric shapes.

| Area | Observation and possible experiment |
| --- | --- |
| Platform and frame | The frame works, but its uninterrupted rectangular outline reinforces the simple deck shape. Try a varied structural profile, joints, mounting points and wear where the wood meets the metal. |
| Pump | A large rigid lever dominates a plain platform. The train moves while its apparent drive mechanism stays still. Animation feasibility is unproven and animation is not a priority. First see whether the supports, pivot and linkage can better explain the mechanism. |
| Cab | The panels have some relief but lack the fine texture and accumulated wear of the vanilla locomotive. Look for places where panels meet, water runs and hands or boots rub surfaces clean. |
| Roof | A realistic flat roof leaves a large blank area from Factorio's camera. The hatch, vents, pipes and light weathering still look like late additions. Design the roof around how those parts serve the cab and connect to one another. |
| Bogies and coupling arms | Shape and finish received less attention. The bogies visibly shift back and forth beneath the platform. The cause is unresolved. Compare against vanilla cargo-wagon bogies, then test lowering the deck slightly. A small glimpse of running gear may be enough. Check arms and wheel alignment separately. |
| Night lighting | Two headlight cones appear without visible lamps. Decide later whether to remove the beams, adjust them or model matching lights. No option has been selected. |

### Controls and first use

- **Explore a single On/Off toggle.** Three modes feel like a workaround. The dog already communicates two states clearly. Investigate combining Lay and Ghost so the driver can follow a blueprint or extend track with the same control. Decide how the engine recognizes the end of a planned line or a deliberate gap before changing this. A driver following ghosts should be able to stop without unexpectedly laying more track.
- **Explain the controls on first entry.** When a player first enters a Gromit Engine, show the current mode and how to change it. Suggested wording for the current controls is “Gromit Engine currently off. Press ‘N’ to cycle between build modes.” Use the actual saved mode and the player's configured key. If the controls become On/Off, update the prompt to describe the toggle. Decide whether to show it once per player or once per engine.

### What went wrong in the process

**Always render the dog and train body together.** The independent dog overlay passed mode-switch tests and looked plausible in selected screenshots, yet slid around the deck in motion. Position corrections never solved that convincingly. Baking each complete pose with the deck fixed it. Apply the same rule to future dog animation frames. The flying paw is intentionally independent.

We also skipped our existing grayscale proportion check when we combined previously approved assets. We started rendering all headings before noticing that the first dog was far too large. The accepted sleeping arrangement came from halving the dog and crate together, turning them about 70° counterclockwise from above and keeping them near the nose.

Next time, treat the assembled scene as a new design even if every part has been approved separately.

1. Make a cheap static grayscale view of the whole assembly at gameplay size. Check the side, nose and a diagonal where the pump overlaps the dog.
2. Compare with a vanilla locomotive on the same track. Agree on scale, spacing, silhouette and deck height before committing to materials.
3. Try a small set of headings in motion, including a reversing curve, a coupled wagon and a night scene. Watch for sliding parts, lighting without fixtures and sudden changes in occlusion.
4. Only then render all 256 headings per pose and run the full benchmarks.

The incremental approach otherwise worked well. Approving the sleeping composition, mode switch, practice flight, actual Lay timing and finally Ghost construction separately made it possible to tell which part needed attention.

## Engineering notes for the next session

- **Body and running gear.** [control.lua](control.lua) selects a complete sleeping or ready body sprite anchored to the existing locomotive. [data.lua](data.lua) retains native wheel and shadow layers. [couplers.lua](couplers.lua) tracks the rolling stock and draws the connected ends. The body and wheels still use different positioning paths. Investigate the remaining bogie motion with a frame-by-frame curve comparison before changing the artwork. Also check the placement preview, which may omit the scripted body.
- **Lighting.** The prototype copies the base locomotive. It clears `front_light_pictures` but the playtest still showed beams. Inspect the inherited light definitions separately from the visible lamp artwork.
- **Crate alignment.** [paw.lua](paw.lua) projects the ready crate rim using the selected body frame and its offset. Recalibrate it after any dog scale, deck height, camera or crate change. Use `/gromit-paw` in Lay or Ghost to isolate the flight. Toggle it off before judging real placement timing.
- **Timing.** At 0.2 tiles per tick a two-tile straight gives ten ticks per piece. Preserve four ticks out, one at the joint and four back at speed. The script anticipates the shared connection so late steering still works. A cold start can use a short follow-up flight. Never delay construction for the animation. The paw has no logistics network, inventory or battery.
- **Ghost limits.** The current build handles friendly normal-quality standard ground rails. It checks nearby ghosts and the connected end ahead. Both fork branches can share one landing. Blocked ghosts wait for clearance. Prepare landfill separately in Ghost mode. Avoid accidentally expanding this into a general-purpose blueprint builder.

### Evidence and limits

The isolated Lay comparison matched the original build ticks, rail geometry, speed and cargo changes across 45 placements. Of those, 43 lined up with the build tick and two used the short fallback. The Ghost scenario revived 18 rail pieces across seven setups, including a same-tick fork. It checked depleted cargo, a missing wagon, a tree blocker, a gap, foreign rails, a signal and a pole. These were scripted scenarios. Passing them did not establish smooth bogie motion, visual fidelity at night or live multiplayer behavior.

For a future pass, keep a short moving reference alongside the stills. The most useful comparison is the same train on the same route before and after one change. Start with wheel alignment and deck height because they affect the silhouette and crate position. Then revisit cab and frame detail. Preserve the approved paw tempo throughout.

## Handoff before publishing

The playable mod and the source art live in separate Git repositories in this workspace.

- In `mods/gromit-engine`, review the Lua files, locale, docs and graphics together. At wrap-up, `couplers.lua`, `paw.lua` and the graphics directory were untracked. A commit of tracked files alone would leave the mod incomplete.
- Review the older `body-*.png`, `nap.png` and `ready.png` before staging. The current renderer uses numbered `nap-*.png` and `ready-*.png` pages, plus the paw, shadows, bogies and couplers. Verify a clean checkout loads before excluding legacy files.
- In the separate `factorio-tools` repository, see `spritemill/vehicles/README.md`, `spritemill/vehicles/gromit_engine/`, `spritemill/examples/doodads/railway-dogs/` and `spritemill/tests/`. Preserve the Blender sources, render scripts and tests separately. The original feasibility note is in the workspace at `docs/gromit-rail-robot.md`.
- From SpriteMill, run `py -3 tests/check_gromit.py`, repeat with `--bend`, then run `py -3 tests/check_lay.py` and `py -3 tests/check_lay.py --ghost`. The historical Lay comparison depends on local baseline files under `.preview/gromit-engine/lay/`. Confirm the baseline exists before claiming a fresh comparison.
- Decide on version and changelog updates when preparing a release. This retrospective leaves both untouched.
