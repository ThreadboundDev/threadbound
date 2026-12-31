# Chamber of the First Weave · art comparisons

For normal play, start the integrated Godot 4.8 project and choose **New Journey** or **Continue**.
The chamber scene builds the woven level, and the starter character uses **AB Deep ink / Shuttle** with the bold outline.
The player look picker and review stops are hidden during normal play.

For a devlog, use **Play Chamber.cmd** from this folder. Press **F5** to compare terrain from the same spot.
The character stays the same so changes to the surroundings are easy to see.
Use **]** from AB to wrap to **Original lighting** or **[** from Original lighting to return to AB.
Keep the camera fixed between captures. The old painting and shader studies remain available through these tools.

## Isolated launchers

Choose an entrance in the integrated Godot 4.8 checkout. Walk left for Red or Yellow, right for Blue or Triune. Interact to read and again to open. The cloth holds until you cross the arch, then unravels from the hem. The background moves more slowly than the stone. The comparison launchers in this folder use disposable profiles.

## Woven gates

The trial uses Yellow study H. The brass follows the cavern from the ceiling down to both feet of the arch. The library has an uneven waist, Red has a projecting shoulder, Blue widens near the roots and the Triune arch hangs over the arena. The cloth unravels behind the permanent stone. Cross the threshold slowly to check the far door leaf, the near pier and the silhouette that reveals an obscured actor.

Yellow's gate, blocker and interaction area move 307 units right. The left edge stays at the archive drop, leaving about 200 units beyond the brass. The approach extends 202 units into the hall and the upper step moves 146 units right. F5 restores the original painting, gate, step and floor. Compare from a shared stretch of ground since the approaches differ.

Godot 4.8 verification passed 59 wing checks, including the two styles, four footing rays, depth during crossing and the Triune lock. The Blue capture passed all 39 underside rays, the jump from the hall, gate crossing, return and reload. These tests use isolated profiles and direct placements between entrances. Shutdown still reported outstanding resources in both runs.

## Screenshot review

Use the desktop **Threadbound - Play Chamber Trial** shortcut. A previously running window keeps its old trial script. F5 compares the painting and trial in the same run. It keeps shared fixes such as the ankle seam, seat pose, portal entry, camera follow and corrected fragment text.

- **1, 4, 9, 14–15, 19–24.** Walk through an open gate in both directions with a Threadling in pursuit. Check the pale player and coral enemy silhouettes behind the near arch and door, especially the sword. These use the current sprite alpha and a foreground crop. The cloth parts for nearby attackers. This is not a universal occlusion pass for arbitrary scenery. Check the rim against each lintel and the spinning seal when Triune opens. The far loom columns now fade toward their ends.
- **2–3, 5, 12.** AB uses 3.5 units of foot inset in the trial. The review mesh carries the material boundary below the boot cuff. Sit at a Blossom and rise from it. Check the face, petals, feet and the two gold filaments. The filaments are a visual study with no navigation or story meaning.
- **6–7, 13.** Roaming Tensioners check the full-sized body against terrain on placement and relocation. This cannot rule out a later physics jam. Watch a runner brush past Blue vines. Yellow's armillaries swing on their chains in the distance.
- **10–11.** Try rubbing along a wall, arriving from above, and jumping straight up. The inner contact band is taller at ceiling sockets. The carving cycles through the twelve existing frames behind the brass trim. The shortcut still requires Essence.
- **16–18.** Walk onto the island from either end. The camera should wait for entry into the shop, ease toward the interior, and return when leaving. The trial moves the Blossom inside and lowers the Follower. The shop remains walk-in.

The 4.8 review used isolated profiles. The painted demo verifier passed 130 checks. The wing test passed 49 checks, including narrow and wide Tensioner placement, direct placements at all ten sockets without Interact, plus separate exit and doorway checks. Blue passed 39 underside rays, the input-driven gate crossing, return and reload. These focused tests do not constitute a complete run. The headless verifier still logs a custom-sampler diagnostic. One Blue test logged four instances and two resources on exit.

**8 · Interaction prompts.** The trial uses C, the compact brass tab. Check Read and Open at a gate, Talk and Save inside the workshop, Activate at a Blue switch and Teleport at a wall socket. F5 restores the original prompts along with the painting. The existing labels still supply the action and input icon.

**Open design questions.** The first fragment now explains the Triune Door. A Red glove, Yellow boots and Blue chest reward remain proposals. Central pressure, cross-room pursuit, sanctuary rules and an interact-to-enter larger shop need a gameplay decision. The existing run still clears roaming actors between rooms.

## Entrances

| Start | What to look for |
| --- | --- |
| [Play Red.cmd](Play%20Red.cmd) | [Monarch's domain](review/dominion.png) · strained iron chains suspend the high walks above a ruined castle. Look for crown standards, braziers and torn red silk. |
| [Play Yellow.cmd](Play%20Yellow.cmd) | [Sage's libraries](review/archives.png) · suspended staircases, candlelight, gilded shelves and astronomical instruments. The detached portal rooms share the same architecture, including the [Essence room](review/essence-room.png). |
| [Play Triune.cmd](Play%20Triune.cmd) | The [Triune seal](review/triune-fit.png) requires the three fragments. For an art preview press Page Down once to jump into the [Proto-Weaver arena](review/cradle.png). Combat can start there. |
| [Start at Gate.cmd](Start%20at%20Gate.cmd) | [Blue garden](review/garden.png) · the original bonsai facade and blossom ascent. |

The [world notes](../../upload_versions/05_narrative_world_and_story_master.md) and [faction guide](../../design/enemy_factions_and_world_context.md) describe collapsing authority in Red and shifting reality in Yellow. For the [boss encounter](../../gameplay/boss_mechanics.md), the giant loom sits in violet haze to keep the foreground attacks readable. See the [art sources](garden-art.md#outer-rooms).

The trial covers all 82 ledges including 17 in Red, 11 in Yellow and 10 in the arena. The 38 new spans use the existing collisions. Room trims trace the current three contours. Recheck the point indices in `_outer_rooms` and the prop anchors if you redraw walls. Arch fits use the final frame of each door animation. Decorations have no collision. The veils are sized for gameplay zoom and their edges can be seen at extreme zoom out.

Run `"Play Blue.cmd" --wing-test` in this folder to check the three new entrances. In Godot 4.8 all 35 checks passed, including moving and open leaf depth, a blocked Triune door, delayed reveals, all ten Yellow endpoints, hidden shortcut and Essence. The test places the player at approaches and portal endpoints, uses movement and Interact at the gates, and grants the three threads to film or verify the unlocked boss entrance. Spawns pause during this test. This covers the transitions, not a continuous run through the full level. The separate camera pass grounded the player at all 11 added stops. Some capture runs reported four leaked instances and two resources at shutdown.

## Fitting the portals and buttons

[Wall pair](review/portal-wall.png) / [Ceiling](review/portal-ceiling.png) / [Floor](review/portal-floor.png) / [Blue switch](review/garden-switch.png) / [Active](review/garden-switch-lit.png)

The ten Yellow mounts use the original portal engraving at a shallow angle. Their [brass surrounds](art/aperture.gdshader) join the room trim. The [pulsing light](art/spill.gdshader) follows each exit normal into the playable space. The two shortcut mounts, including their light, stay hidden until Essence. The test checks both F5 styles, light direction, visibility before and after Essence, and the ten exits. Each seat in `SEATS` is fitted to the current wall. Recheck the local adjustments if the room or trigger moves.

Blue’s three carved switches sit across the trim with brass fasteners and small flower patches. Their blue light brightens on activation. The buttons, grapple targets and physical collision stay in their authored positions. The continuous input replay earned Balance on both styles with 27.6 seconds left.

## Door and platform depth

The wing side of each open doorway covers AB and the weapons. This is the left leaf in Red and Yellow and the right leaf in Blue and Triune. The moving leaves in the western wings and Triune also cover a runner who starts crossing during the animation. On Triune, only the right column comes forward. The light in the middle stays behind AB. The closed and open artwork both sit 12 local units lower to meet the brass sill. The arch, animated door and both open leaves move 48 world units left so the outer edge fits the landing. The tapestry overlaps the arch to close the gap. The blocker and interaction area stay in place.

The stone lips of all 82 ledges now draw over the soles and colored outlines of spawned enemies. See the [Red Tensioner](review/dominion.png). This only affects drawing order in the trial.

## Starting at the loom

[Play Chamber.cmd](Play%20Chamber.cmd) starts beside the turning loom. Run right to the blue flowers at the end of the main span. Take off close to the brass end cap and jump again in the air. Walk up to the door, use Interact to read, then use it again to open the gate. An early jump can drop you to the shelves below.

[Original view](review/hall-before.png) / [Loom hall](review/hall.png) / [Open threshold](review/hall-gate.jpg) / [Upper room](review/hall-summit.png)

## Inside the chamber

The upper room has pale embroidered pennants. A slowly turning brass loom marks the main crossing. Silk threads lead down towards the shop as the light shifts from ivory to muted copper. The last flowers change from poppies to blue, and the cool mountain sky first shows through the arch. The wheel, warp, lamps and flowers are decorative. The original painted scene and save slots are untouched.

The 31 chamber ledges use their original collision polygons. Art spans match their tops with about three units of overlap at the soles. The underside silhouettes are approximate, especially under hanging ornaments. The contour sections and decorations are specific to this layout revision.

## Blue garden

Choose [Start at Gate.cmd](Start%20at%20Gate.cmd) for a run from the entrance or [Play Blue.cmd](Play%20Blue.cmd) for the upper bridge. Both share the same 4.8 trial and create a fresh disposable profile. F5 restores the original painting, including its narrower ascent.

[Gatehouse](review/gatehouse.png) / [Open gate](review/gatehouse-open.png) / [Blue garden](review/garden.png) / [Boot contact](review/garden-detail.png) / [Threadling](review/garden-live.png) / [East](review/east-garden.png) / [Basin](review/basin.png)

The garden uses a blue mountain backdrop, distant silhouettes on ruined pillars, cobalt bonsai, pale cherry blossoms, windblown petals and wisteria. The three porcelain knots set in slate mark the button pockets. Background plants sit behind the player. Shorter foreground tufts bend as the boots pass. Neither layer has a collider. See [garden assets and prompts](garden-art.md).

## Walking through the gate

[Start at Gate.cmd](Start%20at%20Gate.cmd) opens on the chamber side. [Waiting at the open door](review/unweave-held.jpg) / [Unraveling](review/unweave-crossing.jpg)

The B+C trial puts carved ribs and wisteria around an embroidered bonsai. A single brass cap runs across the sill. AB passes behind the opaque right leaf and pillar. The left leaf stays behind AB, including on the return trip. The facade covers the garden entrance at gameplay zoom. Zooming out far enough can reveal the edges of this panel.

Walk right and use Interact twice, first to read and then to open. The door animation plays before the blocker releases. Wait at the threshold and the tapestry stays put. Cross the center of the arch to lift the facade in loose strands over 1.55 seconds. The [shader](art/unweave.gdshader) draws the reveal without changing collision or progression. Walk left before the drop to retrace the passage. The garden stays visible on return and after retrying an open gate. Relaunch Start at Gate to replay the effect. F5 comparison is available outside the door animation.

## Controls

Run [Play Blue.cmd](Play%20Blue.cmd) in the integrated 4.8 checkout on Windows. It targets the adjacent Godot48Evaluation Mono install. The launcher starts New Journey under a new temporary profile, skips the tutorial, and places live AB on the high bridge inside the actual Demo 2.0 Blue Wing. The window title shows the active style and stop. The launcher disables the feedback overlay. The ordinary game retains its art, progression and feedback controls.

| Control | Purpose |
| --- | --- |
| F5 | Alternate between the B+C kit and the original painting. Both have solid platforms. Move clear if swapping would embed the player. |
| Page Down | Cycle through the bridge, eastern arches, basin shelf, blossom approach, gate, east button, basin floor, hub approach, six chamber views and middle shelf, then four Red stops, four Yellow stops, Triune, the arena and the Essence room. |
| Mouse wheel | Zoom. Backslash restores gameplay zoom. |
| P | Toggle new enemy spawns. Existing enemies remain. |
| R | Retry the trial at the selected stop. |

Earlier masonry captures — [High bridge](review/bridge.png) / [Original painting](review/original.png) / [Bridge detail](review/detail.png) / [Eastern wall](review/east.png) / [Roamer](review/roamer.png)

## Construction

The [trial script](../../../tools/environment/blue_masonry_trial.gd) traces the four branches of RoomContour1 and both detached Yellow rooms. The wall fill terminates inside the brass centerline so slate cannot stick past the trim. A gradient blends the stone colors under the gates. The 13 authored Blue ledges supply the platform spans and walkable heights. The garden moves the upper bridge's left end 44 units right. Its right end stays fixed. All shelf caps cover the bottom 3 world units of the boot soles without moving the floor. Small and medium islands have their own plates. Long spans join sections from a common atlas. Blue walking caps use 0.60 world units per source pixel vertically, roughly two source pixels per display pixel at 0.83 gameplay zoom. Horizontal fits vary slightly with span. The 2.5x view exceeds source density. Mipmaps reduce flicker as the camera pulls back.

Only four of the thirteen ledges use visible repairs. Three ceiling accents hang from silk. These, fern tips and suspended pebbles are decoration. The structural stone is solid. B+C bottoms use measured samples from the kit. Switching to the painting restores its own fitted solid shapes. The kit uses individual hand-placed accents. The wall selection and bridge cuts are specific to this revision of Blue. Recheck placements after layout changes. This editor-side trial loads review files from disk and is outside normal export builds.

## Collision and verification

The shared [layout](../../../Src/Environment/World/painted_chamber_layout.tscn) preserves all 82 top spans. Bottoms were traced at 4 world-unit horizontal intervals from the first continuous painted alpha run above threshold 100, median filtered and simplified to an 8-unit vertical tolerance. Small visual irregularities can extend outside the collider. A scan of free capsule centers on 4-unit rows found one connected region in each of three room contours before and after adding the solids. This measures clearance only. The [continuous Blue route](route.md) subsequently earned Balance using normal movement inputs on both sets of solid ledges. Other wings and first-time player pacing still need playtesting.

- [Solid ledge test](../../../tools/environment/verify_solid_ledges.gd) ran 492 player-capsule sweeps in Godot 4.8 with zero failures. Each platform received a top, two side and three underside probes.
- The existing painted demo verifier passed 130 checks. The headless engine also logged a shader compiler diagnostic in the player viewport and resource cleanup warnings.
- Run `Play Blue.cmd --capture` from a console for automated testing with a temporary profile. It prints the capture directory. Inspect trial.log there. The test uses direct placement to check button clearances and individual stops. Enemies pause during the stills and resume for the roaming check.

- The Godot 4.8 Vulkan capture with live AB grounded the original 15 stops, eight in Blue and seven in the chamber. All 39 Blue underside rays hit. From the loom the test ran right, double jumped to the gate landing, walked into the blocker, used both prompts, verified collision during the charge, waited with the door open and the tapestry still, verified the lift and its completion, crossed in both directions and checked player depth restoration. Reloading the scene restored both open leaves and cleared the blocker. Live input moved AB about 139 units horizontally and 182 up, then a separate jump contacted the underside of the lower shelf. All three objective buttons overlapped the player at their approach positions without a solid overlap. A roamer appeared and a scene reload returned to Blue. The test invokes the style and viewpoint functions directly. The crossing uses movement and interaction inputs after placement at the loom. The timed Blue replay earned Balance on both styles with 27.6 seconds left. The earlier chamber capture reported six leaked instances and three resources still in use on shutdown. The final facade capture completed without that diagnostic. The headless replay also reported the existing player viewport shader diagnostic.

## Atlas sources

Built-in ImageGen generated the kit. The final prompts are reproduced below. See the [B+C study](../chamber-terrain/README.md) for the source composition.

### [bridges.png](art/bridges.png)

References were Mended masonry and woven ruins.

Paint a 16:9 wide production 2D game modular platform sprite atlas. Reference 1 is the exact graphic ink style to match, 2 is the occasional hanging silk and thread direction. THREE DISCONNECTED HORIZONTAL LEDGE SPRITES stacked like three shelves, each occupying 92% of the canvas width, transparent background and clear space around every sprite. Flat side elevation. Each ledge has the EXACT SAME SCALE: very thin uninterrupted perfectly level ivory stone walking cap with a crisp ink black outline across the whole length, 6 square aged brass fasteners at intervals including little brass corner caps at both ends, walking cap height 3% of the canvas height. Below the cap thick rough angular near-black broken slate stones with pale edge highlights, illustrated cel shaded graphic dark brush strokes. Overall each shelf about 6:1 width to height. Top shelf: intact, quiet, irregular rocky lower edge with tufts of dusty muted sage and moss on underside only and one small gothic recessed pointed stone arch, no stitches. Middle shelf: the hanging by a thread bridge. One broken gap under the continuous straight ivory capstone in the middle, visible transparent space between sections of dark masonry, a single pair of clearly visible gold silk X stitches across the fracture through brass eyelets, short loop of thin draping gold silk holding a small detached rock in the gap. No hanging weapon or spindle. Bottom shelf: more gothic dark slate, two shallow arched corbels, tiny muted dusty sage fern under the edge, no thread. Colors dark neutral graphite stone, bronze, olive grey. Restrain the greens. No visible top planes, no isometric view, no text or borders. Do not include the left cliff from the reference. Only the three floating shelves on transparent alpha with even gaps. Make every detail crisp for close zoom.

### [rock.png](art/rock.png)

References were Bridges and mended masonry.

Design a seamless tileable square high-resolution texture for the game's foreground cliff interiors. Use the dark slate in the underside of the first reference bridge and the left wall of the second. Fill the entire square to ALL edges with a continuous mass of closely fitted DARK charcoal graphite slate, irregular large chiseled broken stones. Exactly flat vertical side elevation with a subtle diagonal stacked slant. Individual layered slabs should each be about 15-23% of the image width. Inked fantasy graphic novel illustration with varied very dark ink linework, hand brushed dry hatching, dramatic cel shaded shapes, deep near-black crevices, quiet and dark slightly cool graphite highlights on a few upper lips, barely visible desaturated dark moss in a few gaps. Deep low contrast, darker than the reference. This is an uninterrupted seamless repeat texture for the base rock, no outer border, no platform edges, no trim, no gold or metal, no hero objects, no arches, no voids, no text, no floating sprite, no white highlights, no background. One completely opaque square seamless continuous repeating texture.

### [details.png](art/details.png)

References were Bridges and mended masonry.

Create a 16:9 transparent game decal sheet of FIVE isolated hand inked small props to be placed on the dark slate walls in a 2D platform game. EXACT graphic novel fantasy style of reference images, same scale for every stone and leaf, strong varied dark ink, beautiful cel-shading. REFERENCE 1 for style and scale, reference 2 for eyelets and wall arch. No platforms, no backing slabs, no UI, lettering, or scene. Keep AIR between every item with transparent alpha holes and space around all objects, dark outlines. Arrange FIVE items in two rows. Upper row: LEFT a weathered tall recessed blind stone pointed cathedral window with two narrow pillars, recessed black stone interior, with dusty desaturated sage ferns and a few tiny ivory flowers growing around outer stone trim. MIDDLE an entirely separate isolated ragged vertical BLACK CRACK like a lightning bolt going through a wall, mended with three chunky gold stitches through small brass eyelets bridging the crack. Only the dark crack and brass threads with transparent background. RIGHT a small clump of muted olive-grey fern leaves, twisting dark root and tiny pale flowers. Bottom row: LEFT a luxuriant hanging spray of long desaturated dark sage vines with small leaves and roots hanging down from a mossy rock crevice. RIGHT a very fine decorative gold thread garland sagging loosely between 2 small brass eyelets, holding up three broken fragments of black slate dangling on gold string in midair, like tiny ancient floating ruins suspended on silk. Transparent background, detailed and clean. Absolutely separate five decorative game sprites.

### [islands.png](art/islands.png)

References were Bridges and details.

Create a 16:9 landscape high resolution transparent PNG sprite atlas of EXACTLY EIGHT isolated floating rock platforms for the same 2D side scrolling illustrated game, drawn at exact same scale as reference 1, same chiseled detail, same capstone colors, same brass edge caps and crisp outlines as reference 1. Reference 2 for additional vegetation style only. Layout THREE ROWS with generous transparent gutters. All ledges have perfectly flat horizontal walkable pale ivory stone tops that are about 36 pixels thick with aged brass square riveted blocks at each end. Keep that thickness consistent across the sheet. STRICT side elevation without top planes. Top row and middle row EACH contain THREE separate SHORT stubby 3:1 islands of width 27% and height 15% of the sheet, i.e. six short islands total. Each has irregular chiseled layered dark slate underside with a gently pointed bottom, dark ink, slight visual variations such as a few dusty muted sage ivy leaves on some of these rock clusters, two little pale daisies on another, tiny bronze eyelet repair on just ONE. Very little foliage. Bottom row contains TWO medium 5:1 broad islands each spanning 43% of the atlas width and 17% of sheet height. First has a small inset stone pointed gothic arch at center with muted fern beside it, second has a nice asymmetric chunky stone bottom and a single golden X stitch across a crack. Clear transparent air on all sides, no touching, no other props, no labels, no background. Exactly 3 then 3 then 2 platforms arranged in rows, straight level walking surfaces. Premium detailed ink and brush shading, indigo charcoal and stone with antiqued gold.
