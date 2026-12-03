# Shared outfit fitting and material review

The [shared fitting file](../../LocalOnly/Equipment/Gear-FBX-Handoff/Blender/Threadborne_Gear_Fitting.blend)
holds Base, Blue Hermit, Red Monarch, and Yellow Sage on the same wooden
Threadborne rig. The [Blender review index](../../LocalOnly/Equipment/Gear-FBX-Handoff/Blender/Shared_Gear_Fitting.md)
links the rest-pose comparisons, motion samples, and mixed outfits. The
working file, renders, and original FBXs live in the local equipment handoff.

## Slot and fit decisions

- **Head + Torso** switches the headwear and garment together. Base trousers
  stay with Base's top in this review, matching the single torso garment in
  the other sets. Blue's head remains bare with its current source pieces.
- **Gloves** and **Boots** switch independently. In rest position, all seven
  cuff meshes share the same 0.455–0.702 m band from the centerline, measured
  at the 2nd and 98th vertex percentiles. Red has one gauntlet. All eight
  boots share a 0.490 m upper rim and a floor-level sole. Shaft adjustments
  retain the individual toe shapes and front panels.
- Blue's sleeve has a small overlap at the inside of the cuff. The pants and
  robe remain available to compare against every boot set. The choice of
  pants inside or outside boots is open.
- Blender's **Custom Mix** layer starts with Base. Use its slot checkboxes to
  assemble a mix, and **Bare Doll** to see the shared joints.

## Paint recovery

The legacy UV-checker pass cleared each material slot list. Restoring the list
did not restore face indices, so reopening the scene put entire meshes in
their first material. The review [update tool](../../tools/art/update_shared_gear_review.py)
replays the original FBX painters and transfers the face indices back to the
working copy using matching mesh geometry and existing materials. It retains
the painted node graphs and UVs. The Red sword's saved mesh has different face
splits, so the tool reapplies its original local-X paint rule to those faces.
The local source builder now saves and restores the face indices around its
UV-checker pass.

The studio renders show the blue cloth, leather vest, brass clasps and cream
staff ribbon together again. Red's greaves read as lacquer beside the dark
soles, and Yellow's boot wraps are visible against its robe. The motion sheet
shows wood through parts of the Base and Blue hips during the crouched
stowed idle, gaps around some boot sides, and contact at the Yellow hood's
forehead. Use those views when deciding where a mesh or weight pass is needed.

For a fresh copy of the original local shared fitting file, run the update
once with Blender 5.2.1. Replace the last two paths with the local handoff's
review directory if it is stored outside the repository.

```powershell
$gear = 'LocalOnly/Equipment/Gear-FBX-Handoff/Blender'
blender --background --factory-startup --disable-autoexec "$gear/Threadborne_Gear_Fitting.blend" --python-exit-code 1 --python tools/art/update_shared_gear_review.py -- --apply --recover-paint --report "$gear/Review/fit_report.json" --renders "$gear/Review/renders"
```

For verification and fresh images from the updated file, omit `--apply` and
`--recover-paint`. Review stills use the existing Cycles studio. The script
checks all four outfits on the rig, 16 mix selections for slot visibility,
and three points in each of idle, run, and slash. These checks cover material
assignments, static slot alignment, and skin binding. Motion stills remain a
visual fit check.

## Demo baseline evidence

Freebuff audited the November 30 reports and the D2-01 worklist in a read-only
Threadbound chat. The highest-value live checks it identified were the Red
Blossom sit pose (report 8), the doll in the warm haze (report 2), and Red ledge
catch and climb jitter (report 11). These are audit findings from saved
evidence. The fresh run, Continue from a checkpoint, and the boss and ending
route still require live verification under D2-01.
