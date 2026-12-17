# Wayfarer's Loom workshop

Finish the Chamber terrain first. Use the finished terrain to fit the floating island platform and check both approaches in Godot. Build out and place the workshop once the platform is ready. The workshop scene is a standalone art and reveal reference during the terrain pass.

The workshop uses charcoal-gray stone, restrained brass, and small Red, Blue, and Yellow accents in the woven banners and thread stock. The stone contour was designed to sit beside the Chamber's 10 px ink outlines.

Instance [WayfarersLoomWorkshop](../../../Src/Environment/World/wayfarers_loom_workshop.tscn) on the floating Follower island. Place the origin at the center of the walkable floor. The two doors share a sill, and the scene uses the host island's floor collision. Its entry area fades the front wall when the player enters and restores it on exit. The roof and archways stay in place.

The [facade](../../../Assets/chamber_of_first_weave/WayfarersLoom/facade.png) and [interior](../../../Assets/chamber_of_first_weave/WayfarersLoom/interior.png) are registered 1,254 × 450 transparent PNGs. Both are scaled to 1.7 in the scene, for a footprint of about 2,132 world pixels. [See both views](Preview.jpg).

Built-in ImageGen generated two registered, front-on workshop states with a low rounded slate roof, two open end arches, a level stone sill, and a thin dark contour. The interior prompt called for a central handloom, a stitching bench, and small oxblood, indigo, and ochre bobbins against a slate-and-brass shell.
