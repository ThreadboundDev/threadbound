# Chamber 2.0 foliage stamps

[See the eight stamps over Red ironstone and Yellow honey limestone](Zone_Foliage_Preview.jpg).

| Wing | Krita tag | Godot grass tint |
| --- | --- | --- |
| Red | **Threadbound - Chamber Red Foliage** | **Red Ash** · `#847977` |
| Yellow | **Threadbound - Chamber Yellow Foliage** | **Yellow Plum** · `#957BA8` |

Red uses charcoal, ash highlights and a little rust to suggest singed
vegetation. Yellow uses muted plum with pale lilac edges. Violet is
complementary to yellow and gives the gold stone a cool counterpoint.

## Krita

Import [Threadbound Chamber 2.0 Zone Foliage](Threadbound_Chamber_20_Zone_Foliage.bundle)
through **Settings → Manage Resource Libraries → Import**. Enable the library
and select either tag in the **Brush Presets** docker. Click to stamp the painted
colors. Change brush size with the usual size control. Use the grass mats on
long edges, tufts and leaf fans at intervals, and lichen or creeper across lips.

## Godot

Open **Foliage Painter**, pick a grass brush and select **Red Ash** or
**Yellow Plum** next to **Tint**. **Blue Green** restores the original grass
color. Edit the swatch for a custom tint. **Slight Tint Variation** applies
to the selected color. Choose **Behind Player** for backing grass. The painter
uses the room's existing `FoliageStamps/FrontFoliage` and
`FoliageStamps/BackFoliage` layers.

## Source

Built-in ImageGen created one transparent sheet per wing, using the
[Blue foliage catalog](../../../BlueBiome/Krita/Woven_Blue_Cave_Foliage/catalog.jpg)
as a style reference. The shared prompt asked for a low soft grass patch, a
sparse tall tuft, a splayed broadleaf accent and a low groundcover patch with
draping strands, isolated in four quadrants with transparent gutters. It called
for flat directional light, crisp silhouettes, broad painterly strokes and
readability at 50 px. Red used kinked, singed blades, coal gray, ash silver,
burned leaves and subtle rust. Yellow used dusty violet, deep plum, pale lilac
and rounded sage-like leaves. The bundle embeds each full-color cutout as a
transparent GBR tip paired with a Krita preset.
