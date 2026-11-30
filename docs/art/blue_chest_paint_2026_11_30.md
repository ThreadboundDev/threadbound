# Blue Chest — painting and material pass, November 30, 2026

Status: first painted delivery, awaiting Chase's appearance review. Nothing in
the running game reads these files; no equipment slot, fitting, rigging or
ability behaviour was touched.

## What arrived and what it needed

`Blue Chest.fbx` is a Tripo export: one mesh object (`Blue_Chest`), 24,677
vertices / 24,837 triangles, **26 separate shells**, one blank grey material,
**no UV map** and no textures. Dimensions are 0.700 × 0.297 × 1.000 m, with the
garment standing on Z = 0. The supplied concept shows a brown tooled-leather vest
with brass toggle clasps, navy bell sleeves over a cream lining, a navy sash with
a long hanging tail, brown hip flaps, and baggy navy trousers.

Because the source had no UVs, "painting" here means: identify each shell,
assign the right material, add surface detail, unwrap, then bake that procedural
work into textures a runtime can use.

## Component map

The survey (`tools/art/survey_blue_chest_parts.py`) prints an ASCII front
silhouette per shell; this is the map it produced. `paint_blue_chest.py` asserts
the vertex counts before assigning anything, so a re-export with different
topology fails loudly instead of mis-painting.

| Shell | Verts | Part | Material |
| --- | --- | --- | --- |
| 00 | 6716 | baggy trousers, gathered at the ankle | navy cloth (darkest) |
| 01 | 2888 | vest shell **including both hip flaps** and its bottom hem | brown leather |
| 02 | 2188 | underlap band/placket visible at the opening | navy cloth (dark) |
| 03 | 1364 | waist strap across the sash | brown leather |
| 04 | 1254 | standing collar | navy cloth |
| 05 / 06 | 973 / 947 | cuff rim bands | cream lining |
| 07 / 08 | 873 / 870 | sash wrap halves | navy cloth (sash) |
| 09 / 10 | 757 / 740 | bell sleeves | navy cloth + cream lining |
| 11 / 12 | 579 / 577 | shoulder seam piping | dark leather trim |
| 13 / 14 / 15 | 569 / 565 / 558 | toggle clasps | brass |
| 16 | 550 | hanging sash tail | navy cloth (sash) |
| 17 | 359 | back yoke seam | dark leather trim |
| 18 | 317 | front placket seam | dark leather trim |
| 19 / 20 | 294 / 293 | back diagonal seams | dark leather trim |
| 21 | 219 | strap button | brass |
| 22 | 211 | collar hook | brass |
| 23 / 24 / 25 | 6 / 6 / 4 | collar and placket details | dark leather trim |

## Palette and surface work

Colours are sRGB, converted to linear for the Principled inputs.

| Role | sRGB |
| --- | --- |
| Leather mid / shadow / highlight | `#6B3B21` / `#3E2212` / `#8C5330` |
| Navy cloth / dark navy / trousers | `#2A3451` / `#1E263D` / `#252F45` |
| Cream lining and cuff band | `#D8C298` |
| Brass | `#C08F45` (metallic 0.85) |
| Stitch thread | `#D29B4A` |

- **Leather**: tonal noise across the hide, faint voronoi "tooled" scrollwork
  multiplied in at low strength, voronoi grain bump, roughness 0.46–0.66.
- **Cloth**: low-frequency tonal variation, fine noise weave bump, sheen for the
  nap of the fabric, roughness 0.88–0.92.
- **Brass**: metallic 0.85 with noise-varied roughness 0.24–0.42.
- **Stitching**: a `tb_seam` point colour attribute marks vertices on material
  borders plus the open hems of the vest/flaps and sash. The shader turns that
  band into a thin dashed gold thread. This replaced a first attempt that
  assigned whole faces to a piping material — at this face density that read as
  blotchy camouflage patches rather than a seam.
- **Cream lining**: the bell sleeves and collar use a two-sided shader
  (Geometry → Backfacing) so the inner surface reads as cream. This is a
  Blender-side effect; see the limit below.

## Files

Working files live in `LocalOnly/Equipment/BlueChest/` (gitignored, like the rest
of the local equipment art — see `LocalOnly/Equipment/README.md` for the index of
which `.blend` to open per item).

- `Blue_Chest_Painted.blend` — editable source: 9 procedural materials, UV map,
  `tb_seam` attribute, smooth shading.
- `Blue_Chest_Painted.glb` — runtime export, single baked material with embedded
  textures (7.8 MB). Unfitted and unrigged.
- `textures/blue_chest_basecolor.png`, `blue_chest_normal.png`,
  `blue_chest_orm.png` (G = roughness, B = metallic), all 2048².
- `renders/` — front, three-quarter, back, chest-detail and flap-detail renders
  of the procedural material; `baked_front.png` and `baked_sleeve.png` show the
  exported material.
- Source download kept in `work/blue-chest-2026-11-30/source/Blue_Chest.fbx`.

Rebuild (two separate Blender invocations, as elsewhere in `tools/art/`):

```text
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/art/paint_blue_chest.py -- work/blue-chest-2026-11-30/source/Blue_Chest.fbx work/blue-chest-2026-11-30/preview LocalOnly/Equipment/BlueChest/Blue_Chest_Painted.blend
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/art/bake_blue_chest.py -- LocalOnly/Equipment/BlueChest/Blue_Chest_Painted.blend LocalOnly/Equipment/BlueChest LocalOnly/Equipment/BlueChest/Blue_Chest_Painted.glb
```

`tools/art/inspect_blue_chest.py` and `tools/art/survey_blue_chest_parts.py` are
read-only triage tools for the next downloaded model;
`tools/art/downscale_png.py` resizes review captures without ImageMagick.

## Verification performed

- Component layout assertion passes: 26 shells, 24,677 vertices.
- Seam band: 675 border vertices masked.
- UV unwrap produces one `UVMap`; bake writes 2048² base colour, normal and ORM.
- Bake-channel report: roughness 0.000–0.922 (mean 0.529), metallic 0.000–0.851
  (mean 0.012, i.e. brass only), so the ORM is not the empty map an earlier run
  produced.
- Baked material check: one material, three textures, all 24,837 faces on it.
- GLB written (7,772 KB) and the baked material renders correctly in Cycles.

## Limits, stated plainly

- **No fitting, rigging or skinning.** The garment is a static shell in its own
  scale; attaching it to the doll, matching its rest frame or binding weights is
  a separate pass that needs approval.
- **Sleeve interior lining does not survive the bake.** The bake evaluates the
  front side of each surface, so the GLB shows navy inside the bells with a cream
  rim band only (see `baked_sleeve.png`). Getting cream lining in-engine needs an
  inner shell mesh or a two-sided material with painted interior islands —
  either is an asset change to approve separately, not a material tweak.
- The tooled leather pattern and the stitch dashes are approximate at this face
  density; they read at gameplay zoom but are not painted scrollwork.
- Nothing has been imported into Godot or viewed in the chamber. Chase's
  appearance review remains the acceptance gate.
