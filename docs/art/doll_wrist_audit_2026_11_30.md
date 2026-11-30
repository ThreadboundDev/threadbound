# Base doll wrist and hand audit — November 30, 2026

Chase reported that the mannequin in the Blue set assembly has broken wrists and
that "the model that is inside the base gear blend should be fixed and correct and
our base model for every gear set". This records what is actually wrong in each
candidate doll source, what was changed, and what is left.

A first read of this audit blamed collapsed hand UVs for the dark hands. That was
wrong, and the measurements below are the correction: the doll's materials sample
the wood texture by **Generated** coordinates, so UVs have no bearing on how the
doll shades. The wrists were the real defect.

## Method

`tools/art/audit_doll_wrists.py` opens each candidate blend, sets the rig to rest
pose, counts wrist-band vertices, open boundary edges, non-manifold edges and
loose vertices in the band `0.62 < |x| < 0.82 m, z > 1.30 m`, prints the dominant
vertex groups, and renders front and inside close-ups of both wrists with flat
Workbench shading. `work/doll-wrist-audit/` holds the log and renders.

Supporting probes in `work/doll-wrist-audit/` measure UV spread per region, face
counts per material per region, and the coordinate source of every image node.

## Wrist geometry

| Blend | Doll verts | Wrist verts (L/R) | Non-manifold edges (L/R) |
| --- | --- | --- | --- |
| `Threadborne_Doll_GameReady.blend` | 25,022 | 1,525 / 1,556 | **10 / 23** |
| `Threadborne_Doll_Modular.blend` | 17,241 | none in band | — |
| `Shared_Hands_Repair.blend` | **44,082** | 1,880 / 1,886 | **0 / 0** |
| `BaseBlue_Fitted.blend` | 47,370 | 2,511 / 2,509 | 0 / 0 |
| `Threadbound_Base_Armor_Fit.blend` | 17,338 | 1,530 / 1,565 | **10 / 23** |

The game-ready doll's wrist is unwelded: the palm and finger shells are separate
capsules with visible gaps, and the band carries 10 left / 23 right non-manifold
edges. The November 7 shared-hands repair is welded there — a carved ball joint
with a tenon bridge into the forearm, rendering as one continuous piece.

`Threadbound_Base_Armor_Fit.blend` still carries the game-ready defects; the
fitted Base/Blue blends carry the repaired body.

## Why the hands read dark

This is material assignment, not UVs:

| Region | Faces on `b72b0e29_…` (body wood) | `Doll_Carved_Wood` | `Doll_Dark_Wood_Hinges` |
| --- | --- | --- | --- |
| Forearm | 2,765 | 0 | 0 |
| Wrist | 42 | 648 | 1,276 |
| Hand | **0** | 3,692 | **6,632** |
| Torso | 28,886 | 0 | 0 |

So the hand is 64 % `Doll_Dark_Wood_Hinges`. That material is the dark charred
hinge wood, and it is doing the same job on every hinge in the body — it just
covers far more of the hand than of any other joint. The pale forearm simply
stops at the wrist ring.

The collapsed UVs are real (1,073 unique UVs across 69,192 hand loops, inside
`u 0.600–0.612 v 0.705–0.717`) but **harmless**: `Doll_Carved_Wood`,
`Doll_Dark_Wood_Hinges` and the body material all feed
`wooden_mannequin_3d_model_basecolor.png` from an unlinked Vector input, which
means Generated coordinates. A control test unwrapped and rescaled the hand faces
and re-rendered: the image is pixel-for-pixel the same as before, and the same
experiment on the body's base material found 32,208 collapsed faces on the torso
that render perfectly. Rebuilding UVs therefore changes nothing and was not
carried into any blend.

## What changed

`tools/art/assemble_blue_set.py` now appends its mannequin from
`LocalOnly/Equipment/FeedbackReview2026_11_07/Shared_Hands_Repair.blend` — the
fixed body (44,082 verts, welded wrists, 62-bone rig set to rest) — instead of the
game-ready doll. Sword, shield, grapple strands and the stray Icosphere in that
file are dropped rather than loaded. The Blue set assembly was rebuilt and now
writes `wrist_L_front`, `wrist_L_inside`, `wrist_R_front`, `wrist_R_inside`
close-ups beside the two assembly views.

The assembly's wrists now read as one carved piece with a hinged wrist block and
articulated fingers, which is the joint the base model is supposed to have.

## Left open

1. **Hand colour.** The hands look charcoal because two thirds of their faces are
   on the dark hinge material. Rebalancing that means reassigning the palm and
   finger shells to `Doll_Carved_Wood` and keeping `Doll_Dark_Wood_Hinges` on the
   joint bands only — an art change on the player body, so it needs Chase's call.
   It would look like pale carved hands with dark knuckles, matching the limbs.
2. **One base body for every set.** `Threadbound_Base_Armor_Fit.blend` still holds
   the old broken-wrist geometry, and `Threadborne_Doll_GameReady.blend` is the
   original export that carries it. Aligning those to the repaired body is an
   asset swap: replace the doll mesh in the armor-fit blend and point any rebuild
   script at the repaired body as its source, then re-verify.
3. The runtime body (`threadborne_doll_modular.glb`) already uses the repaired
   hands, so nothing there needs to change for this.

## Not done

- No project asset was modified. The base body, the gear blends and the runtime
  GLB are untouched; only the Blue set assembly scene switched which source it
  appends.
- Nothing was checked in Godot; the wrist and material verdicts come from Blender
  renders, geometry counts and node graphs.
