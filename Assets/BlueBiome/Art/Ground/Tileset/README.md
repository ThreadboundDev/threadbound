# Blue Biome Ground Tileset — 256 px, 47 masks

A single ground set for the Blue Biome: **47 terrain masks, one 256 px atlas, no
structures or detail tiles.** It follows
[the Blue palette and rendering rules](../../../../../docs/art/blue_biome_palette_and_rendering_rules.md):
slate-blue stone as the gameplay terrain, indigo and near-black recesses, a thin cool
walkable edge, living blue-green moss with a restrained leaf accent, and blossom pink
only as sparse punctuation. No lantern amber is used on ground, because amber marks
architecture in that document.

This replaces the withdrawn Chamber R2 experiment. That kit and its builder were
deleted; nothing in this folder depends on it.

## Contents

| File | What it is |
| --- | --- |
| `blue_ground_tileset_256.png` | 8 × 6 atlas, 47 autotile pieces (2048 × 1536) |
| `blue_ground_tileset_256.tres` | Godot 4 TileSet: one atlas source, one terrain, full-box collision |
| `blue_ground_tileset_layout.json` | Cell ↔ mask index, peering bits, coping width |
| `blue_ground_tileset_preview.png` | A small room painted with the set (flat run, hole, pillar, shelf, isolated block) |
| `blue_ground_tileset_detail.png` | Four 1:1 crops of that room: seam, concave corners, inside corner, isolated block |
| `blue_ground_tileset_reference_sheet.png` | All 47 masks at 128 px |

## Tile size

**256 × 256 native**, and every tile is exactly square. 128 is a clean 0.5 layer
scale; the art is not authored above 256, so 512 would only add empty resolution.
The palette, coping and cobble scale were drawn for 256 and read at 128.

## The three defects from the old set

### 1. Edge noise

The outer silhouette is now drawn, not left to whatever the leaf shapes happened to
do. After the coping and moss are painted, the exposed edges get **2 px of near-black
ink** (the Blue palette's `#071522` value family), and nothing is drawn outside the
tile. `verify.ts` walks every exposed edge of all 47 masks and fails if a single pixel
has a luma above 32. The moss sits back in the joint under the coping, so it never
breaks the contour.

### 2. Seams on the ground

The stone is a **periodic field**: six jittered cobble points per axis on a 256 px
wrap, each with its own rounded-polygon radius table. The finished tile is exactly
periodic in both axes, so a tile continues into the next copy of itself and every one
of the 47 masks samples the same field. There is no mirror weld, no padded edge and no
butterfly symmetry.

The coping and moss are periodic too: blocks are 64 px with a half-block phase
(256 is four blocks), the highlight grain is a sum of sines with integer frequency
over the tile, and the moss bed and leaf clusters are mask-independent and drawn at
`x`, `x-256` and `x+256`.

`verify.ts` scores **952 legal solid-to-solid joins**. A join is the average
difference between the facing edge pixels, compared with the tile's own
adjacent-pixel variation measured on the same rows and away from the corners. The
worst join is **1.44×** that reference horizontally and **1.45×** vertically — a
tile boundary behaves like an ordinary column of the material, not like a line.

### 3. Corner vs corner, and the height

- Convex corners are a **mitre**: the coping is a min-distance band from the exposed
  sides, so the top and side profiles meet at 45° with one shared block rhythm.
- Concave corners are both sides solid and the diagonal empty. The two neighbours'
  copings stop at this tile's edge; a 40 px seated shadow pocket in the corner joins
  them into one inside turn.
- **47/47 images are distinct.** The old set duplicated 31 masks by testing an
  impossible corner condition; `verify.ts` hashes every image and also measures each
  tile against its own horizontal and vertical flip. The closest tile is still
  **15.4 levels** away from a mirrored copy, so no corner can read as a mirrored twin.
- **Height:** the top treatment (coping + moss) ends at **87 px** of the 256. Every
  mask is stone at rows 128 and 200, every pixel of every tile is fully opaque, and
  the body runs to the bottom edge. The old tiles stopped around the middle.

## Using it in Godot

1. Open the project and let Godot import `blue_ground_tileset_256.png` (the `.import`
   sidecar is included).
2. Add a `TileMapLayer`, assign `blue_ground_tileset_256.tres`, pick terrain set
   **Blue Slate Ground**, mode *Match Corners and Sides*, and paint with the terrain
   tool.
3. **46 of the 47 pieces auto-select.** The exception is the isolated 1 × 1 block
   (mask 0): with no terrain neighbours Godot has nothing to connect to and leaves the
   cell empty. Stamp that one from the palette by hand.
4. Every ground tile carries a full 256 × 256 collision box on physics layer 1, so a
   painted floor has no collision gap at a seam. The Blue blockout currently authors
   its gameplay collision separately and uses a decorative art layer; leave that
   collision alone unless the room is being rebuilt.

## Art rules (for later additions)

- Coping band: 30 px. Ink on the outside, a thin cool highlight, a dressed face, a
  shadow, an indigo fillet and an inner ink line.
- Block rhythm: 64 px, half-block phase, joints shifted and widened per block so they
  do not read as a ruler.
- Stone: interior cracks, a broad chamfer on the lit side, a dark contact edge on the
  shadowed side. Do not add a per-tile vignette or gradient — it would show as a grid.
- Moss grows in the joint under the coping, never on the silhouette. The bed and
  clusters must stay periodic across the tile; only detached blossom positions may be
  keyed to the mask.
- Keep the silhouette to two pixels of ink. That is the rule that keeps the leaf
  texture from turning into edge noise.

## Verification

```bash
cd tools/art/blue_ground_tileset
bun run build     # atlas + tres + preview + sheet
bun run verify
```

`verify.ts` prints:

```text
PASS  47 ground masks, one 2048x1536 atlas, 256 px square, fully opaque
      joins: 952 legal solid-to-solid pairs, worst horizontal 1.44x / vertical 1.45x the tile's own edge variation
      edges: every exposed edge is pure ink; no bright pixel on the silhouette
      height: stone on every mask at rows 128 and 200; top treatment ends at 87 px
      distinct: 47/47 images; every mask is at least 15.42 away from a mirror copy of itself
```

It also checks the `.tres` against the layout: one source, 47 tiles, terrain mode,
every peering bit, and the full collision box on each tile.

### In-engine check

`tools/art/blue_ground_tileset/godot_check.gd` loads the shipped TileSet in Godot
4.7.2, asks the terrain tool for all 47 masks and compares the chosen cell and all
eight peering bits with `layout.json`, then bulk-paints a 12 × 12 block with a hole:

```text
tiles: 47 in one source, size (256, 256), texture 2048x1536
masks: 46/47 auto-select at the layout cell with matching peering sides; 1 isolated block must be placed by hand
bulk paint: 143 cells, 0 empty, 13 distinct tiles
PASS: the blue ground set loads and autotiles correctly in Godot
```

Run it against a throwaway copy of the assets, so the editor does not need to be
closed:

```bash
mkdir -p tmp/godot-blue/Assets/BlueBiome/Art/Ground
cp -r Assets/BlueBiome/Art/Ground/Tileset tmp/godot-blue/Assets/BlueBiome/Art/Ground/
cp tools/art/blue_ground_tileset/godot_check.gd tmp/godot-blue/
printf 'config_version=5\n\n[application]\nconfig/name="blue-ground-check"\n' > tmp/godot-blue/project.godot
godot --headless --path tmp/godot-blue --import
godot --headless --path tmp/godot-blue -s res://godot_check.gd
```

## Limits

- One stone field is shared by every mask, so a very large open floor repeats the same
  256 px cobble patch. It is seamless, not varied; that is inherent to a 47-mask
  autotile with arbitrary neighbours.
- Ground only, by request: no ramps, one-way ledges, ceilings, backdrop or decor.
- Side moss is deliberately sparse; a vertical wall face is mostly coping and stone.
- The atlas is art. No room, scene or demo level was changed, and the existing Blue
  blockout still uses its own painted ground.
- Verified headlessly in Godot: load, structure, collision, all 47 masks and a bulk
  paint. It has not been painted into a real `.tscn` in Godot 4.7.2.

## How it was made

`tools/art/blue_ground_tileset/` builds it deterministically from the documented
palette — no generated image is used as a source plate:

- `stone.ts` — periodic rounded-polygon cobble field, 2× supersampled, with crack
  networks and per-stone value/temperature variation.
- `moss.ts` — the coping-joint moss bed, three leaf layers, blossom punctuation.
- `tiles.ts` — the 47 exposure masks, mitred coping, concave pockets, ink silhouette.
- `build.ts`, `tres.ts`, `preview.ts`, `sheet.ts`, `verify.ts`, `godot_check.gd`.

The preview and reference sheet are regenerated from the shipped atlas, so they can
never drift from the delivery.
