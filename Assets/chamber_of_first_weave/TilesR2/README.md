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
| `cotfw_tileset_r2_detail_256.png` | 6 × 3 atlas: 6 background walls + 7 decor (1536 × 768) |
| `cotfw_chamber_tileset_r2.tres` | Godot 4 TileSet: 3 atlas sources, terrain, collision |
| `tileset_r2_layout.json` | Machine-readable cell index (mask → atlas cell) |
| `tileset_r2_reference_sheet.png` | Every tile at 128 px for quick review |
| `tileset_r2_preview.png` | A composed room using the kit (2304 × 1408) |

## Tile inventory

**Source 0 — Chamber Stone (47 tiles).** One tile for every reachable combination of
solid neighbours. Each tile turns its exposed sides into the chamber frame: 78 px of
moss hedge, brass ledger and seated shadow, mitred at convex corners, with a darkened
notch at concave corners. Interior tiles are plain stone. This is what the Godot
terrain paints with. The mask index (N=1, E=2, S=4, W=8, NE=16, SE=32, SW=64, NW=128)
is recorded per cell in `tileset_r2_layout.json`.

**Source 1 — structures (12 tiles).**

| Cell | Tile |
| --- | --- |
| 0:0 / 1:0 | 45° ramp, up-right / up-left |
| 2:0 / 3:0 | gentle ramp (lower half), up-right / up-left |
| 4:0 / 5:0 | gentle ramp (upper half), up-right / up-left |
| 0:1 / 1:1 / 2:1 | thin one-way ledge, left / middle / right |
| 3:1 / 4:1 / 5:1 | ceiling soffit, left / middle (with arch) / right |

Use a gentle ramp's *lower* tile then its *upper* tile to climb one 256 px step over
512 px. The 45° ramp climbs one step per tile.

**Source 2 — detail (13 tiles in a 6 × 3 atlas).** Six background walls (0:0–5:0, no
collision) and seven decor pieces: three moss/fern clumps, the demo's brass arch
bracket, a brass stud, a rubble patch and a hanging vine. The five empty cells in the
bottom row are reserved for future decor.

## Collision

`physics_layer_0`, collision layer 1 (the project's world layer).

- Ground tiles: full 256 × 256 box, so tiles never catch the player at a seam.
- Ramps: triangles/quads matching the painted surface.
- One-way ledges: 40 px strip at the top, `one_way = true`, 8 px margin.
- Ceilings: full box.
- Background and decor: no collision.

## Using it in Godot

1. Open the project and let Godot import the three PNGs.
2. Add a `TileMapLayer` and assign `cotfw_chamber_tileset_r2.tres`.
3. In the tile palette pick source 0, terrain set "Chamber Stone", mode
   *Match Corners and Sides*, and paint with the terrain tool. All 47 pieces
   auto-select.
4. Place ramps, ledges and ceilings from source 1 by hand; stamp source 2 for
   backdrop and dress.
5. The frame is drawn *inside* the tile, so the painted surface is the walkable
   line — no offset is needed.

## Art rules (for future additions)

- Tile size 256; everything on the 256 grid.
- Frame band is 78 px: hedge on the outside, brass ledger, seated shadow inside.
- Exposed edges always get the frame; interior faces never do.
- Moss and ornament are separate decal tiles, not baked into the terrain, so they can
  be scattered without repeating.
- Keep the ink contour at the outer silhouette — it is what ties the kit to the demo.

## How it was made

See `tools/art/chamber_tileset_r2/` and
`ArtSource/Chamber/TilesetR2/generation_record.json`.

1. A new seamless stone material was generated with the image model, then scaled and
   tone-matched (5th/50th/95th percentile per channel) to the demo's painted panel so
   it sits in the same value range.
2. The hedge, brass ledger, arch bracket and moss clumps were extracted from the demo
   atlas itself, so the decorative language is the original art, not an imitation.
3. A deterministic compositor builds every tile from one shared material origin and
   one master moulding strip. That is why all 72 tiles match each other and why
   adjacent terrain never shows a stone seam.
4. `tres.ts` writes the TileSet from `layout.json`, so tile indices, peering bits and
   collision can never drift apart.

## Limits

- Not opened in Godot on this machine (no Godot executable found), so the resource is
  validated structurally, not in-engine.
- No foreground-silhouette layer; the demo already has separate foreground atlases.
- One-way ledges use a single 40 px collision strip; adjust `one_way_margin` if the
  player's step-up tuning needs it.
