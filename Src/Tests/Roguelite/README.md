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

The scene has named collision shapes under `Geometry`, a swim polygon under `Volumes`, and an empty `Paint` node for aligned art. The `BlockoutBackdrop` group contains the temporary cave mouth, spillway, and dock landmarks. Use the terrain's highlighted edges as the standing surfaces. The spawn markers and dock threshold stay separately editable as you paint.

The full-size reference is 6,390 × 1,950 pixels. Its top-left is Godot position `(-240, -330)`. Set a `Sprite2D` under `Paint` to that position with **Centered** off to align a full-canvas export. Toggle the placeholder background and terrain visuals to review the painting against live collision.

## Verification

Run `tools/environment/verify_roguelite_playtest.gd` with Godot's `--script` option to check both encounter modes, retries, enemy damage, and the dock handoff. Run it with a renderer and pass an output directory after `--` to capture the playtest and regenerate the Krita reference.
