# Chamber brass stamp kit

[Preview the platforms, flowers, grass and moss](Brass_Stamp_Preview.jpg).

Import [Threadbound Chamber Brass Stamps](Threadbound_Chamber_Brass_Stamps.bundle)
through **Settings → Manage Resource Libraries → Import**. Select a
**Threadbound - Brass** tag from Brush Presets. Press **F6** to open Krita's
preset picker.

| Tag | Presets | Use |
| --- | --- | --- |
| **Threadbound - Brass Platforms** | Short, Medium and Long in Blue slate and Red ironstone | A single click stamps the segmented brass, riveted ends and stone underside. Nominal widths are 256, 448 and 768 px. |
| **Threadbound - Brass Flowers** | Blue Brassleaf Blossoms and Shore Spires, Red Ash Blossoms and Ember Spires | Click to place a full-color bloom. |
| **Threadbound - Brass Grass** | Blue Grass Scatter and Brass Moss, Red Ash Grass Scatter and Cinder Moss | The scatter brushes vary size and flip horizontally per dab. The moss brushes are fixed-color, fixed-geometry stamps. |

To paint growth coming out of the brass, place the plant roots at the top
seam and keep the front face and rivets visible. Use a separate paint
layer for flowers. Keep any decorative foliage in its own layer so animated
grass can be added later in Godot.

The scatter presets use Krita's **Fuzzy Dab** for horizontal mirror and
size. Both start at a nominal 158 px, with a size curve from 62% to 100%.
Vertical mirror is off. Mouse dabs in Krita 5.3.1 verified that both presets
produce more than one width and both orientations at the same size setting.

## Art sources

Built-in ImageGen created the platform and flower sheets from Chase's
Chamber reference. The platform prompt called for shallow, straight
landings with a segmented brass rail, riveted end caps and a thin stone
underside. Blue uses gold brass over woven slate and Red uses copper
brass over ironstone. The Red flower prompt called for charcoal leaves,
ember-red spikes, linen-colored flowers, silver ash grass and low
cinder moss. The Blue flower and moss sheet used lime-and-olive foliage,
cream flowers and coral spikes. Blue Grass Scatter uses the existing
[Woven Blue splayed grass tip](../../../../Assets/BlueBiome/Art/CaveMouthFoliage/fan_tuft.png).
