# Wayfarer's Loom workshop

## Floating island room

The finished room uses a charcoal slate roof, worked brass, and an island base cut in the same red, indigo, and ochre facets as the tricolor platforms. The interior has the handloom, a workbench, and a tricolor button panel. The exterior has amber windows and a spindle medallion. [See both views](Loom%20Island%20Preview.jpg).

The [interior and island](../../../Assets/chamber_of_first_weave/WayfarersLoom/island_interior.png), [front wall](../../../Assets/chamber_of_first_weave/WayfarersLoom/island_facade.png), and [assembled exterior](Loom%20Island%20Exterior.png) share a 1,774 × 887 transparent canvas. In Krita, stack the front wall over the interior with both layers at the same position. The walkable sill is at image y = 556. Built-in ImageGen rendered the cutaway from the drawn room, tricolor platform stamps, and earlier workshop, then rendered the exterior wall as a matching slate-and-brass insert.

Instance [WayfarersLoomIsland](../../../Src/Environment/World/wayfarers_loom_island.tscn) at the center of the floating island's walkable surface, approximately (0, 2880) in Chamber world coordinates or (9984, 8512) on the master canvas. The prefab supplies its own one-way sill. Either end arch leads to the same entry area, which crossfades the wall over 0.22 seconds and restores it on exit. `FollowerPosition` marks a spot by the loom console for the existing Follower scene.

## Earlier reveal reference

Finish the Chamber terrain first. Use the finished terrain to fit the floating island platform and check both approaches in Godot. Build out and place the workshop once the platform is ready. The workshop scene is a standalone art and reveal reference during the terrain pass.

The workshop uses charcoal-gray stone, restrained brass, and small Red, Blue, and Yellow accents in the woven banners and thread stock. The stone contour was designed to sit beside the Chamber's 10 px ink outlines.

Instance [WayfarersLoomWorkshop](../../../Src/Environment/World/wayfarers_loom_workshop.tscn) on the floating Follower island. Place the origin at the center of the walkable floor. The two doors share a sill, and the scene uses the host island's floor collision. Its entry area fades the front wall when the player enters and restores it on exit. The roof and archways stay in place.

The [facade](../../../Assets/chamber_of_first_weave/WayfarersLoom/facade.png) and [interior](../../../Assets/chamber_of_first_weave/WayfarersLoom/interior.png) are registered 1,254 × 450 transparent PNGs. Both are scaled to 1.7 in the scene, for a footprint of about 2,132 world pixels. [See both views](Preview.jpg).

Built-in ImageGen generated two registered, front-on workshop states with a low rounded slate roof, two open end arches, a level stone sill, and a thin dark contour. The interior prompt called for a central handloom, a stitching bench, and small oxblood, indigo, and ochre bobbins against a slate-and-brass shell.
