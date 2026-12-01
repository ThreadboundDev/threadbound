# Chamber of the First Weave 2.0 · Blue terrain

For current Blue wing painting, use the [graphic terrain kit](../Graphic%20Terrain%20Kit/README.md).
The painted slate resources below document the initial pass.

The Blue wing uses the Chamber draw-over’s painted blue slate as its material
reference. The kit includes a 1024 × 1024 repeat pattern, a soft fill brush,
and five new full-color terrain stamps.

[Preview the terrain kit](Blue_Terrain_Preview.jpg)

## Paint the Blue wing in Krita

1. Open **Chamber_Draw_Over.kra**. Use the existing **Terrain redraw** outline
   to select the ground and walls. Fill the selection on a separate paint layer
   below the ink and retain the gameplay guide for checking landing edges.
2. Choose **Chamber 2.0 Blue - Slate Repeat** from the pattern picker and use
   **Edit → Fill with Pattern** on the selected terrain. For small patches, use
   **Slate Fill** in Brush Presets under **Threadbound - Chamber 2.0 Blue**.
3. Use the color stamps on a separate paint layer so their scale and placement
   can be adjusted against the outline.

| Preset | Use |
| --- | --- |
| Floor Lip | Mark a long walkable edge over the painted fill. |
| Broken Ledge | Paint a short flat-topped projection or isolated stone shelf. |
| Left Wall Edge | Add a fracture facing into the room from the left wall. |
| Right Wall Edge | Add a fracture facing into the room from the right wall. |
| Slate Chips | Add a small cluster at a corner or ledge base. |

The pattern is also available as [a PNG](Blue_Slate_Repeat.png). The five stamp
PNGs can be imported as paint layers. On another computer, import the
[Krita bundle](Threadbound_Chamber_20_Blue_Terrain.bundle) through
**Settings → Manage Resource Libraries → Import**.

## Handoff to Godot

Export static terrain fill and visible ink as separate transparent layers at
the draw-over’s native scale, following the Blue test level’s setup. Keep
bridges, moving platforms, grapple anchors, buttons, and anything that reacts
to the player as individual Godot scenes or objects. Keep them on a guide
layer if needed while painting, and hide that layer for terrain exports.
