# Snagback prototype walk sprites

Eight individual transparent PNGs and a four-column, two-row sprite sheet, awaiting Chase's review. Every frame uses a 444 by 444 cell, a consistent grid origin, and 130 milliseconds in the preview. frames.json records the original crop rectangles. Exporting the sheet applies no per-frame translation, scaling, or limb deformation.

The poses were generated using the built-in imagegen tool from the approved Snagback reference, then cleaned using the same tool. The alpha channel was checked to contain both fully transparent and fully opaque pixels. The cleanup output was inspected visually before export. The GIF is composited over gray for review. PNGs preserve the generated transparency.

The generation requested eight ordered walk poses with alternating planted and lifted legs, a fixed wooden body, and the same outline style. The exact cleanup prompt was:

> Clean this existing 8-frame walk sprite sheet for game use. Preserve all eight creatures and their distinct leg poses exactly, in the same 4-column 2-row layout. Remove ALL white backdrop, haze, ground shadows and light rectangles between sprites. True fully transparent empty background, with fully opaque cloth, wood, limbs and dark outlines. Keep the precise poses, colors, style and scale. No text. No added motion or poses.

The poses show actual lifted and planted feet, but transition order, limb proportions and foot sliding need hands-on review. This is prototype source art. No gameplay scenes or installed enemy assets were changed.

Only Wan2.2 5B was installed when checking the local model weights. A separate concise-prompt video test uses its default 50 steps, compared with 20 for the earlier tests. Other displayed model choices require downloads. No alternative model has been tested in this pass.
