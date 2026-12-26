# Player cel-shading and clean-outline trial — December 26, 2026

Look-dev only. No runtime, player, shader or scene code changed. Everything here
is an experiment script, a capture and a note.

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

## 6. Suggested next step

Not applied, awaiting Chase's choice:

1. Keep the current toon materials, or move to a shared cel shader.
2. Decide outline width (1.0 / 1.25 / 1.5 px at gameplay scale) and color
   (near-black, warm charcoal `#2e2622`, or per-material colors).
3. Make the lighting on `Live3DComposite` consistent across scenes.
