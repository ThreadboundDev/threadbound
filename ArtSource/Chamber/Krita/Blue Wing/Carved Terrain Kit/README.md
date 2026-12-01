# Chamber of the First Weave 2.0 · Blue carved terrain

The [Peach Blossom Tree](../../../../BlueBiome/Krita/Woven_Blue_Stamps/stamps/woven_blue_peach_blossom_tree.png)
from the November 26 Blue Blockout is the approved style reference. Use broad,
smooth carved faces, sharp changes in angle at the folds, and fine, straight
striations that follow each face. The grain changes direction at a fold and
helps the underlying forms read as woven. Carry that treatment across wood,
stone and foliage through their own shapes and colors.

[Preview the tree beside the complete kit](Carved_Terrain_Preview.jpg)

## Paint in Krita

Choose **Threadbound - Chamber 2.0 Blue Carved** in Brush Presets and Patterns.
On another machine, import the [bundle](Threadbound_Chamber_20_Blue_Carved.bundle)
through **Settings → Manage Resource Libraries → Import**.

| Resource | Use |
| --- | --- |
| Carved Slate / Deep Indigo | Main blue slate and a darker, cooler version for recesses. Each has a 1024 × 1024 repeat for **Edit → Fill with Pattern** and a feathered fill brush for local areas. |
| Platform 256 / 448 / 768 / 1024 | Four independently shaped platforms. Align the pale landing edge to the guide. |
| Cut Stone Top / Moss Lip Top | Separate 512 and 640 px overlays for drawn walkable edges. |

The transparent PNGs include 12 px of padding on each horizontal side.
Import a PNG as a paint layer to place it at native scale. Keep the material
fill and ink on editable layers. Bridges, grapple anchors, and other objects
that respond to the player remain separate Godot objects.

## Image generation

The built-in ImageGen tool used the Peach Blossom Tree for all seven source
images. The shared direction was smooth, carved blue-slate faces with overlapping
forms, fine parallel striations that turn at each fold, restrained pewter
highlights, and subtle shaded bevels. The material prompt asked for an
edge-to-edge, diagonally interleaved stone field suitable for repeating in two
directions. The four platform prompts asked for, in order, an asymmetric
wedge, an offset stepping shelf, a two-fold shelf, and a long shallow
three-fold ledge, each in side view with a flat landing and genuine alpha.
The top prompts asked for a thin pale carved coping and a stone lip with
angular olive moss hanging beneath it.

The source material was blended at the repeat edges. Deep Indigo is a
darker grade of Carved Slate. The four platforms and two tops were resized
to their nominal widths, retaining their source alpha and proportions.
