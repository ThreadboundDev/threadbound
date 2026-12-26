# Demo 2.0 player motion study

Open [index.html](index.html) in a desktop browser with its adjacent files. No server or save file required. Compare A and D first, then B and C. The original has a readable face and simpler silhouette. The bake adds a strong outline but preserves the current proportions. Try the face and silhouette changes on the live rig before committing to a conversion. This is an experiment awaiting visual review.

## Scope and method

- Captured at revision 6abaa216 in the integrated Godot 4.8 project with isolated save data, scripted inputs and starter gear. Idle, run, jump, two swings and an upper-body grapple throw occupy 216 ticks at 60 Hz. The grapple is an animation call without a target or traversal.
- A uses the archived OG_Export_Trial legacy sprite frame map. Its 99 frames use the original drawings and the action windows above. Height and ground registration were normalized for comparison. The poses, costume and attack timing differ.
- B and C are separate captures of the transparent player viewport. Logged height, grapple origin, attack state and animation name matched at all ticks. C uses the adjacent experimental Godot shader in memory, with outfit, doll and sword assigned layers 1, 2 and 3 respectively. Other surfaces use layer 0. The outline shells use six source pixels.
- D uses the captured Godot mesh poses at every fourth tick. Blender 5.2.1 Cycles rendered 54 orthographic frames with a stepped lighting ramp, source textures and a dark silhouette border added when packing the atlas. It tests one starter loadout only.
- E samples C at 15 fps with a continuously animated thread tied to the sash and a throw line. Pose stepping is confined to playback.
- Backgrounds are static crops from the chamber, Blue and Yellow. The viewer centers the player and follows part of the jump at detail zoom. The layers omit the final world light pass. This cannot measure input feel or runtime costs.
- The capture with mesh export logged 11 leaked objects and five resources still in use at shutdown. No game scripts, working Blender files or production assets changed.

The four atlases have 12 columns of 320 × 300 transparent cells. Keep them with motion.js and the three backgrounds when copying the study.
