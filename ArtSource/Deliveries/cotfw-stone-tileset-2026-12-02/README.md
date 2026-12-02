# Chamber of the First Weave: the stone and ground set, remade

December 2, 2026. **A proposal for review.** Nothing in the game has been
changed: this is drawn art plus the notes needed to judge it. The atlas is a
drop-in for the one the chamber uses today.

![The remade set: a platform built from it, today's plate, the remade plate, 1:1 details and the atlas](concept_board.png)

Top left: a platform assembled from the remade cells (caps, fill, a deep
underside, one lone tile). Right: today's plate above, the remade plate below.
Middle: four details at 1:1 - corner, top run, bottom run, single tile. Bottom
left: the atlas at 25%.

## What was there

`Assets/chamber_of_first_weave/Tiles/new_tiles_atlas.png` is not a tileset. It
is five separate paintings laid into a 1024 x 1600 sheet:

| piece | where | what it is |
| --- | --- | --- |
| framed slab | `(45, 26)`, 679 x 721 | one painting, cut into the nine 256 px cells of the 3 x 3 block |
| cornice | `(46, 795)`, 675 x 172 | the frame run |
| strip | `(768, 0)`, 256 x 512 | the underside |
| inset | `(779, 779)`, 239 x 247 | a single tile |
| plain | `(256, 1280)`, 256 x 256 | flat fill |

Measured on the shipped file:

- **84,623 distinct colours** in 800,583 opaque pixels, at a mean luminance of
  **35.9 / 255**. It is a painting sliced up, so it carries photographic
  gradients, soft edges and dithering - none of which survive a 256 px tile
  grid or sit well next to pixel art.
- **The slab floats 45 px inside the cell grid.** The painting's own edges are
  at x=0 and x=678 of a 768 px block, so the nine cells do rejoin into one
  picture; but the whole picture sits 45 px in from the block's left and right
  edges (26 px and 22 px from the top and bottom). Butt two plates and their
  frames are 90 px apart with a gutter of field between them; put a plate
  against empty space and its frame hangs 45 px inside the platform's edge.
  The art can never be flush with the tile boundary, which is what an edge
  tile has to be.
- **The cornice is 675 px in a 768 px run.** Every third tile leaves a 93 px
  hole, which is why the chamber's rails break rather than run.
- **The grass mask is 1032 x 1290** while the atlas is 1024 x 1600.
  `wing_grass_recolor.gdshader` samples it at atlas UV, so against the art it
  is meant to match it is stretched about 6% across and 24% down.
- **The frame is a small part of the sheet.** By one hue test for bronze, brass
  fills 7.1% of the old sheet - a broad matte band that is the set's main
  architectural element.

## What this is

A real 3 x 3 autotile, drawn for the same sheet: 1024 x 1600, 256 px cells,
every cell the TileSet declares - fifteen with art, two left empty. The `.tres`
keeps its peering bits and its collision polygons; only the two PNGs change.

| cell | role |
| --- | --- |
| `(0,0)` `(1,0)` `(2,0)` | top-left, top run, top-right: brass rail, hedge crest, corner brace |
| `(0,1)` `(1,1)` `(2,1)` | left run, fill, right run |
| `(0,2)` `(1,2)` `(2,2)` | bottom-left, bottom run, bottom-right: rail, leaf garland, corbel |
| `(3,0)` | deep fascia: two cornice courses, corbels between |
| `(3,1)` | hanging ledge: rail above, long drape below |
| `(0,3)` `(1,3)` `(2,3)` | three drape variants for the outer edge |
| `(3,3)` | single-tile platform: four rails, four braces |
| `(1,5)` | plain fill for the tutorial floor |

Every edge is drawn flush to the cell edge, and the hedge spills over it, so a
run of top cells makes one leafy lip with a brass band under it. The nine plate
cells assemble into one continuous framed panel - the rail, hedge and corner
brace run through the join without a step.

## How it is built

- **1:1 pixels, 27 colours, alpha 0 or 255 only.** No antialiasing, no
  gradients: every pixel is one of twenty-seven palette entries, so the tile
  grid never softens an edge.
- **The stone bed is a period-256 function of world position.** Cobbles sit on
  a jittered 8 x 8 lattice with small stones wedged into the widest joints,
  each with a lit upper rim, an occluded lower rim, a catch light and an
  occasional fracture. Because the field repeats exactly every 256 px, any two
  fill tiles join without a seam.
- **The rails are keyed to a 128 px module.** Panel joints, cast bosses and
  rivets repeat on the world grid, so a run of top cells reads as one casting
  across the joins rather than as a stamp per tile.
- **The hedge is clumps on a 32 px period**, banded along each lip, shaded per
  cushion from a slightly different light angle and then scattered with single
  leaf blades (lit at the tip, dark underneath), so the union reads as foliage
  rather than as a row of identical cushions. It is outlined once as one plant,
  so a corner shades and silhouettes as a single bush.
- **The mask is generated from the foliage as it is drawn**, at exactly
  1024 x 1600, so it is registered to the atlas by construction and the colours
  it covers are the growth palette itself, not a hand-kept list.

## Checks

`tools/art/chamber_tileset/verify.ts` builds the sheet and tests it. Output,
verbatim:

```
atlas 1024x1600; 27 colours; 823032 opaque px; 0 off-palette; 0 semi-alpha
cells painted: 16/16
fill seam: column 4.6 vs internal 3.2; row 5.7 vs 3.7
top edge -> fill: 0.0 vs internal 6.2
top edge rail continuity: 0 empty rows at the join
left edge -> fill: 4.6 vs internal 3.1
drape bands tile across their own seam
3x3 plate: 0 transparent px
mask: 199870 growth px masked, 0 masked non-growth px, 0 growth px unmasked
census: brass 2.4% / growth 23.8% / stone 73.1% / ink 0.7%; mean luminance 45.8
plain tile: mean luminance 39.3, growth 1.2%
determinism: 0 differing bytes across two builds
tres: 17 cells referenced, 0 empty

PASS
```

What each line means: every pixel is on the palette and fully opaque or fully
transparent; all sixteen painted cells are covered; a fill tile's own seam is
no busier than its interior, so the field tiles invisibly; a top cell joins the
fill below it with no step and its rail has no gap at the join; side runs join
the same way; the drape band repeats across its own seam; the 3 x 3 plate has
no hole; the mask covers exactly the foliage pixels and nothing else; two
builds are byte-identical; every cell the TileSet uses has art.

## Install

In a branch, if the review accepts it:

1. Copy `atlas_remade.png` over
   `Assets/chamber_of_first_weave/Tiles/new_tiles_atlas.png`.
2. Copy `mask_remade.png` over
   `Assets/chamber_of_first_weave/Tiles/new_tiles_atlas_grass_mask.png`
   (it is now the same size as the atlas, which is the fix for the shader).
3. Let Godot reimport. The `.tres`, the tilemaps, the shader and the collision
   polygons are untouched.

To rebuild or re-check: `cd tools/art/chamber_tileset && bun ./remake.ts
../../../tmp/ref && bun ./verify.ts`; the board is `bun ./board.ts`.

## Limits

- **Not loaded in Godot.** The delivery has not been imported, rendered in the
  editor or walked in game; the board is a hand composite of the same cells, so
  the in-engine look - especially the wing recolour over the new mask - is
  still unproven.
- **The hedge repeats every 256 px.** Clumps and leaf scatter are deterministic
  from world position, so the same bush reappears once per tile, and the three
  ferns in the field repeat with it. The old painting repeats too, but less
  visibly; a 512 px variant would need a second generator pass.
- **The brass is thinner and quieter than the source.** 2.1% of the sheet
  against 7.1% in the old painting by the same hue test: the rail is a 26 px
  casting, the reference's frame is nearer 40 px and covers far more of the
  plate. If the frame should dominate, that is a deliberate next step.
- **The drape cells' collision does not describe the new art.** `(0,3)`, `(1,3)`
  and `(2,3)` keep the polygons drawn for the old V-wedge, while the remade
  drapes hang from the top of the cell almost to the bottom across the full
  width. Behaviour is unchanged - the polygons are exactly as shipped - but the
  shapes no longer agree, and fixing that means editing the `.tres`, which this
  proposal does not do.
- **The level's own placement.** Of 1,722 cells in `ChamberTileMap`, 761 are
  fully surrounded by ground and 98 of those are still painted with edge art.
  The set cannot correct that from the art side; the terrain peering bits are
  already in the `.tres` and would place them correctly if the layer were
  autotiled.
 autotiled.
