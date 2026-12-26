# Demo 2.0 player look review

Keep cel off for playtests. The original reads as a single blue tunic with a clear orange sash and bright blade. It still looks washed out beside the inked platforms. Cel gives the cloth some welcome depth, then scatters gold across the folds and boots. At gameplay scale the sword loses priority. The moving figure looks busier and less like the painted world.

[Gameplay crops at native scale](world.png) show the central chamber, Blue and Yellow. [Double-size pose comparisons](poses.png) show the second swing, run, jump, idle and first swing. The first two columns use the current toggle. The last two are temporary in-memory shader tests.

## What broke

On the second swing the upper back and shoulder joints draw over the tunic. Removing the ALPHA assignment in player_cel_toon.gdshader restores coverage in the same frozen pose. Writing alpha even at 1.0 puts this material on the transparent rendering path. This points to draw order for the apparent separation. These captures cannot rule out independent rig issues.

The opaque test still has yellow patches on the hem and bright streaks on the boots. Zeroing rim_strength and highlight_lift together calms both. That version has the best cloth, but its shield looks like a blank disc and the blade needs its own brighter treatment. Try opaque cloth with a restrained cool shadow, keep the orange binding legible, and reserve the strongest highlights for the blade and metal edges. Recheck both facings before changing the rig.

## Method

Godot 4.8 Forward+ on 2686a9be with existing local project and import settings. Scripted New Journey with isolated save data, tutorial skipped and roaming spawns paused. Used movement, attack and jump inputs, paused each pose and switched materials before capturing 1920 x 1080 frames. Starter gear only. The second capture run reported four leaked objects and two resources still in use on exit. No game or art files changed for this review.

## Revised shader follow-up

[Revised poses](revised.png) and [gameplay crops](revised-world.png) compare cel off, the original cel capture and the revised cel shader. The original review above describes the middle column. The new pass keeps the source textures and tints, shades them in three bands and preserves a brighter sword. The second swing now shows a covered back. The shield is still fairly flat.

Repeated the scripted 4.8 starter-gear checks with cel enabled during motion. At all seven stops, toggled off and on and checked the active surface materials against the cached materials for each mode. No assertion failures. The same shutdown cleanup warnings persisted. The existing Player Look button enables the new pass.
