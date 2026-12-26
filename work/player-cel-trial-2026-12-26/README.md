# Player cel-shading and clean-outline trial — December 26, 2026

Sections 1-5 record the look-dev trial. Section 7 records the runtime toggle
that Chase approved on December 26, 2026.

## Question

Which 3D model is really in game, and what does he look like cel shaded with a
clean outline?

## 1. The real in-game player model

`Src/Characters/Player/player_live_3d_visual.gd` picks the model at runtime:

1. `Assets/Threadborne/Player/LocalDoll/threadborne_doll_modular.glb` when the
   fitted gear set and weapon exports exist (they do).
2. Otherwise `Assets/Threadborne/Player/LocalDoll/threadborne_doll_equipped.glb`.
3. With `--original-player`, the bundled
   `Assets/Threadborne/Player/Equipped3DTest/threadborne_equipped_combat_swings.glb`.

The three playable scenes also force the modular doll in their `Live3DVisual`
override (`model_scene = threadborne_doll_modular.glb`):

- `Src/Environment/World/Chamber Of The First Weave - Demo 2.0.tscn`
  (also `object_outline_width = 1.0`, `receive_level_lighting = false`)
- `Src/Tests/Roguelite/blue_roguelite_playtest.tscn`
  (also `material_colored_outline = true`; keeps `object_outline_width = 2.0`
  and `receive_level_lighting = true`)
- `Src/Environment/BlueBiome/blue_blockout.tscn`
  (`object_outline_width = 1.0`, `material_colored_outline = true`; keeps
  `receive_level_lighting = true`)

The capture script printed the same result live in the engine:

```
model   = res://Assets/Threadborne/Player/LocalDoll/threadborne_doll_modular.glb
gloves  = base_fitted_gloves  (Equipment/OutfitATrial/base_grapple_glove.glb)
boots   = base_fitted_boots   (Equipment/FittedSets/base_boots_b.glb)
chest   = base_fitted_head_chest (Equipment/OutfitATrial/base_outfit_a.glb)
weapon  = base_sword_shield   (Equipment/base_sword.glb + base_shield.glb)
```

So the model on screen is the **modular pale doll** (69,473 vertices, 73,387
triangles, 48 clips, 1 skin). It is the rebuilt lightweight version of the big
equipped doll (626,580 vertices, 1,149,858 triangles), not the older
`threadborne_equipped_combat_swings.glb` (1,043,470 vertices). The editable
source is
`ArtSource/Player/Blender/PaleDollStudy/GameReadyDoll/ModularEquipment/Threadborne_Doll_Modular.blend`.

## 2. Captures

All captures use the real player inside the real scenes, Forward+, RX 6800 XT,
window 2560 x 1440 (game window), SubViewport 1600 x 1800 at display scale 0.25.

| File | What it shows |
| --- | --- |
| `10_demo_current_full.png` | Demo 2.0 Chamber, current look |
| `11_demo_cel_clean_full.png` | Same frame, cel shader + 1.25 px neutral charcoal outline |
| `12_demo_cel_colored_full.png` | Same frame, cel shader + per-material colored outline |
| `demo_in_context_sheet.jpg` | Those three side by side at real screen size |
| `10/11/12_demo_*_zoom2x.jpg` | 2x zoom of each |
| `10/11/12_demo_*_viewport.png` | Raw 3D SubViewport render, transparent background |
| `01..07_*_viewport.png` | First trial in the plain `Chamber Of The First Weave.tscn` (raw 3D SubViewport) |
| `in_context_sheet.jpg`, `in_context_sheet_v2.jpg` | Comparison strips for the plain Chamber, cropped from the window capture |
| `run_v3.log` | Engine log for the Demo 2.0 capture run |

## 3. What the captures show

- The Demo 2.0 look (10) is already a clean illustrated character: blue tunic,
  ivory doll head and hands, leather boots, sword and shield, soft painted
  shading, thick near-black outline. It reads well against the painted backdrop.
- The cel version (11) replaces the soft gradient with flat shadow shapes on the
  tunic, arms and legs. Texture detail is kept. The 1.25 px charcoal outline is
  slightly lighter than the current near-black one.
- No outline at all (04) loses silhouette clarity. Keep an outline.
- 2.0 px outline (03) is noticeably heavier than 1.0-1.25 px.
- A cel shader alone does not create the "illustrated" feel. Outline thickness,
  outline color and the lighting on the composite matter as much.

## 4. The bigger in-game gap: level lighting on the composite

The plain `Chamber Of The First Weave.tscn` keeps `receive_level_lighting = true`
on the player (the default). Its composite `Live3DComposite` then receives the
room's 2D lights through `light_mask = 2`, and the character washes out to pale
cream (see `in_context_sheet_v2.jpg` panel A and `01_current_full.png`). The raw
3D render is unaffected, so the same model looks correct in the SubViewport and
pale in the room.

With `light_mask = 0` the wash disappears, but the composite becomes almost
black (panel B/D), because the composite grade (`exposure = 0.62`) assumes level
lights are present. Demo 2.0 avoids the problem by turning level lighting off on
the player and keeping `exposure = 1.0`.

Action for Chase: check the scene you judge the player in. If it is the plain
Chamber, the roguelite playtest or `blue_blockout`, set
`receive_level_lighting = false` (as Demo 2.0 does) before judging the model or
any cel shader. Compare the character only in the same lighting.

## 5. Files

- `cel_toon.gdshader` — trial spatial shader, 3 flat tones plus a warm rim, keeps
  the source albedo texture. Uses `render_mode unshaded`, so it ignores all 3D
  lights and is not suitable as-is for runtime.
- `cel_trial.gd`, `cel_trial_v2.gd`, `cel_trial_v3.gd` — capture scripts.
- `cel_trial_report.json`, `cel_trial_v2_report.json`, `cel_trial_v3_report.json`
  — model, gear, outline and exposure values printed by the engine.

Run with:

```
"<godot>/Godot_v4.8-stable_mono_win64_console.exe" --path . --rendering-method forward_plus \
  -s res://work/player-cel-trial-2026-12-26/cel_trial_v3.gd
```

`cel_toon.gdshader` was edited between trial 1 and trial 2; re-running
`cel_trial.gd` now produces the trial 2 shader result.

## 6. Decision (December 26, 2026)

Chase approved the cel look, the clean outline and the lighting fix for Demo
2.0, and asked for one in-game button to switch between the current look and
the cel look. Section 7 describes what was applied.

## 7. In-game toggle (applied)

- `Src/Characters/Player/player_cel_toon.gdshader` is the runtime copy of
  `cel_toon.gdshader`. It keeps the fixed view-space light, so the cel look is
  the same in every scene and ignores the 3D key/rim/fill lights.
- `Src/Characters/Player/player_live_3d_visual.gd` now keeps both material sets
  for each player mesh (the current toon materials and the cel materials) and
  both outline settings. New exports and functions: `cel_look_enabled`,
  `set_cel_look(enabled)`, `toggle_cel_look()`.
  - Cel look: flat 3-tone shading, 1.25 px outline in neutral charcoal
    `#2e2622`; hands, wrists, grapple, straps and the reel use 0.45 of that
    width. Shield and sword keep the highlight settings from trial 3.
  - Current look: the original toon materials and the scene's own outline
    width and color. Turning the cel look off restores them exactly.
  - Equipment swaps keep the active look.
- `Src/Global/debug_ui.gd` adds a button in the top-right corner, named
  `Player Look: Current (click for Cel + Outline)`. Press it to switch to the
  cel look; the text changes to `Player Look: Cel + Outline (click for
  Current)`. The button is shown only when the current scene has the live 3D
  player, and it exists only in debug runs (editor runs and debug exports).
  It is a DebugUI button, so the Demo 2.0 scene file was not edited.
- Lighting: Demo 2.0 already sets `receive_level_lighting = false`, which gives
  the composite `exposure = 1.0` and keeps level 2D lights off the player. The
  run confirmed `receive_level_lighting = False` and `exposure = 1.0` for both
  looks. No further lighting change was needed in Demo 2.0. The Blue scenes
  still use level lighting on the player; they were left alone because they
  carry large uncommitted edits.

The Demo 2.0 default stays the current look. Press the button in game to check
the cel look and compare.

Verification run (real Demo 2.0 scene, Forward+, 2560 x 1440):

```
"<godot>/Godot_v4.8-stable_mono_win64_console.exe" --path . --rendering-method forward_plus \
  -s res://work/player-cel-trial-2026-12-26/verify_demo_toggle.gd
```

- `verify_demo_toggle_report.json` — the script pressed the button once and
  again. All 34 visible player meshes switched to the cel shader and all 34
  outlines switched to 5.0 viewport px (1.25 gameplay px) in `#2e2622`.
  Small parts use 2.25 px (0.56 gameplay px). The second press restored every
  material override and outline value exactly.
- `20_runtime_current_full.png`, `21_runtime_cel_full.png`,
  `22_runtime_back_full.png` — window captures before the press, in the cel
  look, and after the second press.
- `runtime_toggle_sheet.jpg` — player crops and button crops from those three
  captures.
- `player_live_3d_visual.gd` had older uncommitted local edits. Only the
  cel-look hunks were staged and committed. The older edits stay in the
  working tree.

## 8. Player drawn behind the terrain and platforms (December 26, 2026)

Chase asked for the character to show under the platforms and the collision
terrain in Demo 2.0.

- `Src/Environment/World/painted_chamber_layout.tscn`: `PaintedTerrain`,
  `BlueUpperLongLedge` and `BlueMiddleLongLedge` moved from z -4 to z 11, so
  the painted terrain rims and platform slabs draw above the player and enemies
  at z 10. `FrontFoliage` moved from z 2 to z 12. `BackFoliage` stays at -5.
- `Src/Environment/World/wayfarers_loom_island.tscn`: `InteriorFloorLip` z 3 to
  12 and `Facade` z 4 to 13, so the workshop front stays above the terrain
  layer. `Interior` stays at -1, behind the character, so the shop interior is
  still visible.
- `Src/Environment/World/painted_chamber_demo.gd`: the front foliage, island
  floor lip and facade now take their z from `terrain.z_index` (+1, +1, +2)
  instead of `player.z_index`. Save point sprites keep
  `terrain.z_index - 1` (z 10, the player layer, drawn earlier), behind the
  terrain.
- The values live in the scene files, so the editor preview shows the same
  order as the running game.

Check run (real Demo 2.0 scene, Forward+, 2560 x 1440,
`verify_demo_layers.gd`): player z 10; terrain 11; Blue ledges 11; front
foliage 12; island interior -1; island floor lip 12; facade 13; back foliage
-5; Loomkin 10; look toggle button visible. Captures compared the new order
with the old order at the same spots:

- Spawn: the boots are now behind the painted terrain rim.
- On a painted platform: the boots are now behind the platform top slab.
- Mid-air behind a platform: the platform slab now covers the body.
- Inside the Wayfarers Loom workshop: the character still shows in front of the
  interior.

`23_player_behind_terrain_sheet.jpg` shows the new (left) and old (right)
order. The look toggle button is created at runtime by `DebugUI`, so it does
not appear in the editor scene view. Stop the game and start it again to load
the new script and show the button.


## 9. Applied on the active Demo 2.0 branch (December 26, 2026)

Chase runs Demo 2.0 from the worktree `LocalOnly/Demo20RogueliteIntegration`
on branch `threadbound/feature-demo-2-0-roguelite`. Sections 7 and 8 were first
committed on a side branch based on an older commit, so they did not show in
that run. The same changes are now in the active worktree:

- `Src/Characters/Player/player_cel_toon.gdshader`, the cel-look hunks in
  `Src/Characters/Player/player_live_3d_visual.gd` and `Src/Global/debug_ui.gd`
  are ported to the roguelite player visual (which has older pose helpers
  removed).
- The look button is now at the top-center (anchored at 0.5, width 520), and
  `DebugCanvas` is on layer 100 so the run HUD (layer 80) does not cover it.
  The old top-right spot sat under the run timer and the run panel.
- `painted_chamber_layout.tscn` and `wayfarers_loom_island.tscn` carry the
  same z values as section 8, and `painted_chamber_demo.gd` makes the front
  layers relative to `terrain.z_index`.
- The Demo 2.0 scene on this branch sets `object_outline_width = 0.0`, so the
  current look has no outline. The cel look adds the 1.25 px charcoal outline.

Verification in the real worktree scene (`verify_demo_toggle.gd`,
`verify_demo_layers.gd`, Forward+, 2560 x 1440):

- Look toggle: button found, visible, rect (700, 10, 520 x 34). First press
  turns the cel look on, second press off, and every material and outline
  value returns exactly to the current look. `receive_level_lighting = false`
  and exposure is 1.0 for both looks.
- Layers: player 10, terrain 11, blue ledges 11 and 11, front foliage 12,
  island interior -1, floor lip 12, facade 13, back foliage -5, live enemy 10.
- `roguelite_look_sheet.jpg` shows the current look (left) and the cel look
  with outline (right). `roguelite_layers_sheet.jpg` shows the new order next
  to the old order at the spawn, on the Ledge03 slab, behind the slab, and
  inside the Wayfarers Loom workshop.
- Reports: `verify_demo_toggle_report_roguelite.json` and
  `verify_demo_layers_report_roguelite.json`.
