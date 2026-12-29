# Upper Chamber terrain studies

[Open the comparison](index.html) for B, B+C and C. Press G to overlay collision guides on the hybrid. **Original five** restores the first comparison. Select any pair, choose **Full size** and press Space to alternate. Z switches camera distance. Click a panel for its original 1920 x 1080 PNG.

[Gameplay board](board-play.png) | [2.5x board](board-close.png)

## B+C - Mended masonry

[Gameplay board](trio-play.png) | [Detail board](trio-close.png) | [Gameplay alignment](fit-play.png) | [Detail alignment](fit-close.png)

B+C keeps B's weathered stone and plants and uses C's golden eyelets to close local fractures. The spindle is omitted. The combined sheet is higher contrast than B. For a second room I would try quieter greens and leave some minor platforms completely unrepaired.

### How the fit works

The [layout](../../../Src/Environment/World/painted_chamber_layout.tscn) stores painted image chunks separately from three room contours and 82 one-way ledges. The 82 ledges have 34 distinct local widths in this revision. The comparison reads the scene geometry directly. It leaves the painted files and physics unchanged.

The [art guide](art/guide.png) constrains composition. The generated [B+C sheet](art/mended.png) still needs registration. For this camera only, the script projects part of RoomContour1 into a mesh strip, using measured points along the brass seam to keep fasteners from bending the arch. It positions the long platform at Ledge16 and fits the small one between the ends of Ledge20. Their top edges land at 480.24 and 888.60 pixels in the gameplay capture. The long ledge extends past the screen, so the test only dresses its visible section. The flowers above the lip render behind AB. Turquoise lines trace the actual wall and walkable surfaces, excluding visual protrusions such as brackets. B and C retain the original framing and manual art placement. Recapturing them produced byte-identical PNGs at both distances.

To reproduce, append `--mended` after `--deep` in the command below. The run writes B, B+C, C and the alignment overlay at each zoom. All eight views saved before the same shutdown diagnostics as the original study. Chrome checks covered all three images, both zooms, guide display, the original five, pair mode and full-size switching.

### Scaling this approach beyond the shot

1. Export the painted silhouette and collision paths in one coordinate system. Flag disagreements for review. Preserve each drawn bend, the ends of jumps and the entire top edge of every landing.
2. Approve a small set of interlocking capstones, end pieces, stone wall fills, arch modules, plants and repaired cracks. Author at the intended closest camera scale. Use one palette, stroke width range, light direction and reference character for judging scale.
3. Follow each contour with a narrow border. Fill behind it at fixed texel density. Place intact arches separately so overhangs and sharp bends cannot warp the columns. Fit platforms with end pieces and varied middle spans. Use a stable per-ledge seed and manual overrides so editing a single shape leaves the rest unchanged.
4. Place repairs only on authored cracks, keep clearance around interaction cues and keep foliage behind the feet. Review each new shape against collision overlays, check seams across chunk boundaries and inspect the room in motion before baking foreground chunks for the existing sprite workflow.

Only the static Upper Chamber fit was tested. Arbitrary overhangs, motion, tiled seams and production export still need a separate implementation pass. This proposal makes no change to the playable environment.

## Original five

- **01** uses the current painted Upper Chamber in Demo 2.0.
- **02** uses the original atlas cornice and side tiles, fitted to the curved wall and both shelves for this shot.
- **A** reinterprets those brass arches, dark stones and foliage at higher detail.
- **B** combines weathered masonry, roots and a clean capstone. This keeps the landing edge visible under AB's boots.
- **C** stitches fractured stone together with brass eyelets and golden thread. The large spindle below the arch could suggest a grapple point. Try smaller repairs along regular platforms and reserve the weight for landmarks.

These are still art proposals. The room, collision, player and enemy assets are unchanged. No variant has been adopted. The wall contours and underhangs vary between proposals. Movement and collision were outside this visual comparison.

## Capture

The Godot 4.8 [capture script](capture.gd) uses the live AB Deep Ink player and freezes a Threadling alongside it. It hides the HUD, holds the room and poses, and draws each alternate foreground on a temporary layer. The camera scale is 0.83 for gameplay. The detail camera multiplies that by 2.5 and centers on the encounter, cropping the bottom of C's weight. The initial ten images were captured at 1920 x 1080. In the shared character region above the ledge the maximum channel difference against 01 was two levels out of 255. The offline viewer was checked in Chrome for all five, the default pair, Space, Z and native image loading.

To repeat from the integrated checkout, use a fresh PowerShell session with Godot 4.8 available as godot. The inherited harness starts New Journey, so keep the disposable profile settings below. Use an imported development checkout with graphics enabled. Close the shell afterward.

```powershell
$env:GUARD_REVIEW_DIR = (New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid().ToString()))).FullName
$env:APPDATA = $env:GUARD_REVIEW_DIR
$env:LOCALAPPDATA = $env:GUARD_REVIEW_DIR
Copy-Item docs/verification/chamber-terrain/capture.gd "$env:GUARD_REVIEW_DIR/test.gd"
godot --audio-driver Dummy --disable-vsync --fixed-fps 60 --windowed --quit-after 650 --script "$env:GUARD_REVIEW_DIR/test.gd" -- --deep
```

The PNGs go to GUARD_REVIEW_DIR. The harness loads raw art files for this local study. Godot reported objects and two resources still in use at shutdown after saving all ten views.

## Source artwork and final prompts

The built-in ImageGen tool produced three transparent foreground concepts. A and B used the [room guide](art/guide.png) and the [legacy atlas](../../../Assets/chamber_of_first_weave/Tiles/new_tiles_atlas.png). C used B as its reference. The original actors and background come from Godot.

### [A foreground](art/remaster.png)

Create a premium hand-illustrated 2D platformer terrain SPRITE SHEET in 16:9 landscape orientation. Use reference 1 as a STRICT layout and scale guide; reference 2 is material design only. Redraw the three props ONLY. Actual transparent alpha, absolutely no background. Remove the beige mist, pale distant architecture and shadows. Render the cutout foreground game terrain only. Preserve the exact placement of these THREE disconnected regions in the frame: ONE tall vertical solid cliff WALL against the leftmost edge spanning the FULL image height. Its irregular curved right side follows the guide (x 21% at top, 12% at center, 8% at bottom). TWO a very LONG thin floating platform from x=47% all the way through the right edge, with its perfectly flat horizontal walking surface at y=45%, at least 5 times as long as thick. THREE one single short detached horizontal floating platform at x=19% to x=32%, y=82%, 3:1 aspect ratio. Plenty of empty transparent space between these assets. Exactly flat side elevation, no top surface visible, no perspective. Strong varied near-black ink lines, beautiful graphic novel cel shading, clean legible shapes, warm restrained corner lighting, fine ink brushwork at the edges of large quiet masses. No photorealism, no pixel art, no characters, no writing, no frames, no extraneous decoration between shapes. REMASTERED ORIGINAL. Keep the architectural character, silhouette motifs and colors of reference 2 closely. Dark neutral charcoal cobblestone field with chunky irregular rounded stones individually inked, thin black occlusion, lightly mossy joints. Architectural rhythm: a crisp substantial aged gold segmented beam topped by a SHORT even bed of dense olive-gold leaf tufts, simple square keys over 4 regular elegant pointed gothic arches with a narrow hanging brass pendant at each joint. Stone filling the arches is darker, a straight thin lower band with a few soft trailing greens. Wall has a brass frame on the curving right edge with similarly ornate braces entering dark cobblestone and a few leaves. Give the small platform one arch. Warm gold highlight and clean contours. This is a polished revival of the old atlas.

### [B foreground](art/masonry.png)

Create a premium hand-illustrated 2D platformer terrain SPRITE SHEET in 16:9 landscape orientation. Use reference 1 as a STRICT layout and scale guide; reference 2 is material design only. Redraw the three props ONLY. Actual transparent alpha, absolutely no background. Remove the beige mist, pale distant architecture and shadows. Render the cutout foreground game terrain only. Preserve the exact placement of these THREE disconnected regions in the frame: ONE tall vertical solid cliff WALL against the leftmost edge spanning the FULL image height. Its irregular curved right side follows the guide (x 21% at top, 12% at center, 8% at bottom). TWO a very LONG thin floating platform from x=47% all the way through the right edge, with its perfectly flat horizontal walking surface at y=45%, at least 5 times as long as thick. THREE one single short detached horizontal floating platform at x=19% to x=32%, y=82%, 3:1 aspect ratio. Plenty of empty transparent space between these assets. Exactly flat side elevation, no top surface visible, no perspective. Strong varied near-black ink lines, beautiful graphic novel cel shading, clean legible shapes, warm restrained corner lighting, fine ink brushwork at the edges of large quiet masses. No photorealism, no pixel art, no characters, no writing, no frames, no extraneous decoration between shapes. HAND-DRAWN MASONRY. The strongest feature is the hand-inked geological silhouette of ancient abandoned castle stones reclaimed by nature. Chunky broken charcoal and cool desaturated slate grey blocks, sculpted planes, crisp lit edges of worn flat honey-grey walking stones. Compose a few strong clusters of olive fern, soft moss and trailing vines, roots threading through broken stone, a few tiny ivory blossoms, without a continuous hedge. Hand-chiseled and imperfect. Only sparse small aged brass repairs. NO continuous metal. Under the long landing, a single half-buried crumbling gothic stone arch grown into a hefty mass of DARK irregular boulders, broken asymmetrically along its underside into stepped rock points with little trailing roots and softly dangling leaves. A distinct curving cliff with fieldstone, recessed ruins, trailing leaf clusters. Short floating ledge repeats this material in a chunky wedge. Evoke an ancient, living place.

### [C foreground](art/ruins.png)

Edit this transparent PNG game terrain sheet. Keep exactly the three foreground objects in the same places, the transparent background, the left wall's exact contour, and the flat narrow walkable top edges of both platforms at exactly their present heights, all in a side elevation 16:9 sheet. Reimagine these ancient gothic stone ruins as dark WOVEN RUINS. Remove the greenery, flowers and moss; replace the plants with golden silk stitches desperately holding fractured black stones together. On the prominent long platform split the masonry under its walking surface into SEPARATE charcoal stone fragments. Bridge visible gaps in the stones with real golden threads threaded through pairs of brass eyelets. Very clear thread silhouettes, a few large visible X shaped stitches. Ancient sacred LOOM, finely carved hardware, gold needle tips, one elegant spindle-like weight and fine sagging golden silk between broken arches, dangling from the underside. Several thread repairs across a deep crack on the left wall and a little golden strand holding the smaller platform together. Retain that gothic carved arch detail, near-black cool umber stone, beautiful hatching, graphic black ink outlines, rich old gold thread. A few tiny glints. Highest contrast reserved for thread. The whole structure reads cinematically as an old stone bridge broken into many parts that is now being sewn back together. Do not draw background, characters, writing, perspective, vegetation, lava, or anything else outside the three shapes. Very crisp detailed hand inked illustration. Transparent alpha everywhere between sprites.

### [B+C foreground](art/mended.png)

Built-in ImageGen used B, C and the room guide in that order.

Edit the first transparent terrain sprite sheet (stone and foliage) with the distinctive golden repairs of the second sheet (sewn stone). Third reference is a strict guide for the placement of the three silhouettes only, IGNORE its backdrop. Preserve the exact 16:9 transparent canvas, silhouette, positions, scale and richly hand inked high resolution detail of the FIRST sheet. KEEP that same stone, moss, scattered white daisies, trailing green ferns, brass brackets, gothic recessed arch and light flat capstones. Now stitch the ruins together. Design gorgeous and very legible, deliberate golden thread repairs like the second sheet, just in local clusters: on the long straight platform, a prominent open diagonal fracture to the LEFT of the arch under the first span of the platform, laced together with two unmistakable luminous warm old gold X stitches via little bronze eyelets. A second smaller stitch near the right. On the curved left wall an obvious diagonal split in the dark slate spanning the central section with a run of chunky golden stitches bridging the crack, growing between the plants. A single small V stitch on the little floating platform. Preserve the flat clear light stone line of the upper walking surface on both platforms. Keep the angular black ink strokes and graphic shading. Only these three disconnected pieces, side elevation. Most of the stone stays solid and botanical. No dangling spindle, weights, chains or loops below, no new platforms, no characters or words. No towers or atmosphere or background. Full transparent alpha in the empty spaces.
