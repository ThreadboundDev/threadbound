# Demo 2.0 player motion study

Open [index.html](index.html) in a desktop browser with its adjacent files. No server or save file required. The viewer opens with the four base gear comparisons. Choose A and G to compare with the original 2D doll. The original has a readable face and simpler silhouette. The bake adds a strong outline but preserves the current proportions. Try the face and silhouette changes on the live rig before committing to a conversion. This is an experiment awaiting visual review.

## Scope and method

- Captured at revision 6abaa216 in the integrated Godot 4.8 project with isolated save data, scripted inputs and starter gear. Idle, run, jump, two swings and an upper-body grapple throw occupy 216 ticks at 60 Hz. The grapple is an animation call without a target or traversal.
- A uses the archived OG_Export_Trial legacy sprite frame map. Its 99 frames use the original drawings and the action windows above. Height and ground registration were normalized for comparison. The poses, costume and attack timing differ.
- B and C are separate captures of the transparent player viewport. Logged height, grapple origin, attack state and animation name matched at all ticks. C uses the adjacent experimental Godot shader in memory, with outfit, doll and sword assigned layers 1, 2 and 3 respectively. Other surfaces use layer 0. The outline shells use six source pixels.
- D uses the captured Godot mesh poses at every fourth tick. Blender 5.2.1 Cycles rendered 54 orthographic frames with a stepped lighting ramp, source textures and a dark silhouette border added when packing the atlas. It tests one starter loadout only.
- E samples C at 15 fps with a continuously animated thread tied to the sash and a throw line. Pose stepping is confined to playback.
- Backgrounds are static crops from the chamber, Blue and Yellow. The viewer centers the player and follows part of the jump at detail zoom. The layers omit the final world light pass. This cannot measure input feel or runtime costs.
- The capture with mesh export logged 11 leaked objects and five resources still in use at shutdown. No game scripts, working Blender files or production assets changed.

The nine character atlases have 12 columns of 320 × 300 transparent cells. Keep them with motion.js and the three backgrounds when copying the study.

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

[In-game looks](in-game.png) and [outline strengths on B](ink.png) show the same chamber platform. B shades the live doll and gear. C and E use the illustrated shader. E holds viewport updates at about 15 fps and adds a moving thread. A, D and F through J use the existing art study sheets with recorded costumes. They cover idle, running, jumps, the first two standing strikes and the throw. The button adds (live) when a missing action uses the underlying rig. Baked frames can differ from live hand positions, weapon trails and equipment. Hit detection and attachments still use the live player. Keep the review files in this checkout. These options are for editor playtesting.

Checked via isolated New Journey with starter gear. Cycled through the modes and outline strengths, tested both keyboard and mouse, and captured normal and zoomed views. Checked G during a run, jump, ground combo, grapple throw and roll fallback. The independent inventory portrait retained its live image with no extra outline while G was selected. The last pass logged no errors. An earlier run logged resource cleanup warnings on exit.

### Weapon separation

[Gameplay comparison](weapon-edges.png) shows the same frozen pose with the individual weapon outlines hidden and visible. The whole-player silhouette stays on Bold. The sword and shield face now keep their own depth-tested edges when the silhouette setting changes. The shield boards and straps share the outer boundary. Portrait-specific widths are unchanged.

For D, F and G, rendered a second Blender pass from the same 54 poses per outfit. Sword and shield coverage were recorded separately with the rest of the character occluding them. Their borders are baked into the sheets. A retains its original art. Tested live lighting, B, C and E switches, idle, run, jump and both swings. The isolated outline test reported two objects and one resource left at shutdown. The final full review pass logged no errors.

## Base gear study

[Compare the four outfits](gear-study.png). The desktop viewer opens on **Base gear**. In the editor play session, step backwards from Original lighting with [ to see J, I and H. These are baked previews. The starter loadout is unchanged.

- D shows the current tattered cut under the Blender lighting.
- H uses the retained Outfit B export from FittedSets/base_outfit_b.glb.
- I uses the identical posed geometry and camera as H. It replaces the older fabric and trim in the render with flat charcoal above a dark lower garment, with a brown sash. UVs were checked against the archived GLB before using rest height for the color boundaries.
- J uses a new 5,184-triangle outfit over the same ten deformation bones. The shirt stops at the hip, separate leg cuffs end above the knee, and a folded red collar and waist tie replace edge trim. The Blender source is tools/art/preview_clean_wrap.py. Run it from the repository against Threadbound_Base_Armor_Fit.blend in Blender 5.2. In background mode set OUTFIT_REVIEW_DIR to an external scratch folder for wrap.glb. Interactive previews are temporary. Revert without saving the fitting file.

The trim breaks up the shirt at gameplay size. Removing it helps, but H and I share a thigh breakthrough in the run. J keeps the pivots clearer and still needs a fabric pass. This is a design comparison awaiting review. No replacement selected.

Checked 54 samples for matching height, clip and attack state with D. The capture faced the other way during some attacks, so the projected hand coordinates differ. The bake uses the unmirrored model. Checked the offline controls and all three new options in Godot 4.8. Tested J during movement, jump, combo, throw and roll fallback. The temporary Blender export warned about armature selection by name. Godot logged four leaked objects and two resources in use on shutdown.
