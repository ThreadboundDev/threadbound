# Blue Shore Roguelite Playtest

Open `blue_roguelite_playtest.tscn` in Godot and press **F6**. The scene uses the Threadborne's existing movement, grapple, swimming, and attacks.

- **+ / −** adjust spawn speed from **0.5× to 3×** during an attempt. The HUD shows the current rate.
- **P** pauses or resumes spawning and its timer while play continues. The normal game pause also freezes spawning.
- **R** restarts the attempt at the selected speed. **B** switches between escalating spawns and the placed-enemy comparison.

## Route

Start on the west landing. Follow the lower pier, take the upper gantries for an aerial approach, or dive through the pier gap for a cache that restores health and AP. Swim east from the cache to reach a dry pocket and a ramp back to the dock approach.

Escalating spawns start on the landing and continue through the dock fight and after the Bell falls. The live roaming cap grows from three to five. When it fills, an incoming enemy takes the place of one farther away. Crossing into the east dock also starts the larger Bell fight.

Bamboo Battle 1 plays across the shore. The soundtrack crossfades to Bamboo Battle 2 at the dock and returns to the first track when you restart.

| Enemy | Cue and attack |
| --- | --- |
| Purple flyer | Hovers, locks an aim line, then fires along it. Leave the line or put a solid surface between you and the flyer. |
| Coral bumper | Winds up, then charges along its platform. Jump the charge or use its recovery to strike. |
| Gold Bell | Rings before sending a pulse along the ground on both sides. Leave the floor during the pulse. |

## Krita Guide

The scene has named collision shapes under `Geometry` and aligned art under `Paint`. The painted ledges are one-way platforms. The lower pier uses the existing Blue plank decks, and `Volumes` carries the reflective lake and the dry ramp pocket. The Blue Village cliffs and buildings scroll separately behind the paint.

The editable source is [Blue Shore Roguelite](../../../ArtSource/BlueBiome/Krita/Blue_Shore_Roguelite.kra). Hide its `Reff` layer for the transparent runtime export at [blue_shore_paint.png](../../../Assets/BlueBiome/Art/Roguelite/blue_shore_paint.png). The canvas is 6,390 × 1,950 pixels with its top-left at Godot position `(-240, -330)`. Keep that position and leave **Centered** off when replacing the texture. The `BlockoutBackdrop` group and terrain outlines are available for layout review.

## Verification

Run `tools/environment/verify_roguelite_playtest.gd` with Godot's `--script` option to check both encounter modes, retries, enemy damage, and the dock handoff. Run it with a renderer and pass an output directory after `--` to capture the playtest and regenerate the Krita reference.

## Playtest Feedback

December 9 playtest. Chase reported that spawning stopped at about 42 seconds and the current moveset felt weak under sustained pressure. Use the speed control to compare how the same kit feels at different rates in the next playtest. Moveset changes are a separate design decision.
