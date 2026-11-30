# Chamber Tileset R2 — 256 px

A complete, standalone tileset for the Chamber of the First Weave, built from the
demo level's own tileset art. It keeps that set's material language — plum-charcoal
cobbles, sage moss fringe, carved brass ledger, black ink contours — and expands the
demo's 3 × 3 decorative panel into a full terrain kit with the standard platformer
tile cases.

**Status: new art delivery. No scene uses it yet.** The demo level
(`Src/Environment/World/Chamber Of The First Weave - Demo 2.0.tscn`) and its existing
tileset are untouched. Wiring this in replaces the demo's ground art, so it needs
Chase's approval first (see `AGENTS.md`).

## Contents

| File | What it is |
| --- | --- |
| `cotfw_tileset_r2_ground_256.png` | 8 × 6 atlas, 47 autotile terrain pieces (2048 × 1536) |
| `cotfw_tileset_r2_structures_256.png` | 6 × 2 atlas: ramps, thin ledges, ceilings (1536 × 512) |
| `cotfw_tileset_r2_detail_256.png` | 6 × 3 atlas: background walls, decor, floor scatter (1536 × 768) |
| `cotfw_chamber_tileset_r2.tres` | Godot 4 TileSet: 3 atlas sources, terrain, collision |
| `tileset_r2_layout.json` | Machine-readable cell index (mask → atlas cell) |
| `tileset_r2_reference_sheet.png` | Every tile at 128 px for quick review |
| `tileset_r2_preview.png` | A composed room using the kit (2304 × 1408) |

The preview deliberately includes a 1-tile-wide slot, concave and convex corners, a
bordered ceiling run, a one-way ledge, a floating 1 × 1 block and both ramp
directions, so the terrain and structure vocabulary can be judged in context.
(The scatter patches are drawn on the floor but are deliberately subtle — judge them
at 1:1 in engine, not in the downscaled preview.)

## Tile size — 256 × 256, confirmed against the demo

The kit is authored at **256 × 256 per tile**, and 256 is what the demo already uses
natively:

- `Assets/chamber_of_first_weave/Tiles/cotfw_chamber_tileset_256_current.tres`
  declares `tile_size = Vector2i(256, 256)` and `texture_region_size = Vector2i(256, 256)`;
  its atlas `new_tiles_atlas.png` is 1024 × 1600, i.e. a 4 × 6.25 grid of 256 px cells.
- `ChamberTileMap` in `Src/Environment/World/Chamber Of The First Weave.tscn` sets no
  `scale`, so those tiles render at 256 world units.
- The project's 128 px tilesets are the parallax layers
  (`Tiles/layer_atlases/*_tileset_128.tres`), not the walkable ground. That is most
  likely the 128 that is remembered.

So every tile here is 256 square, one of the allowed sizes, and it is a 1:1 drop-in for
the demo's ground. Scaling is uniform if a different size is wanted: a `TileMapLayer`
scale of 0.5 gives exactly 128 world units per tile (a clean 2:1 downsample of 256-native
art), and the art is not authored above 256, so upscaling to 512 adds no detail.

## Seamless across a whole tilemap

A tile placed next to itself needs its right edge to continue into its own left edge.
A plain crop of a texture does not have that property, and the resulting line shows on
every single tile boundary. This kit closes the stone on itself:

- The interior stone is one **256-periodic** tile: the best-matching 256 crop of the
  material is chosen, then a 12 px band is mirrored across the wrap. `verify.ts`
  measures the wrap seam at **0.00** px against an interior variation of 10.05 px, on
  both axes.
- The six backdrop tiles are **different stone patches that share identical edge
  pixels**, so any two can be placed side by side with a 0.00 px seam while a large
  wall still varies.
- The 78 px frame is built from a strip that is itself periodic at 256, so a run of
  framed tiles has a continuous hedge and ledger.

`bun run verify` fails if any of those measurements regress.

## Tile inventory

**Source 0 — Chamber Stone (47 tiles).** One tile for every reachable combination of
solid neighbours. Each tile turns its exposed sides into the chamber frame: 78 px of
moss hedge, brass ledger and seated shadow, mitred at convex corners, with a brass
notched arc and shadow pocket at concave corners. Only the fully enclosed tile is plain
stone. This is what the Godot terrain paints with. The mask index (N=1, E=2, S=4, W=8, NE=16, SE=32, SW=64, NW=128)
is recorded per cell in `tileset_r2_layout.json`.

**Source 1 — structures (12 tiles).**

| Cell | Tile |
| --- | --- |
| 0:0 / 1:0 | 45° ramp, up-right / up-left |
| 2:0 / 3:0 | gentle ramp (lower half), up-right / up-left |
| 4:0 / 5:0 | gentle ramp (upper half), up-right / up-left |
| 0:1 / 1:1 / 2:1 | one-way ledge, 64 px thick, left / middle / right |
| 3:1 / 4:1 / 5:1 | ceiling soffit, left / middle (with blind arch) / right |

The moss edge is the walkable line: a ramp's collision polygon is generated from the
same two surface heights that painted it, so the player stands on the moss rather
than sinking into it or hitting an invisible wall. Use a gentle ramp's *lower* tile
then its *upper* tile to climb one 256 px step over 512 px; the 45° ramp climbs one
step per tile.

**Source 2 — detail (17 tiles in a 6 × 3 atlas).** Six background walls (0:0–5:0, no
collision), seven decor pieces (three moss/fern clumps, the demo's brass arch bracket,
a brass stud, a rubble patch, a hanging vine), and four floor scatter patches
(`scatter_0..3`). The last cell of the bottom row is free.

## Collision

`physics_layer_0`, collision layer 1 — the project's world layer. The demo tileset
also defined a second layer (4) for its own purposes; R2 intentionally ships only
layer 1, because that is what the player collides with.

- Ground tiles: full 256 × 256 box, so tiles never catch the player at a seam.
- Ramps: triangles/quads that match the painted surface (checked against the atlas
  pixels, see *Verification*).
- One-way ledges: a 64 px strip starting on the painted top edge, `one_way = true`,
  8 px margin. `art.ts` exports `ONEWAY_THICK` and `tres.ts` builds the strip from it,
  so the slab is exactly as thick as the collision: you can jump up through a ledge
  without passing through stone that looks solid (asserted in `verify.ts`).
- Ceilings: full box.
- Background, decor and scatter: no collision.

## Using it in Godot

1. Open the project and let Godot import the three PNGs.
2. Add a `TileMapLayer` and assign `cotfw_chamber_tileset_r2.tres`.
3. In the tile palette pick source 0, terrain set "Chamber Stone", mode
   *Match Corners and Sides*, and paint with the terrain tool. 46 of the 47 pieces
   auto-select. The exception is the isolated 1 × 1 block (mask 0): with no terrain
   neighbours Godot has nothing to connect to and leaves the cell empty, so stamp
   that one by hand from the palette.
4. Place ramps, ledges and ceilings from source 1 by hand; stamp source 2 for
   backdrop and dress.
5. The frame is drawn *inside* the tile, so the painted surface is the walkable
   line — no offset is needed.
6. Scatter and decor go on a **second TileMapLayer above the terrain** (Godot allows
   one tile per cell per layer). `scatter_*` exists because all 47 terrain tiles share
   one interior stone image: on a large floor, stamp scatter every few tiles to break
   the repeat. It is a subtle raised patch, not a decal — it should read as more of the
   same stone, not as an object.

## Art rules (for future additions)

- Tile size 256; everything on the 256 grid.
- Frame band is 78 px: hedge on the outside, brass ledger, seated shadow inside.
- Exposed edges always get the frame; interior faces never do.
- Moss and ornament are separate decal tiles, not baked into the terrain, so they can
  be scattered without repeating.
- Keep the ink contour at the outer silhouette — it is what ties the kit to the demo.
- Background tiles must stay seamless under flipping: the base tile is mirror-welded
  on all four borders, and the variants are flips of it. Do not add a per-tile
  vignette or gradient — it shows as a grid where backdrop cells meet.

## How it was made

See `tools/art/chamber_tileset_r2/` and
`ArtSource/Chamber/TilesetR2/generation_record.json`.

1. A new seamless stone material was generated with the image model, then scaled and
   tone-matched (5th/50th/95th percentile per channel) to the demo's painted panel so
   it sits in the same value range.
2. The hedge, brass ledger, arch bracket and moss clumps were extracted from the demo
   atlas itself, so the decorative language is the original art, not an imitation.
3. A deterministic compositor builds every tile from one shared material origin and
   one master moulding strip, and the stone is closed into a 256-periodic tile before
   it is used. That is why all 76 tiles match each other and why a full tilemap has no
   seam at the tile boundaries.
4. `tres.ts` writes the TileSet from `layout.json`, including the ramp polygons, so
   tile indices, peering bits and collision cannot drift apart.

## Verification

`bun run verify` (in `tools/art/chamber_tileset_r2/`) parses the shipped `.tres` and
checks it against `layout.json`, the atlas dimensions and the atlas pixels:

- 47 ground tiles, all masks canonical and unique, and **47 distinct images** — no
  mask silently renders as another (the concave corners are what used to collapse);
- the interior stone and every backdrop tile wrap with a 0.00 px seam, different
  backdrop tiles join with a 0.00 px seam, and different ground masks join with a
  0.00 px seam (not just a tile against itself);
- every terrain peering bit present exactly when its mask bit is set;
- a full 256 px collision box on every ground tile;
- ramp polygons rasterised and compared with the painted alpha (IoU > 0.9);
- one-way flag and margin, ceiling boxes, no collision on detail;
- all three atlas textures present at 256 px.

## In-engine check

`tools/art/chamber_tileset_r2/godot_check.gd` loads this TileSet headlessly in Godot
4.7.2, asks the terrain tool for each of the 47 masks and compares the answer with
`tileset_r2_layout.json`, then paints a larger region. Current result:

```
tiles: 76 across 3 sources, size (256, 256)
masks: 46/47 auto-select at the layout cell with matching peering sides; 1 isolated block must be placed by hand
bulk paint: 143 cells, 0 empty, 46 distinct tiles
one-way strips: 3 at 64 px
PASS: tileset loads and autotiles correctly in Godot
```

Run it with the editor closed:

```bash
godot --headless --path . -s res://tools/art/chamber_tileset_r2/godot_check.gd
```

## Limits

- Validated headlessly in Godot 4.7.2: load, structure, collision, one-way thickness,
  a per-mask autotile check of all 47 ground masks (cell and peering sides) and a
  143-cell bulk paint. It has not been painted into an actual scene yet — that is the
  demo-level swap, which needs approval.
- No foreground-silhouette layer; the demo already has separate foreground atlases.
- Interiors are one stone image by design; use `scatter_*` for variety.
- All 47 terrain tiles share one interior stone image by design (Godot's terrain
  painting picks one tile per mask), so a very large open floor still repeats that
  256 px patch. It is seamless, not varied: stamp `scatter_*` on a second layer to
  break it up. The backdrop does not have this limitation — its six tiles are
  different patches.
- One-way ledges use a single 64 px collision strip; adjust `one_way_margin` if the
  player's step-up tuning needs it.
- The ledge band carries the moulding strip's ledger block at each tile edge, so a run
  reads as jointed segments rather than one continuous beam. Consistent with the rest
  of the brass language, but it is a repeat every 256 px.
