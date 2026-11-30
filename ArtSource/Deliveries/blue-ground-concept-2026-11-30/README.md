# Blue ground concept — Tessera

**A proposal for review, not a delivery.** The board renders six masks at native 256.
All 47 masks are rendered and checked by the verifier, but there is no Godot `TileSet`,
no collision and no in-engine check, and nothing is wired into a scene. The existing
`Assets/BlueBiome/Art/Ground/Tileset/` delivery is untouched, and none of this replaces
it until you say so.

## What it is

The Blue Biome floor as **one slab of slate, cut flush into large plates**. Four plates
per tile, about 128 px each, butted directly against each other: no mortar gutter, no
cobbles, no dressed kerb, no moss, no blossoms. The only modelling on the surface is a
one-pixel joint with a lit chisel edge on its down-light side.

The absence of cobbles, kerb, moss and blossoms is the point. The existing atlas is a
cobbled field ringed by a dressed kerbed band and a moss-and-blossom fringe, and the
ground set built earlier in this conversation reproduced that composition. This is a
different composition on purpose, not a repaint.

It is deliberately austere: a quiet slab, not a lush floor. If the game wants the Life
that the reference atlas carries, this is the wrong direction and should be rejected.

## What holds it together

| Part | Decision |
| --- | --- |
| Plates | 2 × 2 jittered Voronoi seeds per tile, ±40 px, ≈ 128 px plates |
| Joint | 1 px at ramp step 1 (deep), not black; open most of the way and shut in diagonal runs, so plates butt where the stone is sound and part where it is not |
| Value | whole-plate value from one broad period-256 field, so plates group into regions instead of a checkerboard; neighbours differ by at most one step |
| Detail | two short chisel scars per tile, wrapped so a scar crossing a border finishes in the next tile |
| Cut face | 2 px ink, chipped 4 px cool lip, the plate's own value two steps down with 4 px saw grooves, 2 px seating line, 4 px seated shadow |
| Concave corner | both sides solid and the diagonal empty: a two-step radial seat, under 22 px, with a wobbled edge so it is not a drawn disc |
| Underside | no bright lip: the bottom edge is an undercut, so it does not read as a second walkable edge |

Every body pixel is a function of position with period 256 in both axes. The cut face is
phase-shifted by one pixel so its 4 px and 8 px rhythms land inside a tile rather than on
the border; without that, every 256 px of walkable edge carried a one-pixel tone flip.

All mask-keyed shading is confined to the **first 24 px**: the cut face and the corner
seat. That is a rule, not a tuning: shading that reached further would sit against a join
on one side only, where its neighbour cannot carry the matching half, which is a seam
with a plausible excuse.

## Checks that were run

`verify_tessera.ts` renders all 47 masks and exits non-zero on any failure:

```text
board: 1568x1616 decoded, 0 off-palette pixels
PASS  47 masks, 256 px square, 10/10 colours used, 0 off-palette
      body: 2757677 pixels + 31408 solid-side border pixels, 0 deviations
      distinct: 47/47 images; 16 side patterns, so anything beyond the sides is the corner seat
      body joins: 2730 horizontal mean 0.37 (field p50 0.73, p95 2.69), 2762 vertical mean 1.39 (field p50 0.64, p95 3.99)
      cut face: 549 horizontal joins, mean 0.00 vs 2.66 (0.00x), hard 0.0% vs 2.0%, worst 0.0
      disclosed: full-span means 1.89 horizontal, 3.62 vertical - not scored, the span crosses rows where one tile owns an edge and the other does not
```

- **Palette:** every pixel of all 47 tiles, and of the saved board decoded back off disk,
  is one of the ten colours (seven-step body ramp + two lip steps + ink). All ten are used.
- **Body continuity is proven, not averaged.** Every border row or column whose side is
  solid must equal the shared body field *exactly*: 31,408 such pixels, zero deviations,
  plus 2,757,677 interior body pixels. Two solid tiles that meet are therefore the same
  material one pixel further in, and a seam would have to be a deviation.
- **Joins** are measured over 80 deterministic 10 × 10 painted grids, so only pairs a real
  paint job can produce are scored. Enumerating all 47 × 47 masks instead admits pairs no
  grid can produce — a tile with a solid south side beside one with an exposed south — and
  because the corner seat is mask-keyed, those pairs differ by a seat across the join. That
  reports a seam that cannot be painted.
- **The body join is compared with the field's own distribution**, not with a mean interior:
  plate interiors are flat, so "join mean ÷ interior mean" divides a structured row by a
  mostly-flat average. Horizontal joins measure 0.37, below the field's own median of 0.73.
  Vertical joins measure 1.39, between the median (0.64) and the 95th percentile (3.99) —
  the 255 → 0 row pair is simply a joint-dense row of the material.
- **The cut face is pixel-identical** across all 549 horizontal joins where both tiles own
  a top edge: mean 0.00, worst 0.0.
- **47 real images.** With the corner seat removed, the corner bits did nothing and the 47
  masks collapsed to 16 distinct images; 16 side patterns is what the surface itself
  carries, and the corner seat is what distinguishes the corner states.

Not run, and not claimed: `.tres`, collision boxes, Godot load or autotile, a paint test,
a 0.5-scale in-engine look, or any scene adoption. The board was not viewed in-engine;
it was judged as a PNG.

## The board

`concept_board.png`, everything at 1:1, no rescaling. Top block, left to right then
below: enclosed floor, top edge, convex corner, thin strip, concave corner (both sides
solid, diagonal empty), single block. Bottom: a 6 × 4 room painted from the same masks,
with a hole, a one-tile ledge and an isolated block, so the joins and both corner types
can be judged in context.

## If the direction is right

Mask geometry (`tiles.ts`), the `TileSet` writer (`tres.ts`) and the join methodology in
`verify.ts` are reusable, but a 47-mask build is **not** a one-line swap: `build.ts`
imports the cobble field and the moss pass, and `verify.ts` asserts the coping band width
and reads its layout fields. It needs a new build entry point and a verify variant
alongside the existing ones. Call it one build entry, one verify variant, one Godot
check — not "a material swap".

## How it was made

- `tools/art/blue_ground_tileset/tessera.ts` — the material.
- `tools/art/blue_ground_tileset/concept_board.ts` — the board.
- `tools/art/blue_ground_tileset/verify_tessera.ts` — the checks.

```bash
cd tools/art/blue_ground_tileset
bun ./concept_board.ts     # writes concept_board.png
bun ./verify_tessera.ts    # prints the checks above
```
