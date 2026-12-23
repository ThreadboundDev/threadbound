# Demo 2.0 painting kit

Open [Chamber Painting Template](Chamber%20Painting%20Template.kra) to paint the latest full Chamber layout, including the floating Follower room. Paint on **Base Textures**, **Texture Overlays**, and **Ceiling Textures**. The **Outline** layer holds the composite of the layout and registration marks. Hide it to inspect the painted layers by themselves. The original blockout retains the individual guides.

Use the **Chamber Painting - Red**, **Blue**, **Yellow**, or **Neutral** tags in Brush Presets. Each contains two texture brushes and three brass-baked platforms. Use all four tags in the boss room. Foliage goes in Godot. Paint the fixed stone silhouettes first so the brass can be fitted to the completed edges.

Use the [Chamber Painting - Boss Tricolor](Chamber%20Painting%20-%20Boss%20Tricolor.bundle) tag for the boss arena’s 256, 448, and 768 px floating platforms. Each has red, blue, and ochre stone beneath a brass cap.

Use **Demo Neutral - Gray Bedrock** for the hub. Built-in ImageGen created the swatch from a prompt for continuous matte gray rock, shallow chips, and evenly distributed hairline fractures. The brush uses a broad edge fade and close spacing for overlapping strokes. **Gray Bedrock Recess** is a darker version of the same swatch. [See the overlapping stamp test](Neutral%20Bedrock%20Stamp%20Test.jpg).

Use **Chamber Painting - Brass Dividers** to cover a straight join between stone palettes. The horizontal and vertical presets come in 384, 704, and 1,024 px lengths. Stamp on a layer above the terrain and center the rail over the join. [Preview the dividers](Brass%20Dividers%20Preview.jpg).

## Gate walls

Paint each entrance as part of the Chamber wall, with an opening fitted to the closed door. Continue the hub and wing textures through their respective sides of the wall. Keep the line art available for the metal pass. Paint the left wall on the back layer and the right wall on the front layer so the player can pass between them.

The door reference workbook uses Krita's Reference Images tool for the four closed door poses, registered to their live Godot position and scale. Select the pin tool to move or resize a door. The references stay out of the PNG export. The opening animation runs in Godot.

## Full Chamber brass overlay

[Chamber - Full Brass Overlay](Chamber%20-%20Full%20Brass%20Overlay.png) is a transparent 18,688 × 11,008 PNG fitted to the Outline layer of the December 21 Chamber painting. Place it at canvas position (0, 0), above the terrain textures and below the floating-platform layers. It follows the perimeter, room outlines, and six area dividers. The brighter top caps mark walkable faces, and twelve riveted T-joints connect the dividers to the surrounding trim. Use this PNG as the full Chamber’s metal layer.

[Chamber - Dark Core Overlay](Chamber%20-%20Dark%20Core%20Overlay.png) is a second full-canvas PNG at (0, 0). Place it above the brass and below the floating-platform layers. Charcoal fills the deeper stone with a soft edge, leaving about one player height of texture near the room outline. The core crosses the area dividers so their long metal runs recede into the dark terrain.

## Blue Wing metal test

[Warm Brass Overlay](Blue%20Wing%20-%20Warm%20Brass%20Overlay.png) fits 13 fixed walking surfaces in the finished Blue Wing, including the small steps and landings. Both PNGs use the full 18,688 × 11,008 Chamber canvas and register at canvas position (0, 0). The floating platform stamps already carry their own brass.

For the December 19 master with the draft coping visible, place [Draft Brass Cleanup](Blue%20Wing%20-%20Draft%20Brass%20Cleanup.png) directly above the existing coping layer, then place the Warm Brass Overlay above it. If the Blue Wing draft coping has already been hidden or removed, use the Warm Brass Overlay by itself. The cleanup contains only the occupied pixels of the seven earlier Blue Wing rails, restored from the matching bare terrain.

## Earlier section workbooks

Use the [Chamber Layout Blockout](Chamber%20Layout%20Blockout.kra) as the full-map outline for the next paint pass. The [overview image](Chamber%20Layout%20Blockout.jpg) shows the floating Follower room on the enlarged central island, new approach and recovery ledges, the rounded terrain, and the closed east merchant annex.

The blockout uses the original 18,688 × 11,008 canvas with a world origin of (−9,984, −5,632). The island floor stays level at the old block's elevation. The room shell, island, ledges, Follower and Wayfarer's Loom placements, and rounded terrain are separate paint layers. Use **Terrain paint**, **Foreground paint**, and **Background and parallax paint** for new work. The First Loom Shrine remains marked as a background landmark. The new shapes are an art blockout for a later collision and camera pass in Godot.

Paint the five sections separately using the registered room boundaries below. The [section bounds map](Chamber%20Painting%20Map.jpg) shows how their canvases fit. Each file is at full game scale. Matching door crosses sit at the same world positions in both neighboring files. Start with the Neutral Hub and establish the floor and ceiling at each entrance. Continue those shapes in the wing files. The Hub owns the door frames and the immediate thresholds. Leave some paint overlap around each doorway for fitting the join.

| Workbook | Size in pixels | Top-left in Godot world coordinates |
| --- | ---: | ---: |
| [Red Wing](Red%20Wing.kra) | 7,936 × 5,024 | (−8,960, −4,864) |
| [Blue Wing](Blue%20Wing.kra) | 6,784 × 5,256 | (1,408, −4,864) |
| [Yellow Wing](Yellow%20Wing.kra) | 7,296 × 5,008 | (−8,576, −144) |
| [Neutral Hub](Neutral%20Hub.kra) | 6,400 × 9,984 | (−2,944, −5,120) |
| [Boss Wing](Boss%20Wing.kra) | 7,040 × 4,544 | (1,408, 320) |

Use **Door Registration and Scale** for the shared door crosses, the 126 px player-height ruler, and the 256 px tile ruler. The [section registration file](Section%20Registration.json) records the offsets for cropping the revised outline into each workbook. The workbooks' existing **Gameplay Guide — 1:1** layers trace the saved Godot layout. Hide them in areas where you are painting over the revised outline.

## Start painting

1. Keep the canvas size and origin. Block out the floors, walls, and ceilings on their named layers. Use the large floor, ramp, wall, and ceiling stamps to establish the silhouettes. Use a fill brush or pattern inside your selection to carry the stone through long faces.
2. Put the new ledges on **Floating Platforms** and align their flat brass tops to the blue platform guide. Short, medium, and long start at 256, 448, and 768 px. The ledges already have brass. Use **Brass Path Notes** for a rough guide wherever the fixed floors, returns, or door thresholds should get brass later. Keep the **Brass Pass** layer available for the fitted trim.
3. Stamp backing moss and leaves on **Rear Foliage**. Keep flower heads and small overlapping plants on **Foreground Foliage**. Leave some space along the rail for the animated grass in Godot.
4. Toggle off the registration, gameplay, and paper layers when reviewing transparent art. Keep the layered KRA files so the outlines, brass paths, and foliage remain adjustable during assembly.

## Krita stamp bundles

Use the **Threadbound Demo - Red**, **Blue**, **Yellow**, or **Neutral** tags in Brush Presets. For a second workstation, use **Settings → Manage Resource Libraries → Import** for each bundle. The cross-color **Threadbound Demo - Floating Platforms** and **Threadbound Demo - Foliage** tags also work in the Boss workbook.

| Bundle | Palette and use |
| --- | --- |
| [Red](Threadbound%20Demo%20-%20Red.bundle) | Oxblood ironstone, warmer brass on ledges, charcoal grass, ash blossoms, and ember spires |
| [Blue](Threadbound%20Demo%20-%20Blue.bundle) | Woven navy slate, gold brass on ledges, green grass, brassleaf blossoms, and cool moss |
| [Yellow](Threadbound%20Demo%20-%20Yellow.bundle) | Honey limestone, warm brass on ledges, muted plum reeds, and indigo flowers |
| [Neutral](Threadbound%20Demo%20-%20Neutral.bundle) | Gray and charcoal stone, aged brass on ledges, sage moss, and flax seed heads |

Use Neutral for the central route and the shared doorway materials. In the boss room, use the same Neutral base and mix the Red, Blue, and Yellow pieces wherever those colors should read clearly. Every color includes three distinct floating-platform silhouettes with shaped rock undersides and riveted brass built in. Foliage presets named **Scatter** vary size and mirror horizontally. The other stamps place with a single click and keep their proportions.

[Terrain and foliage preview](Terrain%20and%20Foliage%20Preview.jpg) · [Floating platforms preview](Floating%20Platforms%20Preview.jpg) · [Generation notes](Generation%20Notes.md)
