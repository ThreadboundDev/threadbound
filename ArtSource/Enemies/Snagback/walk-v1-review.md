# Snagback walk v1 review

Chase requested a dedicated steady walk cycle on December 10, 2026. Every generation must contain one motion. Walk, windup, charge, and impact are separate clips and review checkpoints. Review the walk before proceeding to the next clip.

The initial test uses the approved Snagback source with the existing gray video input. Wan2.2 5B settings are 512 by 288, 49 frames, 20 inference steps, and seed 2042. The exact prompt and negative prompt are saved in wan-walk-v1.json.

The walk asks for small deliberate alternating steps, consistent ground contact, a rigid wooden body and face, fixed side spool, minimal bob, and gentle cloth movement. The character faces right and walks in place against a flat gray background with a locked camera.

The initial 832 by 480 attempt was stopped after its first step estimated about an hour. The preview was reduced to 512 by 288 while retaining 49 frames and 20 steps. Version 1 completed but barely moved its feet. Version 2 used a simpler prompt and seed 3042, producing increased movement with conspicuous colored block artifacts beneath the feet. Version 3 uses the shorter walk-only prompt in wan-walk-v3.json and seed 7222. It is the saved review candidate, with visible alternating leg motion and improved body consistency. Sampled frames still show foot sliding, paw and eye changes, and mismatched first and last poses. It is experimental source art awaiting Chase's review, with loop cleanup and sprite extraction pending. No further motion has been generated.



The version 3 MP4 was decoded and checked across 12 evenly spaced frames. It contains 49 frames at 24 fps, approximately 2.04 seconds. WanGP aligned the requested 512 by 288 area to a 544 by 256 output based on the source aspect ratio. walk-v3-preview.gif repeats the full clip for review and does not assert a seamless loop. walk-v3-contact.jpg is the inspection contact sheet. The gray background remains in the generated video. The GIF uses 42 ms frame delays, approximating 24 fps. The final attempt reported about four minutes generation time.

## December 11 review correction

Chase rejected the version 3 video because the image moves around without a convincing walk. The prior assessment overstated its leg articulation. Version 3 is rejected as a walking animation.

A new eight-pose study uses the built-in imagegen tool with the approved source as the reference. The prompt asks for a four-column, two-row quadruped walk sheet with a registered rigid torso, alternating planted and lifted feet, consistent ground baseline, and no whole-body translation. Only the walk motion is included. The exact pose sequence requests forward contact, planted backward travel, lifted passing, rear contact and lift, followed by the opposite-side sequence.

walk-poses-study.png preserves the complete generated sheet and its alpha. walk-poses-preview.gif uses eight equal grid crops in row-major order at 130 milliseconds per pose, composited over gray for review. It applies no frame-specific translation or morphing. The sheet is 1774 by 887 pixels, with 443 by 443 review cells and the rightmost two pixels and last bottom pixel outside those cells.

The study contains visible differences between planted and lifted legs. Pose spacing, limb proportions and transitions still require review. It is a rough pose study awaiting Chase's assessment, and has not been accepted as a finished seamless walk or integrated into the game. The generated light backdrop and shadows are retained.

## Concise-prompt video comparison, December 11

Tested the existing Wan2.2 5B with 50 inference steps, seed 4042, 49 frames and requested 512 by 288 resolution. The actual video is 544 by 256 at 24 fps. The exact settings are in wan-walk-short-prompt-50steps.json. The prompt was:

> The four-legged creature walks steadily in place facing right. Its legs lift, step forward, plant, and push back in a repeating walk cycle. Fixed side-view camera, plain gray background.

The 12-frame inspection contact sheet shows conspicuous colored blocks around the character and limited, inconsistent stepping. This output is rejected as usable animation. Changing prompt, seed and step count together cannot isolate which influenced the result. The block artifacts indicate a generation or decoding problem requiring diagnosis; no exact cause has been established. Wan2.2 5B is the only installed generator checkpoint. Wan2.1 14B image-to-video appears in the local model catalog but is not downloaded or tested. No claim is made that 5B is the best available model.

The transparent eight-frame WalkPrototypeV1 sprite package is the deliverable for hands-on review. Its gait and per-frame proportions remain provisional. More frames alone would not establish correct foot contact or a seamless cycle. Review remains on the walk motion.
