# Chamber Tileset R2 builder

Rebuilds `Assets/chamber_of_first_weave/TilesR2/` from the demo's painted atlas plus
the generated stone material.

```bash
bun install
bun run all       # motifs -> material -> atlases -> preview -> .tres
bun run verify    # structural + art-vs-collision + seam check of what was written
```

Then, with the Godot editor closed, confirm it autotiles for real:

```bash
godot --headless --path . -s res://tools/art/chamber_tileset_r2/godot_check.gd
```

`bun run build` alone rebuilds the atlases, preview and TileSet from the existing
material, which is the usual loop when tuning the frame, tile shapes or decor.

## Stages

| Script | In | Out |
| --- | --- | --- |
| `extract_motifs.ts` | demo atlas | `ArtSource/Chamber/TilesetR2/moss_*.png` |
| `material.ts` | `stone_material_source.jpg` | `stone_material_seamless.png` |
| `build.ts` | motifs + material | 3 atlases + `tileset_r2_layout.json` |
| `preview.ts` | atlases + layout | `tileset_r2_preview.png` |
| `sheet.ts` | atlases | `tileset_r2_reference_sheet.png` |
| `tres.ts` | layout | `cotfw_chamber_tileset_r2.tres` |
| `verify.ts` | atlases + layout + `.tres` | pass/fail report |
| `godot_check.gd` | the shipped `.tres` | in-engine autotile pass/fail |

`img.ts` is a small RGBA buffer helper (no canvas); `art.ts` holds the compositor:
the 78 px moulding frame, blob terrain, ramps, ledges, ceilings and backdrop.

## Seamlessness

`seamlessStone()` picks the 256 crop of the material whose opposite edges already match
best, then mirror-welds a 12 px band across the wrap, so the tile is exactly periodic
and a large floor has no line at the tile boundary. `seamlessVariants()` builds six
backdrop tiles from different patches, each blended onto that base near its edges, so
their edge pixels are identical: any two variants join with no seam while the wall
still varies. `verify.ts` measures both (wrap and cross-variant) and fails above 1 px.

## Rules the code enforces

- Atlas mask bits mean "neighbour is solid" and are inverted before drawing, so the
  frame lands on exposed sides.
- Corner bits are canonicalised: a corner only exists when both adjacent sides do,
  which is what makes 47 tiles cover all 256 neighbour combinations.
- The TileSet is generated from `layout.json`, never hand-edited, so indices,
  peering bits and collision cannot drift.
- Ramp polygons are built from the same `y0`/`y1` values that painted the ramp, and
  `verify.ts` rasterises them against the atlas alpha (IoU > 0.9) instead of only
  checking that a polygon exists.
- Text outputs go through `writeText` (temp file + rename): on Windows a truncating
  write can fail with `EUNKNOWN` while another process holds the file.

## Tuning

- Frame weight: `TOP_H` / `BAND_H` in `art.ts` (also update `tileset_r2_layout.json`'s
  `frameBand`).
- Stone: rerun `material.ts` with a different `SCALE` / `SHARP`, or replace
  `stone_material_source.jpg`.
- Lighting: the `tone()` target percentiles in `material.ts` are the demo's measured
  values. Change them only if the demo's art changes.
