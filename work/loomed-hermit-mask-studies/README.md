# Loomed and Hermit mask studies

## Fitted Loomed study

[Original ten-mask concept sheet](porcelain-mask-concepts.jpg) supplied by Chase. The first panel guides the [paint artwork](loomed-paint.svg). The [inset GLB](loomed-inset.glb) embeds the painted texture. [Inspect the fit](../../docs/verification/player-look-lab/porcelain-fit.png) or select P in the [motion viewer](../../docs/verification/player-look-lab/index.html).

This uses the November 19 [blank](../../ArtSource/Player/Blender/Blank_Porcelain_Mask.blend) with its Paint UV layer. The black eyes and brow design are paint. The rim and shell shape are geometry. For the Godot review, load the GLB as a rigid child of a BoneAttachment3D on the modular doll's head bone, with identity local transform. There is no second skeleton and no frame-by-frame fitting.

To rebuild, render the SVG to a 2048 square PNG named paint.png in an external scratch directory. Set OUTFIT_REVIEW_DIR to that directory and run [preview_inset_porcelain.py](../../tools/art/preview_inset_porcelain.py) in Blender 5.2 background mode with the blank open. It reads the modular doll's head bind and writes loomed.glb in the scratch directory. Neither source is overwritten.

The ten concepts and embroidery motifs remain references. See the [design notes](../../docs/design/pattern_system.md) for the proposed gameplay effects.

## Strapped Loomed study

[Compare the rim and band](../../docs/verification/player-look-lab/strap-fit.png) or select Q and R in the motion viewer. The [strapped GLB](loomed-strapped.glb) fits the same head attachment. The leather, two brass studs and raised porcelain use one rigid mesh and material. The colored eye and brow artwork is unchanged.

For R use the same steps as the inset export with MASK_VARIANT=strapped. The [band builder](../../tools/art/preview_porcelain_band.py) samples the rest head surface, adds the strap and fasteners and writes palette.png in the scratch folder. The unused upper margin of the UV texture carries the flat material colors. The result is strapped.glb. Leaving MASK_VARIANT unset reproduces the original inset GLB.

## Earlier shell studies

- [The Loomed and knotwork](loomed-mask-knotwork.png) uses warm ivory, a brow
  knot, a long diagonal gold repair, and interlocking cream and gold stitching.
  Its proposed bonus scales with Base pieces.
- [Hermit and waves](hermit-mask-waves-v2.png) shares the oval shell and has
  a gold repair joining the lower right cheek to the chin. The slate-indigo
  brushstroke and wave embroidery carry the motif. Its proposed bonus scales
  with Blue pieces. The [first study](hermit-mask-waves.png) records the
  earlier shared-seam version.

Use these as visual references for one fitted Blender shell and two finishes.
Fit the rim and eye openings to the doll in both the Base cowl and Hermit hat.
Translate the embroidery into clean repeatable texture strips and check it on
the Base waist wrap and Hermit sash or sleeve. Start with full Base, full
Hermit, and a mixed set at gameplay zoom. The swatches are concept art for the
[Mask + Pattern test](../../docs/design/pattern_system.md).

## Image prompts

The references were made with built-in ImageGen. Loomed used Chase's ten-mask
concept sheet as a reference. The first Hermit used Loomed as an edit source.
The current Hermit uses that first Hermit study as its edit source.

### Hermit revision

Precisely edit this Threadbound Hermit mask and embroidery reference. The only changes are the irregular gold fracture and the porcelain directly beneath it. Preserve the exact camera, layout, mask silhouette, position, eye openings and smooth gold eye trim, dark slate-indigo painted wave and lower brush accents, glaze, backdrop, and the separate wave embroidery strip below. Remove the entire original long diagonal gold fracture from upper-right forehead to lower-left cheek, including its small gold branch. Reconstruct the underlying cream glaze and indigo brushwork across those lines cleanly. The forehead and the bridge between the eyes must be free of gold fracture lines. Add a SINGLE NEW, clearly different kintsugi repair in the lower-right quadrant only: a short softly curved, stepped seam beginning at the right outside edge below the right eye, sweeping inward across the small lower-right painted brush accent, then turning down to the lower rim just right of the chin. One small fork near the rim. It should look like one localized chip of the porcelain was put back, with a subtle slightly warmer ivory shade on the small repaired shard. Restrained visible warm gold. Keep the main large dark indigo wave on the left uninterrupted. Exactly two objects and no text. Do not change anything on the cloth strip.

### Loomed

Use case: stylized-concept. Create one clean front-facing asset reference for Threadbound's Loomed mask and its paired textile embroidery. The attached ten-mask sheet is visual inspiration only, specifically its Loomed mask and interlocking knotwork. Use a warm gray matte backdrop. Show exactly two separated objects: a large isolated straight-on orthographic porcelain mask in the upper 75% of the image and one clearly separate horizontal cloth strip below it. Center the mask. Compact elongated oval doll face with rounded forehead, softened tapered chin, two narrow dark almond eye openings. Low-profile shallow fitted shell, no nose projection, horns, helmet, head, straps, or decorations outside its oval. Antique warm ivory porcelain with restrained satin glaze. Show two subtly different ivory shards meeting at one clear asymmetrical repaired seam of warm gold, running from the upper-right forehead down diagonally toward the lower-left cheek with one short fine branch. Keep the mask mostly ivory. A small understated interlocking knot painted in warm umber at the brow echoes the strip. The textile strip is a flat straight-on sample of three big repeating interlocking knot motifs in dull warm gold and cream thread stitched on earthy charcoal-brown woven cloth. Restrained gold and convincing fine stitches. The motif must read at small scale. Clear grounded crafted fantasy. Diffuse neutral light, no exaggerated shadows, no perspective angle, no text, no labels, no sheet border, no other objects.

### Hermit first study

Use case: precise-object-edit. Create the matching Threadbound Hermit mask and wave embroidery reference. The input image is the exact shell and layout master. Preserve its framing, front orthographic camera, oval outer silhouette including width and chin, exact eye openings and their positions, porcelain thickness, the location and branching of the irregular diagonal gold repair, and warm gray background. Change the decorative finish and textile strip only. Remove the symmetry and central brow knot and central straight decoration. On the satin warm ivory porcelain, paint one bold slate-indigo wave that curls once from the upper left and sweeps down along the left cheek, with a shorter balanced curve at the lower right. Retain ample clean ivory, preserve the dark eye openings and allow the existing asymmetric gold repair to cross both ivory and blue. Treat the wave as brushwork on the glaze, using dark muted indigo to match a fantasy monk's indigo cloth. Keep the existing asymmetrical repaired seam as physical gold distinct from the painted blue. Replace the horizontal knotwork strip with a matching flat cloth embroidery sample of three clearly repeating simple paired flowing waves in muted blue and warm ivory thread on deep slate-indigo woven cloth, understated edge stitches. Preserve the separate placement of mask and cloth strip. Two objects only, no lettering, labels, border, straps or props.
