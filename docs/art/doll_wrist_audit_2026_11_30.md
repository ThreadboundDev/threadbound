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
| `Threadbound_Base_Armor_Fit.blend` | 17,338 | 1,530 / 1,565 | 10 / 23 |
| `Threadbound_Character_Master.blend` | 17,338 | 1,530 / 1,565 | 10 / 23 |

The non-manifold count alone does **not** mean broken: the character master and
the armor-fit scene show the same 10 / 23, and Chase confirmed the master is the
corrected character. Those edges are the palm shell intersecting the wrist ball
inside the hand, where nothing is visible. The 34 / 35 open edges in the band are
the rims of the finger sockets behind the rigid finger sections.

What actually differs is where the joint sits. In the master the forearm ends under
a seated wrist ball — socket, cap and palm read as one carved piece, and the
forearm's open rim is hidden inside it. In `Threadborne_Doll_GameReady.blend` the
palm sits forward of the forearm, so the forearm's open rim stays exposed as a torn,
uneven collar with the palm floating clear of it. That exposed rim is what reads as
a broken wrist in a render.

`Threadbound_Base_Armor_Fit.blend` is the master body itself — same 17,338 verts,
same counts — so the armor fitting scene was already built on the correct one. The
fitted Base/Blue blends carry the November 7 shared-hands repair.

## Why the shared-hands repair's hands read dark

This applies to `Shared_Hands_Repair.blend` (and the fitted blends built on it),
not to the master, whose hands are pale carved wood. In the repair the colour is
material assignment, not UVs:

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

`tools/art/assemble_blue_set.py` now **opens
`ArtSource/Player/Blender/Threadbound_Character_Master.blend`** and prunes it down
to the character: `Threadborne_Doll` (17,338 verts), `Threadborne_Rig` (62 bones,
110 actions, set to rest so the body stands in its T-pose), the 48 rigid finger
sections and the three aligned carved-stitch objects. The sword, shield, mounts,
review camera and lights are deleted, then the four painted pieces are appended in
a row beside her, each in its own collection.

A first attempt pointed this at `Shared_Hands_Repair.blend`, which had welded
wrists but is the maker's hand repair on a different 44,082-vert body with dark
hands and a different material set. Chase corrected that: the master is the
character. It is now the only base body the set is assembled against.

The assembly writes `wrist_L_front`, `wrist_L_inside`, `wrist_R_front` and
`wrist_R_inside` close-ups beside the two assembly views, aimed at the `hand.L` and
`hand.R` weight centres. The wrists render as a seated ball joint with a cap, and
the fingers are the rigid sections with their dark hinges.

## Left open

1. **Hand colour.** The hands look charcoal because two thirds of their faces are
   on the dark hinge material. Rebalancing that means reassigning the palm and
   finger shells to `Doll_Carved_Wood` and keeping `Doll_Dark_Wood_Hinges` on the
   joint bands only — an art change on the player body, so it needs Chase's call.
   It would look like pale carved hands with dark knuckles, matching the limbs.
2. **Every gear set on the master.** `Threadbound_Base_Armor_Fit.blend` already is
   the master body, but `Threadborne_Doll_GameReady.blend` is still the older export
   with the exposed forearm rim, and the fitted Base/Blue blends are built on the
   shared-hands repair. Retargeting those is an asset swap: rebuild each fitting
   scene from the master body and re-verify the coverage masks and bindings.
3. The runtime body (`threadborne_doll_modular.glb`) already uses the repaired
   hands, so nothing there needs to change for this.

## Not done

- No project asset was modified. The base body, the gear blends and the runtime
  GLB are untouched; only the Blue set assembly scene switched which source it
  appends.
- Nothing was checked in Godot; the wrist and material verdicts come from Blender
  renders, geometry counts and node graphs.
