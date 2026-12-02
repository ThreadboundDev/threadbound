# Shared gear fitting in Blender

Open `LocalOnly/Equipment/Gear-FBX-Handoff/Blender/Threadborne_Gear_Fitting.blend`. It is the working file for fit edits and animation review. One Threadborne armature drives the four sets. The file opens on Base in the T-pose.

1. Use the **View Layer** menu at the upper right to switch between **Base**, **Blue**, **Red**, **Yellow**, **Custom Mix**, and **Bare Doll**. In Custom Mix, expand the armor collections and use the Outliner checkboxes for Wearables and Props. Use the eye icons to isolate individual pieces.
2. For mesh edits, select the rig and choose **Armature Data Properties → Pose → Rest Position**. Select the armor piece in the Outliner and press **Tab** to edit its mesh. Save your edits in the shared working file. Switch the viewport from Solid to **Material Preview** to see the painted finish.
3. For motion, select the rig and choose **Pose Position** in the same panel. Press **Space** to play the preselected idle or scrub the timeline. Use the clip dropdown in the **Action Editor** along the bottom of the Layout workspace. Set the scene's end frame to the chosen clip's last frame if you want it to loop.
4. Watch the shoulders, knees, ankles and split robe hems when switching between idle, run and slash. The armor has normalized fitting weights for these checks. Bracers, crown and props use rigid attachments. The staff ribbon shares the staff attachment, and its independent motion is still to be authored.

The builder uses the four fitted `*_Review.blend` sources. It keeps their mesh topology, materials, UVs, and T-pose placement. The older review files remain available for comparison. Use `tools/art/build_shared_gear_review.py` with Blender to seed a new working file. The builder refuses to overwrite an existing shared file.

```powershell
blender --background --factory-startup --python-exit-code 1 --python tools/art/build_shared_gear_review.py -- LocalOnly/Equipment/Gear-FBX-Handoff/Blender
```

Verified in Blender 5.2.1 with six View Layers, 31 bound meshes and 110 actions. Checked Rest Position against the source pieces and confirmed mesh movement with idle, run and slash. The shared file is for Blender art review.
