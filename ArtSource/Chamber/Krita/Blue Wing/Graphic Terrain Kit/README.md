# Chamber of the First Weave 2.0 · Blue graphic terrain

For current Blue wing painting, use the [carved terrain kit](../Carved%20Terrain%20Kit/README.md).

The faceted Blue kit takes its material cues from the Woven World blossom
tree, folded foliage, and slate chunks. The slate uses broad angular planes
with restrained directional grain. Warm cut stone and folded olive moss
carry the contrast between the rocky faces and their walkable tops.

[Preview all eight pieces](Graphic_Terrain_Preview.jpg)

| Piece | Use |
| --- | --- |
| Slate Face | Main blue-gray ground or wall material with scattered warm planes. |
| Deep Indigo | Cool recessed stone for deep walls, underside shadows, and background silhouettes. |
| Platform 256, 448, 768, and 1024 | Four independently shaped floating platforms with flat tops. Numbers are the painted widths in pixels at native scale. |
| Cut Stone Top | A 512 px warm stone cap for a drawn walkable edge. |
| Moss Lip Top | A 640 px stone cap with angular moss hanging below the walkable line. |

## Use in Krita

On another computer, import the [resource bundle](Threadbound_Chamber_20_Blue_Graphic.bundle)
through **Settings → Manage Resource Libraries → Import**. Find the resources
under **Threadbound - Chamber 2.0 Blue Graphic** in Brush Presets and Patterns.

1. Draw or select the Blue terrain silhouette at the draw-over’s native scale.
   Use **Edit → Fill with Pattern** with **Slate Face Repeat** or **Deep Indigo
   Repeat** for large surfaces. Both patterns repeat at 1024 × 1024 px.
2. Use **Slate Face Fill** or **Deep Indigo Fill** for local material patches.
   Apply the full-color platform and top stamps on separate layers.
3. Align the flat cap to the intended landing line. For exact 1:1 placement,
   import the corresponding transparent PNG as a layer. The platform and top
   PNGs have 12 px of horizontal padding on each side.

Keep static terrain fill and visible ink separate for Godot export. Features
that move or react to the player belong in their own Godot objects.
