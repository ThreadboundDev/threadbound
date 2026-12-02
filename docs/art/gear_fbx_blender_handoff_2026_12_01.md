# Gear FBX Blender handoff

Open `LocalOnly/Equipment/Gear-FBX-Handoff/` in the local Threadbound checkout. Each color folder contains original FBXs and any adjacent textures in `Models/`, plus reference images in `Concepts/`. `inventory.json` records source paths and verified SHA-256 hashes. Treat `Archive-Other/` as storage only.

| Set | Inputs and references |
| --- | --- |
| Base | Legacy full outfit, separate cowl, chest, pants, bracers and boots, sword and shield, and legacy rope. Use the Base outfit front/back and grapple studies. Use the full outfit as a silhouette and fit reference alongside the separate pieces. Preserve the muted cloth, weathered leather and restrained metal from the Base references. |
| Blue Hermit | Chest, boots, glove, ribbon staff and grapple. Start with the named Tripo outfit, boot, bracer and blunt staff concepts and the Blue grapple views. Use `Blue/Paint-Examples/` and the existing Blue paint pass for leather, indigo cloth, cream lining and aged brass. The legacy full outfit is a fit and appearance reference. Blue headwear has concepts in the package. |
| Red Monarch | Head, chest, boots, glove, sword and grapple. Start with the named generation inputs for the plate pieces, gauntlet, sword and hook-and-chain. Match the approved direction visible in the references using oxblood lacquer, warm bronze trim, dark iron and leather. Preserve the equipment openings and stowed grapple mount. |
| Yellow Sage | Head, chest, boot, glove and bow. Start with the named Traveling Acolyte references for the hood, robe, boot, glove and bow. Use saffron woven cloth, ivory sash and wraps, muted brown leather and aged brass. Ring and grapple images are design references. The supplied Yellow FBX set covers the five pieces listed here. |

## Blender work

1. Work locally in Blender. Check each input against its piece reference and the full-set view. Use the current wooden mannequin at `LocalOnly/Equipment/RepairedModularBody/Threadborne_Doll_Modular.blend` for scale, fit and joint clearance. Save one working `.blend` per set in `Gear-FBX-Handoff/Blender/<Set>/`. Organize pieces in named collections. Keep the FBXs and their texture sidecars as source files.
2. Clean scan fragments, stray shells and normals. Preserve intentional hollow cuffs, joint clearance, and the concept silhouette. Keep independently moving parts on separate meshes, including the Blue staff ribbon, grapple hardware and loose cloth where applicable. Check hand grips and paired pieces on the doll. Treat asymmetrical shoulder, sleeve and grapple mounts individually.
3. Keep valid legacy UVs where the supplied color maps depend on them. Unwrap blank meshes with deliberate seams, readable islands, padding and consistent texel density. Check each piece with a checker for stretching and overlaps. Keep mirrored UVs only where the texture can be shared.
4. Build and reuse named material roles within each set, with matching roughness, weave or grain scale, stitching and wear across pieces. Paint color breaks and trim against the generation inputs. Use the [Blue paint pass](blue_gear_paint_2026_11_30.md) as the finish benchmark and assemble all pieces under the same lighting to catch mismatches. Pack textures or use relative paths inside the working set folder.
5. Save the four working scenes, with front, back and three-quarter previews of each assembled set. Report each piece's mesh and UV status, texture paths, fit issues and any absent sources. Keep this as a local review pass. Changes to Godot equipment, scenes or approved runtime assets require separate approval.

Chase reviews the silhouettes, fit, UVs and materials before any runtime export or integration. The Blender handoff is a source package and production brief.
