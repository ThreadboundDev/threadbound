# Chamber of the First Weave 2.0 · Zone terrain studies

These are review kits for Blue, Red and Yellow. All three use smooth carved
faces and directional striations from the approved
[Peach Blossom Tree](../../../BlueBiome/Krita/Woven_Blue_Stamps/stamps/woven_blue_peach_blossom_tree.png).
The zone differences come from silhouette, material and lighting.

[Compare the kits and outline widths](Zone_Terrain_Preview.jpg)

## Blue Wing working file

Open [Chamber 2.0 Blue Wing Working](Chamber_2_0_Blue_Wing_Working.kra).
The 7424 × 5888 px crop keeps the original one pixel per Godot world unit.
Its upper-left corner is Chamber canvas (11264, 768), or world (1280, -4864).
The accepted lakeside concept sits on **Reference**. Toggle it for export.
**Outline** carries the flattened landing edges and hand-drawn silhouettes.
**Paint** contains the transferred slate. Use **On Top of Paint** for brass
and moss trials.

Import the [Blue Walkway Kit](Threadbound_Chamber_Blue_Walkway_Kit.bundle).
Use the **Threadbound - Blue Walkway Kit** tag. The six presets are
**Carved Slate Fill**, **Moss Edge**, **Moss Breakthrough**, **Brass Bar Long**,
**Brass Bar Short**, and **Brass Line**. The original 1024 px Carved Slate
pattern is under the same tag in Patterns as **Chamber Blue - Carved Slate
Ground**. The fill tip and the pattern contain the original slate pixels.

For a brass run of any length, select **Brass Line**, choose Krita’s
[Line Tool](https://docs.krita.org/en/reference_manual/tools/line.html),
and keep **Use sensors** checked in Tool Options. Draw left to right to
keep the highlight on the upper edge. The default brush size is 26 px.
Use the two Brass Bar stamps when you want finished ends and surface wear.
Moss Edge is a low rim and Moss Breakthrough is a thicker patch that can
sit across the bar. [See the assembled kit and actual Krita test strokes](Blue_Wing_Walkway_Stamp_Preview.jpg).

The built-in ImageGen prompts used the approved Blue concept and the
original demo tile edge as references. Moss Edge calls for a wide, low
strip of faceted olive cushions with tapered ends. Moss Breakthrough
calls for an asymmetrical cluster with small lobes hanging over the edge.
Brass Bar calls for a single straight side-on piece of aged brass with a
light upper bevel, burnished face, darker lower bevel, and beveled ends.
All three prompts call for transparent backgrounds and separate the moss
from the brass. Brass Line uses a cross-section sampled from that bar.

The [Blue Walkway Details bundle](Threadbound_Chamber_Blue_Walkway_Details.bundle)
adds six brushes to the same tag. Center the **48 × 48 px Brass Square
Collar** over a join or use it as a spacing accent. The left and right
**Brass Curve** stamps turn down from the tread and match the **26 px**
Brass Line profile. Use **Moss Island** for a compact patch on a straight
ledge and **Moss Corner Left/Right** for the outside of a turn.
[See the details assembled on slate](Blue_Wing_Walkway_Details_Preview.jpg).

The built-in ImageGen moss prompts used the approved moss brushes and room
concept. Moss Island calls for a compact, low, flat-bottomed olive cushion.
Moss Corner calls for a narrow quarter-turn that tapers down the outside
wall. A cleanup pass removed the soft halo before mirroring the corner.
The brass curves and square collar sample the finish of the original kit's
Brass Bar.

| Zone | Materials | Coping | Platform direction |
| --- | --- | --- | --- |
| Blue · Balance | Carved Slate and Deep Indigo | Cut Stone Top and Moss Lip Top | Long sweeping folds with cool highlights and slim undersides. |
| Red · Power | Ironstone and Oxblood Recess | Fractured Stone Top | Compressed, weighty ironstone ribs with deep breaks and descending points. |
| Yellow · Essence | Honey Limestone and Amber Recess | Essence Stone Top | Nested limestone arcs with narrow recessed gold seams. |

## Blue terrain test

For a continuous walkway, import the
[Blue Flat Slate bundle](Threadbound_Chamber_20_Blue_Flat_Slate.bundle).
**Chamber Blue - Flat Slate Walkway** is a 1024 × 144 px flat strip with an
opaque top, open ends and a long fade down into the original Carved Slate.
Stamp it on alpha-locked Texture Paint just under the freehand line. The
[placement preview](Blue_Flat_Slate_Walkway_Preview.jpg) uses 80% brush opacity.

Import the [Blue Terrain Test bundle](Threadbound_Chamber_20_Blue_Terrain_Test.bundle)
alongside the zone bundle and look under **Threadbound - Chamber 2.0 Blue Zone**.
The test adds seven presets. [See the placement and shape preview](Blue_Terrain_Test_Preview.jpg).

- Use **Walkway - Straight Stones**, **Gentle Rise**, or **Broken Edge** as a
  short dab just inside the freehand outline. Paint them on the Texture Paint
  layer with alpha lock enabled, or on a clipped layer above it, so the
  stone follows the terrain silhouette. The dabs carry no black outline.
  Keep the underlying lower face at native scale to match the grain.
- The underlay uses unmodified pixels from the existing **Carved Slate**
  pattern. Its sides and bottom feather over the painted rock. The chiseled
  pavers add a lighter walking face in short stretches.
- **Rock Knuckle**, **Split Step**, **Hook Shelf**, and **Saddle Rock** are
  outlined platform alternatives with different silhouettes. Each has an
  8 px outside black outline at the brush's native size.

## Krita

Import [Threadbound Chamber 2.0 Zone Terrain](Threadbound_Chamber_20_Zone_Terrain.bundle)
through **Settings → Manage Resource Libraries → Import**. Use the
**Threadbound - Chamber 2.0 Blue Zone**, **Red Zone**, or **Yellow Zone** tag
in Brush Presets and Patterns.

- Each material has a 1024 × 1024 repeat and a feathered fill brush.
  Use **Edit → Fill with Pattern** for broad selected surfaces.
- Each zone has platforms with 256, 448, 768 and 1024 px nominal color widths.
  The ready-to-paint platform presets include an 8 px outside black outline.
  Align the colored landing edge with the gameplay guide. The outside ink
  extends above that edge.
- Each zone has a **Stone Walkway Lip** stamp with a 10 px black line on top.
  The 320 px stamp adds a row of beveled paving stones over the matching
  main terrain fill. The sides stay open and the lower face feathers into
  the rock. Place pieces edge to edge at the same height to extend a path,
  or use a single piece beneath a prop or foliage placed in Godot.
  Use the transparent PNGs for exact native-scale alignment.
- For thickness comparisons, open the matching OpenRaster sheet in Krita.
  Each of the four groups has its own color layer and separate 8, 10, 14 and
  20 px outline layers. Enable one outline at a time. Copy the group to your
  drawing to retain all choices at native scale.
  [Blue](Blue_Platform_Outlines.ora) · [Red](Red_Platform_Outlines.ora) · [Yellow](Yellow_Platform_Outlines.ora)

The Blue texture and color source art are in the [Blue carved kit](../Blue%20Wing/Carved%20Terrain%20Kit/README.md).
Red and Yellow each use two platform source illustrations across their four
lengths, with mirrored mid-length variants. Their darker recess materials
are derived from the main texture for consistent facet scale.

## Roof authoring

Keep the full roof drawing in Krita to judge the silhouette across rooms.
For game export, reuse a shared material texture across ordinary sections
and crop unique outlines, trim and landmarks tightly to their rooms.
Splitting an export into chunks can save memory when only nearby chunks
are loaded or when tight cropping removes unused pixels.

A 1024 × 1024 uncompressed RGBA8 material is 4 MiB before mipmaps.
An 8192 × 2048 RGBA8 export is 64 MiB. A transparent export at the full
18,688 × 11,008 draw-over extent would be about 785 MiB at four bytes per
pixel, and its width exceeds Godot's documented 16,384 px texture limit.
These are pixel-storage estimates. Measure the actual exports and import
settings in Godot when the painted sections are ready.
[Godot image imports](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html)
· [Godot image limits](https://docs.godotengine.org/en/stable/classes/class_image.html)

## Art sources

Built-in ImageGen used the Peach Blossom Tree to create the new Red and Yellow
main materials, short and long platforms, and coping strips. The prompts
called for broad smooth carved planes, crisp folds, straight in-plane grain,
clear side-on platform silhouettes, and flat landing rims. Red prompts
emphasized ironstone, directional fractures and restrained copper. Yellow
prompts emphasized honey limestone, carved arcs and recessed gold accents.
The platform alpha supplied the editable outside outlines.
