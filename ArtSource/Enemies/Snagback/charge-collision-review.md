# Snagback charge and collision prototypes

Requested by Chase on December 11, 2026. Charge and collision are separate motions, with one eight-frame sprite sheet and one video experiment per motion. Both sheet packages include transparent individual frames, a four-column two-row sprite sheet, a GIF preview and frame timing metadata.

The sprites use the approved Snagback reference and the built-in imagegen tool. The charge sheet received a second imagegen pass to remove a noisy background. Both final generated images have alpha extrema of 0 and 255. Grid export uses equal 444 by 444 cells, preserving frame-local poses without repositioning body parts. The source crop rectangles are recorded in each frames.json.

ChargePrototypeV1 uses eight 80 ms frames for a repeating gallop. CollisionPrototypeV1 depicts a single braced impact, compression, backward recoil and settling crouch, with timing recorded in its frames.json. Its GIF repeats for review and holds the last pose for 600 ms. The collision animation itself is intended to play once and hold.

Visual inspection shows different leg poses for the gallop and a pronounced compression/recoil sequence for collision. Gait continuity, frame registration, limb consistency, edge halos and silhouette consistency remain prototype review items. Neither package has been accepted as final art or integrated into gameplay.

The video tests use the installed Wan2.2 5B, requested 512 by 288, 49 frames and 50 steps each. Exact settings are saved beside the review outputs after completion. The charge uses seed 5042 and the collision uses 6042. Each test starts from the original approved Snagback against a gray background. These are experiments despite earlier block artifacts.
