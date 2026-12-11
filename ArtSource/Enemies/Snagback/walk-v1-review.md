# Snagback walk v1 review

Chase requested a dedicated steady walk cycle on December 10, 2026. Every generation must contain one motion. Walk, windup, charge, and impact are separate clips and review checkpoints. Review the walk before proceeding to the next clip.

The initial test uses the approved Snagback source with the existing gray video input. Wan2.2 5B settings are 512 by 288, 49 frames, 20 inference steps, and seed 2042. The exact prompt and negative prompt are saved in wan-walk-v1.json.

The walk asks for small deliberate alternating steps, consistent ground contact, a rigid wooden body and face, fixed side spool, minimal bob, and gentle cloth movement. The character faces right and walks in place against a flat gray background with a locked camera.

The initial 832 by 480 attempt was stopped after its first step estimated about an hour. The preview was reduced to 512 by 288 while retaining 49 frames and 20 steps. Version 1 completed but barely moved its feet. Version 2 used a simpler prompt and seed 3042, producing increased movement with conspicuous colored block artifacts beneath the feet. Version 3 uses the shorter walk-only prompt in wan-walk-v3.json and seed 7222. It is the saved review candidate, with visible alternating leg motion and improved body consistency. Sampled frames still show foot sliding, paw and eye changes, and mismatched first and last poses. It is experimental source art awaiting Chase's review, with loop cleanup and sprite extraction pending. No further motion has been generated.



The version 3 MP4 was decoded and checked across 12 evenly spaced frames. It contains 49 frames at 24 fps, approximately 2.04 seconds. WanGP aligned the requested 512 by 288 area to a 544 by 256 output based on the source aspect ratio. walk-v3-preview.gif repeats the full clip for review and does not assert a seamless loop. walk-v3-contact.jpg is the inspection contact sheet. The gray background remains in the generated video. The GIF uses 42 ms frame delays, approximating 24 fps. The final attempt reported about four minutes generation time.
