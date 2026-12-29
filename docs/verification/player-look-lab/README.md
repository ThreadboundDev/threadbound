# Demo 2.0 player motion study

## Deep ink compared with AA and Blender C

[Loop all three](guard-motion.html?deep) | [Gameplay video](deep-play.mp4) | [3.15x video](deep-close.mp4) | [Pants detail](deep-hem.png) | [Gameplay still](deep-play.png) | [Idle still](deep-close.png)

Use **Ctrl + apostrophe** in an editor New Journey with starter gear to alternate AB and AA. **Ctrl + ]** jumps to Z (Cycles C) from either. Use **Ctrl + apostrophe** again to return to AB. **Ctrl + [** still compares AA with Y. The default player look is unchanged.

AB shades the live 3D rig. A 15,352-byte lookup stores light blocked from overhead by the cloth, belt and pouches, sampled in Blender across five poses. The contact pass samples the character viewport depth around each visible surface to shade moving overlaps. Diagonal paint strokes soften broad cloth planes. The leather uses fewer highlights and a flatter saddle brown. I also adjusted light on the doll joints, shield and sword guard to balance the darker cloth. These changes are confined to the optional AB look. The added shader pass has a GPU cost that these fixed-step videos do not benchmark.

The videos reuse the original AA and full Cycles C captures with the same Shuttle mask, lighting composite, framing and bold outline. The in-game Z preview still falls back to Y outside its supported moves. Both videos include a half-speed replay. The pants still enlarges the same idle crop 2x in all three columns.

Action, time, sword hand, facing and position logs matched across all 204 frames at both scales. Against C, summed absolute RGB differences in lossless captures fell 8.94% at gameplay zoom and 9.00% at 3.15x compared with AA. In the idle pants region (467, 424) to (653, 498) over the first 72 close frames, the reduction was 12.96%. This measures color differences only. The switch test passed Y, AA, Z, AA, Y, AB, Z, AB and AA. A fresh AA replay matched all 204 original close-up PNGs byte for byte. After toggling AB back to AA, the poses still matched with up to 88 different pixels per 1120 by 840 frame. The independent AA replay reported four instances and two resources in use at exit after saving all frames. Both final AB captures exited cleanly.

### Reproduce deep ink

Start with the AA comparison below. Keep its original `$game`, `$motion` and AA capture folder. The new Blender bake reads the saved poses without opening or saving an artist's working file.

```powershell
$wash = $env:GUARD_REVIEW_DIR
$env:GUARD_REVIEW_DIR = $motion
blender -b --factory-startup --python-exit-code 1 --python tools/art/bake_live_wash.py -- --deep
$env:GUARD_REVIEW_DIR = (New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid()))).FullName
$env:APPDATA = $env:GUARD_REVIEW_DIR
$env:LOCALAPPDATA = $env:GUARD_REVIEW_DIR
godot @game --deep
godot @game --deep --close
godot @game --return-aa --close
godot @game --test-wash
python tools/art/package_live_wash.py $wash $motion --deep $env:GUARD_REVIEW_DIR
```

## Live wash and Cycles C

[Loop all three](guard-motion.html?wash) | [Gameplay video](wash-play.mp4) | [3.15x video](wash-close.mp4) | [Run still](wash-play.png) | [Idle still](wash-close.png)

In the integrated Godot 4.8 editor, start New Journey with starter gear. **Ctrl + [** switches between AA (live wash) and Y (inked storybook). **Ctrl + ]** switches to Z (Blender Cycles C) and back to Y. Both shortcuts select Shuttle. AA is an optional live study. The original default, Y, enemy art and Cycles assets are unchanged.

AA uses the same rig, glove pose, cloth, mask, weapon ink and camera as Y. Four approximate lights, the existing key shadow, soft color bands and brush marks run in the spatial shader. Blender estimates persistent contact shading from 24 rays per vertex at three poses. The 172,500-byte lookup also gives the shield planks coordinates for grain and the shadow beneath the straps. Rebuild it if the mesh or vertex ordering changes. The lighting assumes this review camera. Moving contacts, particularly where the hand crosses the shield, still differ from Cycles. AA does not sample animation frames.

The columns use the original Y capture, a fresh AA capture and the original full-resolution Blender C sequence played back in Godot. C in the videos covers the entire sequence. Playable Z uses the smaller preview pack and falls back to Y for some moves. Both videos show 204 frames at 60 Hz followed by the same frames at half speed. This is a fixed-step capture, not a performance benchmark.

The action, phase, right hand, position and facing logs matched at both zooms. Summing absolute RGB channel differences over the same lossless crops against C gave 37.71% less error than Y at gameplay zoom and 37.75% less at 3.15x. This measures color agreement only. The shortcut test passed Y to AA to Z to AA to Y. Returning to Y reproduced all pose logs with at most eight changed pixels per 1120 by 840 frame. Verbose shutdown logs identified outstanding audio playback resources after capture.

### Reproduce the three-way comparison

Start with the completed guard motion study below, keeping its original `$game` and `$env:GUARD_REVIEW_DIR`. The Blender step reads its saved poses. Use a separate disposable profile for the new captures.

```powershell
$motion = $env:GUARD_REVIEW_DIR
blender -b --factory-startup --python-exit-code 1 --python tools/art/bake_live_wash.py
$env:GUARD_REVIEW_DIR = (New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid()))).FullName
$env:APPDATA = $env:GUARD_REVIEW_DIR
$env:LOCALAPPDATA = $env:GUARD_REVIEW_DIR
godot @game --wash --close
godot @game --wash
godot @game --return-y --close
godot @game --test-wash
python tools/art/package_live_wash.py $env:GUARD_REVIEW_DIR $motion
```

## Same illustrated treatment, live and exported

[Switch comparisons in place](proof.html) | [Gameplay video](proof-play.mp4) | [Close-up video](proof-close.mp4) | [Lossless run](proof-close-run.png)

The 4.8 capture exports Y's transparent 1600 by 1800 viewport with the Shuttle mask, reloads each PNG as a sprite and composites it through the same in-game lighting, outer ink and sword trails. Live Y and lossless playback produced byte-identical screen captures on all 204 frames at each zoom. The timing logs match across all four views. The MP4s use lossy encoding. Use the stills for fine detail.

The 75% playback combines a 1200 by 1350 Lanczos resize with alpha edge repair and BC7 compression. The in-game display footprint stays fixed. C is an independent Blender lighting and illustration reference from the previous comparison. Its visual differences include the lighting and ink changes. The capture replays a fixed sequence and does not test arbitrary transitions, layer ordering across outfits or streaming performance. Gameplay zoom captures again reported four leaked instances and two resources in use at exit after all frames were written.

### Development recommendation

Keep the live rig and editable Blender assets during development. Keep the camera, ground pivot, weapon sockets and per-clip time mapping reproducible. Before committing to a large bake, test one contrasting weapon, mixed gear and a different mask through attacks, turns, interrupts and a traversal move. Check occlusion, contact timing, frame cost, loading and memory on target hardware. Reserve the full export for content lock if the offline treatment still wins. Allow time for integration and QA before release. This study does not change the playable renderer.

### Reproduction

Use the existing Cycles sequence described below for `$motion`. Set `$game` as in the motion instructions. Use a fresh scratch folder and the same graphical Godot 4.8 environment.

```powershell
$motion = $env:GUARD_REVIEW_DIR
$env:GUARD_REVIEW_DIR = (New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid()))).FullName
$env:APPDATA = $env:GUARD_REVIEW_DIR
$env:LOCALAPPDATA = $env:GUARD_REVIEW_DIR
godot @game --export-y --close
godot @game
godot @game --replay-y --close
godot @game --replay-y
godot @game --y75 --close
godot @game --y75
python tools/art/package_y_proof.py $env:GUARD_REVIEW_DIR $motion
```

## Playable Cycles C preview

Start **New Journey** from the integrated Godot 4.8 editor with starter gear. Press **Ctrl + ]** to compare **Z  Cycles C** with **Y  Inked storybook**. The original C slot is an earlier shader. Both sides of this shortcut wear Shuttle. Z fixes the mask to the one in the bake. The usual wheel zoom and outline controls still apply.

The preview uses 205 unique native-resolution images. A full idle loop uses 98, the run uses 34 and the three ground strikes use 24, 24 and 25. The regular rig drives collision, attachments, animation time and effects. During covered poses, the player viewport skips its 3D draw and the existing composite samples the cropped BC7 frame at its original camera coordinates. The live rig renders transitions, alternate idles, jumps, rolls, water and other unsupported actions. The label adds **(live Y)** while it does. Switching to a different outfit can also leave review mode. Viewports, rig data and live materials stay allocated. Leaving Z frees the frame textures. Switching back involves a synchronous load.

### Sizing a larger bake

The pack contains 82.85 MiB of BC7 data and takes 31.53 MiB on disk with Zstandard. Godot reported about 113 MiB of extra texture memory in this test. For comparison, keeping all 205 untrimmed 1600 by 1800 RGBA8 images resident would take 2.20 GiB. There are 58 indexed clips totaling 99.49 seconds, including variants and some clips a run might never use. At 60 samples per second and 1.25x to 1x playback, rounding each clip up gives 4,781 to 5,983 samples. Actual speeds vary and procedural blends would need separate treatment.

| Hypothetical coverage | Estimated disk space |
| --- | ---: |
| One outfit and one mask | 0.72 to 0.90 GiB |
| Four matching outfits | 2.9 to 3.6 GiB |
| Four options in each of three slots, 64 outfits | 46 to 58 GiB |
| Same 64 outfits with ten masks baked separately | 460 to 575 GiB |

These projections use the sample's average trimmed frame size. Only base and blue have the three fitted slots registered in the current visual loadout. Four choices and ten masks are planning examples. One fully resident outfit at the observed texture-memory delta would cost roughly 2.6 to 3.2 GiB, on top of other game resources. Prefer loading the selected outfit at run start, keeping common moves resident and loading other moves in groups. Test a separate mask layer and shared color variants before commissioning a full combinatorial bake.

### Demo 2.0 check on Radeon RX 6800 XT

Godot 4.8, Vulkan Forward+, VSync off, 60 Hz fixed simulation, isolated New Journey profile, spawner paused. Three alternating passes per mode collected 666 wall-clock frame intervals per mode across idle, run and the combo, excluding loading, readback and the separate jump check. Both use the same Shuttle mask.

| Mode | Median frame | 95th percentile | Median draw calls | Godot texture bytes |
| --- | ---: | ---: | ---: | ---: |
| Y | 20.45 ms | 33.74 ms | 91 | 2,980,370,944 |
| Z (Cycles C) | 20.17 ms | 34.07 ms | 11 | 3,098,778,112 |

The workload had fewer draws with Z, with no clear improvement in frame time. Both missed the 16.67 ms budget here. This is a debug measurement, not a release or crowded combat benchmark. The jump used live rendering, the landing returned to baked idle and switching back to Y restored texture usage. The shortcut also passed from B and D. Godot reported four leaked instances and two resources in use on shutdown after the checks passed.

### Reproduce the playable sample

First generate the main motion capture as described below. Preserve that output directory as `$motion`. Each extra capture needs its own disposable profile and must use the same camera, mask and animation speed. In a scratch PowerShell session with the same `$game` array as below, run the following.

```powershell
$motion = $env:GUARD_REVIEW_DIR
$extra = (New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid()))).FullName
$env:GUARD_MOTION = '1'
foreach ($pass in @('complete','loop-start')) {
    $dir = if ($pass -eq 'complete') { $extra } else { (New-Item -ItemType Directory -Path (Join-Path $extra 'loop')).FullName }
    $env:GUARD_REVIEW_DIR = $dir
    $env:APPDATA = $dir
    $env:LOCALAPPDATA = $dir
    $env:GUARD_END = if ($pass -eq 'complete') { '52' } else { '8' }
    godot @game --poses "--$pass"
    blender -b --factory-startup --python-exit-code 1 --python tools/art/render_y_guard.py
}
godot --headless --script tools/art/pack_cycles_review.gd -- $motion $extra
godot @game --test-cycles
```

## Live Y and Cycles C in motion

[Loop or step through the actions](guard-motion.html) | [Gameplay video](guard-motion-play.mp4) | [Close-up video](guard-motion-close.mp4)

Left is live Y with Shuttle. Right is C from the still study below, rebuilt in Blender for every captured pose. Both use the bold outer contour, the same chamber, the same sword effects and the original Godot camera scales. The two-panel videos retain native screen pixels at gameplay zoom and 3.15x. Each plays 204 frames at 60 fps followed by a half-speed replay. The viewer loops the first pass only and can change zoom while paused.

| Viewer frame | Motion |
| --- | --- |
| 1-72 | Idle guard |
| 73-132 | Turn and run left. The viewer isolates frames 97-130 for a repeating stride. |
| 133-140 | Stop and settle into guard |
| 141-164 | Turn right and deliver the first strike |
| 165-188 | Second strike |
| 189-204 | Return to idle |

**What this tests.** Each game frame supplies freshly posed geometry and unlit colors at 1600 by 1800. Blender uses the still study's 64-sample adaptive Cycles settings, plus a normal, depth and material pass. The script measures vertical registration against the dye silhouette, compensating for a draw offset during fast changes of pose. It moves the orthographic camera as a unit. The brush pattern is screen-based, so watch small marks as the shield turns. A scripted Godot replay puts the PNGs in the existing player display while the rig and effects continue to run. This checks appearance and timing. It does not establish real-time streaming cost, sprite memory requirements for a full moveset or arbitrary blends between actions.

**Reproduction.** Use a fresh disposable profile as in the still study below. Allow space for the mesh files, linear EXRs and PNGs. Use a graphical Godot 4.8 session, Blender 5.2, Python with Pillow, ffmpeg and ffprobe. Set `GUARD_FONT` if Segoe UI Bold is unavailable. For optional HIP acceleration, set `GUARD_HIP` to a matching substring of the GPU name.

```powershell
$env:GUARD_REVIEW_DIR = (New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid()))).FullName
$env:APPDATA = $env:GUARD_REVIEW_DIR
$env:LOCALAPPDATA = $env:GUARD_REVIEW_DIR
$game = @('--audio-driver','Dummy','--disable-vsync','--fixed-fps','60','--windowed','--script','tools/art/capture_y_guard.gd','--','--motion')
godot @game --poses
godot @game
godot @game --close
$env:GUARD_MOTION = '1'
blender -b --factory-startup --python-exit-code 1 --python tools/art/render_y_guard.py
godot @game --sprites
godot @game --sprites --close
python tools/art/package_y_motion.py $env:GUARD_REVIEW_DIR
```

The packager checks all five timing logs, including the sword hand position, facing and player position. It checks the unique transparent frames and dye bounds, then checks the frame count and rate of the encoded videos. The scratch folder retains a full-resolution C video and a ZIP of straight-alpha frames with the flip and timing data. Those source frames omit the in-game outer contour and trail. All five timing logs matched. Across 204 unique frames, the mean overlap of the dye and sprite silhouettes was 99.51% (minimum 98.11%, intersection over union at 50% opacity). Both gameplay zoom captures reported four leaked instances and two resources still in use at shutdown after writing all frames.

## Blender guard study

[Switch A/B/C in place](guard.html) | [Gameplay](guard-gameplay.png) | [Close](guard-close.png) | [Cycles sprite](guard-cycles.png) | [Inked sprite](guard-print.png)

A is live Y with Shuttle. B is a Cycles render with separate weapon contours. C adds ink based on geometry and a directional brush treatment. The Blender PNGs are transparent single-frame tests at 1600 by 1800. Both pass through the same Godot player composite as A. The PNGs alone omit the in-game outer silhouette. No runtime selection, enemy assets or default player materials changed.

**Method.** The capture uses the fitted right-hand guard in idle_4 at 1.5625 seconds. It exports 39 posed surfaces including both weapons, plus a camera-aligned reference for the unlit dyes. Blender rebuilds the geometry, projects those dyes from the camera, and computes new lighting with four area lights, contact occlusion, up to four bounces and a 64-sample adaptive Cycles budget. A separate normal, depth and material pass guides weapon separation and interior line weight. The view-dependent dye projection and screen-space marks are specific to this pose. The motion study above repeats the projection for each pose.

**Reproduction.** Start in the integrated checkout with Godot 4.8 and Blender 5.2 on PATH. Use a new scratch directory for the disposable New Journey profile. Run the following in a fresh PowerShell process so the profile settings only affect the capture session.

```powershell
$env:GUARD_REVIEW_DIR = (New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid()))).FullName
$env:APPDATA = $env:GUARD_REVIEW_DIR
$env:LOCALAPPDATA = $env:GUARD_REVIEW_DIR
godot --audio-driver Dummy --disable-vsync --fixed-fps 60 --windowed --script tools/art/capture_y_guard.gd
blender -b --factory-startup --python-exit-code 1 --python tools/art/render_y_guard.py
godot --audio-driver Dummy --disable-vsync --fixed-fps 60 --windowed --script tools/art/capture_y_guard.gd -- --compare
```

Use a graphical Godot session for both captures. The second one loads the two Blender frames temporarily in the existing display. It holds a tier-zero, normal-size Threadling at frame zero in the same chamber at default zoom and 3.15 times zoom. RGB comparisons for both renders and both zooms found no differences outside the player region. One comparison session reported six leaked instances and three resources still in use on shutdown.

## V through Y beside the Threadling

[Gameplay zoom](ink-gameplay.png) · [3.15x close-ups](ink-zoom.png) · [Motion comparison](ink-motion.mp4) · [Live and exported stills](ink-sprites.png)

In the 4.8 editor, start New Journey with the base outfit. From B, press `Shift + [` to reach S, then `]` three times for V. Use `Shift + ]` once from Loomed to get Shuttle, the mask in the captures. Use `]` for W, X and Y or `[` to go back. These are live skinned models rendered into a transparent viewport and composited into the level.

| Look | Treatment |
| --- | --- |
| V | Previous Story ink treatment and fixed outline |
| W | Variable outline width, broken interior pen lines and deeper creases over V's cel shapes |
| X | Five paint values, directional brush marks, baked recess shading and a softer outer line |
| Y | Pen and paint together, cooler cloth shadows and brighter accents on folded edges |

**Capture conditions.** Identical Shuttle mask, guard sample, bold outline setting and chamber lighting. Staged a standard 1.0 size tier-zero Threadling beside the player through the demo spawner and held its first idle frame for the stills. The gameplay grid uses native pixel crops before viewer scaling. Compared the images at both zooms. All differences fall inside the player region. No enemy art, behavior, default gear or attack poses changed.

**Fold bake.** Run Blender in background factory mode with `--python tools/art/bake_review_folds.py` from the project root after changing jointed.glb. This writes jointed-folds.bin using the exported vertex order. R stores short-range ambient occlusion from 40 hemisphere samples per vertex. G and B store concave and convex curvature. The 15,352 input positions matched the Godot mesh in order. Only W through Y sample the lookup. Brush marks use the existing UVs. The display's pen option is off by default.

**Sprite check.** Saved one frozen 1600 x 1800 V viewport frame as PNG, reloaded it as a static texture on the same Sprite2D and compared RGB pixels at both zooms. Live and full-resolution stills matched exactly. A 400 x 450 resample at the same apparent size softened the edges and face. This isolates texture resolution. It does not test a new offline lighting pass, painted corrections or animation frame rates.

**Motion.** Paired the original V footage with isolated 60 Hz captures of W, X and Y using the same actions and timing, then repeated at half speed. All 240 action, time and right-hand origin samples matched per look. Checked the blade and hand skins, pen setting and visibility on returning to B. As in the earlier studies, some sessions reported four leaked objects and two resources still in use on shutdown.

## Live doll and porcelain studies

[Matched guards](doll-guard.png) · [Mask turnarounds](doll-masks.png) · [Gameplay and enemy art](doll-cast.png) · [S and V in motion](doll-motion.mp4) · [Bare doll and V](doll-base.png)

In the integrated Godot 4.8 editor, start New Journey with the starter outfit. From B, press `Shift + [` for S, then `]` to step through T, U and V. Use `[` to go back. On T through V press `Shift + ]` to cycle Loomed, Shuttle and Lantern independently of the outfit. Use the wheel to zoom and backslash to reset. Return to S and press `Shift + [` for B before changing gear.

- **S** keeps the existing live graphite, grip, strap and guard.
- **T** keeps the long cut. The new porcelain return, slim temple strap and brass pin follow the head. The guard rotates the hand, fingers, sword and weapon ink together around the right wrist by 17 degrees on idle_4. Live bone transforms, combat, animation clips and sockets are unchanged.
- **U** rolls the sleeves and crops the trousers above the hinges. The end bindings follow the upper arms and thighs.
- **V** uses the same mesh as U with an ivory collar, deeper ink on the folds and broader cel bands. The mask plates are paint alternatives on the same fitted shell. They have no gameplay effects.

The guard grid uses the same frozen animation sample and bold outline. The mask sheet compares S with all three paints on V using the head camera and hidden blade. The cast sheet uses crops at normal gameplay zoom enlarged equally above four existing sprite frames scaled for inspection. Enemy heights are illustrative. The video pairs S and V with Shuttle at 60 Hz followed by a half-speed replay. The camera follows the player and the HUD is hidden.

### Source and checks

- Run `tools/art/preview_legacy_reference.py` in Blender background mode on Threadbound_Base_Armor_Fit.blend with OUTFIT_VARIANT=jointed and an external OUTFIT_REVIEW_DIR. This reads the saved Gear Fitting Reference. The resulting jointed.glb stores seams and hem bands in UV2 and the cowl boundary in COLOR_0.
- Run `tools/art/preview_inset_porcelain.py` on Blank_Porcelain_Mask.blend with MASK_VARIANT=tailored and the existing 2048-square Loomed paint.png in that scratch directory. Copy tailored.glb and jointed.glb here for the editor. Neither export saves over the working Blender files.
- Tested bracket shortcuts through S, T, U, V, all three mask options and back to B on an isolated New Journey profile. Checked the hand and blade skins restore and the study meshes hide. Matched S and V action names, timestamps and right-hand bone origins across 240 samples covering idle, running, a jump, two strikes and the grapple throw animation. The test calls the throw without a target. Checked idle clearance again after the throw. Other idle variations keep their authored poses.
- A separate check cleared the three base slots in B and exercised running and the first attack. Gear started at [0, 1, 2] and became [-1, -1, -1] with base ability objects retained. No default loadout or progression change.
- Some isolated exits reported two audio streams still in use and four leaked objects. Verbose logging identified the exploration and chamber WAV streams and their playback instances. The Vulkan loader also reported two missing Epic overlay manifests. The captures used the active Vulkan device. Review only, pending art direction.

**S hand fit** · [Godot close-ups](grip-review.png) and [previous versus fitted grip at 60 fps](grip-review.mp4). The original outfit comparison below predates the hand pass.

**Live comparison** in the integrated 4.8 editor with the starter loadout. Press `Shift + [` to toggle B and S during any action. Use the mouse wheel to zoom and backslash to reset. [Watch the 60 fps capture](live-graphite.mp4) or [compare at the same zoom](live-graphite.png). The offline sprite viewer goes through R.

Open [index.html](index.html) in a desktop browser with its adjacent files. No server or save file required. The viewer opens on Q and R for the [mask comparison](strap-fit.png). **Base gear** shows K, P, Q and R. Select **All eighteen** to see the original 2D doll and the other studies. This is an experiment awaiting visual review.

## Scope and method

- Captured at revision 6abaa216 in the integrated Godot 4.8 project with isolated save data, scripted inputs and starter gear. Idle, run, jump, two swings and an upper-body grapple throw occupy 216 ticks at 60 Hz. The grapple is an animation call without a target or traversal.
- A uses the archived OG_Export_Trial legacy sprite frame map. Its 99 frames use the original drawings and the action windows above. Height and ground registration were normalized for comparison. The poses, costume and attack timing differ.
- B and C are separate captures of the transparent player viewport. Logged height, grapple origin, attack state and animation name matched at all ticks. C uses the adjacent experimental Godot shader in memory, with outfit, doll and sword assigned layers 1, 2 and 3 respectively. Other surfaces use layer 0. The outline shells use six source pixels.
- D uses the captured Godot mesh poses at every fourth tick. Blender 5.2.1 Cycles rendered 54 orthographic frames with a stepped lighting ramp, source textures and a dark silhouette border added when packing the atlas. It tests one starter loadout only.
- E samples C at 15 fps with a continuously animated thread tied to the sash and a throw line. Pose stepping is confined to playback.
- Backgrounds are static crops from the chamber, Blue and Yellow. The viewer centers the player and follows part of the jump at detail zoom. The layers omit the final world light pass. This cannot measure input feel or runtime costs.
- The capture with mesh export logged 11 leaked objects and five resources still in use at shutdown. No game scripts, working Blender files or production assets changed.

The seventeen character atlases have 12 columns of 320 × 300 transparent cells. Keep them with motion.js and the three backgrounds when copying the study.

## Indigo outfit trial

Choose D and F for the original tailoring comparison. [Compare five poses](tunic.png). F tests whether the original silhouette benefits from less texture noise and a more compact hem. It is a review option only.

Run tools/art/preview_outfit_a_indigo.py in Blender 5.2 on the existing Threadbound_Base_Armor_Fit.blend to preview the mesh copy in material preview. Revert without saving to return to the source. The script does not save the file. In background mode set OUTFIT_REVIEW_DIR to an external scratch directory for the temporary GLB. The interactive fitting reel keeps its corrections. As in the Outfit A export, the temporary GLB uses the neutral fit.

The trial narrows and lifts the hem, eases the lower folds, shapes the cuffs and gives the shoulder caps a little more clearance. A two-tone rust sash follows the rest pose UVs. The bake uses lower contrast shading across the three garment surfaces. The comparison changes color and cut together.

The isolated Godot 4.8 run substituted the temporary GLB in memory. All 54 sampled logs matched D for animation, attack state, height and grapple origin. The Blender export warned about armature selection by name. The ten-bone export loaded and animated for the study. Inspect the shoulder near the shield, compressed sash and shorts in extreme bends before considering production use. No source blend, game assets or loadout changes.

## G / Fitted charcoal

[Original 2D, indigo and charcoal](charcoal.png). The 2D sheet has its own poses and timing. G uses a warm dark grey, graphite collar, near-black shorts and a muted brown sash. It tapers the sleeves, waist and shorts and lifts the hem. The second fit leaves more space above the knee to reduce thigh clipping. Some points remain at the outer shorts edges in wide stances.

Use the same preview script and source file as F with OUTFIT_VARIANT=charcoal. The scratch GLB exported ten bones with the same Blender armature warning. Godot 4.8 loaded the trial in memory and all 54 sampled pose logs matched the original bake. The 15 fps Blender render and local viewer controls were checked. No production changes.

## In-game review in Godot 4.8

Start a fresh editor play session. Click the top-center button or press ] to advance and [ to reverse. Right-click the button or press apostrophe to cycle Original, Bold and Heavy. The editor starts with original lighting and Bold. The mouse wheel zooms in and out. Backslash resets zoom.

[In-game looks](in-game.png) and [outline strengths on B](ink.png) show the same chamber platform. B shades the live doll and gear. C and E use the illustrated shader. E holds viewport updates at about 15 fps and adds a moving thread. A, D and F through R use the existing art study sheets with recorded costumes. They cover idle, running, jumps, the first two standing strikes and the throw. The button adds (live) when a missing action uses the underlying rig. Baked frames can differ from live hand positions, weapon trails and equipment. Hit detection and attachments still use the live player. Keep the review files in this checkout. These options are for editor playtesting.

Checked via isolated New Journey with starter gear. Cycled through the modes and outline strengths, tested both keyboard and mouse, and captured normal and zoomed views. Checked G during a run, jump, ground combo, grapple throw and roll fallback. The independent inventory portrait retained its live image with no extra outline while G was selected. The last pass logged no errors. An earlier run logged resource cleanup warnings on exit.

### Weapon separation

[Gameplay comparison](weapon-edges.png) shows the same frozen pose with the individual weapon outlines hidden and visible. The whole-player silhouette stays on Bold. The sword and shield face now keep their own depth-tested edges when the silhouette setting changes. The shield boards and straps share the outer boundary. Portrait-specific widths are unchanged.

For D, F and G, rendered a second Blender pass from the same 54 poses per outfit. Sword and shield coverage were recorded separately with the rest of the character occluding them. Their borders are baked into the sheets. A retains its original art. Tested live lighting, B, C and E switches, idle, run, jump and both swings. The isolated outline test reported two objects and one resource left at shutdown. The final full review pass logged no errors.

## Base gear study

[Compare the four outfits](gear-study.png). Select **All eighteen** to find H, I and J. These are baked previews. The starter loadout is unchanged.

- D shows the current tattered cut under the Blender lighting.
- H uses the retained Outfit B export from FittedSets/base_outfit_b.glb.
- I uses the identical posed geometry and camera as H. It replaces the older fabric and trim in the render with flat charcoal above a dark lower garment, with a brown sash. UVs were checked against the archived GLB before using rest height for the color boundaries.
- J uses a new 5,184-triangle outfit over the same ten deformation bones. The shirt stops at the hip, separate leg cuffs end above the knee, and a folded red collar and waist tie replace edge trim. The Blender source is tools/art/preview_clean_wrap.py. Run it from the repository against Threadbound_Base_Armor_Fit.blend in Blender 5.2. In background mode set OUTFIT_REVIEW_DIR to an external scratch folder for wrap.glb. Interactive previews are temporary. Revert without saving the fitting file.

The trim breaks up the shirt at gameplay size. Removing it helps, but H and I share a thigh breakthrough in the run. J keeps the pivots clearer and still needs a fabric pass. This is a design comparison awaiting review. No replacement selected.

Checked 54 samples for matching height, clip and attack state with D. The capture faced the other way during some attacks, so the projected hand coordinates differ. The bake uses the unmirrored model. Checked the offline controls and all three new options in Godot 4.8. Tested J during movement, jump, combo, throw and roll fallback. The temporary Blender export warned about armature selection by name. Godot logged four leaked objects and two resources in use on shutdown.

## K and L / Gear Fitting Reference

[Compare idle, running and the overhead swing](reference-study.png). In a fresh editor session press [ eight times from Original lighting for L and once more for K. Both previews use the current articulated doll, hands, starter boots, weapons and separate weapon outlines. The Reference contributes the cowl, wrapped tunic, belt, pouches and full trousers. The original loadout stays intact.

The fitting script tools/art/preview_legacy_reference.py runs in Blender 5.2 against LocalOnly/Equipment/BaseArmorReview/Threadbound_Base_Armor_Fit.blend. It reads Base_LegacyOutfit_Reference from the saved Gear-FBX-Handoff/Blender/Threadborne_Gear_Fitting.blend and checks island sizes before assigning weights. Run in background mode with OUTFIT_REVIEW_DIR set to an existing external scratch folder for reference.glb. The script only prepares the garment. It never saves either Blender file.

- The temporary 12-bone export used the preview slot in an isolated 4.8 capture. Blender warned about selecting the armature by name. All 54 samples matched D for height, attack state and animation. Projected hand coordinates differed on 19 samples.
- Both Cycles renders omit the covered doll chest and legs. The unmasked torso breaks through the crossover on an overhead swing. This mask belongs to the render only. A live fit would need its own coverage check.
- K uses the original texture and D lighting. L multiplies cool cloth by (0.57, 1.27, 2.98) in linear color and warm areas by (1.4, 1.18, 0.99), blending over red minus blue from 0.004 to 0.04. Its outfit light steps are 0.16 and 0.70 with cooler shadows. The doll and props keep D lighting.
- Checked the offline controls and static backgrounds, both looks in the chamber, L in motion through the throw, roll fallback and the independent inventory portrait. The editor test logged four leaked objects and two resources still in use on exit. The separate pose capture logged no errors.

The long trousers simplify the knees in combat. The distressed sleeve and tunic edges still create small bright shapes. Review at gameplay zoom before choosing a cut or palette.

## M / Midnight + Loomed

[Gameplay size](midnight-study.png) and [larger Blender renders](midnight-detail.png). Press [ seven times from Original lighting in a fresh editor run. The guard pose hides part of the porcelain face behind the sword. Watch the first swing for the clearest view.

- This preview keeps the Reference cowl, crossover, sash and pouches. The sleeves end above the elbow in a rolled cuff. Two split panels follow the thighs separately over full trousers. Six flat colors replace the entire outfit texture. The underlying wrap fold, dark cuffs and hem define the seams. The sword and shield retain separate baked ink.
- Run the Reference fitting script with OUTFIT_VARIANT=midnight for midnight.glb. The optional branch exports only the clothing. The capture used LocalOnly/Equipment/Masks/loomed_mask.glb with the existing mask preview on the current doll in an isolated editor test. The mask and weapons are part of the final sprites. Changing inventory items does not redraw these frames.
- The cloth uses a three-step Cycles ramp at 0.16 and 0.73. The porcelain uses a lighter shadow to keep it separate from the wood. Covered parts of the chest, shoulders, upper arms and legs are omitted during rendering. The boot and glove coverage, elbow pivots and hands retain the current starter setup. The temporary 12-bone export logged the same armature selection warning as K.
- Checked all 54 posed frames against D for animation, height, attack flag and projected hand position. All matched. Verified atlas cell bounds, viewer controls, three backgrounds, editor cycling, running, jumping, two swings, grapple throw, live roll fallback and independent inventory portrait in an isolated Godot 4.8 session.

At high zoom a narrow brown sliver is visible on the diagonal wrap during the first swing, and the boot wraps are busier than the flat tunic. Check the pouch against the panel on high knee lifts. The bake covers one loadout and the same actions as K. The original guard pose, live rig and production gear remain unchanged.

## N / Graphite + Loomed

Keep the base gear neutral and reserve blue for the Blue set. [Gameplay comparison](graphite-study.png) and [large renders](graphite-detail.png). Press [ six times from Original lighting for N. In the viewer, select K and N and choose **Show pair**. Compare M and N with the Run loop to see how the folds read around the knees. This is an editor preview awaiting review. The equipped starter gear is unchanged.

N uses the 54 recorded K poses and the Loomed shell from M. Each shell pose follows a rigid fit to 680 corresponding head vertices. Maximum absolute coordinate error was below 0.000001 in capture space. The K tunic and trousers retain the original weave and frayed silhouette. The Cycles shader maps texture luminance to warm charcoal, compresses the brightest trim and uses neutral shadows. The sash and both pouches keep their own leather color. The shader uses cloth light steps at 0.16 and 0.73. Sword and shield coverage was rendered separately.

Checked all atlas cells, viewer controls and three backgrounds. Verified the editor shortcut, K/M/N cycling, running, jump, two standing swings, throw, live roll fallback and separate inventory portrait in Godot 4.8. The recorded hands inherit K's differences from D. Small flashes of wood remain above the boots, and the sword crosses the mask in guard.

## O / Graphite + fitted blank

Press [ five times from Original lighting in a fresh editor run. Select O and P in the [viewer](index.html) using **Show pair** and the Attack loop. [Larger renders](ivory-detail.png) show the unpainted surface. O preserves the graphite clothing, lighting, pose timing and separate weapon outlines.

Use the November 19 fitted [Blender blank](../../../ArtSource/Player/Blender/Blank_Porcelain_Mask.blend) and [game export](../../../Assets/Threadborne/Equipment/Masks/blank_porcelain_mask.glb) from commit 120562ee for future paint tests. The object has a Paint UV layer and head attachment metadata. The GLB is a rigid shell in head-local space with no skin or eye cutouts. M and N use the earlier Loomed mesh.

The [ten mask concepts](../../design/pattern_system.md#ten-concepts-adapted-to-threadbound) include embroidery motifs and proposed effects. The [Loomed and Hermit studies](../../../work/loomed-hermit-mask-studies/README.md) cite the original ten-mask sheet. Their images predate this blank and serve as paint references.

- Applied the Godot 4.8 head transform to the blank and aligned it to each graphite pose using 680 corresponding head vertices. Across 54 samples the maximum absolute fit error was below 0.000003 in capture space. Mesh intersection checks found no contact with the wooden head surface or Reference outfit. Minimum sampled distance from a shell vertex to the head was about 0.002 in the same units.
- Checked all atlas cells and viewer controls, and tested editor cycling, run, jump, both strikes, throw, roll fallback and independent inventory portrait with an isolated profile. The editor test reported four leaked objects and two resources still in use on exit. Unsupported actions return to the live rig. The mask is baked into the review frames only.

## P / Inset Loomed

Press [ four times from Original lighting in a fresh editor run. [Fit views](porcelain-fit.png) hide the weapons for inspection. [Outfit renders](porcelain-detail.png) show how the same mask reads during the run and swings. The [source and rebuild notes](../../../work/loomed-hermit-mask-studies/README.md) include the original ten-mask sheet.

The fit is authored once in head-local coordinates. The shell follows the shape of the face. Its rolled inner edge sits 0.002 to 0.0035 model units under the wood along the forward axis. The visible face stays above the wooden surface. Across all 54 samples the painted front and cowl passed intersection checks. Only the rim and return intersected the head. The separate Godot 4.8 attachment test measured less than 0.000001 deviation from the identity head-relative transform across sampled poses.

P is a sprite review. It preserves O's graphite outfit. Checked all atlas bounds, viewer controls, switching, running, jump, combo, throw, roll fallback and portrait. Unrecorded actions and the portrait show the unmodified live loadout. The isolated live attachment test reported six leaked objects and three resources on shutdown. The editor selector test reported four objects and two resources on shutdown.

## Q / Leather stitching

Press [ three times from Original lighting in a fresh editor run for Q and once more for P. The [comparison](stitch-comparison.png) shows the first swing and the run in detail, then three poses at gameplay size over the chamber backdrop. Select P and Q in the [motion viewer](index.html) and click **Show pair** to compare the stitching.

Q uses P's inset Loomed mask, graphite fabric, pose samples and weapon outlines. The wrap, shoulder caps, sleeves and split tunic panels have short leather stitches. The frayed edges retain the graphite shading. This is a sprite study for review. The live gear remains unchanged.

In Blender 5.2, call `add_stitches(mesh, reference_glb, wool, multiply)` from [preview_leather_stitches.py](../../../tools/art/preview_leather_stitches.py) once on the triangulated Reference garment. Use K's fitted GLB, the graphite color ramp node and the light multiply node from the first cloth material. Keep vertex and loop order fixed when updating poses. The extra UV layer follows the garment. A coverage mask mixes one linear brown (0.236, 0.098, 0.044) into the cloth before the same three light steps as P.

The two sets of 54 raw renders had identical alpha in every frame. Both packed sheets passed cell bounds checks. Checked viewer playback, pair selection, stepping and three backgrounds. Tested the reverse shortcut, P/Q switching, run, jump, two swings, throw, live roll fallback and the separate inventory portrait in an isolated Godot 4.8 session.

## R / Strapped Loomed

Press [ twice from Original lighting in a fresh editor run for R and again for Q. The [fit comparison](strap-fit.png) pairs detail renders with Godot 4.8 screenshots from the run and first swing. The [viewer](index.html) starts with these two outfits in sync.

R retains Q's stitched graphite clothing, weapons and paint. The porcelain return sits 0.00175 units into the wood, half the previous maximum inset. The front moves forward by 0.013 units to expose the bevel. A leather band follows the head with a brass stud at each temple. The [study export and rebuild notes](../../../work/loomed-hermit-mask-studies/README.md) describe the rigid head attachment.

In the isolated 4.8 attachment test, maximum head-relative transform deviation was below 0.000001. Across 54 poses the painted face stayed clear of the wood and the complete assembly stayed clear of the cowl. Both atlas bounds and viewer controls passed. Checked reverse selection, switching, run, jump, both strikes, throw, live roll fallback and inventory portrait. R is an editor sprite preview. The portrait and unsupported moves still show the underlying live gear.

## S / Live graphite

Press [ once from Original lighting in a fresh editor run. R uses a cropped 320 x 300 sprite at 15 fps with five cells for the first strike. S uses the same 1600 x 1800 viewport, active skeleton, animation time, hand geometry and weapon outlines as B. S has its own hand fit. The stitched cloth follows the existing bones. The rigid shell follows the head. An editor-only copy of the visible doll omits wood covered by the longer garment. The clothing is two-sided, including the underside of the split tunic. Switching out restores the starter visuals. S requires the starter outfit and runs only in the debug look selector.

The shader approximates the Blender ramp under the live viewport's color processing. S is a fit and motion preview. Fine tonal differences from R are expected. No final gear, animation or hand asset has been replaced.

### Verification

Two isolated New Journey captures used the same scripted inputs at a fixed 60 Hz. All 240 sampled action names, logical states, animation times and right-hand origins matched. The video follows the player and omits sound. Its fixed time step tests animation sampling, not hardware frame rate. Checked idle, run, jump, landing, both strikes and grapple throw. A separate run checked roll, portrait initialization, repeated hotkey switching, visibility restoration and zoom reset. The B/R/S still uses a paused idle in the same scene. The live modes sampled the viewport directly throughout the first strike.

To rebuild the garment, use the K fitting instructions with OUTFIT_VARIANT=live. The Blender script removes three duplicate triangles during validation and adds a second UV layer using the same seam coordinates as Q. Copy graphite-live.glb into this directory. Blender warned about selecting the armature by name. The 12 rest binds matched the live rig in Godot. Keep R's [strapped mask](../../../work/loomed-hermit-mask-studies/loomed-strapped.glb) available.

### Initial hand inspection

[Blender grip inspection](finger-fit.png) shows the sword above and the shield hand below. The left column uses the captured geometry. The right column tests moving each long finger chain as a unit by the difference in root position between the modular GLB and the saved Base Armor Fit rig. Their vertical rest offsets differ by about 31 mm at the index and ring and 33 mm at the middle and little finger. The test estimates palm orientation from captured hand vertices, so the right column is a fit study only.

Moving the roots alone left gaps at the first joints and drove several fingers into the wrap. The initial test offsets were discarded.

### S hand fit

The [close-ups](grip-review.png) use the same paused poses in Godot with the correction off and on. The first two rows show the sword hand at guard and during the opening swing. The last row shows the shield hand. The [motion comparison](grip-review.mp4) uses the same graphite outfit for both takes.

The [Blender fitting script](../../../tools/art/preview_graphite_grip.py) defines the wooden link axes and sword grip in exported rest space. Run it in Blender background mode with Threadbound_Base_Armor_Fit.blend and an external OUTFIT_REVIEW_DIR. Copy graphite-grip.json into this directory. The script reads the fitted knuckle sockets and writes the review transforms without saving over the working file. These coordinates are specific to the current modular hands and starter sword.

The [S preview](../../../Src/Global/graphite_grip_review.gd) applies the transforms to a private copy of the hand skin. The right fingers maintain a closed grip relative to the sword hand. The left fingers follow the animated joints with 85 percent of each relative bend, starting at the fitted sockets. The thumb travels with the grapple motion. Switching away from S restores the original skin. The gameplay skeleton, sword mount, blade endpoints and shield remain unchanged.

Isolated Godot 4.8 checks covered switching three times with Shift + [, idle, run, jump, both strikes, grapple release and return. The two 240-tick recordings matched action, clip position and right-hand origin. Nine sampled poses exported back to Blender showed contact at all long-finger hinges on both hands and no intersection between the tested finger surfaces and sword. Thumb transitions have blended weights. The back of the wrap still enters the inside of the palm slightly. Review that hidden contact and the thumb against the hilt before a production export.
