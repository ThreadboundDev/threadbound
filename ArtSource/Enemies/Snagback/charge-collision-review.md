# Snagback charge and collision prototypes

Requested by Chase on December 11, 2026. Charge and collision are separate motions, with one eight-frame sprite sheet and one video experiment per motion. Both sheet packages include transparent individual frames, a four-column two-row sprite sheet, a GIF preview and frame timing metadata.

The sprites use the approved Snagback reference and the built-in imagegen tool. The charge sheet received a second imagegen pass to remove a noisy background. Both final generated images have alpha extrema of 0 and 255. Grid export uses equal 444 by 444 cells, preserving frame-local poses without repositioning body parts. The source crop rectangles are recorded in each frames.json.

ChargePrototypeV1 uses eight 80 ms frames for a repeating gallop. CollisionPrototypeV1 depicts a single braced impact, compression, backward recoil and settling crouch, with timing recorded in its frames.json. Its GIF repeats for review and holds the last pose for 600 ms. The collision animation itself is intended to play once and hold.

Visual inspection shows different leg poses for the gallop and a pronounced compression/recoil sequence for collision. Gait continuity, frame registration, limb consistency, edge halos and silhouette consistency remain prototype review items. Neither package has been accepted as final art or integrated into gameplay.

The video tests use the installed Wan2.2 5B, requested 512 by 288, 49 frames and 50 steps each. Exact settings are saved beside the review outputs after completion. The charge uses seed 5042 and the collision uses 6042. Each test starts from the original approved Snagback against a gray background. These are experiments despite earlier block artifacts.

## Completed video comparison

Both jobs completed, reporting 15 minutes 23 seconds total. Each MP4 decoded successfully to 49 frames at 24 fps, with an actual 544 by 256 resolution. Twelve evenly spaced frames were inspected from each clip and saved as contact sheets.

The charge video has weak leg articulation, narrowing and deformation of the face, and unstable trailing cloth. It is rejected as a charging animation. The collision video develops major body stretching, colored blocks and loss of the original silhouette rather than a controlled impact and recoil. It is rejected as usable animation. The exact WanGP settings and both MP4s are preserved as experiment evidence. No alternate video model was used.

Both sprite packages were checked to contain eight 444 by 444 RGBA frames and an eight-frame GIF. Every individual PNG contains fully transparent and fully opaque pixels. The sheets contain clear pose changes, but animation timing, frame consistency and loop continuity remain pending Chase's review. The imagegen prompts are recorded in charge-collision-sheet-prompts.json.
