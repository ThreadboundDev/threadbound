# Base doll wrist and hand audit — November 30, 2026

Chase reported that the mannequin in the Blue set assembly has broken wrists and
that "the model that is inside the base gear blend should be fixed and correct and
our base model for every gear set". This records what is actually wrong in each
candidate doll source, what was changed for the assembly, and the fix that needs
approval before it touches the project's base body.

## Method

`tools/art/audit_doll_wrists.py` opens each candidate blend, sets the rig to rest
pose, counts wrist-band vertices, open boundary edges, non-manifold edges and
loose vertices in the band `0.62 < |x| < 0.82 m, z > 1.30 m`, prints the dominant
vertex groups, and renders front and inside close-ups of both wrists with flat
Workbench shading. `work/doll-wrist-audit/` holds the log and renders.

A separate UV probe measured the spread of UV coordinates over the forearm, wrist
and hand faces of each doll body.

## What the audit found

| Blend | Doll verts | Wrist verts (L/R) | Non-manifold edges (L/R) | Hand UVs |
| --- | --- | --- | --- | --- |
| `Threadborne_Doll_GameReady.blend` | 25,022 | 1,525 / 1,556 | **10 / 23** | correct: 13,936 unique, full 0–1 span |
| `Threadborne_Doll_Modular.blend` | 17,241 | none in band | — | body UVs fine; hands are a separate mesh |
| `Shared_Hands_Repair.blend` | **44,082** | 1,880 / 1,886 | **0 / 0** | **collapsed: 731 unique over 40,442 loops, 1.2 % of the sheet** |
| `BaseBlue_Fitted.blend` | 47,370 | 2,511 / 2,509 | 0 / 0 | **collapsed: 733 unique over 59,352 loops** |
| `Threadbound_Base_Armor_Fit.blend` | 17,338 | 1,530 / 1,565 | 10 / 23 | inherits the game-ready defects |

The standalone repaired hands mesh (`Shared_Wooden_Hands` in
`BaseBlue_Fitted.blend`, identical to `Doll_Covered_Hands` in the modular blend:
14,928 verts, 23,064 faces, 62 vertex groups) carries the same collapsed UVs:
**1,073 unique UVs across 69,192 loops**, all inside `u 0.600–0.612 v 0.705–0.717`.

### The two failures are in different files

- **The game-ready doll has broken wrist geometry.** The palm and finger shells
  are unwelded capsules with visible gaps, and the wrist band has 10 (left) and
  23 (right) non-manifold edges. This is the doll the Blue set assembly used
  first, which is why the wrists looked broken.
- **The repaired doll has broken hand texturing.** Its wrists are properly welded
  (zero non-manifold edges — a carved ball joint with a tenon bridge into the
  forearm, rendering as one continuous piece), but the hands' UVs were collapsed
  when the hands were merged in. The whole hand therefore samples one dark 1.2 %
  square of the wood texture, which is why the hands render dark grey against the
  pale arm instead of pale carved wood.

So every gear set built on the repaired body inherits dead hand shading, and
every set built on the original body inherits broken wrists. That is the back and
forth: neither file is both.

Also relevant: the two materials doing the work are `Doll_Carved_Wood` and
`Doll_Dark_Wood_Hinges`; the collapsed-UV faces are on the textured base material
`b72b0e29_…`, so a hammered hinge-material look was not the intent.

## What changed today

`tools/art/assemble_blue_set.py` now appends its mannequin from
`LocalOnly/Equipment/FeedbackReview2026_11_07/Shared_Hands_Repair.blend` — the
fixed body (44,082 verts, welded wrists, 62-bone rig set to rest) — instead of
the game-ready doll. Sword, shield, grapple strands and the stray Icosphere in
that file are dropped rather than loaded. The Blue set assembly was rebuilt and
now writes `wrist_L_front`, `wrist_L_inside`, `wrist_R_front`, `wrist_R_inside`
close-ups beside the two assembly views so the joint can be checked at a glance.

The assembly's wrists now read as one carved piece with a hinged wrist block and
articulated fingers. The hands are still dark, because that is the collapsed-UV
defect described above, inherited from the source.

## Proposed fix — needs approval

This is an asset replacement on the player body and it feeds every gear set, so
it is not being done without Chase's go-ahead.

Option A, repair the hands' UVs in place (recommended):

1. New pass on the hands shell: select the hand faces and unwrap them (smart
   project at a low angle limit with the existing `UVMap`), keeping seams on the
   finger joints so the carved look survives.
2. Verify by rendering the wrists and palms at the same framing as the audit, and
   by comparing the wood grain scale against the forearm.
3. Re-merge into the base body and re-derive the dependent files:
   `LocalOnly/Equipment/FeedbackReview2026_11_07/Shared_Hands_Repair.blend`,
   `LocalOnly/Equipment/BaseBlue/BaseBlue_Fitted.blend`,
   `LocalOnly/Equipment/RepairedModularBody/Threadborne_Doll_Modular.blend`
   (including its `Doll_Covered_Hands`), and the fitted Base/Blue review blends.
4. Re-export the runtime body through `tools/art/prepare_modular_player_equipment.py
   -- --body-only`, then `verify_modular_player_equipment.py -- --body-only`.
5. Record the repaired body as the single base for gear sets, so new sets start
   from it instead of a copy of an older export.

Option B, accept dark hands and retexture them by material: assign the hand faces
to `Doll_Carved_Wood` (procedural, no UV dependence) and leave the base-texture
material to the body. Cheaper, but the hands then lose the wood photo texture and
will read slightly flatter than the limbs.

Files that would change under either option: the three blends above, the
`Doll_Covered_Hands` shell, the runtime `threadborne_doll_modular.glb`, and
`docs/art/modular_player_equipment.md` to record the new base body.

## Not done

- No project asset was modified: the base body, the gear blends and the runtime
  GLB are untouched. Only the Blue set assembly scene switched which source it
  appends.
- Nothing was checked in Godot; the wrist and hand verdicts are from Blender
  renders and geometry counts.
