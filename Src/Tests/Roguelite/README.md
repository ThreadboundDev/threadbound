# Blue Shore Roguelite Playtest

Open `blue_roguelite_playtest.tscn` in Godot and press **F6**. The scene uses the Threadborne's existing movement, grapple, swimming, and attacks. **R** starts a fresh attempt. **B** restarts in the other encounter mode so you can try the same route with placed enemies or escalating spawns.

## Route

The west landing gives you room to warm up. Follow the lower pier, take the upper gantries for an aerial approach, or dive through the pier gap for a cache that restores health and AP. Swim east from the cache to reach a dry pocket and a ramp back to the dock approach.

Roaming pressure starts where the landing gives way to the pier. It increases from three to five active enemies, with shorter gaps between arrivals. Enemies enter at spaced markers. Enemies far behind free a slot as you move on. Crossing into the east dock ends roaming pressure and starts a single fight with a larger Bell. Beat it to finish the attempt.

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
