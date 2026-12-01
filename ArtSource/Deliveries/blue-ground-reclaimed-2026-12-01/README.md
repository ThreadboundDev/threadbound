# Blue ground concept — Reclaimed

**A proposal for review, not a delivery.** The board renders six masks at native 256 and a
painted room at 1:1 and at half size. All 47 masks are rendered and checked, but there is
no Godot `TileSet`, no collision and no in-engine check, and nothing is wired into a scene.
`Assets/BlueBiome/Art/Ground/Tileset/` and the earlier Tessera proposal are untouched.

## What it is

The Blue Biome floor built the way the Chamber of the First Weave is built: **rock, brass,
growth**. Dark fractured bedrock, a bronze rail along the walkable edge, brass still running
in some of the joints, moss silted into others, ferns rooted in the stone, and a hedge of
ferns and moss spilling over the lip.

The point is that it is not austere. Tessera was a quiet slab; this is the opposite answer to
the same problem, and only one of the two should survive.

## How it answers the chamber, and where it deliberately differs

The chamber's floor is a dark rock plane held by a metal frame, with the cave growing back
over it. That is the whole recipe, and this floor is that recipe applied to the Blue Biome:

| Chamber | Reclaimed |
| --- | --- |
| Dark rock floor | Cool blue-slate bedrock, fractured into angular slabs with chiselled joints |
| Bronze frame with clamps and cast corners | Bronze rail along every exposed edge: worn rim, lit face, verdigris channel, clamps every 128 px, cast plate at every convex corner |
| The cave growing back | Hedge over the lip, vines down the face, moss in the damp joints, ferns rooted in the slabs |
| Warm gold against cold stone | Eight pixels of warm brass on the rail's lit face, brass veins in the joints, blossom in the hedge |

It **does** frame each platform — that is the chamber's structure, and it is the one thing
worth carrying over. What it does not copy is Chase's reference atlas: that is a cobbled
field inside a pale dressed kerb with a continuous moss-and-blossom fringe. Here the stone is
large bedrock with its own fractures, the frame is dark bronze rather than pale stone, and
the growth is clumped rather than a border. No cobbles, no kerb, no continuous fringe.

## What holds it together

| Part | Decision |
| --- | --- |
| Rock | Nine uneven slabs per tile, roughly 60–110 px, on a period-256 lattice whose vertices avoid the tile border; about half the slabs carry a short fracture that runs out of the face, and all of them carry broad painted grain and embedded pebbles |
| Joints | 1 px of near-black, with a lit crest on the up-light side and a shadowed chamfer on the other; the crest and chamfer widths were tightened so the slabs read as broken planes rather than rounded pebbles |
| Brass in the stone | Veins in the joints where the old thread still runs |
| Growth in the stone | Five small ferns rooted in the slabs, moss in the damp joints, two vines off the lip and down the face |
| Rail | Ink, a cool worn rim, a specular line, eight pixels of warm brass, a verdigris channel with the thread still lying in it, then the dark body: 18 px deep on a top edge |
| Clamps | A raised fitting every 128 px, with a rivet; they never cover the rim |
| Corner fittings | A cast plate at every convex corner, 24 px, with a raised boss and a rivet |
| Inside corners | An elbow brace inset 6 px, so neither arm touches a solid join |
| Cut ends | A light brass strap, 5 px, so a floating block reads as a ledge rather than a framed picture |
| Underside | Dark bronze under a seated shadow, with no pale rim: mass, not a second walkable surface |
| Hedge | Five clumps per tile, period 256, at uneven spacing and depth: leaf mass with a lit crown, a mid body and a dark skirt, fern fronds, one strand, one blossom on some clumps |

## Rules that are enforced, not intended

- **The body is one field.** Every interior pixel is a function of position with period 256
  in both axes. Two solid tiles that meet are the same material one pixel further in.
- **The growth cannot break the outline.** Rows 0–1 are ink on every exposed top edge, all
  6,552 of them, and the rim is drawn back over the growth. Leaf tips cross the rim; they
  never cross the ink.
- **Growth never touches a tile border.** A blob or leaf the border would cut is not drawn at
  all, because the next tile owns the same layout, not the continuation of this one. 79,842
  marks are drawn and none is within 4 px of a side.
- **The edge continues across a tile border.** The rail's clamps and the thread repeat on
  128 and the hedge on 256, and every tuft is kept clear of the border, so a run of ledges
  has no step at a join: 63 border column pairs across nine rows, every one of them 0.0.
- **The band ends where the frame turns.** Where a side face meets a perpendicular face from
  the next tile, the two rails form an L and the square inside it is floor. The band is not
  faded into the rock to hide that: it is the frame turning a corner, and the check prints
  its step (119 across the face, against 57 on that same join's own joints) rather than
  asserting it away.

## Checks that were run

`verify_reclaimed.ts` renders all 47 masks and exits non-zero on any failure:

```text
PASS  47 masks, 256 px square, 24/24 colours used, 0 off-palette, 0 transparent
      body: 2487496 interior + 26656 solid-side border + 148312 under-growth pixels, 0 deviations, 86% of the set covered
      distinct: 47/47 images; 16 side patterns, so everything beyond the sides is a corner fitting or an elbow brace
      walkable line: 6552 silhouette pixels, 0 not ink; 0 of 3276 rim pixels left dark
      edge run: 8 tiles, 63 border pairs over 9 rows, worst step 0.0 vs that row's p99 70.7 (row 12)
      growth: 79842 drawn marks, 0 past 76 px, 0 touching a side border
      face end: across the shoulder join the face's 27 columns step up to 119 (25 of them over 12), while the same join elsewhere steps up to 57 on its own joints
      board: 1568x2160 decoded, 0 off-palette pixels
```

- **Palette:** 24 colours, every one used, and every pixel of all 47 tiles and of the board
  decoded back off disk is one of them. Nothing is antialiased, so this is exact.
- **Body continuity is proven, not averaged.** Every interior pixel away from the band, the
  corner fittings and the growth is the shared body field exactly: 2,487,496 pixels. Every
  border row or column whose side is solid is the shared field exactly too: 26,656 pixels.
  Inside the growth's reach the rule is the other way round — 148,312 pixels must each be
  either the field or a growth colour. That covers 86% of the set's pixels; the remaining
  14% are the edge band, the corner fittings and the braces, which are keyed to the mask by
  design and checked by the distinctness and edge-run gates instead.
- **47 real images.** The masks differ only in which inside corners are empty, so the elbow
  brace is what makes them different images. It is the reason a 47-mask set is worth
  building here at all.
- **The edge run is measured with the image's real stride.** Eight top-edge tiles are laid
  side by side, and the join is measured on nine rows through the hedge and the rail — 63
  border column pairs. Every one steps 0.0, against an interior 99th percentile of up to
  70.7 on the same row. The growth's own leaf edges are far busier than the join.
- **Growth is bounded.** No growth mark sits above the silhouette ink, none hangs past 76 px
  below the lip, and none reaches a side border.

Not run, and not claimed: `.tres`, collision boxes, a Godot load or autotile check, a paint
test, an in-engine look, or any scene adoption. The board was judged as a PNG, not in game.
The floor repeats every 256 px by construction — a 47-mask set has one image per mask — so a
large open platform will show the same slab arrangement every two tiles at 128 px. That is
the cost of the tile count, not an accident; decals or a second body variant would be the
next step if it bothers in engine.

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
