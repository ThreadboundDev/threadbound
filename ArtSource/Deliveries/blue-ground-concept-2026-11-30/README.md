# Blue ground concept — Tessera

**A proposal for review, not a delivery.** Six masks are rendered at native 256; the
full 47-mask set, the Godot `TileSet`, collision and the in-engine check are not built.
The accepted-looking `Assets/BlueBiome/Art/Ground/Tileset/` delivery is untouched.

## What it is

The Blue Biome floor as **one slab of slate, cut flush into large plates**. Four plates
per tile, about 128 px each, butted directly against each other: no mortar gutter, no
cobbles, no dressed kerb, no moss, no blossoms. The only modelling on the surface is a
one-pixel joint with a lit chisel edge on its down-light side.

The absence of cobbles, kerb, moss and blossoms is the point. The existing atlas is a
cobbled field ringed by a dressed kerbed band and a moss-and-blossom fringe; painting
that composition in slate with a 47-mask pipeline produced something that reads as a
version of it. This is a different composition on purpose, not a repaint.

It is deliberately austere: a quiet slab, not a lush floor. If the game wants the Life
that the reference atlas carries, this is the wrong direction and should be rejected.

## What holds it together

| Part | Decision |
| --- | --- |
| Plates | 2 × 2 jittered Voronoi seeds per tile, ±40 px, ≈ 128 px plates |
| Joint | 1 px at ramp step 1 (deep), not black; open most of the way and shut in diagonal runs, so plates butt where the stone is sound |
| Value | whole-plate value from one broad period-256 field, so plates group into regions instead of a checkerboard; neighbours differ by at most one step |
| Detail | two short chisel scars per tile, wrapped so a scar crossing a border finishes in the next tile |
| Cut face | 2 px ink, chipped 4 px cool lip, the plate's own value dropped three steps with 4 px saw grooves, 1 px seating line, 4 px seated shadow |
| Underside | no bright lip: the bottom edge is an undercut, so it does not read as a second walkable edge |

Body value, joints and scars are all pure functions of position with period 256 in both
axes. A solid-to-solid join is therefore the same material one pixel further in, which
is the seam guarantee the 47-mask set would inherit unchanged.

## Checks that were run

`concept_board.ts` asserts both of these and exits non-zero if either fails:

- **Palette:** every pixel of the six tiles is one of the eleven colours (eight-step body
  ramp + two lip steps + ink). No intermediate or stray bright colour anywhere.
- **No per-tile shading:** every pixel beyond the cut face equals the shared body field
  pixel for pixel, so no mask adds a vignette, gradient or tile-shaped shading.

Not run, and not claimed: 47-mask coverage, `.tres`, collision, Godot load/autotile,
paint test, or any in-scene look.

## The board

`concept_board.png`, everything at 1:1, no rescaling. Top block, left to right then
below: enclosed floor, top edge, convex corner, thin strip, concave corner (both sides
solid, diagonal empty), single block. Bottom: a 6 × 4 room painted from the same masks,
with a hole, a one-tile ledge and an isolated block, so the joins and both corner types
can be judged in context.

## If the direction is right

The mask geometry (`tiles.ts`), the `TileSet` writer (`tres.ts`) and the join/palette/
distinctness verifier (`verify.ts`) already exist in `tools/art/blue_ground_tileset/` and
do not depend on the cobble material. The full set is a material swap plus one build and
one verify run, not a new pipeline. If it is wrong, nothing here needs to be kept.

## How it was made

- `tools/art/blue_ground_tileset/tessera.ts` — the material.
- `tools/art/blue_ground_tileset/concept_board.ts` — the board and the two checks.

```bash
cd tools/art/blue_ground_tileset
bun ./concept_board.ts     # writes concept_board.png and prints the check results
```
