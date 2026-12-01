# Blue ground concept — Reclaimed

**A proposal for review, not a delivery.** The board renders six masks at native 256 and a
painted room at 1:1 and at half size. All 47 masks are rendered and checked, but there is
no Godot `TileSet`, no collision and no in-engine check, and nothing is wired into a scene.
`Assets/BlueBiome/Art/Ground/Tileset/` and the earlier Tessera proposal are untouched.

## What it is

The Blue Biome floor built the way the Chamber of the First Weave is built: **rock, brass,
growth**. Dark fractured bedrock, a bronze rail pinned along the walkable edge, brass still
running in some of the joints, moss silted into others, ferns rooted in the stone, and a
hedge of ferns and moss spilling out of the lip and down the face.

The point is that it is not austere. The Tessera proposal was a quiet slab; this is the
opposite answer to the same problem, and only one of the two should survive.

It is also not the reference atlas. That atlas is a cobbled field inside a dressed kerb with
a moss-and-blossom fringe. This has no cobbles, no kerb, no perimeter frame per platform
and no continuous hedge: the rock is large fractured bedrock with its own folds and
inclusions, the brass is a rail with clamps and cast corner fittings plus veins in the
joints, and the growth is clumped, not a border.

## What holds it together

| Part | Decision |
| --- | --- |
| Rock | Nine uneven slabs per tile, 56–104 px, on a period-256 lattice whose breaks avoid the tile border; each slab is split by one fold into two planes and carries broad painted grain plus embedded pebbles |
| Joints | 1 px of near-black, with a lit crest on the up-light side and a shadowed chamfer on the other |
| Brass in the stone | Veins in the joints where the old thread still runs, and a riveted clamp across a joint on some vertices |
| Growth in the stone | Five small ferns rooted in the slabs, moss in the damp joints, and two vines off the lip and down the face |
| Rail | Ink, a cool worn rim, a specular line, the bronze face, a verdigris channel with the thread still lying in it, then the dark body: 18 px deep on a top edge |
| Clamps | A raised fitting every 128 px, with a rivet; they never cover the rim |
| Corner fittings | A cast plate at every convex corner, 26 px, with a raised boss and a rivet |
| Inside corners | An elbow brace inset 6 px, so neither arm touches a solid join |
| Cut ends | A light brass strap, 6 px, so a floating block reads as a ledge rather than a framed picture |
| Underside | Dark bronze under a seated shadow, with no pale rim: mass, not a second walkable surface |
| Hedge | Four clumps per tile, period 256: leaf mass with a lit crown, a mid body and a dark skirt, fern fronds, one strand, one blossom on some clumps |

## Rules that are enforced, not intended

- **The body is one field.** Every interior pixel is a function of position with period 256
  in both axes. Two solid tiles that meet are the same material one pixel further in.
- **Nothing mask-keyed touches a join.** The edge band, the corner plate and the elbow
  brace are all keyed to an exposed side or to a corner, and the brace is inset so that it
  clears every solid side. The growth hangs from an exposed top edge only, and no tuft or
  vine reaches a tile border.
- **The walkable line never breaks.** Rows 0–1 are ink on every exposed top edge, all 6,552
  of them, and the rim is drawn back over the growth. Leaf tips cross the rim; they never
  cross the ink.
- **The edge continues across a tile border.** The rail's clamps and the thread repeat on
  128, the hedge on 256, and every tuft is kept clear of the border, so a run of ledges has
  no step at a join.

## Checks that were run

`verify_reclaimed.ts` renders all 47 masks and exits non-zero on any failure:

```text
PASS  47 masks, 256 px square, 24/24 colours used, 0 off-palette, 0 transparent
      body: 2487496 interior pixels + 26656 solid-side border pixels, 0 deviations
      distinct: 47/47 images; 16 side patterns, so everything beyond the sides is a corner fitting or an elbow brace
      walkable line: 6552 silhouette pixels, 0 not ink; 0 of 3276 crown pixels left dark
      edge run: 8 tiles, worst border step 0.0 vs interior p99 89.3 (n=2040)
      growth: 8.4% of a top-edge tile, 0 pixels above the ink
      board: 1568x2160 decoded, 0 off-palette pixels
```

- **Palette:** 24 colours, every one used, and every pixel of all 47 tiles and of the board
  decoded back off disk is one of them. Nothing is antialiased, so this is exact.
- **Body continuity is proven, not averaged.** Every interior pixel away from the band, the
  corner fittings and the growth is the shared body field exactly: 2,487,496 pixels. Every
  border row or column whose side is solid is the shared field exactly too: 26,656 pixels.
  A seam would have to be a deviation, and there are none.
- **47 real images.** The masks differ only in which inside corners are empty, so the elbow
  brace is what makes them different images. It is the reason a 47-mask set is worth
  building here at all.
- **The edge run is measured, not assumed.** Eight top-edge tiles are laid side by side and
  all 2,040 adjacent column pairs are compared. The seven pairs that fall on a tile border
  step 0.0, against an interior 99th percentile of 89.3 — the growth's own leaf edges are
  far busier than the join.
- **Growth is bounded.** No green pixel sits above the silhouette ink, so the growth cannot
  soften the platform's outline.

Not run, and not claimed: `.tres`, collision boxes, a Godot load or autotile check, a paint
test, an in-engine look, or any scene adoption. The board was judged as a PNG, not in game.

## The board

`concept_board.png`, no rescaling except where noted.

- **Panel A**, six masks at 1:1: enclosed floor, top edge, convex corner, thin strip, an
  interior tile whose north-west diagonal is empty, and a single block.
- **Panel B**: a 6 × 4 room painted from the same masks, with a floating slab, an isolated
  tile, and a one-tile shaft through the floor.
- **Panel C**: the same room at half size, to judge readability at gameplay zoom.

## If the direction is right

`tiles.ts` (mask geometry), `tres.ts` (the `TileSet` writer) and the join methodology are
reusable, but this is **not** a one-line swap: `build.ts` imports the old cobble field and
moss pass, and `verify.ts` asserts the old coping band. It needs a build entry point and a
verify variant alongside them, then a 47-mask build, a `.tres`, full-box collision on every
mask, and a Godot load check.

## How it was made

- `tools/art/blue_ground_tileset/reclaimed.ts` — the material.
- `tools/art/blue_ground_tileset/reclaimed_board.ts` — the board.
- `tools/art/blue_ground_tileset/verify_reclaimed.ts` — the checks.

```bash
cd tools/art/blue_ground_tileset
bun ./reclaimed_board.ts   # writes concept_board.png
bun ./verify_reclaimed.ts  # prints the checks above
```
