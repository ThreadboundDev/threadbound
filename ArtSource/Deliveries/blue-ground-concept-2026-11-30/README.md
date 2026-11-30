# Blue ground concept — Tessera

**A proposal for review, not a delivery.** The board renders six masks at native 256.
All 47 masks are rendered and checked by the verifier, but there is no Godot `TileSet`,
no collision and no in-engine check, and nothing is wired into a scene. The existing
`Assets/BlueBiome/Art/Ground/Tileset/` delivery is untouched.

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
| Concave corner | both sides solid and the diagonal empty: a two-step radial seat, ~44 px, with a wobbled edge so it is not a drawn disc. This is the only mask-keyed shading |
| Underside | no bright lip: the bottom edge is an undercut, so it does not read as a second walkable edge |

Body value, joints and scars are pure functions of position with period 256 in both
axes. The cut face is phase-shifted by one pixel so its 4 px and 8 px rhythms land
inside a tile rather than on the border; without that, every 256 px of walkable edge
carried a one-pixel tone flip.

## Checks that were run

`verify_tessera.ts` renders all 47 masks and exits non-zero on any failure. Latest run:

```text
PASS  47 masks, 256 px square, 10/10 palette colours used, 0 off-palette
      body: 2728665 pixels and 29000 solid-side border pixels checked, 0 deviations
      distinct: 47/47 images
      joins: 952 legal pairs; body mean 0.65 vs 0.84 interior (0.77x), hard 1.7% vs 2.2% (0.77x)
      joins: cut face over 40 joins, mean 0.00 vs 3.05 interior, hard 0.0% vs 2.1%
      board: 1568x1616 decoded, 0 off-palette pixels
```

- **Palette:** every pixel of all 47 tiles, and of the saved board decoded back off disk,
  is one of the ten colours (seven-step body ramp + two lip steps + ink). Ten of ten are
  used; there is no unused colour in the table.
- **No per-tile shading:** every pixel beyond the cut face equals the shared body field,
  and so does every border row or column whose side is solid. The concave-corner seat is
  excluded by name, not by weakening the check.
- **47 real images:** with the corner seat removed, the corner bits did nothing and the
  47 masks collapsed to 16 distinct images. That is why the seat exists.
- **Joins, measured the way `tools/art/blue_ground_tileset/verify.ts` measures them:**
  952 legal pairs, join mean and hard-pixel rate against the same material's own interior
  steps over the same rows, with the shipped 1.25x / 1.5x limits. The body join is
  *quieter* than the interior (0.77x). The cut face is pixel-identical across all 40
  band joins. Body sampling starts 54 px in from each end, beyond the corner seat's
  reach, because two tiles with different corner states are meant to differ there.

Not run, and not claimed: `.tres`, collision boxes, Godot load or autotile, a paint
test, a 0.5-scale in-engine look, or any scene adoption.

## The board

`concept_board.png`, everything at 1:1, no rescaling. Top block, left to right then
below: enclosed floor, top edge, convex corner, thin strip, concave corner (both sides
solid, diagonal empty), single block. Bottom: a 6 × 4 room painted from the same masks,
with a hole, a one-tile ledge and an isolated block, so the joins and both corner types
can be judged in context.

## If the direction is right

Mask geometry (`tiles.ts`), the `TileSet` writer (`tres.ts`) and the join methodology in
`verify.ts` are reusable, but a 47-mask build is **not** a one-line swap: `build.ts`
imports the cobble field and the moss pass, and `verify.ts` asserts the coping band
width and reads its layout fields. It needs a new build entry point and a verify variant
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
