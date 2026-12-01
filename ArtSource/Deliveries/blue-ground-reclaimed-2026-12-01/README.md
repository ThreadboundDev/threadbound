# Blue ground concept — Reclaimed

**A proposal for review, not a delivery.** The board renders six masks at native 256, a
painted room at 1:1, the same room at half size, and two 2:1 crops of the edge. All 47 masks
are rendered and checked, but there is no Godot `TileSet`, no collision and no in-engine
check, and nothing is wired into a scene. `Assets/BlueBiome/Art/Ground/Tileset/` and the
earlier Tessera proposal are untouched.

## What it is

The Blue Biome floor built the way the Chamber of the First Weave is built: **rock, brass,
growth**. Dark fractured bedrock, a bronze rail along every exposed edge, brass still running
in some of the joints, moss silted into others, ferns rooted in the stone, and a hedge of
ferns and moss spilling over the lip on all four sides.

The point is that it is not austere. Tessera was a quiet slab; this is the opposite answer to
the same problem, and only one of the two should survive.

## How it answers the chamber, and where it deliberately differs

The chamber's floor is a dark rock plane held by a metal frame, with the cave growing back
over it. That is the whole recipe, and this floor is that recipe applied to the Blue Biome:

| Chamber | Reclaimed |
| --- | --- |
| Dark rock floor | Cool blue-slate bedrock, fractured into angular slabs with chiselled joints |
| Bronze frame with clamps and cast corners | An 18 px bronze rail on **every** exposed edge: worn rim, 11 px of lit brass, verdigris channel, clamps every 128 px, cast plate at every convex corner |
| The cave growing back | A hedge over the lip on all four sides, vines down the face, moss in the damp joints, ferns rooted in the slabs |
| Warm gold against cold stone | Warm brass on every side, brass veins in the joints, blossom in the hedge |

It **does** frame each platform — that is the chamber's structure, and it is the one thing
worth carrying over. What it does not copy is Chase's reference atlas: that is a cobbled field
inside a pale dressed kerb with a continuous moss-and-blossom fringe. Here the stone is large
bedrock with its own fractures, the frame is dark bronze rather than pale stone, and the
growth is clumped rather than a border. No cobbles, no kerb, no continuous fringe.

## What holds it together

| Part | Decision |
| --- | --- |
| Rock | Nine uneven slabs per tile, roughly 60–110 px, on a period-256 lattice whose vertices avoid the tile border; about half the slabs carry a short fracture that runs out of the face, and all of them carry broad painted grain and embedded pebbles |
| Joints | 1 px of near-black, with a lit crest on the up-light side and a shadowed chamfer on the other; crest and chamfer are tight so the slabs read as broken planes rather than rounded pebbles |
| Brass in the stone | Veins in the joints where the old thread still runs, and moss where the cave is damp |
| Growth in the stone | Five ferns rooted in the slabs (mid-green, so they read against the rock), moss in the damp joints, two vines off the lip and down the face |
| Rail | One 18 px profile on every exposed side: ink, worn rim, 11 px of warm brass with the clamps and the thread in it, a verdigris channel, then a seated shadow into the stone. Only the light ramp changes per side — full on the north, one step down on the sides, three on the south — so the frame is the same fitting all the way round |
| Clamps | A raised fitting every 128 px, with a rivet, on every side; they never cover the rim |
| Corner fittings | A cast plate at every convex corner, 24 px, with a raised boss and a rivet |
| Inside corners | An elbow brace inset 6 px, so neither arm touches a solid join |
| Hedge | Four clumps per edge, period 256, at uneven spacing and depth (24–42 px) with clear brass showing between them; leaf mass with a lit crown, a mid body and a dark skirt, fern fronds, one strand, one blossom on some clumps. Drawn once and turned for each exposed side, so the growth is identical wherever it appears |

## Rules that are enforced, not intended

- **The body is one field.** Every interior pixel is a function of position with period 256
  in both axes. Two solid tiles that meet are the same material one pixel further in. The one
  permitted deviation is a growth mark inside the growth's reach, and that is counted, not
  waved through.
- **The growth cannot break the outline.** Two pixels of ink along every exposed edge, all
  26,624 of them, on all four sides, and the rim is drawn back over the growth. Leaf tips
  cross the rim; they never cross the ink.
- **Growth never touches a tile border.** A blob or leaf the border would cut is not drawn at
  all, because the next tile owns the same layout, not the continuation of this one. 43,637
  marks are drawn, none within 3 px of a side and none further than 72 px in from its edge.
- **The edge continues across a tile border.** The rail's clamps and the thread repeat on 128
  and the hedge on 256, and every tuft is kept clear of the border: 63 border column pairs
  across nine rows, every one of them 0.0.
- **The band ends where the frame turns.** Where a side face meets a perpendicular face from
  the next tile, the two rails form an L and the square inside it is floor. The band is not
  faded into the rock to hide that: it is the frame turning a corner, and the check prints its
  step (119 across the face, against 57 on that same join's own joints) rather than asserting
  it away.

## Checks that were run

`verify_reclaimed.ts` renders all 47 masks and exits non-zero on any failure:

```text
PASS  47 masks, 256 px square, 24/24 colours used, 0 off-palette, 0 transparent
      body: 2635808 interior + 26656 solid-side border pixels, 0 deviations, 86% of the set; 43637 growth marks on the floor, 0 cut by a border
      distinct: 47/47 images; 16 side patterns, so everything beyond the sides is a corner fitting or an elbow brace
      silhouette: 26624 edge pixels, 0 not ink; 0 of 13104 rim pixels left dark
      edge run: 8 tiles, 63 border pairs over 9 rows, worst step 0.0 vs that row's p99 57.0 (row 26)
      face end: across the shoulder join the face's 27 columns step up to 119 (27 of them over 12), while the same join elsewhere steps up to 57 on its own joints
      board: 1568x2160 decoded, 0 off-palette pixels
      tiles are 4.0% brass, 6.6% growth, 88.5% stone, 0.9% ink
```

- **Palette:** 24 colours, every one used, and every pixel of all 47 tiles and of the board
  decoded back off disk is one of them. Nothing is antialiased, so this is exact.
- **Body continuity is proven, not averaged.** Every interior pixel away from the band, the
  corner fittings and the growth is the shared body field exactly: 2,635,808 pixels. Every
  border row or column whose side is solid is the shared field exactly too: 26,656 pixels.
  That covers 86% of the set; the remaining 14% are the edge band, the corner fittings and the
  braces, which are keyed to the mask by design and checked by the distinctness and edge-run
  gates instead.
- **47 real images.** The masks differ only in which inside corners are empty, so the elbow
  brace is what makes them different images. It is the reason a 47-mask set is worth building
  here at all.
- **The edge run is measured with the image's real stride.** Eight top-edge tiles are laid side
  by side, and the join is measured on nine rows through the hedge and the rail — 63 border
  column pairs. Every one steps 0.0, against an interior 99th percentile of up to 57.0 on the
  same row. The growth's own leaf edges are far busier than the join.
- **The silhouette is checked on all four sides**, not just the top: 26,624 ink pixels and
  13,104 rim pixels.

### Composition, measured

The last review measured the chamber atlas at roughly 12% gold and 12% green across its whole
sheet, and asked for that weight. This is where the proposal lands:

| | brass | growth | stone |
| --- | --- | --- | --- |
| The 47 tiles | 4.0% | 6.6% | 88.5% |
| The painted room | 6.0% | 11.3% | 81.2% |

The room is the number to judge, because a room is mostly interior floor: the frame and the
hedge only exist where a platform ends, so the share rises as the platforms get smaller. The
tile average sits lower than the chamber's sheet because a chamber tile is small enough for
its frame to be a quarter of the tile, while at 256 this is an 18 px rim — a rail, not a wall.
Heavier than this reads as a gilded border rather than bronze holding stone, which is the
failure mode on the other side of austerity.

## The board

`concept_board.png`, no rescaling except where noted.

- **Panel A**, six masks at 1:1: enclosed floor, top edge, convex corner, thin strip, an
  interior tile whose north-west diagonal is empty, and a single block.
- **Panel B**: a 6 × 4 room painted from the same masks, with a floating slab, an isolated
  tile, and a one-tile shaft through the floor.
- **Panel C**: the same room at half size, to judge readability at gameplay zoom.
- **Panel D**: two 2:1 crops — a top edge, and a convex corner — where the rail and the hedge
  actually live.

## If the direction is right

`tiles.ts` (mask geometry), `tres.ts` (the `TileSet` writer) and the join methodology are
reusable, but this is **not** a one-line swap: `build.ts` imports the old cobble field and
moss pass, and `verify.ts` asserts the old coping band. It needs a build entry point and a
verify variant alongside them, then a 47-mask build, a `.tres`, full-box collision on every
mask, and a Godot load check.

Not run, and not claimed: `.tres`, collision boxes, a Godot load or autotile check, a paint
test, an in-engine look, or any scene adoption. The board was judged as a PNG, not in game. The
floor repeats every 256 px by construction — a 47-mask set has one image per mask — so a large
open platform will show the same slab arrangement every two tiles at 128 px. That is the cost
of the tile count, not an accident; decals or a second body variant would be the next step if
it bothers in engine.

## How it was made

- `tools/art/blue_ground_tileset/reclaimed.ts` — the material.
- `tools/art/blue_ground_tileset/reclaimed_board.ts` — the board.
- `tools/art/blue_ground_tileset/verify_reclaimed.ts` — the checks.

```bash
cd tools/art/blue_ground_tileset
bun ./reclaimed_board.ts   # writes concept_board.png
bun ./verify_reclaimed.ts  # prints the checks above
```
