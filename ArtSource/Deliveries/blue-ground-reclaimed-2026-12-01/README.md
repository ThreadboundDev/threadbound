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
| The cave growing back | A hedge over the lip on all four sides, vines down the face, moss in the damp joints, eight fern rosettes on every tile's floor |
| Warm gold against cold stone | Warm brass on every side, brass veins in the joints, blossom in the hedge |

It **does** frame each platform — that is the chamber's structure, and it is the one thing
worth carrying over. What it does not copy is Chase's reference atlas: that is a cobbled field
inside a pale dressed kerb with a continuous moss-and-blossom fringe. Here the stone is large
bedrock with its own fractures, the frame is dark bronze rather than pale stone, and the
growth is clumped rather than a border. No cobbles, no kerb, no continuous fringe.

## What holds it together

| Part | Decision |
| --- | --- |
| Rock | Nine uneven slabs per tile, roughly 60–110 px, on a period-256 lattice whose vertices avoid the tile border; about half the slabs carry a short fracture that runs out of the face, and all of them carry broad painted grain strong enough to move a face through three values, plus embedded pebbles |
| Joints | 1 px of near-black, with a lit crest on the up-light side and a shadowed chamfer on the other; crest and chamfer are tight so the slabs read as broken planes rather than rounded pebbles |
| Brass in the stone | Veins in the joints where the old thread still runs, and moss where the cave is damp |
| Growth in the stone | Eight fern rosettes per tile rooted in the slab faces: six to eight curved fronds each, a dark root, a mid-green stem and lit tips, sized from 10 to 26 px so the floor reads as ground cover rather than a pattern of identical plants. Plus moss in the damp joints and two vines off the lip and down the face |
| Rail | One 18 px profile on every exposed side: ink, worn rim, 11 px of warm brass with the clamps and the thread in it, a verdigris channel, then a seated shadow into the stone. Only the light ramp changes per side — full on the north, one step down on the sides, three on the south — so the frame is the same fitting all the way round |
| Clamps | A raised fitting every 128 px, with a rivet, on every side; lighter than the rail it sits on, so it reads as clamped over the band rather than a notch cut in it |
| Corner fittings | A cast plate at every convex corner, 24 px, with a raised boss and a rivet, drawn **under** the hedge: the frame is what the cave grew back over, so a clump may bury a plate, never the reverse |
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
  across nine rows, the worst of them stepping 18.0 against that row's own interior p99 of
  74.0. The join is quieter than the material either side of it.
- **The band ends where the face ends.** Where a side face meets a perpendicular face from the
  next tile, the two rails form an L and the square inside it is floor; where the platform
  instead steps back, the band is cut against plain stone. The band is not faded into the rock
  to hide either case. The check prints the step rather than asserting it away: 101 across the
  face's columns, against 39 on that same join's own joints.
- **The frame is under the growth.** A corner plate is drawn before the hedge, so 466 growth
  pixels survive inside the plate's 24 × 24 footprint on a convex corner. Drawn after, it
  would punch a straight-edged hole in the foliage — that is a gate, not a note.

## Checks that were run

`verify_reclaimed.ts` renders all 47 masks and exits non-zero on any failure:

```text
PASS  47 masks, 256 px square, 24/24 colours used, 0 off-palette, 0 transparent
      body: 2635808 interior + 26656 solid-side border pixels, 0 deviations, 86% of the set; 43442 growth marks on the floor, 0 cut by a border
      distinct: 47/47 images; 16 side patterns, so everything beyond the sides is a corner fitting or an elbow brace
      silhouette: 26624 edge pixels, 0 not ink; 0 of 13104 rim pixels left dark
      edge run: 8 tiles, 63 border pairs over 9 rows, worst step 18.0 vs that row's p99 74.0 (row 34)
      face end: across the shoulder join the face's 27 columns step up to 101 (27 of them over 12), while the same join elsewhere steps up to 39 on its own joints
      fittings: 466 growth pixels survive inside the corner plate's 24x24 footprint
      board: 1568x2160 decoded, 0 off-palette pixels
      tiles are 3.8% brass, 8.8% growth, 86.6% stone, 0.9% ink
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
  13,104 rim pixels. Ink is stroked last, so that gate proves no side was skipped rather than
  proving the ink is there because of the drawing; the rim gate behind it is the one that can
  catch a rim overwritten by the wrong thing.
- **The frame is under the growth**, and the check can see it: 466 growth pixels inside a
  corner plate's footprint. Drawing the plate after the hedge drops that to zero.

### Composition, measured

A review measured the chamber atlas at roughly 12% gold and 12% green across its whole sheet
and asked for that weight. This is where the proposal lands:

| | brass | growth | stone |
| --- | --- | --- | --- |
| The 47 tiles | 3.8% | 8.8% | 86.6% |
| The painted room | 5.5% | 13.7% | 79.2% |
| One plain interior tile | — | 2.5% | — |

The room carries more green than the chamber's sheet and less gold, and that is the intended
shape of the answer. Green is what was missing: a plain tile used to be 0.6% growth with one
flat colour covering 42% of its face, and it is now 2.5% growth over four values that each
stay under 30%. Gold is a rail on every side, 18 px deep, which is *thicker per edge* than
the chamber's frame on its smaller tiles; the chamber's higher gold share comes from its
tiles being nearly half frame, and matching that at 256 would be a gilded border rather than
bronze holding stone.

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
open platform shows the same slab arrangement and the same fern constellation every two tiles
at 128 px. The ferns make that repeat easier to notice than bare stone did; they are also what
makes the floor read as inhabited. If it bothers in engine the fix is decals or a second body
variant, not fewer plants.

## How it was made

- `tools/art/blue_ground_tileset/reclaimed.ts` — the material.
- `tools/art/blue_ground_tileset/reclaimed_board.ts` — the board.
- `tools/art/blue_ground_tileset/verify_reclaimed.ts` — the checks.

```bash
cd tools/art/blue_ground_tileset
bun ./reclaimed_board.ts   # writes concept_board.png
bun ./verify_reclaimed.ts  # prints the checks above
```
