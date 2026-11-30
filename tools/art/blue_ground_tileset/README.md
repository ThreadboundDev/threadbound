# Blue ground tileset builder

Deterministic builder for `Assets/BlueBiome/Art/Ground/Tileset/`.

```bash
bun install
bun run build     # build.ts -> tres.ts -> preview.ts -> sheet.ts
bun run verify
```

- `img.ts` — tile constants (256 native, 2× supersampling), image helpers, Windows-safe
  text writes.
- `palette.ts` — the Blue Biome anchors taken from
  `docs/art/blue_biome_palette_and_rendering_rules.md`.
- `stone.ts` — the periodic rounded-polygon cobble field. Every tile samples the same
  field, so two solid tiles meet inside one continuous stone surface rather than on a
  drawn edge.
- `moss.ts` — the coping-joint moss bed, its leaf layers and blossoms. The bed and
  clusters are mask-independent on purpose and drawn at ±one tile so they wrap.
- `tiles.ts` — the 47 canonical masks, the mitred coping, the concave pockets and the
  two-pixel ink silhouette.
- `build.ts` — atlas + `blue_ground_tileset_layout.json`.
- `tres.ts` — the Godot TileSet, generated from that same layout.
- `preview.ts`, `sheet.ts` — review images, recomposed from the shipped atlas.
- `paths.ts` — the one delivery path every step writes to.
- `verify.ts` — structural and pixel checks: ink edges, joins against the same
  material's own interior variation (body on every join, coping/moss band only on
  horizontal joins between two top-edged tiles), measured body depth, distinctness.
- `godot_check.gd` — headless in-engine autotile check.

`node_modules/` is local; the lockfile is committed.
