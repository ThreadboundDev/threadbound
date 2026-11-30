# Threadbound current TODO list

## Demo 2.0 launch checklist — November 30

**Current priority.** Finish the Chamber as a cohesive introduction to
Threadbound, with Red emphasizing combat, Blue traversal, and Yellow puzzles.
This section is the current launch list and supersedes the November 12 plan
and older task priorities below. Dated entries below retain delivery history.
Gameplay layouts, combat changes and asset replacements receive file-specific
approval before implementation.

### Review of the work available

Source review used the saved working tree at `b3017850`, its recent commits,
and the linked delivery notes. Validation described here is recorded evidence.
A fresh full-demo playthrough remains D2-01.

| Area | What exists now | What remains for the demo |
| --- | --- | --- |
| Entry and menus | Blossom title starts Demo 2.0. Shared menu buttons, Pause, Options and centered doll inventory are installed. | Review the actual opening and all menu paths in the candidate, including saved loadouts and controller focus. |
| Player | Modular wooden doll, Outfit A, approved idle clips, wrist-routed grapple, recent master hand/shin and shield-fit updates. November 28 notes record checks in both Blue and Demo 2.0. | Accept the fitted character at gameplay scale across each wing, attacks, hurt, death and respawn. |
| Level | Demo 2.0 inherits the full Chamber, including tutorial, three wing objectives, merchant, Blossoms, Proto-Weaver and ending. | Author the wing changes in the intended Demo 2.0 scope and review which inherited resources they share. |
| Red | Threadlings, Loomkin and Tensioners feed an enemy-clear Power objective. Existing props include fractured stone, shrine fragments, banners, spears and twisted roots. | Establish readable encounter beats and a material palette that previews Power. |
| Blue | Three buttons share a timed objective with encounter spawns. Blue Blockout separately has painted terrain, woven wood/rope crossings, foliage, water, house art and local lighting tools. | Build a concise traversal route in the Chamber using the selected Blue pieces, then decide whether a short water section improves it. |
| Yellow | Five portal pairs, an Essence pickup and an Essence-locked return pair. Existing props include books, scrolls, writing sets and round shrine fragments. | Turn portal routing into a puzzle with visible clues, predictable rules and an understandable solution. |
| Atmosphere and audio | Blue has local time/weather, light occlusion, rain, wet-footstep layers and exploration/interior music. Delivery notes leave live mix and appearance review open. | Select suitable room lighting and sound for each wing, with measured player readability and performance. |

The Demo 2.0 scene currently sets `receive_level_lighting = false` on its
player visual. Verify that override alongside the new Blue lighting treatment
during D2-02 and D2-07. Blue's scene-local weather and music trial is a source
of reusable work to evaluate for the Chamber.

### Shared art direction and proposed wing identities

Use the wooden Threadborne as the visual reference. Carry one contour treatment,
gameplay scale, material detail level and readable light hierarchy across the
Chamber. Use region colors at points of interaction and emphasis. Give each
wing a distinct material family, silhouette, landmark and rhythm of play.

The following directions are proposals for the wing sketches in D2-03.

| Wing | Activity and sequence | Visual direction | What it previews |
| --- | --- | --- | --- |
| Red / Power | Read a committed attack, use positioning or defense to create an opening, then combine those decisions in a short encounter. Provide room to reposition and visible recovery windows. | Angular fractured stone, weight-bearing frames, tensioned bindings, worn banners and restrained ember-red accents. Start from the current Red prop family. | Force, pressure and the consequences of commitment. |
| Blue / Balance | Learn a grapple or landing sequence safely, combine it across a gap, and offer a faster expressive route with a recoverable miss. Trial water as a short entry, swim and exit sequence. | Slate, warm woven timber, rope spans, indigo cloth and still-water reflections. Fit selected painted Blue pieces to the Chamber's architecture. | Flow, spacing, balance and the wider lakeside region. |
| Yellow / Essence | Show one portal relationship clearly, let the player infer the next connection from a repeated clue, then combine the learned rule to reach Essence and recognize the return route. | Round loom/shrine forms, ivory stone, aged brass, books or inscriptions, and gold accents tied consistently to puzzle state. | Perception, knowledge and manipulation of space. |

Start each wing's asset review with one entrance treatment, one landmark, one
repeatable structure and the required interactive cues. Choose or adapt existing
pieces first. Make the terrain, prop placement and clue language support the
playable route.

References are the [environment style guide](art/environment_art_style.md),
[region level principles](design/level_design_guidelines.md),
[Blue direction](design/blue_biome_direction.md), and
[current painted Blue materials](../ArtSource/BlueBiome/Krita/Blue_One_Pass_Art.md).
Use the [canon index](narrative/CANON.md) for any proposed story interpretation.

### Ordered work toward launch

- [ ] **D2-01 — Establish the current demo baseline.** Save editor and art work.
  Review the pending source and archive changes, then record the dependencies
  needed to reproduce the candidate. Replay from F5 / New Journey through all
  wings and the ending, including Continue and a fresh profile. Capture a small
  route map, wing timings, three strongest moments and the top three
  reproducible blockers. Finish with an agreed candidate revision and bug list.
- [ ] **D2-02 — Accept the shared player and presentation baseline.** Check the
  current doll, Outfit A, weapons and grapple through idle/run/jump/land, both
  facings, attacks, guard, ledges, hurt and respawn in the Chamber. Compare the
  player lighting override and camera framing in all wings. Record keep/change
  decisions and resolve release-blocking contact or readability faults.
- [ ] **D2-03 — Review one sketch and asset shortlist per wing.** On the D2-01
  route map, mark entry, safe introduction, main challenge, reward and return.
  Define each wing's reusable visual kit and missing assets. For Yellow, draw
  portal connections and clue meanings. For Red, map encounter groups, tells
  and recovery space. For Blue, compare the current timed-button route with
  traversal and water options. List exact scene, script and asset paths for
  approval before building each change. Agree how completion and retries work.
- [ ] **D2-04 — Build and accept Blue's traversal sample.** Start with the
  existing movement, grapple and water tools and the strongest reusable art.
  Test a readable surface boundary, camera transition, safe exit and a return
  path if water is selected. Check wet/dry state, grapple cancellation, landing
  and visibility. Complete the baseline with the starting kit and demonstrate
  an optional faster route. Include water only after the comparison is accepted.
- [ ] **D2-05 — Build and accept Red's encounter pass.** Stage the chosen enemy
  roles around readable approach, attack, reposition and recovery decisions.
  Check all required enemies remain findable and reachable, the Power reward
  appears reliably, and death/reset restores the encounter. Judge the result
  at normal speed before any approved tuning follow-up.
- [ ] **D2-06 — Build and accept Yellow's puzzle pass.** Teach the approved
  portal rule in a small example, then combine it once. Make destination and
  state clues legible from the camera, and distinguish interactive clues from
  decoration. Have a tester explain the solution from the cues they saw.
  Verify wrong choices, revisiting, save/reload and the Essence return route.
- [ ] **D2-07 — Finish the three wing art, lighting, VFX and audio passes.**
  Apply the accepted kits with consistent edges, scale and material treatment.
  Verify each wing reads from its entrance and supports its main activity.
  Keep combat tells, puzzle state and landing surfaces visible under the actual
  player effects. Audition room ambience, footsteps, portal, grapple, guard
  and impact cues in context. Measure frame times at repeatable settings.
- [ ] **D2-08 — Complete the connected demo regression.** Test tutorial, all
  wing orders allowed by the game, rewards and return paths, merchant,
  Blossoms, Proto-Weaver, ending and Keep Exploring. Exercise New/Continue,
  death/Knot recovery, inventory, upgrades, menu cancellation, remapped input
  and saved loadouts on keyboard/mouse and controller. Run relevant existing
  checks and add focused regression coverage where a real defect needs it.
- [ ] **D2-09 — Export and accept the Windows release candidate.** Align the
  final version across project, executable, ZIP and page. Export the main-menu
  build from a recorded source revision with matching engine/templates.
  Verify required local doll, gear, textures and licenses are packaged.
  Test a clean install and copied old saves on the exported executable.
  Resolve or clearly record diagnostics and known issues. Have an E31 tester
  complete the candidate, record Chase's acceptance, and retain rollback files.
- [ ] **D2-10 — Publish and introduce Demo 2.0.** After release approval, upload
  to the existing itch.io project and verify the player-facing download.
  Refresh screenshots and description, make a short gameplay clip showing all
  three wing identities, and publish an update explaining what players can try.
  Share to the selected communities after Chase approves the posts. Review
  downloads and concrete feedback after the first week and prioritize fixes.

Each completed item records its commit, exercised build or scene, validation,
Chase's decision and next action. Source checks and automated results accompany
hands-on acceptance. Commit each coherent delivery and push its branch.

**First task is D2-01.** Review the complete current demo before choosing the
exact geometry, enemy and portal changes. D2-03 supplies the scoped approval
proposals. The earlier Blue milestone and dated deliveries below provide
reference material for this release.

### November 30 playtest evidence and next fixes

Chase recorded reports 2–19 in `LocalOnly/Feedback/reports` while playing
`Chamber Of The First Weave - Demo 2.0.tscn`. All reports identify source
`83e3c793` with local changes and a Forward+ run. This review covers all 18
screenshots, representative frames from all four recordings, the report JSON,
and the recorded state around the events. The snapshots report zero tracked
engine errors and warnings. Several logs contain missing glove animation notices.
The run is useful D2-01 evidence. Fresh-profile New Journey, Continue, the
complete boss and ending run, and candidate acceptance are still open.

| Reports | Evidence and next action |
| --- | --- |
| 2–4 · Player readability, fingers, outline | The doll blends into the gold haze at normal zoom, and the close-ups show finger separation and a weak silhouette. The Demo 2.0 scene explicitly disables the object outline and level lighting response. Compare both facings at normal gameplay zoom under warm and dark backgrounds. Use the existing Blue outline as a reference. Check exposed and gloved hands on the active modular export before proposing a mesh edit. |
| 5, 13 · Enemy identity and combat | Keep the painted silhouettes and start with a Tensioner encounter. Report 5 shows a Threadling against the gold backdrop. Report 13 places Tensioner2 beside the player in Red. The playtest notes identify sustained hit-stun as the dominant tactic. |
| 6 · Flow afterimage and hitching | In the Red-door clip, half-second FPS samples were 117–195 with Flow active. After it ended, samples reached 207–233. Player motion and scene content also change, and F2 was recording. The trail synchronously calls `get_image()` on the visual texture, then uploads an `ImageTexture`. Replay the same route with capture off and the trail toggled for a frame-time comparison. Check whether the sampled transform and pose represent the same frame. Start in `Src/VFX/Flow/flow_multimesh_trail.gd` and `Src/Characters/Player/flow_state_aura.gd`. |
| 7, 12 · Room grade and decor | The Red captures show repeated dense surfaces and decor with little separation between depth layers. Paint a Red Blossom-room comparison first. Compare the hue grade against authored colors during that trial before investing in `Src/Environment/World/room_hue_grade.gdshader`. A background vista can suggest the destination. The in-world explanation for those vistas needs a separate lore decision. |
| 8–9 · Blossom seating and menu | The visual reports `Sit` while the model reads side-on and high in the Blossom. Verify the existing turn and sit clips, both approach facings and seat contact in `Src/Characters/Player/player_live_3d_visual.gd` and `Src/Environment/SavePoints/base_save_point.gd`. Give the title more room above Reflect and check pointer clearance against the current menu style in `Src/UI/SavePointMenu/save_point_menu.tscn` and `Src/UI/SavePointMenu/save_point_menu.gd`. |
| 10 · Enemy over the Blossom | Red's `Loomkin4` was about 56 world units to the right of the player and descending above the save point. The capture shows the enemy approach. Try entering, rising and resting with the enemy alive and measure whether the approach interrupts or damages the player. Evaluate a local spawn adjustment in the inherited Chamber scene if the route confirms the problem. |
| 11 · Ledge jitter | The recording includes real Wall_Cling and Ledge_Climb states around the Red platforms. Inspect catch, climb, landing and the displayed pose at the same ledges with interpolation on. The first repair should preserve the current climb. A corner jump refresh is a separate movement design proposal in `Src/Characters/Player/player.gd`. |
| 14 · Loomkin floor contact | The screenshot and nearby-enemy state identify Red's `Loomkin3`. Compare the visible feet with its body collider on flat ground across idle, walk and attack. If the sprite sits low while the collider rests correctly, adjust the sprite registration in `Src/Enemies/Loomkin/loomkin.tscn`. |
| 15–16 · Settings and Controls | The pause scrim was at layer 110 above Controls at layer 108. The keyboard rows also extended past their backing. `bb8ba45b` fixes the overlay order, fits the rows and distinguishes keys from actions in the footer. A rendered 1920×1080 fixture checked the keyboard layout, Escape back to paused Settings and controller Controls from the title screen. |
| 17 · Focused camera | The recording shows a cut on repeated merchant-room entry and exit. One pair of half-second samples records the player moving about 223 units while the camera node moved about 1,328 horizontally and 227 vertically. Test a short bidirectional blend in `Src/Camera/room_camera_controller.gd` with `tools/camera/verify_room_camera.gd`. Keep intentional snap behavior for teleports and check boss and Blossom camera handoffs. |
| 18 · Vendor animation | The clip shows mostly an idle loop. Check which idle frames the existing ping-pong sequence uses and how the player sees it from both approaches. A short idle and interaction gesture are the proposed art scope. Candidate files are `Assets/Follower/follower_idle.png` and `Src/Environment/Merchants/follower_merchant.gd`. |
| 19 · Follower copy | `e05633cd` makes the Eryndor shop blurb say “The Follower's account” to match existing shop entries. |

#### Runtime follow-up

- Report 17 · `5b4b57b7` adds a 0.32-second room transition and prevents the
  remote player transform from overriding the camera. The room fixture covers
  entry, exit, quick reversal, teleport and cinematic ownership.
- Report 9 · `937c5f16` clears the stale Blossom pointer and moves the title
  above the first row. The fixture covers both menu sides and the original
  menu's pointer.
- Report 6 · `6c628343` queues Flow afterimage readbacks after drawing in
  Forward+ and resets interpolation when a stamp is reused. The controlled
  768×864 viewport fixture reduced median time spent issuing a stamp from
  2,600 µs to 15 µs. It checked captured position, facing, dimensions and stale
  result cancellation. The Compatibility path also passed. The full Red route
  still needs a live replay.
- Report 14 · `fa77a8e2` raises the Loomkin sprite by five world pixels.
  Sprite-sheet measurements found the feet below the collision floor. The
  Godot fixture confirmed ground contact and matching walk and attack scale.
- Report 4 · `1dc705d8` restores the existing one-world-pixel outline on the
  Demo 2.0 doll. Forward+ loaded the Chamber copy and confirmed active
  per-object outline meshes in both facings.
- Report 11 · The current player passed all 67 headless capsule and ledge
  checks. The recorded visual jitter still needs a rendered reproduction at
  the Red ledges before assigning a cause. Seating, save-point enemy behavior,
  the player lighting pass and the other approval scopes remain open.

#### Proposals for approval

- **Red room paintover.** Use the actual Demo 2.0 screenshot and camera scale for
  the Red Blossom room. Paint stone masses and one large focal structure, place
  foliage in small purpose-made groups, and use foreground and distant layers to
  frame the route. Use Blue's recent grass work as a reference for density and
  edge treatment. Proposed first file is a new
  `ArtSource/Chamber/Demo20/Red_Blossom_Paintover.kra`. Review that paintover
  before scoping runtime art, collision and any scene files.
- **Tensioner combat pilot.** In one existing Red encounter, prototype a readable
  ranged wind-up that the player can roll through or use to approach with grapple,
  a short punish window, then a distinct close-range tell that invites retreat.
  Check that continuous basic attacks cannot suppress the entire cycle and that
  both approaches are viable. Proposed files are
  `Src/Enemies/Tensioner/tensioner.gd`,
  `Src/Enemies/Tensioner/tensioner.tscn`, and
  `Src/Environment/World/Chamber Of The First Weave.tscn` for the single
  Red instance's opt-in. Use the result to choose which cues Proto-Weaver can echo.
  Defer wing-specific Loomkin and Threadling variants
  until the pilot is playable.
- **Proto-Weaver hanging phase.** The difficulty assessment comes from Chase's
  playthrough notes. No boss clip is attached to this batch. Record one phase at
  Normal and measure the longest uninterrupted approach window and overlapping
  attacks. Then compare a clean attack gap and a once-per-phase vulnerable hit
  that brings the boss down for a brief punish window. Proposed files are
  `Src/Enemies/ProtoWeaver/proto_weaver.gd`,
  `Src/Enemies/ProtoWeaver/proto_weaver.tscn`, and
  `tools/boss_testing/verify_proto_weaver_boss.gd`.

## November 28 Blue exploration and terrace music

Blue Blockout plays Bamboo Battle 1 outdoors during the day and Bamboo
Battle 2 at night. Cozy Fall Shop plays while the terrace house is occupied.
The existing music players crossfade each change. Each cue starts with the
matching intro and then loops the main track using the imported WAV markers.
All three are Blue Lava tracks from the CC0 Melodic Autumn pack, downloaded
from 3D Valley. [Composer and license](https://blue-lava.itch.io/melodic-autumn-free-music-pack)

All 29 headless checks passed. They verified a non-silent signal on the Music
bus for each track, the intro and loop points, terrace entry and exit, and
pause and boss music handoffs. In-game listening and mix review are open.

## November 28 Fine ink for the player hands and shield fittings

Godot loaded the master hands under a newer mesh name and skipped the fine
finger outline. The current hands now use the existing 22 percent width.
Shield straps, pads and fasteners use the existing 35 percent hardware width.
The shield plate keeps the outer contour. All 13 Forward+ checks passed on
the live Blue player, including the exact material widths.

## November 28 Player fit synchronization

Chase approved matching the saved Outfit A fitting file. The new modular
body uses the saved finger UVs and wood tints. The current joint hierarchy,
weights, hand geometry, and 48 original clips are retained. The bare-leg
coverage split now begins at 0.27 m, matching the fitting scene. This
puts the shin edge inside the leather rather than at the visible boot rim.
The existing fitted boot mesh is reused.

The saved narrower shield fits the live left forearm. The shield export
embeds its existing texture. The saved Blender source is the local
Threadbound_Base_Armor_Fit.blend in Equipment/BaseArmorReview.

Both Blue Blockout in Forward+ and Demo 2.0 headless passed 10 checks,
including the master hands, visible shin surfaces, narrower shield strap,
and removing and re-equipping the boots. Matched idle, run, and crouch
captures verified the fit. Hands-on playtest review is open.

## November 28 Blue rain and wet footsteps

Rain in Blue Blockout continues through open terrain and platforms to the
lake surface. Only the occupied terrace interior masks that rain pass.
The existing dry footsteps still play. Exposed damp footing adds a quiet
layer from the staged CC0 NOX Essentials Footsteps_Mud_Walk_01 through 03.
The 12-check Forward+ fixture verified the shelter and actual sample
playback outdoors, indoors, and when dry. All 210 atmosphere regression
checks passed headless. Hands-on mix review is open.

## November 28 Blue swimmer foreground contact

The painted rock and ink cover any part of the swimming pose that overlaps
them. The rest of the swimmer stays visible in open water. A Forward+
comparison at the reported world position confirmed the occlusion, and
the 10-check grounded boot and outline fixture still passes.

## November 28 Blue distant backdrop seams

The same distant cliff image caused both reported horizontal lines. Its
upper edge entered the camera from the high western shelf, and its lower
edge showed through the lake. The existing image now extends from world
Y -3200 to the gameplay waterline at Y 0. Forward+ verified both captured
views. The local horizontal parallax offset was preserved.

## November 28 Blue player outline

Blue Blockout restores the one-world-pixel material-colored outline from
the Woven World trial. The existing per-object shells use the trial's
cloth, wood, leather and metal colors. The base player retains its
original outline profile. The terrace-deck comparison passed 5 headless
and 8 Forward+ checks.

## November 28 East Terrace House entry

Chase approved deliberate entry after a recording showed the facade
switching as the player crossed the deck. The existing painted doorway
now has a soft glow and takes Up or the bound Interact action. The player
turns and walks in. The facade crossfades into the cutaway, and the camera
frames both floors with blur outside the house. Interact at the same door
to leave. The terrace keeps the current art, resident, roof route and
cave lookout. The workbench is solid while the house is occupied.

Verified 14 headless checks each on the working and checkpoint scenes,
and 15 Forward+ checks on the working scene. The fixture covers input,
a partial fade, exact camera and actor restoration, respawn, and rendered
exterior blur. Live playtest review is open.

## November 27 Blue sun position and ray transitions

The sky arc sits higher and follows 55 percent of horizontal camera travel.
The rays soften as their source approaches rock and fade just before each
solid stop. The reported 11:40 bridge route and the shelter transitions
passed 210 headless and 215 Forward+ checks.

Layered rain awaits approval. The proposed far layer falls over the village
and distant lake. The gameplay layer passes open platforms and keeps
authored enclosed interiors dry.

## November 27 Blue boot and outline contact

The painted ink covers the soles of grounded boots at the cave approach.
Foreground grass can still overlap the player above the ink. The player
stays visible beside walls and during jumps. The reported contact passed
8 headless and 10 Forward+ checks, including a rendered comparison of
the same idle pose with the mask off and on.

## November 27 Blue house collision and shelf encounters

[Blue Blockout](../Src/Environment/BlueBiome/blue_blockout.tscn) now
uses Chase's resized house placements. The cave lookout has a one-way
floor at its bottom timber. The terrace house has fitted roof, balcony,
ground-floor, and workbench surfaces. Walking inside reveals the
two-story cutaway. Each building has a painted resident.

The two submerged east trestles meet the plank deck. The existing Eave
Runner and Reedhook patrol separate stone shelves. The room fixture
verifies the two-step climb from the house floor to the loft, lookout
drop-through and landing, trestle overlap, and both enemy spawns.
[Art notes and prompts](../ArtSource/BlueBiome/Krita/Blue_One_Pass_Art.md).

## November 27 Godot Lighting Painter

The Room Greybox plugin adds a **Lighting Painter** tab. Click to place
a native 2D light and right-click its center to erase it. The radius
preview follows the editor cursor. Lights retain their color, energy,
radius, and shadow settings when the room is saved. The editor fixture
passed 19 checks, including panned placement, undo, and scene packing.

[Lighting Painter guide](art/blue_atmosphere_trial.md#paint-lights-in-godot).

## November 27 Blue sun and moon rays

The shafts in [Blue Blockout](../Src/Environment/BlueBiome/blue_blockout.tscn)
fan outward from the visible sun or moon. Full solids stop each radial
shaft and one-way platforms let it through. Rain keeps its own slanted
projection. Godot passed 202 headless and 207 Forward+ checks.

## November 27 Blue lighting and atmosphere controls

[Blue Blockout](../Src/Environment/BlueBiome/blue_blockout.tscn) uses
softer daytime lighting. Dense cloud cover dims the ambient fill, sky,
distant scenery, and lake together. The review panel adds **Next Weather**
for instant weather comparisons and **Next Time** for dawn, noon, dusk,
and midnight.

Godot passed 200 headless and 205 Forward+ checks, including the review
buttons and rendered storm darkness under cover and in the open.
[Atmosphere review guide](art/blue_atmosphere_trial.md).

## November 27 Blue foliage outline

[Blue Blockout](../Src/Environment/BlueBiome/blue_blockout.tscn) uses the
painted Terrain Ink alpha to clip foreground foliage. The line stays
clear, the player draws over the ink, and the blades can overlap the
player above the edge. Stamps inherit the mask from the front layer
when placed or moved there. The mask follows the terrain sprite.

Forward+ passed 62 checks, including a rendered crop of the cave-start
foliage, grass and player overlap samples, and moving stamps between
layers. See the [foliage guide](../ArtSource/BlueBiome/Krita/Woven_Blue_Cave_Foliage/README.md).

## November 27 Blue bridge and rounded ledge contact

In [Blue Blockout](../Src/Environment/BlueBiome/blue_blockout.tscn), the
player draws over the stone ink and the front grass still draws over the
player. The seven plank crossings lower their one-way contacts by 8 px.
The tall middle-east support meets the underside of its deck.

Ledge grabs look for the turn from a side to a rounded lip at hand height.
The climb lifts the capsule clear, checks its path, and uses the real
floor height for the landing. The Godot fixture passed 67 capsule and ledge
checks, with 38 more checks for Blue's deck contact, support registration,
draw order, and both sides of an authored sandstone platform. Live feel
review is open.

## November 27 Blue atmosphere trial

Chase authorized a scene-local 40-minute day/night and weather trial in
[Blue Blockout](../Src/Environment/BlueBiome/blue_blockout.tscn). Soft sun and
moon bloom, time-colored scenery and lake, native player/world lighting,
local warm pools, drifting cloud cover, rain, and occasional cloud flashes
with delayed thunder support comparison in the lower-left review panel.
Weather follows weighted sequences with 6–15 minute holds. Enabled full
collision blocks rain, shafts and direct light; one-way collision passes them.
Rain stops at the lake surface. Existing art and collision are preserved.

[Review guide and limits](art/blue_atmosphere_trial.md). Godot 4.7.2 passed
179 headless and 182 Forward+ checks, including rendered player-layer light
occlusion and nighttime readability samples. Eight scene captures and reports
are in `work/blue-atmosphere-trial/`. Artistic acceptance, interior/window art,
and any global clock/persistence integration remain open. Checkpoint subject:
`feature: add Blue day-night and weather trial`.

## November 26 Blue one-pass paintover

The [Blue Blockout](../Src/Environment/BlueBiome/blue_blockout.tscn) uses
Chase's one-pass Krita materials, ink, and fixed background supports.
Solid collision follows the painted stone, including seven unsupported
sandstone platforms. The one-way guide lines are represented by plank
crossings. The east terrace house has a climbable balcony and roof. A
small lookout occupies the high west recess and the slate cave entry
frames the spawn.

[Layered source and art prompts](../ArtSource/BlueBiome/Krita/Blue_One_Pass_Art.md).
The playtest is ready for Chase's review.

## November 26 Woven Blue village material trial

The [Krita village material kit](../ArtSource/BlueBiome/Krita/Woven_Blue_Village_Materials/README.md)
adds blue-violet cave slate, village cobble, honey limestone, and packed
earth for paths and banks. Each has a separate moss or grass top that
overlaps the corresponding fill. The experiment uses the painted ink
edge with material stamped from the bottom up and growth on the exposed lip.

The bundle contains eight individually checked full-color brush tips,
split between the Material Fills and Grassy Material Tops tags. The
catalog shows the pairs and the layering trial. In-level art review is open.

## November 26 foliage painter cursor and brush controls

The [Foliage Painter](../ArtSource/BlueBiome/Krita/Woven_Blue_Cave_Foliage/README.md)
uses the 2D editor's pan and zoom transform for placement. The preview
matches the next stamp's transform, texture, and tint. Size, rotation,
and flip can be changed in the panel or with viewport shortcuts. The
Tint swatch opens Godot's native sampler. Small tint variation stays
around the selected color. The tall strands and soft patch are denser
and use taller placement presets.

The editor fixture verified the cursor anchor under a panned 63 percent
view, the transform shortcuts, preview-to-placement agreement, and
undo, layer moves, and scene packing.

## November 26 Godot foliage painter and ink order

[Blue Blockout](../Src/Environment/BlueBiome/blue_blockout.tscn) now draws
the visible Krita ink over foreground foliage, the player, and backing
foliage. The cave sample uses thin strand masks from Krita's Stamp Grass
and Stamp Grass Patch. The detailed blossom and broadleaf shapes remain
accents.

The Room Greybox plugin exposes **Foliage Painter** in the bottom panel.
It places independently editable subdivided stamps by click or drag,
with size, flip, and tint variation. The chosen layer controls drawing
depth. Undo, redo, erase, layer moves, and scene packing passed the
editor fixture. A separate Vulkan playtest verified the new art and
localized bending at the cave start. See the
[tool guide](../ArtSource/BlueBiome/Krita/Woven_Blue_Cave_Foliage/README.md).

## November 26 cave-mouth foliage trial

The [cave foliage kit](../ArtSource/BlueBiome/Krita/Woven_Blue_Cave_Foliage/README.md)
adds 30 px terrain and 20 px floating-rock ink pens, three tintable grass
stamps, and a tintable moss stamp. Krita registered all six presets under
the Woven Blue inking and cave foliage tags.

In [Blue Blockout](../Src/Environment/BlueBiome/blue_blockout.tscn), the
trial from the cave mouth to the first bridge post keeps the blossom tree
behind the player. The painted ground rim covers the bottom of the boots.
Nineteen grass tufts use subdivided 2D meshes, with roots pinned and tips
responsive to wind and passing feet. Godot verified bending in both
directions, recovery, and a live frame with the painted rim overlap.

## November 26 Blue foliage and painted collision

Chase's updated Krita painting is visible in the
[Blue blockout](../Src/Environment/BlueBiome/blue_blockout.tscn) at native
scale. The cave foliage and submerged grass remain decorative. Nine
editable solid polygons follow the painted rock silhouette, inset about
8 px from the visible ink. The old tile layout is disabled in this
playtest. The one-way bridge has short slopes where the deck meets rock.

The Godot movement test walked from the cave across both deck approaches
onto the east shelf without jumping and verified swimming. Ray checks
hit the painted cave floor, a floating rock, the deck and the lakebed.
A live frame confirmed the new foliage and the player's cave spawn.

## November 25 painted Blue blockout playtest

The current [Blue blockout](../Src/Environment/BlueBiome/blue_blockout.tscn)
uses Chase's latest saved Krita terrain and bridge at native scale. Guides
and tile art are hidden. The painted rope and posts draw in front of the
player. The existing blockout supplies collision outside the main bridge,
whose one-way collider follows the painted deck. The cliffs and village
keep horizontal parallax with the baked water cropped out. The reflective,
swimmable lake starts at the marked world Y = 0.

The player landed at the cave spawn, ran across the deck, and swam upward
in the lake in a Godot movement test. R returns to the cave. The remaining
platform and shoreline collision still follows the blockout where paint
and geometry differ.

## November 25 black-outlined Blue bridge foreground

The [revised wood kit](../ArtSource/BlueBiome/Krita/Woven_Blue_Wood_And_Bridge/README.md)
has black contours on its three timber supports and six bridge pieces.
The two cedar fills fit inside freehand outlines. Krita has all 11 presets
active under four Woven Blue tags. Each deck and front pair shares the
same dimensions, and the 744 px repeat passed pixel-equality seam checks.
The layered example puts the character between the deck and the near rope
and posts. A temporary Blue trial verified that layering in a live frame
and walked the player across three repeats while grounded.

## November 25 Woven Blue wood and rope bridge

The [wood kit](../ArtSource/BlueBiome/Krita/Woven_Blue_Wood_And_Bridge/README.md)
includes two cedar texture fields, three tall supports, and a rope bridge
with start, repeat, and end pieces. Each 744 px repeat adds two bays.
The edges and internal mirror join passed pixel equality checks. The
native OpenRaster example, eight PNGs, and all 16 bundle resources passed
validation. A temporary Blue playtest rendered the art and normal movement
crossed three repeats to the far end. The authoring scene remains separate
from the temporary trial.

## November 25 connected terrain line-art proof

Chase proposed drawing wall-attached terrain as one silhouette before paint.
The [connected terrain delivery](../ArtSource/BlueBiome/Krita/Connected_Terrain_Paintover/README.md)
includes a 1:1 trace of the current 502-cell Blue blockout, separate outline
and paint layers, and a painted Chamber exit proof. The same stone planes
continue through the wall, landing, and upper shelf. The cave opening has
real alpha and the study includes grass and warm lantern light.
The two layered documents recompose exactly. The proof is for art review
and has yet to be fitted to Godot collision.

## November 25 full-resolution Blue terrain chunks

Chase requested higher-resolution walkable terrain with fewer seams.
[Three standalone chunks](../ArtSource/BlueBiome/Krita/Woven_Blue_Terrain_Chunks/README.md)
cover the Chamber exit and overhead shelf, a gently stepped connector,
and a deep shore headland. The delivered native widths range from 1452 to
2127 px after trimming margins. Each chunk contains its walking surface
and rock face. The layered join example overlaps the cave landing with the
connector apron and reconstructs the connector from two exact native crops.
All three transparent PNGs, the bundle resources, and the join composition
passed validation. Fit to the current collision is a separate playtest.

## November 25 first Blue painting in Godot

Chase's first saved [Blue painting](../ArtSource/BlueBiome/Krita/Blue_Blockout.kra)
is visible in the existing [Blue blockout](../Src/Environment/BlueBiome/blue_blockout.tscn)
at one canvas pixel per Godot unit. The scene uses the flattened export from
`Src/Environment/Greybox/Blue_Blockout.png`. The export still contains the visible
Krita guides and backgrounds. The original tile collision stays active with its
debug overlay hidden, and play starts at Chase's cave marker for the preview.
Verified a live game frame at the cave. Art and collision fit are for the
next iteration.

## November 25 Woven Blue terrain and caves

Chase requested more floating and solid platforms and cave textures that can
be layered into one room. The [expansion](../ArtSource/BlueBiome/Krita/Woven_Blue_Terrain_And_Caves/README.md)
adds 18 platforms, nine cave edges and four rear cave textures. The pieces
share the approved vivid palette and diagonal woven slate. A 16-layer
OpenRaster example shows a complete cave using the separate textures,
walls, floor and ledges. The expansion is installed in Krita. Krita
registered 31 expansion presets and four new category tags, with 67 presets
under **Threadbound - Woven Blue**. Blue Blockout is open for hands-on testing.

All 31 transparent cutouts and 62 bundle resources passed validation.
The four rear fields have opaque centers and the example recomposes
exactly from its independent layers.

## November 25 Woven Blue stamp library

The first Woven Blue kit delivers 36 new full-color Krita stamps across
terrain, structures, foliage, and props. The revised palette follows Chase's
November 21 references with yellow-green foliage, coral blossom, sunlit
limestone and warm cedar. See the [catalog and bundle](../ArtSource/BlueBiome/Krita/Woven_Blue_Stamps/README.md).

Krita registered 36 tips and 36 presets under **Threadbound - Woven Blue**.
The five older Threadbound bundles and 80 loose stamp files were hash-verified
and moved to the local `Staged for Delete/2026-11-25-woven-stamps/` archive.
The brush-tip pixel and preset-link checks passed for every stamp.

## November 25 Blue blockout in Krita

Chase will paint the authored Blue blockout using the existing stamp library.
[Blue Blockout in Krita](../ArtSource/BlueBiome/Krita/Blue_Blockout.kra) is a
6784 × 4096 painting file at one canvas pixel per Godot unit. World origin
is canvas (1536, 2816). Three empty stamp layers sit above individually
toggleable solid terrain, one-way platforms, route markers, waterline and
original backdrop guides. The optional 128 px guide grid starts hidden.

The original playable blockout stays in the project. The experimental
Ricefield Crossing scene and its dedicated asset copies were retired at
Chase's request. Prior level checkpoint `83c0e002` preserves that experiment
in history. The shared platform-drop and player texture repairs are retained.

Fresh-checkout validation restored 27 byte-identical textures still referenced by
the committed player and three glove scenes. All 55 checks then passed. The
checkout also reported missing development-only feedback and Godot AI files.

## November 25 Outfit A fitting export

The shared Base Outfit A mesh now uses the saved November 23 fit from
`Threadbound_Base_Armor_Fit.blend`. The existing modular body, boots and grapple
glove are still used. Re-exported boots and glove matched their installed files
byte for byte. The export uses the neutral cloth fit and the game rig. The
Blender-only animation review reel stays in the source file.

Godot reimported the mesh without errors. Ten checks confirmed that Blue
Blockout and Demo 2.0 attach and animate the revised outfit. Blue Blockout also
rendered successfully in Forward+. Checkpoint `asset: install November 23 Outfit A fit`.

## November 25 fresh Blue blockout

Chase requested a fresh scene with the existing Blue backgrounds and Room Greybox
tool. `Src/Environment/BlueBiome/blue_blockout.tscn` is the new authoring/test scene;
`blue_lakeside_test.tscn` remains the old finished reference. It starts with one
paintable floor, editable Spawn, current player/camera/HUD and separate parallax
backgrounds. F6 tests; R and falling out return to Spawn. No old Woven route restored.
Twelve headless checks passed and Forward+ playback rendered correctly. See the
[workspace guide](../Src/Environment/BlueBiome/BLUE_BLOCKOUT.md).
Delivered in `e84179a2` — `level: add fresh Blue blockout workspace`.
The scene is open in Godot with Geometry selected and Room Greybox visible.

## November 25 deeper asset-folder cleanup

Chase clarified that individual unused assets and their obsolete prototype consumers
must leave the visible game folders too. A second pass stages 512 additional files
(402.4 MiB), including the old keyed buildings, Pavilion3D_V2, unused Blue art and
23 obsolete fixture layouts. The live cloud material, current model textures,
current gameplay checks and source art remain. No permanent deletion or gameplay edits.
See [the second cleanup report](organization/cleanup_2026_11_25_pass2.md).
Validation completed: 512 hashes verified, normal and fresh-import demo/Blue launches passed,
startup title loaded and all 39 player-presentation checks passed. Cleanup delivered in `fd0b69b2`; validation completed and all 512 moved-file hashes verified.

## November 25 game and Krita cleanup

Chase requested an aggressive reversible cleanup. Demo 2.0 remains the current demo;
`blue_lakeside_test.tscn` is the retained Blue reference. The original Chamber remains
because Demo 2.0 inherits it. Current Woven Shore painting sources, village library,
unique user paintings, active doll/equipment sources and required builder inputs stay.
Old playable art experiments, unused assets, redundant deliveries and backups are in
`Staged for Delete/2026-11-25/`; five Chamber KRA sources are in `ArtSource/Chamber/Krita/`.
Nothing is permanently deleted. See [the report and restore instructions](organization/cleanup_2026_11_25.md).
Cleanup delivered in `dee1b81d`; 1,003 moves hash-verified, demo/Blue/title launch checks passed,
and 25,920 clock plus 39 player-presentation checks passed. Review files before permanent deletion.

Updated November 10, 2026. This is the single current priority list. The saved
recovery baseline remains `16b3bd3c`; dated evidence is in the
[October 21 checkpoint](checkpoint_2026_10_21.md).

## November 12 player art direction

Chase confirmed the wooden doll as Threadbound's playable character. The doll
is the base body, and players dress it with individual pieces as they unlock
gear. Use the wooden doll as the reference for new character artwork, including
the main menu concept. The first revised menu study shows the unequipped doll
in the Chamber of the First Weave. Menu installation awaits art review.

## November 12 title screen concept

Chase's target is the wooden doll seated in an open Blossom of Eryndor on the
right, idly passing a single thread between its hands. Put the title and plain
menu rows on the left. Keep the Chamber of the First Weave ruin in the first
backdrop. The longer term goal is a backdrop for each biome, selected from
the checkpoint that Continue will load. Use the Chamber when there is no save
or no backdrop for that checkpoint.

Chase approved installing the Chamber backdrop with an empty painted Blossom
and the live 3D doll seated in front of it. The title uses the inventory's
modular gear renderer and material treatment in a 1440 × 1611 viewport with
8× MSAA. The save-point sit clip supplies the seat pose. The doll breathes
and works a thread between its hands in a 6.8-second seated loop. The thread
tracks the fingertips and tightens during each pull. The checkpoint records
the gloves, boots and head/chest indices for the portrait. Older saves use the
starting gear.
The doll sits lower and left on the cushion, with one boot extended toward
the floor and the other resting on the Blossom's lip. Soft shadows mark the
contact points against the painted backdrop.
The menu uses the existing local doll and gear exports. The painted Blossom
and menu are available when those exports are absent.

Forward+ renders verified the starting outfit and a saved mix of Blue gloves
and head/chest with Base boots. Settings, Playtest Support, the New Journey
confirmation and the menu cancel guard passed. Godot reported resource
diagnostics at shutdown. The updated idle and sword placement passed headless
checks for the loop seam, planted feet, moving thread endpoints and sword
framing. Review the motion and material read with F6 in Godot. Other biome
art remains future work.

The Blossom screen is the startup main menu for Demo 2.0. New Journey opens
`Chamber Of The First Weave - Demo 2.0.tscn` and Continue resumes its saves.
The original Chamber checkpoint cannot Continue from this screen. Starting
a New Journey still asks before replacing it. Both title entry paths were
verified in Godot with the live wooden doll. The pause menu is separate.

For title-only review, open
[`title_screen_preview.tscn`](../Src/UI/MainMenu/title_screen_preview.tscn)
and press F6 in Godot. This runs the live title scene with Settings, Playtest
Support and the New Journey confirmation. Continue uses the current
checkpoint to show its enabled state and saved portrait. Continue and
confirmed New Journey play their feedback and stay at the title without
changing the checkpoint. Edit `main_menu.tscn` for layout or art changes.

The title screen uses the shared nine-slice button theme in
`Src/UI/menu_button_theme.gd`. The two simple SVGs keep their corners and
border thickness as the buttons resize. The theme uses Almendra and includes
normal, hover, pressed, disabled and focus styles. For a native Godot Button,
assign `theme = MENU_BUTTON_THEME.create(accent, font_size)` after preloading
the script as `MENU_BUTTON_THEME`. The title exposes `button_accent` so a
future biome backdrop can supply its own color. Chamber amber is the current
default. Blue, Red and Yellow accents were rendered for comparison.
Forward+ review checked compact and wide buttons, keyboard navigation,
disabled Continue and opening Settings.

The title portrait props the current Base sword beside the shield on the
right side of the Blossom. It uses rigid copies of the equipped weapon meshes
so the blade keeps its silhouette and the doll can keep holding the thread.
The portrait uses the current Base weapon set until there is a saved weapon
selection.

For the seating and motion review, the title temporarily shows the bare
wooden doll without clothing or weapon props. Restore the presentation by
enabling `show_gear` on `TitleDoll` in `main_menu.tscn`.
The November 7 Blender body with carved wrists and hands is the source for the
modular player, inventory and title portraits. The rebuilt modular export
retains the original 48 clips and exposes the repaired hands when gloves are
removed. Checks passed for the editable body and 48 clips in Blender, the
bare and geared title in Godot, 953 inventory checks and 851 equipment
checks across eight loadouts. The title sits 11 pixels lower while keeping
its foot contacts through the stitching loop. The rebuilt Blender and GLB
files stay local.

November 14 wrist review takes priority over further title art. Blender
confirmed that the active modular body came from the November 7 scripted
hand replacement. That script cuts the generated forearm back to 0.668 m
from the centerline and builds a separate wrist seat and palm. The
November 11 original-hands and wrist-grip review files keep the generated
wrist geometry and its weights. Their wrist and forearm rest transforms
match the active rig. The November 12 torso-seam review also preserves
the original wrist components, with changed finger rest transforms and
four additional review actions. The intended wrist must be confirmed in
Blender before declaring a master or rebuilding the runtime body and fitted
glove hands.

Chase confirmed the November 11 wrist-grip look and put animation review
first. The November 12 `Wooden_Doll_Torso_Seam_Review.blend` opens at frame
23 on `Review - hinged fingers and seated wrists`. Keep that saved
idle and `Reference - Chase's frame 23 pose` available as references.
The audited wrist angles match at frame 23. The archived `idle_4` action
has different wrist angles there. Review the edited idle in Blender before
working through the remaining base actions. The first checks on `idle_2`
and `idle_3` flagged right-wrist angles above 72 degrees at frames 99
and 69 respectively. The local `Idle_Review_Audit.json` indexes the peak
wrist-angle frames for all 48 base clips. Visual review remains pending.

Chase approved the edited idle as the base-model animation reference and
flagged movement in the shield-hand thumb. The local
`Wooden_Doll_Idle_Shield_Thumb_Review.blend` preserves the frame-23 thumb
grip across all 62 frames. Blender measured about 6.3 mm of original
thumb-tip travel relative to the hand and confirmed that the edit leaves
every other evaluated bone transform identical. Chase approved the corrected
idle on November 14.

The November 14 feedback recording shows `Wooden_Doll_Torso_Seam_Review.blend`
playing `Review - hinged fingers and seated wrists`. The corrected file is
`Wooden_Doll_Idle_Shield_Thumb_Review.blend`, saved with
`Review - seated wrists and steady shield thumb` active. At 245 samples
through the loop, the original 527 thumb-weighted vertices move up to 7.3 mm
relative to the palm. The corrected vertices stay within 0.001 mm of their
frame-23 positions in hand space and follow the hand through the idle.

Demo 2.0 now plays the approved action as `idle_4` on the modular wooden doll.
The inventory portrait uses the same clip. The animation is adapted to the
installed body's existing finger pivots, and both views preserve the authored
wrist motion. The master Blender body and its geometry still need a matching
game export as the animation review progresses. In 245 sampled Demo 2.0 poses,
the shield hand moved 17.3 mm and thumb drift relative to the hand stayed below
0.001 mm. Next for Blender review is `idle_2`, with the sword wrist bending
72.5 degrees at frame 99. That variation is still pending approval.

Chase spotted the shoulder and wrist balls leaving their sockets in `idle_2`.
The shoulder and wrist bones have negligible translation in the original
action. Their fitted ball centers sit off the rotation pivots, so the ball
centers move relative to the sockets during the pose change. The local
`Idle_2_Socket_Review_Action.blend` contains only the review action for the
existing working file. It seats both shoulders and both wrists at the
first idle's frame-23 centers and retains the source rotations. Across
1,449 Blender samples the fitted centers drifted by at most 0.035 mm.
Review the pose and full loop before adopting the action in-game. Use
ball-center travel relative to the socket to check subsequent animations.

After Chase's visual review, the action library was updated with
`Review - idle_2 forward shoulder seat`. The sword-side ball sits 8 mm
farther forward in chest space. Across 1,449 samples the new seat held
within 0.035 mm. Check the revised fit in Blender before approving `idle_2`.

Chase placed the sword-side shoulder at frame 99 and approved the baked
seat. The updated local review file uses the approved first idle's frame-23
sword grip throughout `idle_2`. All 15 finger bones matched in hand space
across 725 samples. Keep this grip whenever the sword is drawn. Sheathing
can release the sword hand, and grapple motion can use the shield arm
independently. The grip awaits visual approval before gameplay integration.

Chase approved `idle_2`, and Demo 2.0 now plays it as an idle variation.
The local `Wooden_Doll_Animation_Review.blend` holds both approved idles and
46 `Review |` actions for the rest of the base library. The pass seats the
shoulder, elbow, wrist, hip, knee and ankle balls relative to their sockets.
The largest sampled drift was 0.61 mm. Drawn-sword candidates use the approved
grip, with seven ledge and water clips flagged for free-hand and weapon
visibility review. Foot contact and socket fit still need visual review.

The local `Wooden_Doll_Sheathed_Review.blend` previews hip-mounted sword,
back-mounted shield, and free-hand idle, walk, run, jump, swim, and water idle.
Four source sword transition actions are available for comparison. Gear
transfer and hand contact during those transitions still need animation.
Chase proposed an explicit sheath key and/or auto-stow after 15–20 seconds.
Gameplay behavior remains a design decision after the animation review.

Use [Threadbound Character Master](../ArtSource/Player/Blender/Threadbound_Character_Master.blend)
as the wooden player character source. It consolidates the approved idles,
46 remaining base review actions, six stowed clips with accepted fists, and
four sheath/draw references. The Drawn and Stowed view layers share one rig
and body. Stowed preserves Chase's sword and shield placements. Gameplay
exports and transition handoffs remain separate work.

Base armor fitting uses the naked wooden doll master and the individual
Base Gear source archives for cowl, tunic, pants, bracers, and boots. The
grapple hardware attaches to the left bracer. The local fitting scene
`LocalOnly/Equipment/BaseArmorReview/Threadbound_Base_Armor_Fit.blend`
uses the approved master idle and a reversible boot coverage mask. It
contains no replacement mannequin hands, heads, or shin inserts. Demo 2.0
still uses its current armor while the individual pieces are being fitted.

The Base fitting file offers two outfits on the same master doll. View layer
A unifies the individual cowl, tunic, and pants with matching cloth at the
sleeves and a quieter trouser seam. View layer B uses the older garment shell
after stripping embedded mannequin surfaces and matching the neckline and
hem coverage. Both share the boots, bracers, left grapple, and a T-pose
fitting action with seated wrists. The approved gameplay actions remain
available for motion review. Outfit choice and gameplay export are pending.

Outfit B is the active Blender review. The T-pose pass seats the fabric
facing under the cowl, adds clearance at the knees, rear thighs, back, and
seat, and removes the leftover faces bridging the trouser hems. Front, rear,
and underside renders are in the local Base Armor Review directory. Inspect
the inner hem edges and check clearance in motion before exporting.

Outfit B follow-up adds ease over the rear thighs and uses the original
fabric for separate open knee linings. The low rear T-pose render shows the
thigh patches covered and both hems separated. Check the liner edges and
knee clearance in motion before export.

The Base fitting T-pose seats the wrist balls on the measured ends of the
master forearms. The bracer mouths were realigned and the leather cleared
from the underside of the forearms. Bracers and the left grapple remain
forearm-bound. Both underside views passed the static review. Check the
cuffs through wrist motion before exporting.

Outfit B now has continuous open sleeves beneath the original frayed cuffs.
The added cloth uses the existing outfit material and has at least 11 mm of
sampled radial clearance from the master upper arms in fitting T-pose. Both
underarm renders were reviewed. Sleeve clearance in motion is pending.

Chase clarified that the sleeve and inner knee repairs should continue the
original garment surface. The separate liners were removed. The local fitting
mesh now extends the existing edges and uses Outfit B's texture atlas for the
new cloth faces. Review the joins and fabric pattern before accepting or
exporting the outfit.

The latest Outfit B pass mirrors intact sleeve tops and outer trouser cloth
into the damaged undersides. The copied polygons retain their original
corner UVs, colored trim, and frayed ends. The open cuffs are retained and
the new joins are ready for close-up and motion review.

Outfit B's inner-thigh seams were welded and relaxed in the fitting file.
The seam faces now sample neighboring cloth instead of trim, and both
close-up T-pose renders show the colored flecks removed. The frayed hems
remain, with clearance in motion still to be reviewed.

Outfit B's broken sleeve joins were replaced with continuous cloth between
the original shoulder-side and cuff-side edges. The repaired bands use UVs
projected from the surrounding sleeve fabric, with the shoulder trim and
frayed elbow cuffs retained. Close-up T-pose renders confirm the large splits
are closed. Small distal gaps and clearance in motion remain for review.

The Base grapple bundle and needle are now fitted to the left bracer with
one rope keeper and two needle keepers. Fitting-pose checks place the rope
and needle about 3 mm clear of the bracer. The front and back sleeve joins
were softened and remapped from nearby cloth. Texture transitions remain
visible in the closest views. Review deployment and the fit in motion.

The Outfit B overhead pass eases the sleeve profiles across the joins,
blends the existing weave across both sections, and corrects inward-facing
exterior polygons. The local Blender review material uses a second UV map
and blend attribute. Bake the result into the export material if accepted.
Overhead and side T-pose renders are available. Motion review is pending.

The Base fitting copy remaps the four rebuilt fingers on each hand to pale
palm wood and restores darker hinges. The inconsistent color came from
their original UVs sampling both light and dark areas of the body atlas.
Both hand close-ups were checked. The master still carries the original
UVs and should receive the correction after visual approval.

The fitting copy now uses larger, textured areas of the original palm atlas
on the pale finger segments. Both hand renders were checked for visible
grain and dark hinge separation. The revised finish is pending approval.

Outfit B's shoulder crown was raised between the cowl and stitched band.
The fitting T-pose and approved idle frame 23 were rendered for review.
The edit preserves existing cloth UVs and weights. Full motion clearance
still needs checking.

The local Outfit B fitting copy now has smoother sleeves, with connected
cloth at the repaired joins and a wider weave blend using the original
atlas. The stitched shoulder bands and frayed cuffs are visible in the
overhead, side, rear, and underside T-pose renders. A slight weave change
remains by the shoulder trim in close-ups. Full motion and export still
need checking.

Outfit B's back seam now has continuous binding from cowl to sash and two
cross-stitches in the gap. The repair uses the existing texture atlas and
weights interpolated from the shirt. The fitting T-pose and approved idle
frame 23 were rendered for review. The idle frame still shows sleeve
clipping around the shoulder. Full animation and export are pending.

The local Base bracer fitting now has a wound cord, fitted leather
retainers, and a straightened stowed needle with a cord lead through its
eye. The retained coil and the removable needle were rendered together
and with the needle hidden. Demo 2.0 hides the stowed needle mesh during a
cast and draws an active needle sprite and rope line. The Blender hardware
and its new material finishes still need export and a gameplay check.

The fitted Base glove in Demo 2.0 now routes its cord under the left wrist
through a bracer guide. The needle is stowed with its eye toward the wrist.
The launch and rope line use the guide's forearm anchor in both facings.
The stowed lead clears the shield strap in the exported rest fit. The edit
is also saved in the local Blender fitting file.

The current Blender review puts the needle on top of the Base bracer.
The cord diameter is now 7.6 mm, increased from 6.3 mm, with wider, longer
rope retainers and broader needle keepers. The stowed end is threaded
through the eye from the wrist guide. Overhead and both side T-pose views
were checked. This local fitting revision is awaiting visual approval.

In the November 18 Blender fitting pass, the Base needle shaft was widened
to about twice its previous width and given a deeper profile. The cord now
leaves the outer turn of the coil, wraps close to the wrist through the
underside guide, and loops through the needle eye with its end bound down.
That revision was reviewed in the local Blender fitting file.

Outfit B, the fitted bracers, and the fitted boots are now the Base visuals
in Demo 2.0. The gear export uses only deforming bones and their parents,
so the fitting rig's finger rests do not enter armor skin binds. The seven
meshes total about 98,000 triangles. The body coverage hides the protected
torso, forearm, and foot regions while keeping the exposed head and hands.
The Godot demo passed 65 checks for equip, unequip, mixed Base and Blue gear,
sampled animation clips, and stowed and deployed grapple visibility.

The master fitting file has new armhole and thigh weights. The sampled run
and wall hang clear the large areas of exposed wood. The shoulder band can
still pinch in close-up. Outfit B uses skinned cloth for this pass. The red
and green channels of the fitted dye texture select cloth and gold stitching.
Neutral, pale, saturated gold, and blackened states were reviewed in Blender
with the demo character's light directions and colors. Runtime Identity
binding and a visual playthrough of the full motion set are pending.

The Outfit B clipping pass adds clearance at the inner shoulder band and
adjusts the rear tunic weights for the grapple tuck. Checks use rendered
poses sampled from the installed demo. The idle, run, and crouch samples
cover the shoulder wood. The wall hang and overhead swing have greatly
reduced exposure. A thin edge can still appear in the tightest swing
close-up. The fitted shoulder adjustment stays within 2 cm. The export
retains the original atlas, UVs, and 27,421 triangles. The reimport passed
all 65 Demo 2.0 equipment checks.

The Demo 2.0 wrist review traced the old outline and bright lighting to
an identically named local smoke-test scene. The duplicate scene file
was removed. The canonical demo uses the reduced character lights,
excludes 2D room lighting from the player during gear review, and turns
off the player outline. The modular body now uses the master
forearm, wrist and hand geometry with the existing game skeleton and
48 embedded clips. The new wrist seats preserve hand rotation. Across
812 headless checks, both wrist centers held their seats in nine gameplay
clips, and Base and Blue equipment continued to bind.

The [menu concept gallery](../work/menu-concepts/index.html) is ready for
visual review. It covers Pause, Settings, Inventory, Map, Lore, Controls,
Blossom, Weave, the Follower, Hot Swap, Playtest Support, and Demo Ending.
The browser prototype uses sample data for gear, settings, knot costs, and
shop interactions. See the [screen and action inventory](../work/menu-concepts/README.md)
before applying the concepts to the game.

## November 13 menu review

Chase likes the current simple button treatment for this pass. The
[Inventory concept](../work/menu-concepts/index.html#inventory) now uses the
original character layout with gear on either side of the standing doll and
Pattern above it. The bag stays alongside it. Proposed equipment icon standard
for review is a transparent 128 × 128 px canvas with a centered 104 × 104 px
safe area. The desktop concept displays item art at 64 × 64 px. The browser
review verified slot inspection, equipping, both full outfit previews, icon
dimensions and narrow layout. The other concepts remain available for review.

The Godot title now has a lower ambient fill and a localized amber light that
flickers gently across the live doll and resting weapons. Forward+ review
verified the light animation and the Base and saved Blue outfit renders.
For a future art pass, Chase wants a quiet bonfire mood with a backdrop tied to the last save
area. The proposed next asset is a 3D Blossom in the portrait viewport so the
doll, petals, and weapons can share depth and contact shadows. The backdrop
can remain painted per biome. The 3D Blossom is still a separate art pass.

Chase approved installing the reviewed menus in Demo 2.0 for hands-on feedback.
The title and Demo 2.0 share charcoal panels and nine-slice Almendra choices
with a Chamber amber focus state. The original demo keeps its existing
presentation. Inventory keeps the live equipped doll in the center of its
character panel, with equipment slots surrounding it and the bag alongside.
Demo 2.0 displays equipment icons in centered 64 × 64 logical-pixel bounds.
Use the proposed 128 × 128 transparent source standard for future icon art.
Weave now presents its six stats as a list alongside the existing upgrade
information. Start with F5 in Godot and use New Journey or a Demo 2.0 Continue
save to playtest. Art acceptance is pending Chase’s in-game feedback.

In the modular doll inventory, select equipped Base gloves, boots or head/chest
to leave that gear slot empty, or select the Base piece in the bag to toggle it.
Empty slots keep the starting grapple, jump and dash available. The doll and
inventory preview update immediately. The next Blossom checkpoint saves those
slots for Continue and the title portrait.

## November 11 idle interruption fix

Running now interrupts a playing idle variation and clears its queued return to idle. The regression starts the flourish through the normal idle timer, presses the movement input, and checks the run clip and empty queue within three physics frames.

## November 11 wooden doll grip comparison

T48 hand pose. Chase found the slot 5 wooden doll read well under the reference lights and noted that the Chamber lighting washes out the 3D character. The lighting room now starts with a compact grip and H toggles the original. The preview brings the four fingers closer together, curls the thumb in, and preserves the existing release and ledge animations. It uses the existing bone pivots and carved geometry. Match the grip to actual handles during the gear fit pass.

The rendered check measured idle index-to-pinky span dropping from 0.1180 to 0.0929 on the right and from 0.1095 to 0.0891 on the left. The grapple cast bypasses the grip correction. The Chamber lighting is a separate review note.

Pinky follow-up. The compact pose now guides all three pinky segments along the ring finger's curl. In the matched idle frame, the two pinky tips were within four degrees of their adjacent ring fingers, and the grip still narrowed on both hands. The rendered lighting-room and grapple-release checks passed.

Sword idle follow-up. Across the idle loops the sword already followed the wrist, but the handle sat behind the curled fingers and the thumb extended past it. The compact grip now seats the hilt farther into the right palm and wraps the thumb around it. The offset lives in the preview's hand attachment. The rendered check sampled 48 poses across all four idle clips, and H restored the authored sword position.

Sword contact follow-up. The preview fits the hilt to the angled knuckle row and poses each right finger around its measured cross-section. The thumb crosses the other side. The rendered check verified contact against the measured cross-sections and a stable hand attachment in 84 samples across all four idle clips, run, jump and a slash. H restores the original pose and weapon transform. The fit is still a lighting-room comparison.

## November 11 wooden doll lighting room

T48 lighting comparison. Open `tools/fixtures/doll_lighting/wooden_doll_lighting.tscn` with F6 or use the local Play Wooden Doll Lighting shortcut. It uses the wooden body from slot 5 of the Chamber comparison. The original sword and shield are visible by default. B toggles both for a bare-hand comparison, and H switches the grip. The room uses the standard Greybox blocks and the live player animations. Use 1 for neutral, 2 for sun, 3 for a steady bulb, and 4 for a flickering wall torch. R returns to the reference mark, and the mouse wheel zooms.

Use these four presets as the starting references for the doll and future gear. The fixture lights the 3D body in its character viewport and the blockout with matching 2D lights. The steady bulb and torch change angle and strength as the doll moves. The preset choice keeps the player and camera framing in place. The rendered check verified the exact body, both weapons, keyboard switching, reset, movement, jump, distinct body renders and torch flicker. Armed close-ups show both grips for fit review. Material changes and gear fitting remain open.

## November 11 doll equipment retest

Chase wants to revisit the doll as the base for interchangeable gear and masks, pending the fit in motion. The existing modular doll and Base/Blue inventory path are the baseline for the trial. Rigid mask shells follow the head bone. Flexible gear uses the doll rig with fitted weights and coverage at shared joins. Blender Surface Deform is an optional fitting aid for close clothing. Keep the runtime gear on the shared armature.

The rendered inventory retest passed 843 checks across eight Base/Blue combinations, both masks, a mask surviving a Head / Chest swap, and grapple deployment. The rendered poses still show exposed joins near the cuffs and boot tops. The local Chamber shortcut is `LocalOnly/OG_Export_Trial/Play Threadbound Doll Equipment Test.lnk`. Open Inventory with I and select Equipment. The fit remains open for visual review.

## November 11 player appearance comparison

T48 comparison. The isolated Chamber launcher `tools/player_animation/start_og_base_trial.ps1` cycles OG Base, original 2D sprites, baked OG sprites, the current modular doll, the earlier equipped doll, and the original 3D player. F7 advances and Shift+F7 goes back. The same player controller, position and Chamber camera carry through each switch.

Chase called out the original 2D look as the source of the character's charm. The original sprite appearance uses the archived 24 body clips at their authored scale with the current logical animation clock. The baked OG study covers idle, run and jump. To recover the archived frames locally, run `tools/art/prepare_legacy_player_frames.py` with Python from the repository root. It writes to `LocalOnly/OG_Export_Trial/legacy_sprites/`.

The rendered check covered idle, run and jump with every appearance, preserved the live player through switching, and confirmed forward and reverse wraparound.

## November 11 OG Base live rig trial

T48 live fit. Open the Chamber with `tools/player_animation/start_og_base_trial.ps1` and press F7 to compare the new mesh with the current player. The trial uses the Chamber's normal player, side camera, live 78-bone skeleton and 64 loaded clips. The Downloads FBX had no UVs, texture or rig, so `tools/art/fit_og_base_trial.py` applies vertex paint and fits the sculpt to the modular doll's rest pose. From the repository root, run it with Blender's `--python` argument and pass the FBX path after `--`. It writes the editable Blender file and runtime GLB under `LocalOnly/OG_Export_Trial/`. The launcher uses the existing isolated Sprite Study project.

The rendered check passed idle, run, jump, landing, attack, mirrored facing, grapple deployment and the comparison toggle. Sword, shield and grapple parts use the existing equipment visuals. The costume is still one mesh. Hand and cuff deformation, hardware alignment, and separate armor pieces for gear swaps await art review.

## November 10 OG base T-pose references

T48 matched hand turnaround. Use the [matched front](../work/og-base-turnaround-2026-11-10/og_base_dark_joints_front_v2.png) and [corrected rear](../work/og-base-turnaround-2026-11-10/og_base_dark_joints_back_v2.png). Both show two dark breaks per long finger and one per thumb. The front has smooth palms and the rear has circular knuckle caps.

T48 hand revision. Review the [dark-joint front and back pair](../work/og-base-turnaround-2026-11-10/dark_joints.md). The fingers have dark articulation breaks and the rear hands retain circular knuckles with smooth surfaces.

T48 follow-up. Use the [fresh OG front/back modeling pair](../work/og-base-turnaround-2026-11-10/model_pair.md) for the first 3D trial. The two files show the clean Base outfit, articulated ivory hands and empty left harness. Model generation and in-game review remain open.

T48 cloth and baked movement review. In `LocalOnly/OG_Material_Review/`,
`OG_Cloth_Review.blend` uses quieter fray color, plain ivory above the boots
and a firmer ink outline in its renders. A separate `OG_Motion_Trial.blend`
uses trial weights transferred from the fitted game rig. Idle, run and jump
use the existing `idle_4`, `run_1` and `jump_1` clips. All 51 native-resolution
frames passed the outline margin check. Black silhouette growth is baked into
the atlases. The isolated Chamber preview passed movement, jump, landing,
facing and display-toggle checks. F7 switches between baked movement and
the live player. Some skirt and cuff deformation still needs fitting. The
local comparison covers movement only. Art and acceptance await review.

T48 Blender material review. The exact open Tripo mesh was snapshotted from
the unsaved scene and treated in `LocalOnly/OG_Material_Review/OG_Material_Review.blend`.
The comparison uses its packed color texture, matte painted shading, oval eye
paint and ink outlines in the front and side renders. Reopening verified matching
vertices, faces and UV coordinates. The source is an unrigged T-pose. Head shape
and torn hems remain visible for review. The comparison is open in Blender.
The Blender file and renders are local. Next, Chase reviews the material pass
before choosing any silhouette or mask changes.

T48 follow-up. The [empty mount and doll-hand study](../work/og-base-turnaround-2026-11-10/empty_mount_doll_hands.md) is the latest review target. Fit the existing coil and needle separately. Review mask shell fit after the OG head is modeled.

T48 harness follow-up. Review the [Base study with the existing rope-and-needle harness](../work/og-base-turnaround-2026-11-10/existing_harness_study.md). Coverage can vary by set around the same wrist and finger rig. Art review and mesh fitting remain open.

T48 follow-up. The [integrated gauntlet turnaround](../work/og-base-turnaround-2026-11-10/integrated_gauntlet.md) is the latest review target. Both views share one sheet, and the Base grapple sits inside the left glove's forearm housing. Fit and deployment checks remain open.

November 11 T48 revision. Review the [v2 reference pair and notes](../work/og-base-turnaround-2026-11-10/revision_v2.md) before generating a model. The head is smaller and the Base gloves cover all fingers. Glove mesh fitting and equipment behavior remain open.

**T48 — OG front/back model references: Awaiting visual review.** Chase
requested T-pose front/back inputs for a morning model-generation experiment
and asked about cleaner versus tattered base clothing. The
[clean-base reference pair, ZIP and exact prompts](../work/og-base-turnaround-2026-11-10/README.md)
retain the large round head and painted style. The recommendation is the original
clean silhouette with modest surface wear, consistent covered equipment joins
and separate cloth/leather/ivory dye roles. It is not yet an accepted replacement
or a change to Identity rules. Final front/rear framing, hands, heels and shading
were visually reviewed; PNG integrity and matching dimensions pass. No model,
rig, runtime asset or UV/texture maps are changed. Checkpoint:
`art: prepare OG clean-base front and back T poses` on
`threadbound/art-og-base-turnaround`. Next: Chase reviews the reference pair
and trials a generated model; mixed gear and animated deformation remain open.

## November 10 OG Blue-gear concepts

**T47 — OG character in Blue gear: Awaiting visual review.** Chase is
considering the original 2D character and requested costume concepts for morning
review. [Three studies and exact built-in ImageGen prompts](../work/og-blue-gear-concepts-2026-11-10/README.md)
show the established Blue outfit with its wicker hat, a hat-off option, and a
standing/running pose sheet, preserving the OG head, hands and painted outlines.
Visual inspection is complete; generated ribbon/profile drift is recorded.
These are concepts, not rig/deformation evidence or accepted replacement art.
No runtime or native rig changes are made. Checkpoint:
`art: visualize OG character in established Blue gear` on
`threadbound/art-og-blue-gear-concepts`. Next: Chase reviews the silhouette and
outfit before choosing any 2D rigging or 3D model follow-up.

## November 10 player sprite study

**T46 — rendered player sprite comparison: Awaiting visual review.** Chase
requested a separate proof toward the older illustrated character. The
[comparison, motion previews and actual Chamber captures](../work/player-sprite-lookdev-2026-11-10/README.md)
reuse the retained detailed Blender rig with experimental shading and a
deterministic black silhouette edge. No mesh proportions, current player,
equipment/combat systems or production scenes are changed. The 51 fixed-canvas
idle/run/jump samples retain consistent registration, with baked jump lift
removed. Source-file integrity and frame bounds pass; the Godot 4.7.2 Forward+
capture succeeds in a separate save project, with shutdown resource diagnostics
recorded. This is a frozen-scene look study, not playable controller integration
or accepted art. Head proportions, simpler clothing and modular rendering remain
open. Checkpoint: `art: render player sprite comparison from retained rig` on
`threadbound/art-player-sprite-lookdev`. Next action: Chase reviews the look
before any protected shape changes or runtime conversion.

November 10 T46 follow-up: Chase requested an in-game view. The isolated
`play_preview.gd` trial follows the existing player with idle/run/jump sprites
inside the actual Chamber, using normal movement bindings, HUD and camera.
Six grounding/movement/animation/landing checks pass; three live screenshots
are saved. Combat, grapple and equipment-swap presentation remain unsupported.
Production scene/controller files are untouched; visual acceptance remains open.
Checkpoint: `art: add in-game movement preview for rendered sprites`.

November 10 T46 correction: Chase rejected the angled, low-resolution proxy
as an unfair comparison and requested the current bones and animations.
`current_rig_preview.gd` now uses the production retained-costume rig (62 bones,
64 clips), current side camera and 1600 × 1800 output. F7 compares live output
with native-resolution raster snapshots of the same rig. Movement, jump,
landing, attack, facing and native-size assertions pass. This on-demand raster
comparison still uses live 3D as its source; offline export remains open.
The old 240 × 320 three-clip preview is superseded. Appearance acceptance remains
open. Checkpoint: `fix: use current rig and native resolution in sprite comparison`.

## November 5 hands-on acceptance

- [x] **Development feedback tool — Accepted.** Chase confirms the tool is
  working and requests marking it complete. Repair checkpoint: `214660a9`
  (`fix: repair feedback typing and recording stalls`). This acceptance
  supersedes earlier pending feedback-workflow notes below.
- [x] **Gameplay zoom — Accepted.** Chase confirms the added zoom function
  works and requests marking it complete. Implementation checkpoint: `585ea82b`
  (`fix: enable gameplay zoom in normal development runs`).

Validation: Chase's November 5 report; most testing has been inside the demo
level (Chamber of the First Weave). The report does not establish full demo
regression coverage or accept Blue-specific behavior, equipment appearance,
combat feel, or other outstanding reviews. No new automated checks were run
for this documentation update. Checkpoint:
`docs: record feedback tool and gameplay zoom acceptance`.

**Current task: T44 — attach modular base gear to the doll.**
Late November 7 [surface-quality review](art/equipment_surface_review_2026_11_07_2325.md):
Chase rejected the hand/cuff/shin appearance on `617581fc`, then approved the
file-scoped cleanup with “Yes approve.” Closed articulated palms/fingers, verified
wood UVs, concealed wrist seats and shared internal shin connectors are installed.
The visible contour projection is removed, and Blue's trouser hem remains with
Head / Chest. Final validation passes 258 native surface/joint checks, 843 Godot
equipment checks, 930 inventory checks (rendered/headless), and 329 outline checks.
Native and actual-engine close-ups are saved; appearance acceptance remains open.
The known standalone Forward+ shutdown warning remains. Checkpoint:
`asset: clean articulated hands and preserve equipment contours`.

November 7 [three-report equipment review](art/equipment_feedback_2026_11_07.md):
all captures/recordings and diagnostics reviewed; no runtime errors were captured.
The mixed shin rings differ by up to 64.4 mm despite sharing a cut height, and
both sets share the same blended hands. The requested modest sleeve damping
adjustment passes 287 checks before/after. Chase approved the concrete protected
scope with “Do it.” Independent object outlines, rigid shared hands/darker hinges,
compatible overlapping shin joins, and Blue/Base loose-cloth profiles are now
implemented for testing. Final validation passes 170 native joint checks, 747
equipment checks, 281 rendered outline checks and 786 paused-inventory checks
(rendered and headless). Reports remain open for Chase's appearance acceptance;
the known standalone Forward+ texture-release warning persists at shutdown.
Joint/outline checkpoint: `c61527b3` (pushed). Final cloth checkpoint:
`fix: extend restrained cloth motion across base and blue outfits`.

November 5 inventory follow-up: [live equipped character portrait](art/inventory_character_preview_2026_11_05.md)
loops idle during pause and mirrors gear/mask changes. The Base/Blue glove icons
now show the actual bracer, hand, and attached grapple together. All 290 preview
checks pass in headless and Forward+; the equipment/sleeve regression passes
287 checks. Captures and replacement icons stay local. Morning hands-on review
is pending. Checkpoint: `feature: show live equipped character in inventory`.

November 5 approved sleeve follow-up: [Blue sleeve secondary motion](art/blue_cloth_motion_proposal_2026_11_05.md)
adds four short spring chains with torso collision to the hanging fabric. The
inventory suite passes 287 checks across all eight loadouts, including moving
poses in both directions, swap reuse, and teleport/long-frame resets. Rendered
samples show about 82% less sleeve penetration into the torso proxy; cloth can
still intersect between chain points. The rebuilt Blender source, Blue GLB, and
comparison captures stay local. Hands-on appearance and motion review remain open.
Checkpoint: `feature: add secondary motion to blue sleeves`.

November 4 fitted Base and Blue: both generated outfits and stowed grapples
are fitted to the existing doll rig. Six inventory icons support eight mixed
loadouts. Shared elbow and mid-shin cuts are ready for Chase's in-game review.
[Test launch and asset handoff](art/base_blue_equipment_test.md).

November 4 Mask + Pattern direction: one mask supplies its embroidery and
gear-dependent passive. Loomed, Monarch, Hermit, and Sage scale with each
matching armor piece. Start with Loomed and Hermit using fitted Base/Blue gear.
Route-dependent effects and mask acquisition remain open.
[Ten concepts and test scope](design/pattern_system.md).

November 4 first Mask + Pattern art: [Loomed and Hermit references](../work/loomed-hermit-mask-studies/README.md)
pair two finishes on a shared mask shape with knotwork and wave embroidery.
Gloves own their grapple hardware and behavior. Separate 3D generation is an
authoring step for the same equipped item. Mask fitting and in-game review remain open.

November 4 fitted mask master: [Blender source and review handoff](art/loomed_hermit_master_shell.md)
delivers one head-bound shell, Loomed/Hermit finishes, separate black eye paint
and gold repairs, and fitted knot/wave embroidery. All 63 saved-file checks pass,
including seven head poses against the doll, Base cowl and Hermit brim. Generated
art stays in `LocalOnly/Equipment/Masks/`; visual acceptance and in-game review
remain open. Checkpoint: `asset: build fitted loomed and hermit mask master`.

November 4 Blue grapple upload: Chase reports poor results with the multiview
input and requests [one clean reference](../work/blue-hermit-monk-2026-11-04/blue_grapple_single_upload.png).
The ornate reel and hook use a dark indigo ribbon and a short metal spool pin
that seats directly in the glove socket.
Checkpoint: `art: prepare single blue grapple upload image`.

November 4 Blue grapple orthographics: the [current reference set](../work/blue-hermit-monk-2026-11-04/README.md)
uses one Blender model for the top, bottom, and opposing side views. A short
metal pin beneath the spool fits directly into the glove socket. These images
supersede the angled generation studies.
Checkpoint: `art: render blue grapple orthographic views`.

November 4 preferred Blue grapple: Chase selects the more ornate crescent and
spool from the attached concept, with dark slate-indigo ribbon matching the
outfit. The [updated generation set](../work/blue-hermit-monk-2026-11-04/README.md)
provides isolated front, reverse, and side studies. Fit the generated accessory
to the keyed bracer socket and strap.
Checkpoint: `art: restore ornate blue grapple design`.

November 4 Blue grapple generation: [three isolated views](../work/blue-hermit-monk-2026-11-04/README.md)
show the reel, ribbon, and crescent hook from the front, reverse, and side.
The reverse shows the keyed mounting lug and the side shows reel thickness.
The character turnaround supplies the matching empty bracer dock.
Checkpoint: `art: prepare blue grapple generation views`.

November 4 Blue grapple revision: the [current Blue turnaround and dock study](../work/blue-hermit-monk-2026-11-04/README.md)
use a larger ribbon spool, compact crescent, keyed socket, and a single hook
strap. The front and back show the same empty dock. Confirm fit and readability
in 3D at the gameplay camera distance.
Checkpoint: `art: refine blue grapple dock references`.

November 4 Blue Hermit concept: [front, back, and turn studies](../work/blue-hermit-monk-2026-11-04/README.md)
use the bare doll master and Chase's fantasy monk references. The wicker brim,
fitted brown leather vest, bell sleeves, and full tapered trousers distinguish
Blue from Base. The notes mark recolorable cloth, Pattern embroidery zones,
and the two ribbon attachment points. Visual review and 3D fitting follow.
Checkpoint: `art: draw blue hermit monk concept`.

November 3 grapple generation follow-up: a [standalone assembled grapple image](../work/base-gear-grapple-reference-2026-11-03/base_grapple_generation.png)
shows the leather-bound coil and sewing needle connected by one short rope lead,
isolated on white without the arm/bracer or labels. The exact built-in ImageGen
prompt and integrity metadata are saved alongside it. This is a 2D reference;
3D generation, separable-part cleanup and rigging remain to be done.
Checkpoint: `art: add standalone base grapple generation image`.

November 3 base-reference follow-up: Chase accepts the Identity palette preview
and requests a glove-mounted attachment point with each set's grapple authored
separately. The [base mount/grapple package](../work/base-gear-grapple-reference-2026-11-03/README.md)
contains new full-body front/back views, separate rope-coil and needle concepts,
an empty/assembled bracer review, the accepted palette preview and exact prompts.
The left inner-forearm mount leaves the shield-facing side clear. Each glove set
owns its own grapple assembly and behavior; a common mounting convention does
not make all grapples identical. The base references await Chase's visual review.
After the base is liked, make one other established set and its grapple, then
porcelain mask and embroidery Pattern studies for full/mixed-loadout comparisons.
Identity recoloring requires authored material regions; pale, blended and
blackened states also need testing. These are generation references and recorded
decisions, with no Tripo submission, new 3D model or runtime replacement.
Checkpoint: `art: prepare base grapple attachment references` on this branch.

November 3 clarification: Chase wants newly generated artwork from the original
2D doll/outfit concept, not T-pose renders of the current game models. The
[generated concept package](../work/generated-doll-concept-2026-11-03/README.md)
supersedes the native-render package for new character generation. It includes
generated clothed front/back views, the unchanged original bare front and a new
bare back, exact ImageGen prompts and a ZIP. Longer continuous ragged trouser
legs cover the knees and approach the mid-shin boots, greatly reducing exposed
calf without floating calf panels. Joint/hand direction corrections are included.
PNG dimensions/hashes, ZIP equality and visual front/back checks pass. No runtime
model replacement or Tripo submission is included; visual acceptance remains open.
Checkpoint: `art: generate corrected doll outfit references` on this branch.

November 3 generation-reference preparation: Chase requests the same actual doll
in a T-pose, front and back, both bare and wearing the current base outfit.
Four matched 2048x2048 orthographic renders and a ZIP are delivered locally,
with one camera scale/center, unchanged body geometry, 62 rest-joint coordinates,
an editable reference scene and an identity-preserving outfit prompt.
[Package, exact files and usage](art/doll_generation_references_2026_11_03.md).
Body/garment/source hashes, saved-scene integrity and ZIP byte equality are
checked; all four images are visually reviewed. These are generation references;
the equipment/clipping migration remains a separate approval and fit task.
Checkpoint: `art: render consistent doll T-pose references` on the equipment
branch. The character reference artwork stays local under the existing policy.

November 3 boot-fit correction: Chase requests mid-shin boots after rejecting
their oversized, nearly knee-high appearance. The cuff drops from 0.625 m to
0.415 m, halfway between ankle and knee; shaft compression preserves foot/heel
height, the foot is narrower/shorter, and coverage exposes the upper shin.
The rebuilt native source/export passes 590 saved-export checks (including both
boots' midpoint/floor measurements) and 1,220 rendered equipment checks. Updated
idle/run/attack captures are ready; visual acceptance remains open. Checkpoint:
`fix: fit base boots to mid-shin` on the existing equipment branch. Artwork remains
local-only under the existing public-repository treatment.

Chase approves a reusable setup with gloves, boots, one combined head/chest
outfit (cowl + tunic/sash + pants), and a separate sword/shield weapon item.
The new local gear is fitted to the existing 62-bone/48-clip doll. One live
skeleton drives every piece; complete outfits swap atomically. The shield-arm
bracer carries a braided grapple coil and needle, and the existing active rope
launches from that needle. Reversible body coverage prevents bare shell/toes
showing through equipped clothing. Existing abilities and selection rules stay
with EquipManager; authored visual variants can register against its signals.
[Delivery, reusable definitions, rebuilding and limits](art/modular_player_equipment.md).
Validation: 586 saved-export checks, 1,220 Forward+ attachment/swap/anchor checks,
eight texture-policy checks, six actual Chamber gameplay checks in headless and
rendered runs, 875 previous-doll checks and 17 original-player run checks pass.
The broad legacy grapple suite's 20 assertion failures reproduce unchanged with
the original player. GPU-compressed imports resolve the initial Chamber image
allocation failure. Clothing/gear appearance and moving acceptance remain open;
this is delivered for review, not marked complete. Checkpoint:
`feature: attach modular base gear to player` on
`threadbound/feature-modular-player-equipment`. Artwork stays local; the public
code/docs push does not remotely back up the fitted models or source archives.
The earlier controller cleanup remains a separate approval/proposal.

**Previous task: T42 — pale doll modeling reference and isolated body study.**
November 2 clarity follow-up: Chase requests a sharper engine display. The
character viewport increases from 800x600 to 1600x1200, with half sprite scale
to retain gameplay size. FXAA is removed while 4x MSAA remains; outline width
and water offset retain their world-space sizes. The 4K source texture was
compared without GPU compression; compression is retained because the visible
improvement is primarily the render resolution. The 875-pose/attachment checks
pass, and the old/new sword projection matches within 0.01 world units.
Checkpoint: `fix: sharpen live character rendering`. Four times the render
pixels increases GPU cost; no frame-time budget is claimed. Visual acceptance
remains open. Local comparison captures are in the GameReadyDoll folder.

November 2 clothing preparation: Chase requests no hood, a short cowl/scarf
with no tails, bare elbows/fingers, and closed boots. He rejects pants restarting
below exposed knees and asks for more ragged cloth. Revised fit art and five
separate generation inputs are delivered: cowl, tunic/sash, torn knee-length
breeches, one forearm wrap and one boot. Mirror wrap/boot during fitting.
[Inputs, ZIP and workflow](../work/pale-doll-clothing-prep-2026-11-02/README.md).
PNG visual/integrity, manifest, ZIP byte equality, links and staged whitespace
are checked. No external clothing 3D generation is submitted and no equipment
architecture is changed. Checkpoint:
`art: prepare ragged starter clothing generation inputs` on the current branch.
The local character artwork remains outside this reference-only checkpoint.

November 2 gameplay integration: Chase requests bones/weights, existing sword
and shield, and animation attachment before future gear work. A fitted local
game candidate is delivered and selected automatically when its export exists.
It retains 62 game bone names/bases and 48 main clips, with fitted finger curls,
authored attack joint offsets and lacquer material response. Validation: 73
saved-export checks, 875 Forward+ checks over 320 poses, actual Chamber movement/
attack/jump/floor checks, and 17 unchanged-original run checks pass.
[Delivery, launch instructions and limits](art/doll_game_integration_2026_11_02.md).
Checkpoint: `art: integrate local doll with game rig and equipment`.
Character artwork remains local/untracked; the code/docs checkpoint does not
back it up remotely. Moving visual acceptance and clothing/gear fit remain open;
T42 is not complete and no gear generation pass has started.

November 2: Chase asks for a Rigify test on the 25k doll, with rigid carved
parts and clothing to be fitted later. An isolated Blender prototype and pose
test action exist locally for review; the live player is unchanged. Sampled
upper-arm, forearm, thigh and shin lengths remain unchanged in the test poses,
but hand, shoulder and hip clearance, grips, retargeting and clothing fit are
not yet accepted. The character and rig remain uncommitted/local-only because
the remote is public. Documentation checkpoint:
`docs: record doll rigify prototype`. It does not back up the model.
November 2: Chase prefers a textured Tripo 25k candidate over the 10k
candidate and requests darker finger joints. A localized color pass is ready
for review on a separate copy; its geometry remains unchanged and it is still
unrigged. Source and exported model are local-only: the GitHub repository is
public and the Tripo-derived character was not published there. Visual review,
rigging, grip and equipment fit remain open. The documentation checkpoint is
`docs: record local doll finger-joint study`; it does not back up the model.
Chase supplied the blank-head T-pose and requested a 3D base for future
equipment. A separate v3 model, baked-color GLB and review views are delivered
for appearance review: [v3 package](../work/pale-doll-base-v3/README.md).
The build passes 21 checks and the saved GLB passes 41 independent checks;
it retains 62 joint names/rest transforms and 48 animation names/durations.
This is still a blockout: hands are rigid units, so independent finger posing,
weapon grips, clothing fit, joint clearance and visual acceptance remain open.
The live player and equipment systems are unchanged. Checkpoint:
`art: build blank-head pale doll base` on this branch; not yet accepted.
Chase selects the worn pale lacquered articulated doll, likes both hooded and
exposed-head base gear, and authorizes a modeling sheet and separate 3D body
test using the existing skeleton. [Direction and delivery](design/pale_doll_character_study_2026_11_01.md).
The package includes chosen concepts, the new reference, an editable body and
GLB, actual rest/pose/motion renders, 21 build checks and independent saved-export
validation. Existing 62 bones and 48 source actions are retained. This is a
body blockout; proportion/joint-clearance review and clothing fit remain open.
No production model, equipment code, game scene or canon text is replaced.
Checkpoint: `art: add pale doll modeling reference and rig study` on
`threadbound/art-pale-doll-model-study`. T41/T40 acceptance remains open.
Chase corrects the first body shape to a boy doll/slightly masculine silhouette.
V2 broadens/flattens the chest, straightens the waist and narrows hips/thighs,
preserving the worn finish, 62-bone rig and 48 source clips. Corrected reference,
native source/export and review renders are saved; v1 is retained. All 39 checks
pass again. Checkpoint: `art: correct doll study to subtly masculine proportions`
on the same branch; appearance acceptance remains open.
Chase likes the corrected boy-doll direction. A clean single front T-pose on
white is delivered for modeling; see the study package. Checkpoint:
`art: add clean boy doll front T-pose reference` on the same branch. PNG visual/
integrity and documentation checks pass; 3D body fit and clothing remain open.
Chase requests that same T-pose with the eye holes removed for 3D generation.
The blank-head v3 PNG is delivered and visually verified, retaining the seam
and worn finish. Checkpoint: `art: remove eye holes from doll T-pose reference`
on the same branch. The earlier v2 3D source is unchanged and still has eyes.

**Previous task: T41 — modular building stamps for Krita.**
Chase requests reusable plaster, beams, windows, doors and supporting details,
with variations to compose buildings of different shapes/sizes. Deliver a separate
transparent art kit, catalog and editable assembly example from the current art
direction, on `threadbound/art-modular-building-stamps`. Reuse matching library
parts and add missing granular pieces. Checkpoint the verified art delivery.
No game replacement or new collision/interaction system is part of this task.
T40 retest is deferred until Chase is ready; his accepted run stays accepted.
Delivery is prepared: 14 new painted components and 22 byte-identical library
parts, 36 full-color brush presets in an importable bundle, two catalogs and a
34-layer editable OpenRaster example. [Kit and workflow](../ArtSource/BlueBiome/Placeables/BuildingStampsV1/README.md).
All source/brush checksums, RGBA pixels, bundle links and ORA recomposition pass;
catalogs/example were visually reviewed. The isolated headless Krita export
failed with `0xC0000005`, so native import/opening and Chase's visual acceptance
remain pending. No normal resource profile or game assets were modified.

**Previous task: T40 — October 31 playtest corrections.**
Chase accepts the run. Fix solid-floor double-Down trapping, still-water motion,
rear-wall camera attachment/draw order, tower interior focus/water masking and
clipped facade art. Move spin farther and raise/enlarge its waist-level VFX;
enlarge special effects. Identity-colored leading edges are future direction.
[Findings and verified units](art/playtest_followup_2026_10_31.md). Reuse
`threadbound/art-gameplay-review-followup`; checkpoint each verified unit.
Collision fix: 31 engine checks pass; specific one-way bodies are excluded while
solid terrain stays enabled, and recent-clear-position recovery handles overlap.
Water/roof/tower corrections are delivered: slow world-relative rear rocks behind
buildings, static undisturbed water, persistent occupied-room dry masking, closer
tower focus and repaired roof crop with original contact scale. GPU/room checks
pass (22 water, 8 tower-focus, 31 tower/exterior, 20 house-handoff, 78 depth/bridge),
with 148 unchanged world polygons. Collision checkpoints `4ea92971` / `f6a8b30e`;
presentation checkpoint `129660c1`.
Spin/special tuning is delivered: 33.3% farther actual land travel, waist sweep
raised 28 units and special VFX enlarged 25%; damage radii/AP/timing retained.
32 GPU family checks and the underwater-special regression pass. Implementation
is ready for moving review; T40 acceptance remains open. No new topic is active.

**Previous task: T39 — overnight follow-up to Chase's 22:34 video.**
Posture and filled VFX are positively reviewed; house focus and clouds are good.
Fix the run's unreadable sword arm, extend filled effects to vertical air and
special attacks, replace rejected simple rails with modular approved stamp art,
and improve water/surface separation and rear-rock motion. Review the proposed
opaque reflective surface opening underwater without mandatory dive pauses.
[Video observations, scope and delivery](art/overnight_video_review_2026_10_30.md).
Work stays on `threadbound/art-gameplay-review-followup`; each verified unit is
committed and pushed. Run sword-arm presentation is delivered: 17 passing GPU
checks; projected hilt travel increases from 14.99 to 34.74 world units while
source gait/arm curves and accepted idle stay intact. Checkpoint
`art: give the upright run readable sword-arm motion` (`e96de00a`). Vertical air
and special effects now share the filled palette/ribbons. 25 GPU family checks,
six existing ground-combo/contact checks and the underwater-special regression
pass. Checkpoint `vfx: unify vertical and special attack presentation` (`5786aac6`).
Modular stamp bridges are delivered: independent deck/painted rail/float/brace
parts in the original two assemblies, with 32 modular checks, 78 room checks and
148 unchanged world polygons. [Asset guide](art/modular_stamped_bridges_2026_10_30.md).
Checkpoint `art: build modular bridges from approved painted stamps` (`8ec09d82`).
Water presentation and high-sky coverage are delivered for review: opaque painted
reflections open as the rendered head submerges, all world actors/solids receive
the water pass, and the far rock wall is screen-anchored. Twenty new GPU checks
pass, along with legacy water (10), tower/exterior (31), house handoff (20),
water-entry/grapple (122) and room/bridge (78) regressions. All 148 world polygons
still match the baseline. No forced dive or movement/attack mechanics change.
Checkpoint `3596f404` — `art: reveal the underwater scene through a painted lake surface`.
The fresh above/below-water GPU smoke capture also passes at the normal 2x art
render scale; the longer comparisons use 1x to limit capture memory.
Implementation is delivered; Chase's moving acceptance of the run arm, extended
VFX, modular bridge appearance and water experiment remains open. Use the updated
[next test card](next_test_session.md). No new implementation topic is active.

October 31 discussion: Chase is away; T39 has not been playtested yet. He wants
to explore a contextual descending jump-to-dive animation and more comic/anime
flair through readable action, VFX and selective color. The
[discussion note](design/contextual_dive_and_action_style_2026_10_31.md) records
the preference, current bank-dive constraints and proposed experiments.
No automatic-dive implementation, art replacement or gameplay change is made.

**Previous test: T38 — October 30 hands-on art follow-up delivered.**
Chase accepted the upright idle and likes the pontoon direction, underwater
backdrop and improved demo lighting. The pass carries the posture into the run,
integrates preferred VFX in gameplay, and corrects Blue depth/water cuts, house
focus, cloud density/motion and duplicate bridge art. Clouds are wind-only with
no camera response. Patterns versus porcelain masks versus both are compared
in an isolated gameplay-scale study before expanding equipment assets.
[Feedback, delivery and scope](art/gameplay_review_followup_2026_10_30.md).
Run correction: 15 passing Forward+ checks and pose comparison; moving review
pending. Checkpoint `art: carry upright posture into the existing run` on
`threadbound/art-gameplay-review-followup`. T37 needs the requested corrections;
T35 idle is accepted, while zoom/overall scale remain under review.
Preferred filled slashes are now live on the shared player, with confirmed-hit
bursts and six passing matched-combo/physics integration checks. Checkpoint
`vfx: integrate the preferred filled sword sweep` (`d2c64476`).
Blue follow-up is implemented: slower/deeper hazy rear rock, solid cavern faces
above the water veil, softened cave-pocket boundaries, normalized house focus,
48 varied wind-only clouds, taller two-pass bridge rails and trimmed stone
overlaps. 78 engine checks, 20 house-handoff checks and 148 unchanged world
polygons; GPU review captured. Checkpoint
`art: refine Blue depth clouds house focus and bridge scale` (`01acf68d`). Appearance and
in-motion acceptance remain open. Separate playable mask/Pattern/Identity lab:
`tools/art/appearance_lab.tscn` (F6), ten passing engine checks and twenty static
captures plus real running/attack captures. Compare three motifs, three face
markings, nine palettes, two mixing approaches and rough gear silhouettes.
[Lab instructions and figures](../work/appearance-lab-2026-10-30/README.md).
Checkpoint `art: add playable Pattern mask and Identity comparison lab`.
This does not select mask lore, production color math or an equipment rewrite.
Bright demo head highlights have a softer porcelain study candidate; production
light tuning remains open. Current branch: `threadbound/art-gameplay-review-followup`.
Implementation delivered; Chase's review is next, using the updated test card.

**Previous test: T37 — Blue depth/bridges, with T35 saved zoom/upright idle.**
The current branch `threadbound/art-blue-depth-and-bridge-supports` contains all
three checkpoints: 0.83 gameplay zoom/upright idle (`bed83ed3`), delayed-variation
fix (`017de695`), and the new Blue art pass. Far underwater rock now scrolls at
65% horizontally/85% vertically behind world-locked timber, with fixed waterline
clipping. Four waterline landings use pontoon assets; five higher landings use
braces ending in real rock/tower geometry. Existing walking surfaces/collision
are preserved. [Delivery and comparisons](art/blue_depth_and_bridges_2026_10_30.md).
70 engine checks pass; GPU figures and scoped-import idempotence are verified.
Checkpoint: `art: separate underwater depth and anchor bridge supports` on the
current branch. **Implemented; Chase's appearance/feel review pending.** The
[tonight test card](next_test_session.md) is the current review route. VFX
prototype appearance remains preferred; live VFX integration is still separate.
T33/T20 acceptance remains open.

**T35 follow-up — zoom 0.83 and upright idle implemented October 30.**
Chase authorized saving the recommended zoom and trying a more upright pose.
The demo and Blue Camera2D settings are now 0.83; the painted comparison inherits
Blue. The shared live visual uses isolated upright idle copies with narrower,
straighter legs and reduced constant lean, preserving source rigs and non-idle
actions. Grapple leg sampling uses the same copies. Current sampled idle is
about 14.3% of screen height at the authorized zoom; the straighter pose is taller
than the previous idle. [Comparison and validation](../work/framing-idle-2026-10-30/README.md).
19 GPU checks pass, including rendered boot contact, source isolation, unchanged
non-idle clips, grapple sampling/return, delayed idle variation and both saved
camera zooms. A conditional-array typing issue found in a longer capture was
corrected in `fix: preserve typed upright idle variations`. Existing
demo jump/lighting regression and staged review are recorded with the checkpoint.
**Implemented; Chase's pose/framing acceptance pending.** Checkpoint:
`art: set gameplay zoom and straighten idle posture` on
`threadbound/art-framing-and-idle`. T33/T20 acceptance remains open. Next requested
work is Blue's independent slow underwater rock, world-aligned timber, and
reusable pontoon/braced bridge assets; VFX preference remains recorded below.

**T35/T36 reference diagnosis and first VFX prototype — October 30.**
Chase explicitly moved these ahead of the remaining follow-ups. The
[scale diagnosis and original VFX review](design/character_scale_and_vfx_study_2026_10_30.md)
measure the actual player/cameras: demo idle 15.97% screen height, Blue 14.37%,
versus four sampled Belmont gameplay poses around 12–14%. A runtime-only zoom
0.83 preview gives 13.26% with today's idle. Posture is a separate cause of visual
mass; an upright rig reference is about 12.2% taller. Blue's fisher house is about
4.84 idle body-heights tall. The preserved 3D trial's close spawn camera gives a
27.78% screen-height body sample; full 3D remains parked.

**T35 diagnosis delivered; camera/pose selection pending. T36 first isolated
prototype delivered; positive appearance feedback received, live integration pending.**
Chase says the new VFX look great and much better than the current effects; carry
the filled-sweep appearance forward as his preferred direction. The follow-up
also clarifies that Belmont's 540-pixel figure describes resized analysis images,
not a confirmed game viewport. Documentation checkpoint:
`docs: record sweep preference and clarify reference resolution` on the same branch;
validated against captured-media metadata and Threadbound's viewport settings.
The original blade-led filled sweep, sparse thread accents and illustrative
contact burst run alongside the unchanged three-strike combo. The
[GIF](../work/scale-vfx-study-2026-10-30/combo-comparison.gif), camera/posture figures,
gameplay-scale view, both facings and existing-hitbox overlay are review evidence.
Matched 104-frame GPU captures preserve animation times, blade points, damage
polygons and activation; helper/data and visual review are recorded in the study.
The existing 205-unit/130-degree damage sector still exceeds the communicated
blade/VFX area. No live combat/camera/animation, assets or scenes were changed.
Checkpoint: `vfx: add character scale audit and isolated sweep study` on
`threadbound/vfx-scale-and-impact-study`. Broader combo flow, manual animation,
enemy presentation and biome cohesion remain follow-ups; no new gameplay system
or world resize is selected. T33/T20 acceptance is unchanged.

**T33 — demo character lighting and double-jump animation retest remains open.**
Chase replayed the demo and likes its overall feel and existing 2D enemies.
Keep those as the reference. Fixes now let the demo's environment lights reach
the current character and replay `jump_1` at 1.2× speed on a successful air jump.
[Scope, verification and remaining acceptance](verification/demo_jump_lighting_2026_10_30.md).
Checkpoint: `fix: restore demo character lighting and double jump animation`
on `threadbound/fix-demo-lighting-double-jump` (see Git history).
**Delivered; Chase's lighting/timing retest pending.** The [test card](next_test_session.md)
now starts with these two checks. Next environment work uses free model/texture
sources through the established 2D stamp workflow; specific asset choices and
layout changes still need scoped review.

**T34 — Belmont's Curse / Dead Cells reference study delivered October 30.**
Chase requested this research before further development. The
[study](design/belmonts_curse_reference_study_2026_10_30.md) records frame-sampled
review across 38 minutes of a full-game walkthrough, the official gameplay
trailer, detailed action/transition sequences, six manual camera measurements,
one measured parallax pair, five analytical figures and pinned public-code
references. It distinguishes observations, estimates and proposed Threadbound
tests; it does not claim continuous viewing, full-game coverage or original
combat-source access. Research validation: source/code review, visual inspection,
measurement arithmetic, relative links and staged whitespace review. No gameplay,
equipment, asset or scene changes; T33/T20 acceptance remains open. Recommended
follow-up was a scoped short combat-flow comparison; Chase has now prioritized
the measured scale diagnosis and VFX review above that work under T35/T36.
Checkpoint: `docs: study Belmonts Curse combat visuals and framing` on
`threadbound/docs-belmont-combat-visual-study`.

**October 30 gameplay/art review — direction recorded; follow-up proposals pending.**
Chase likes the demo's snappy combat and outlined 2D enemies, wants to preserve
the detailed 3D player in the 2D game, and favors movement freedom with precision
platforming as optional flavor. Blue needs a coherent Threadbound identity beyond
its village setting. The [review and bounded next-step ideas](design/gameplay_and_art_review_2026_10_30.md)
separate this feedback from proposed combat, equipment and art work. Full 3D
remains parked. T33/T20 acceptance is unchanged. Chase's subsequent scale/VFX
request is tracked under T35/T36 above; this earlier review did not authorize
other production changes.
Checkpoint: `docs: record gameplay and visual direction review` on
`threadbound/docs-gameplay-art-review`. Validation: local reference/relative-link
review and staged diff/whitespace checks; no runtime or art acceptance claimed.

**T32 — background delivered; demo replay feedback received October 30.**
Chase wants to refocus on what feels good about Threadbound after parking the
3D trial. His named Krita layer is now integrated in the lakeside artwork;
appearance acceptance remains pending. Chase's replay found the demo feel and
enemy look strong; the two concrete player findings are addressed under T33.
[Delivery, validation and replay plan](verification/underwater_background_2026_10_29.md).
Checkpoint: `art: add painted underwater rock background` on
`threadbound/art-underwater-rock-background` (see Git history).
The [current test card](next_test_session.md) retains the background review.

**T20 — October 26 playtest corrections remain open.**
Implementation is inherited from `threadbound/fix-lakeside-playtest-feedback`;
**awaiting Chase's appearance/feel review**. The new replay does not accept or
close those corrections.
[Feedback, screenshots, approval and validation](verification/lakeside_playtest_2026_10_26.md).
Use the [one current retest card](next_test_session.md), about 8–10 minutes.

**October 29 direction decision: keep Threadbound in 2D; park the current 3D conversion effort.**
Chase reviewed the trial and does not consider its look/play quality or development
rate a good fit. Preserve the independent study as reference; no production 2D
rollback is needed. Retain the useful asset-library approach: verified materials,
models, rigs, animation donors and audio can support the established 2D game.
[Decision, lessons and bounded reuse workflow](design/2d_asset_reuse_direction_2026_10_29.md).
That decision checkpoint was documentation only. The later requested T32
background/replay led to current T33 corrections; T20 acceptance remains open.

**October 29 3D Loom Crossing trial (T31): reviewed; current 3D effort parked after Chase's feedback.**
Chase gave full approval for the separate overnight experiment. It now opens a
compact village-to-guardian route with five running jumps, an optional three-spool
bridge puzzle, swimming, zip/swing grapples and three immediately available weapon
roles. Existing Mixamo clips supply casting, pole combos, strafes and reactions;
the original run cleanup is preserved. Combat retains committed recovery, armor,
stance breaks and aggressive follow-ups, with heavier sound/contact feedback.
The guardian pressures ranged play with a fixed, avoidable ground telegraph.
Source validation: 250 passing checks (210 existing plus 40 trial), five installer
safety cases; 46 self-contained GLBs, 54 resource links and 16 unchanged original
inputs. All five decks are reached using real running/jump inputs in sequence.
[Trial controls, evidence and retest card](art/loom_crossing_trial_2026_10_29.md).
Earlier combat checkpoint: `0d3ed1a6`. Expanded checkpoint:
`feature: build three-weapon Loom Crossing 3d trial` (see Git history).
The production 2D project is unchanged. The 250 checks establish implemented
behavior; Chase's review did not accept the appearance/feel. Preserve the study
as reference and stop expanding it unless Chase explicitly reopens that work.
Current production priority remains T20.

**October 28 library run / shield-hand grapple correction (T30): implemented; Chase's retest pending.**
Chase rejected the replacement gait. Restored the existing `run_1` used by Shift,
made it the single default run and narrowed only its sideways leg spread. The
original arm/torso curves and timing are preserved. Grapple launches from the
left shield hand. Both copies pass 187 checks, including visible rope/needle
origin tests. [Scope and comparison](art/library_run_and_shield_grapple_2026_10_28.md).
Checkpoint: `fix: restore library run and shield-hand grapple` on
`threadbound/feature-polished-3d-demo`. Original 2D sources are unchanged.

**October 28 3D demo feel corrections (T29): review in progress; rejected run replaced by T30.**
Chase requested an athletic default run, separate 3D animation sources, firmer
combat, correct weapon grips, smoother enemies and a demo-shaped level.
[Changes, validation and retest route](art/chamber_3d_feel_pass_2026_10_28.md).
Both source and installed copies pass 178 gameplay checks. The original 2D runtime and art
sources remain unchanged. Water appearance remains deferred. Commit checkpoint:
`c088dbd78c6a402418f8bcc818af7abbad27ed5a` —
`feature: refine 3d run combat and chamber demo` on
`threadbound/feature-polished-3d-demo`. Standalone checks, GPU review captures and asset/source-hash audit pass;
appearance/feel acceptance remains pending.

**October 28 polished 3D level demo (T28): superseded by T29 after appearance/feel feedback.**
Chase reviewed T27 and requested a more polished level using his downloads.
[Scope, assets, mechanics, licensing and playtest card](art/polished_3d_level_demo_2026_10_28.md).
Four field opponents, downloaded golem boss, four houses/workshop, market/ruins,
collision hookshot, authored directional air/pogo/water actions, AP/Momentum/Flow,
meditation, navigation and blade-driven effects are implemented in the separate
project. 61 new integration, 59 combat/traversal and 20 movement checks pass.
The original 2D game is preserved. The FreeStylized website origin is confirmed;
custom-licensed derivatives stay local. Chase's appearance/feel acceptance is
pending. Branch: `threadbound/feature-polished-3d-demo`. Implementation checkpoint:
`feature: build downloaded-asset 3d level and restore base mechanics`.

**October 28 3D combat/traversal playtest (T27): superseded by T28 after Chase requested more polish.**
Chase authorized two enemies, a boss, grapple, specials, platforming, sound and
broad polish of the separate study. [Delivery and controls](art/third_person_combat_playtest_2026_10_28.md):
Reedhook, Eave Runner and a Bellstriker champion; six-ring elevated route;
combo/air strike, guard/parry, dash, neutral/spin specials, AP recharge,
enemy hookshot strike, checkpoints, audio, pause/help and full reset. Current
Threadborne identity and existing woven enemy art retained. 57 combat/traversal
and 20 movement/camera checks pass; ten self-contained GLBs pass asset audit.
GPU views inspected; a fresh standalone import also passes 57 checks and the
installed action/arena/route captures are clean. Chase's feel/listening review
remains pending. New FreeStylized downloads are inventoried but held
outside the strict CC0 collection under their custom terms. No production game
systems changed. Checkpoint:
`feature: expand 3d study with combat and threaded traversal`.
T20 remains the production priority; this is the authorized separate experiment.

**October 28 playable third-person study (T26): Delivered; appearance/feel review pending.**
Chase authorized the separate 3D experiment, keeping the current character and
avoiding chibi proportions; new sword/shield options are allowed. The
[study delivery](art/third_person_3d_study_2026_10_28.md) records the independent
project, selected CC0 assets, controls, provenance and verification. Twenty focused
checks pass in both the source and freshly installed standalone copy; seven GLBs
pass dependency/texture/source-hash audit, and GPU captures were inspected. Production
game files are not changed. Checkpoint:
`feature: add isolated third-person Threadbound study`.
T20 remains the production priority; this authorized experiment has its own scope.

**October 28 curated assets / separate 3D study (T25): Recommendations delivered; selection pending.**
Chase requested filtering the free-assets directory by usefulness and licensing,
and expressed interest in a separate stylized/low-poly 3D experiment. The
[ranked shortlist](assets/curated_asset_shortlist_2026_10_28.md) identifies five
first choices, eight optional additions/alternatives and three music candidates
with primary-page CC0 evidence; it also records reuse priorities and source
triage. New archive inspection, audio listening and engine import are unperformed.
The [small separate-project proposal](design/separate_3d_study_proposal_2026_10_28.md)
records art/camera/movement goals, later traversal questions and proposed files.
No assets downloaded/replaced and no experiment or conversion implemented.
Validation: primary listing/license review and documentation diff/link checks.
Checkpoint: `docs: curate asset shortlist and scope separate 3d study`.
T20 remains the production priority; asset picks and experiment scope await Chase.
Follow-up: Chase selected **full 3D movement with a third-person camera** for the
separate experiment. Direction recorded; no production conversion or prototype
implementation performed. Decision checkpoint:
`docs: record third-person direction for separate 3d study`.

**October 28 armored golem assessment (T24): Review delivered; selection pending.**
Chase explicitly requested review of a newly downloaded Fab golem and pasted
its license. [License, source inventory, stills and attack preview](assets/armored_golem_review_2026_10_28.md).
Measured 45,704 triangles with equipment, 90 bones, three material families and
25 animation FBXs. Three ZIP CRC passes; all mesh/animation FBXs inspected;
idle1/attack1 converted for local rendering after rest-pose mismatch was found.
Fab Standard permits intended commercial use without required attribution but
is not CC0. This is a separate licensed candidate; CC0 collection policy remains
unchanged, and using it as an exception is undecided. Raw source stays local in
Downloads; only renders/metadata/scripts are checkpointed. No boss/scene/lore
changes or runtime validation. Checkpoint:
`docs: assess armored golem license and boss-source suitability`.

**October 28 sound audition (T23): Awaiting Chase's listening review.**
Chase requested environmental SFX candidates and current-source comparisons.
[Local audition browser and use guide](assets/nox_sound_audition_2026_10_28.md):
60 starter candidates, all 1,644 NOX sounds and 27 current SFX sources; search,
surface/category filters, filename/duration sorting, playback, current-source
comparisons, favorites, notes and pick export. Original-level previews stream
from the external archive; no sounds installed or replaced. Focused catalog,
PCM and HTTP checks pass; browser interaction checked. Listening acceptance is
pending; choose sounds before a separate implementation task. Checkpoint:
`chore: add NOX sound audition browser and environment shortlist`.
T20 remains the implementation priority; this is a standalone review aid.

**October 28 CC0 reuse comparison (T22): Awaiting hands-on appearance/motion review.**
Chase authorized a side-by-side house/villager study and simple table-work motion
using the downloaded rig, clothes and animation stock. Delivered as isolated
[stills, motion loops and editable Blender source](art/cc0_house_villager_comparison_2026_10_28.md).
Existing painted workshop/villager on the left; CC0 modular house and clothed,
animated worker on the right. 97 saved-scene pose checks verify wrist targets,
planted feet, loop closure and packed images; both GIFs contain 48 frames / 4 s.
Checkpoint: `art: compare CC0 house and animated clothed villager`.
No game assets replaced; runtime import/performance remain untested. Chase's
keep/change decision is pending. Full 3D conversion remains undecided; after
this review delivery, T20 is still the implementation priority. NOX's 1,644 CC0
SFX files remain available; only the two custom-license music packs were removed.

**October 28 asset-library audit (T21):** Chase requested an inventory and reuse
recommendations for the new free asset downloads. See the
[original 13-pack audit](assets/free_asset_inventory_2026_10_28.md) and the
[current CC0-only library/search plan](assets/cc0_library_and_search_plan.md).
Chase then requested CC0-only retention: Bestiary and both custom-license music
packs removed; ten packs with included CC0 notices retained. Low-poly is a
preferred look, but a full 3D conversion is undecided. Hybrid reuse and one later
workshop comparison are recommendations, not an implementation authorization.
Remaining original archives are staged outside the project in
`C:\Users\chase\Documents\Threadbound Asset Library`; raw assets remain local,
not part of the Git backup. No imports, art replacements, combat/equipment
changes or lore changes were made. T20 remains the implementation priority.

- [x] **T21 — asset inventory delivery.** Complete as an audit, not art acceptance.
  Checkpoint: `docs: inventory downloaded asset library and reuse candidates`.
  Validation: 13 ZIP CRC passes; 4,760 file entries; 531 glTF/GLB inspections;
  archived SHA-256 verification; bundled license/PDF review and creator-page
  checks. Found three missing P13 texture references, documented for a later
  working-copy import fix. Audio audition, Godot import/retargeting, appearance and any future
  installation remain untested/unapproved. Next: review shortlist, then scope
  one reuse trial after stabilization. Weapon upgrades/finds are proposals only.
  CC0 policy follow-up checkpoint:
  `docs: apply CC0-only asset policy and focus reuse searches`; verified retained
  hashes/counts and removal paths. No gameplay or visual acceptance is implied.

**October 27 follow-ups delivered:** house handoff, water-entry grapple/arm reset,
dolphin range, independent duplicate dolphin, and continuous water over the closed
tower exterior. Each implementation has its own verified commit/push. Chase approved
the [exterior-water plan](design/tower_water_exterior_proposal_2026_10_27.md) and
dolphin reparenting on October 27. Appearance/feel acceptance remains pending.
[Feedback and per-fix results](verification/lakeside_followups_2026_10_27.md).

House handoff correction delivered: `fix: ground house entry before releasing door animation`.
Checkpoint `8b6a0470`: 20 headless / 20 GPU handoff checks and 417 house checks pass. Both houses retain
floor contact at the exact release frame in painted/model modes. Retest entry's
last turn/walk-to-idle moment; appearance/feel awaits Chase's review.

Grapple water-entry correction delivered: `fix: cancel grapple and casting pose on water entry`.
Checkpoint `92c7e72d`: 122 headless / 122 GPU checks pass across all four gloves, and water combo passes.
The active rope and upper-body cast clear on wet entry; delayed pull/snap/release
state is cancelled without changing movement velocity. Retest throw-then-fall.
The legacy broad grapple fixture retains 20 identical failures on the prior
scripts and current fix; reconciliation remains T04.

Chase's saved duplicate-enemy placement edits were preserved in WIP checkpoint
`bd9c11bb`. The approved dolphin-only parenting correction is now delivered:
`9f09f306` (`fix: separate duplicated dolphin from parent movement`). It preserves `(349,2008)`
and makes the added dolphin a room sibling. 28 checks pass for independent motion,
walls, targeting, death, save reset and repeated F2/3D selection. The added heron's
nesting remains unchanged in this scoped correction. Hands-on review is pending.

Dolphin range adjustment delivered: `4bd9966d` (`fix: extend dolphin awareness and engagement range`).
Detection is 1,000 px and dash engagement is 850 px, retaining the outer tell
band and existing damage/speed/warning timing. 32 focused range/occlusion checks
and the existing Tide Duelist integration suite pass. Retest engagement distance;
the separate hierarchy correction is delivered above.

Tower exterior-water correction delivered: `fix: keep tower exterior submerged until cutaway opens`.
The closed tower no longer punches its dry pocket through the visible lake;
opening it restores the dry interior. Foreground facade/stone shares the lake's
immersion grade. Physical pocket geometry, platforms and entrance collision are
unchanged. 33 focused GPU, 97 water-room GPU, 6 reflection pixel and 16 surface
checks pass; actual player standing dry and swimming outside are verified.
Inspect the left exterior, base approach, dry interior and exit for appearance.

October 26 follow-up from Chase's brother: entry animation looks good; exit
repeats the entering motion, downhill movement loses smooth ground contact,
and upward water dash travels diagonally. See the follow-up section in the
linked report. Door/slope/water-dash corrections are **Awaiting hands-on review**.
User approved the scoped equipment dash correction October 26.
Feedback checkpoint: `1718dffa`.

Door exit correction delivered: `651b5ff0`;
91 Forward+ / 76 headless checks pass, entry/exit renders inspected. Awaiting
hands-on feel review. Local comparison-scene metadata errors remain T04.

Downhill contact correction delivered: `1bad5eef`;
61 focused checks (12 mirrored slope/speed cases), 49 capsule/ledge and 417
house-entry checks pass on Godot 4.7.2. Before/after evidence is linked from the
playtest report. Retest the brother's original sloped platform at normal speed;
its exact landmark remains unspecified. Do not mark T20 accepted from these
automated results.

Approved water-dash correction delivered: `fix: follow held swim direction for water dash`.
245 focused checks pass across eight directions, neutral-facing fallback,
Jump-as-up, both facings, input release/change, water exit, AP/cooldown/immunity,
wall contact and bulb cancellation. Existing bulb-route, water-combo and
water-special checks pass; combat-feedback assertions pass with unparented-actor
script errors (qualified result; T04). Retest Up alone underwater and through
the surface; diagonal input should remain diagonal. Land dash remains horizontal.

Water immersion follow-up delivered: `fix: keep lake steady and immerse swimmers`.
Entering water no longer fades the lake/reflections or exterior facade grade.
An independent foreground veil, faint currents and small rising bubbles put
submerged actors inside the water; dry pockets and foreground rocks stay clear.
10 focused GPU pixel checks, 6 reflection pixel checks, 16 surface checks and
94 room checks pass. Appearance remains **Awaiting hands-on review**. Screen-space
reflection fading when its source leaves the camera remains a known limitation;
this correction removes the additional observer-state fade. Evidence and the
current retest card are linked above.

Chase confirmed that house bouncing is fixed and the villagers' work/greet
interaction functions. The two villager poses are sufficient for now. Fisher's
loft remains deferred. Keep 3D enemies for now; retain painted alternatives for
comparison. The tower remains 3D. Chase approved the full
[door/focus/rim proposal](design/lakeside_entry_focus_proposal_2026_10_26.md).

| T20 delivered correction | Commit | Validation / acceptance |
| --- | --- | --- |
| Breakable stone, cracks and debris behind cave faces | `6c4f4ed6` | 12 GPU checks; overlap review pending |
| 3D enemy default; villagers selected independently | `92dcf437` | 166 comparison checks incl. F2; movement review pending |
| Exterior one-way roofs landable | `0a932de0` | 417 house checks incl. six exposed roof landings |
| Rendered player soles grounded | `ed560f63` | 14 GPU pixel checks; <0.79 px error; 49 ledge checks and water combo pass |
| Nine tower floors follow installed deck geometry | `56f69ef8` | 20 GPU checks; mesh/physics agree within 0.04 px; appearance pending |
| Visible water reflections restored | `d797f051` | 6 reflection pixel checks + 92 water checks; appearance/background pending |
| Living water currents/bubbles in painted bulbs | `c2b12563` | 13 GPU checks, fixed attachment and lifecycle; motion review pending |
| Workshop exterior table removed | `ed36e5e3` | Same RGBA canvas/world envelope; crop/contact/import checked |
| Same-door animated entry/exit, indoor focus and amber exit cue | `a30c4ca0` | 79 GPU + 417 house + 166 comparison checks; feel review pending |
| Tower front stone occludes swimmers during cutaway | `3e887e82` | 13 GPU checks; all 35 other meshes/data preserved; depth review pending |
| Fixtures follow door travel and explicit art selection | `ef396db3` | Map: 0/9,871 mask mismatches; 51 NPC / 166 comparison / 55 optional fish checks; water combo passes |

- [ ] **T20 acceptance.** Review doors/camera/exit cues, visible boot contact,
  roof landings, tower approach, water, bulbs, breakables and default 3D enemies.
  Record keep/change/untested and fix any reproducible blocker as its own
  verified commit/push. Automated passes do not accept visuals or controls.
- [ ] **Next independent implementation: T03.** Reconcile authored breakable
  wall reset counts. The depth correction did not change durability/reset logic.
- [ ] **Then T04.** Reconcile obsolete fixtures and investigate existing
  rendering/resource teardown diagnostics. They remain open, not a clean run.

Current comparison default: painted houses/villagers/bulbs, 3D tower/enemies,
existing live 3D player. Tower v5 retains the v4 roof polish and adds only the
front-rim split. Eave Runner v4, villagers v2 and Loom Heron v3 remain active
model sources. Prior versions are retained references. Chase's separate Krita
water background remains pending; waterline registration is still y=411.

The milestone remains one reliable representative Blue room: complete the
baseline and optional expressive route, recover from a miss, read enemy tells,
restart reliably and observe frame time. Do not extend content production while
reproducible blockers remain. Keep one implementation task and one prepared
hands-on session active. Save manual Godot/Blender/Krita files and checkpoint
before changing topics.

## Required commit rhythm

1. Start with `git status --short --branch`, inspect recent history and select one
   task. State what its next commit will preserve.
2. Finish one coherent result. Run relevant checks; distinguish automated passes,
   observed failures, unsupported checks and hands-on decisions.
3. **Git checkpoint before changing topics:** save editor/art files, stage explicit
   paths, inspect the staged diff, run `git diff --cached --check`, commit and push.
4. Record the task result, tested revision and next retest in this list or its
   linked report. End with branch, latest commit, remote status and remaining edits.

Review status about every 30-45 minutes during longer work. Commit a useful unit
when ready; do not wait for an entire phase or manufacture empty commits. Each
independent bug fix gets its own commit. A playtest with feedback gets a notes
commit; any resulting code fix is a separate coherent commit. Preserve interrupted
work as a clearly described WIP checkpoint with its known failures if needed.

The assistant handles routine commits/pushes and calls out **Git checkpoint due**
before another direction starts. Chase's manual Godot/Blender/Krita changes must
be saved too. If Chase wants to run Git, provide exact commands and verify the
result. Full rules: [Git workflow](development_git_workflow.md) and `../AGENTS.md`.

Stay on the current stabilization branch for related fixes. After review and
integration, create focused `threadbound/<type>-<description>` branches from the
accepted base. Do not silently move back to an older branch. Saving/pushing does
not authorize merging, publishing a build or protected implementation changes.

## Phase 1 - establish reliable current behavior

- [ ] **T01 - House floors and cutaways.** Latest implementation and pending
  review are T20 above. Same-door animated entry, indoor focus and exit cues are
  delivered, with 417 house-entry / 79 focused GPU checks. Fisher loft remains
  disabled. Chase must accept the new transition/contact feel. Earlier
  [door delivery](design/lakeside_house_entry_proposal.md) and
  [floor diagnosis](verification/lakeside_floor_diagnosis_2026_10_21.md) are dated
  evidence; October 26 supersedes their immediate-teleport behavior.

- [x] **T02 - Core villager interaction.** Chase confirms both residents function
  in the October 26 playtest (`3c640e96` feedback checkpoint), and accepts two
  work/greet poses for now. After the new door travel, 51 interaction checks
  pass (`ef396db3`), including left/right greeting, return to work and obstruction.
  New entrance/exit prompt comfort is part of T20 acceptance; no additional
  villager idle animation is requested.
- [ ] **T03 - Breakable wall restoration.** Background task; can proceed
  independently of NPC review. Reproduce the authored hit-count restoration
  mismatch in `verify_lakeside_hud_and_breakables.gd`. Confirm the intended counts
  from the authored instances, active-dash-only fracture, repeat F2 restoration
  and ordinary terrain blocking. Preserve five enemy identities and spawn points.
  Done when wall/reset behavior agrees with authored data and the focused
  fish/wall/bulb and guardian reset checks pass.
  Commit: `fix: preserve authored breakable wall state on reset`, or a precisely
  named `test:` commit if the defect is exclusively in the fixture.

- [ ] **T04 - Bring verification up to current content.** Background task; finish
  after T01-T03; investigation can start independently. Replace obsolete
  three-enemy/v2-heron assumptions with assertions about the actual authored
  actors and active v3 bird. Eave Runner v4 is now installed under T16; the old
  v3-specific integration fixture remains historical and is not a current v4
  pass. Use the dedicated v4 runtime check; do not install v3 or weaken checks
  to turn it green. Make Forward+ requirements and unsupported headless outcomes explicit,
  rather than trusting exit code 0 alone. Record new results with revision/engine
  and isolated save data. Scope any shutdown-resource investigation separately
  if it affects repeatability; existing warnings are not proof of harmlessness.
  Done when active-content suites pass, every remaining failure/unsupported check
  has a specific reason and next step, and historical results remain dated.
  Commit by fixture/topic: `test: align <fixture> with current lakeside content`.

## Phase 2 - play, decide, fix, commit

- [ ] **T05 / H1 - Player controls and water combat.** Chase at computer; independent
  of the lakeside NPC fixes when using `blue_lake_greybox.tscn`. Use the
  [30-minute controls checklist](next_test_session.md#h1-lake-controls-and-player-water-combat--about-30-minutes).
  Check swimming, surfaces/dry pockets, all combo taps, specials/AP, both facings,
  cancellations, air attacks/pogo and capsule wall/ledge contact. Also retest
  the previously reported swim-idle sword arm, Flow afterimage jitter and taking
  hits underwater; these are questions to verify, not newly confirmed bugs.
  Done when each area is keep/change/untested with exact reproductions for up to
  three priorities. Commit: `docs: record H1 controls and combat playtest`.
  Each resulting authorized fix gets its own `fix:` commit and focused retest.

- [ ] **T06 / H2 - Enemy readability and fairness.** Chase at computer; follows H1
  unless a separate enemy session is more practical. Lake: Tide Duelist, Reedhook,
  Bellstriker. Lakeside landmarks: Eave Runner v4 and ranged Loom Heron v3.
  Judge tells, aim commitment, dodges/blocking, interruption, recovery, contact,
  terrain boundaries and repeated F2/reset behavior at normal speed.
  Done when each actor has a keep/change/untested decision and blocking defects
  have reproducible follow-ups. Commit: `docs: record Blue enemy encounter review`.
  Combat-system/tuning proposals still follow the existing approval rules.

- [ ] **T07 / H3 - Bulbs, barriers and return paths.** Chase at computer; use the
  bulb-choice room and the representative existing route after T03. Check melee
  recoil, dash lift, remote clear, visible ready/spent/refill states, a missed
  launch, fish fracture teaching and a usable return path. Complete the baseline
  with the existing kit; optional expression must not become progression gating.
  Done when route purpose, recovery and unclear cues have explicit decisions.
  Commit: `docs: record bulb and barrier route acceptance`; implement approved
  corrections in separate focused commits.

- [ ] **T08 / H4 - Visual scale and measured performance.** Chase at computer;
  background source review may proceed independently. Compare player/enemy/NPC
  scale, hand/blade contact, heron silhouette, foreground occlusion, cutaways,
  pavilion/deck seams and resize/mipmap behavior in real Forward+ rendering.
  Record hardware, resolution/settings, repeatable scene/setup and typical/worst
  observed frame times before proposing changes. No verified performance budget
  exists yet; agree on one from the target experience and measurements.
  Review current Eave Runner v4 at normal playing scale; Chase provisionally
  accepted its installation while noting remaining roughness. Review retained
  tower art separately; replacements still need approval. Done when current visuals have decisions,
  performance has a reproducible baseline and any optimization has a measured
  target. Commit: `docs: record Blue visual and performance baseline`.

## Phase 3 - accept the slice and check the candidate

- [ ] **T09 - Accept one representative Blue room.** Chase plus background fixes;
  depends on relevant T01-T08 outcomes. Choose an existing room, document baseline,
  optional and recovery routes, then test traversal alone, encounters alone and
  the combined room through repeated completion and reset. Resolve blocking
  findings before broader region/art production. Scene restructuring requires
  the file-specific approval proposal before editing.
  Done when the milestone above is observed on a recorded revision and remaining
  polish is clearly separate. Commit: `docs: accept representative Blue room at <revision>`
  only after acceptance; use a review-results title while acceptance is pending.

- [ ] **T10 / H5 - Shared-system and full-demo regression.** Background checks plus
  Chase's hands-on session after shared fixes are ready. Use disposable save data.
  Cover new/continue, keyboard/controller, menu cancel vs dash, grapple/guard/AP,
  all objectives/doors, tutorial, boss/ending, Keep Exploring, repeated death,
  save/Knot recovery and reload. Investigate new script errors and resource
  ownership diagnostics rather than carrying them forward without a disposition.
  Done when the candidate's exercised paths pass and all untested/blocking cases
  are stated. Commit: `test: record candidate demo and input regression`;
  each discovered defect gets a separate focused `fix:` commit.

- [ ] **T11 - Review and integrate the saved work.** Git review; prepare the
  checkpoint/stabilization PR with what changed, why, exact validation and current
  limitations. Review the diff and active asset references. Keep WIP candidates
  identifiable; open-source inputs retain provenance/licenses. Merge only after
  review/authorization. Earlier PR preparation can proceed while playtests wait.
  Done when the agreed integration base is recorded and subsequent work starts
  from it. Existing topic commits supply the PR; no empty commit for opening it.

- [ ] **T12 - Exported candidate and release evidence.** Background provenance
  audit can start now; export acceptance follows T09-T11. Identify the actual
  public demo baseline, record candidate commit/version/engine/export settings,
  and test the exported executable for fresh launch, saves, controller, endings
  and performance. Keep generated builds outside source control. Do not publish
  or tag a release as part of routine checkpointing.
  Done when an exported candidate has a reproducible report and a separate
  release decision. Commit: `docs: record exported candidate verification`.

## Scoped visual corrections

- [ ] **T13 - Matching bridge/balcony stamp objects.** **Awaiting visible review**.
  Existing current-library PNGs and catalog are saved with source hashes under
  `ArtSource/BlueBiome/Placeables/WalkwayStamps/` (`6d4122b3`). Approved 2D
  crossing, veranda, engawa and broken-pair prefabs are available; rock-attached
  T01 is excluded from runtime. Nine intact visuals now fit original landing
  collisions with route positions/gaps unchanged. The broken option is unplaced.
  **606 walkway checks**, map, **405 house**, **51 NPC** and **19 encounter**
  checks pass headlessly; existing shutdown diagnostics remain for T04.
  Implementation: `art: integrate matching village walkway stamps` (see Git log
  for hash). Scope, collision audit and results are in the linked proposal.
  Done when Chase accepts seams, feet, rail depth and match beside the houses
  at normal playing scale in daylight/dusk. Commit that review before another
  art direction.

- [ ] **T14 - Background wood depth separation.** **Awaiting visible review**.
  Approved scope/provenance: [wood depth correction](design/lakeside_rear_support_depth_proposal.md).
  Original `STAMP REAR SUPPORTS`: 15 independent wood chunks behind 32 combined
  rock chunks, with reduced saturation/contrast and a cool haze shader. Layout,
  collision and unrelated artwork are unchanged. Unfiltered recomposition
  differs by at most one channel value; repeat import is byte-identical. Map,
  **405 house** and **606 walkway** checks pass; editor shader validation passes
  with no warnings/errors. Existing shutdown diagnostics remain for T04.
  Commit: `fix: separate background timber from lakeside rock art` (see Git log
  for hash). Done when Chase accepts the wood as clearly non-solid background
  in daylight/dusk while playable rock/timber edges remain clear. Record any
  material tweaks and checkpoint before switching art direction.

- [ ] **T15 - Nest bridges and bulbs into rock.** **Awaiting visible review**.
  All four reusable walkway types and nine placed decks use absolute z=-6;
  combined cave rocks use z=-5, behind the player and ahead of the walkways.
  Bulbs default to z=-6; runtime art/particles follow their editor depth,
  including nested/reparented art. Geometry and source textures are unchanged.
  Map, **606 walkway**, **30 bulb-art**, bulb-choice traversal and **405 house**
  checks pass. [Delivery and current depth order](verification/lakeside_rock_overlap_2026_10_21.md).
  Commit: `fix: tuck bridges and water bulbs behind rock art`. Done when bridge
  ends, bulb bases and pop effects sit correctly against overlapping rocks.

- [ ] **T16 - Eave Runner model cleanup.** **Installed; provisional acceptance / hands-on review pending**.
  Chase requested a substantial correction toward the original saved ninja
  concept. Rebuilt hood, torso/wrap, scarf, shoulders, trousers and waist tabs;
  fitted bracers/bindings and removed malformed cropped clothing geometry.
  Preserved the sixty-bone rig and twelve named action durations. Native source,
  self-contained GLB, fresh before/after/pose renders and validation reports are
  saved under the linked delivery. **1,279 Blender and 127 isolated Godot checks
  pass**; 372,508 triangles import with matching topology, rig and clips. Native
  previews were inspected; in-game GPU appearance and acceptance remain pending.
  Candidate checkpoint:
  `art: refine Eave Runner toward saved concept` on
  `threadbound/art-eave-runner-cleanup`, based on `96b2c039`.
  Chase approved the live swap October 22: accepted for now, still rough.
  Both active scene references now use v4; old v2/v3 sources/exports are retained.
  Runtime model/wrapper and encounter/reset validation are recorded in the
  delivery. Installation checkpoint: `asset: install approved Eave Runner v4`.
  Remaining acceptance: normal-scale in-game appearance and any specific polish
  follow-up Chase chooses. Do not extend this task into another speculative art
  pass; checkpoint the approved installation before changing topics.

- [ ] **T17 - Water presentation and terrain contact.** **Approved implementation
  delivered; visible acceptance/background pending.** October 22: surface and
  opacity controls `4ad653bc`, front rock contact `5428b96e`, wet exterior/dry
  cutaway and consistent pockets `fc40a9b2`. All pushed. Manual placement edits
  are preserved in `4130555b`; rock collision and original painted pixels remain
  unchanged. Final 92-check Forward+ fixture and 14 surface / 405 house / 606
  walkway / 19 encounter-reset checks pass, plus authoring/readability fixtures.
  See the [delivery](verification/lakeside_water_delivery_2026_10_22.md) for draw
  order, eight rendered views and remaining T04 diagnostics. The October 26
  reflection correction `d797f051` adds six rendered-pixel checks and restores
  visible coverage; use T20's [current card](next_test_session.md) for acceptance.
  Then integrate Chase's new Krita
  underwater-distance export as a separate asset checkpoint when supplied.
  Do not mark complete before that acceptance/integration is recorded.

- [ ] **T18 - Painted 2D versus current model comparison.** **Delivered; awaiting
  Chase's visual/motion decisions.** October 22 request explicitly authorizes this
  reversible comparison while Chase is away. Implementation `6d23110c` is pushed
  on `threadbound/art-painted-2d-comparison`. F6
  `Src/Environment/BlueBiome/Comparison/lakeside_painted_comparison.tscn`; F7 and
  separate Buildings/Tower/Villagers/Enemies/Bulbs controls compare mixed choices.
  First playtest corrections: camera drift `8f2c7f6d`, house contacts and tower
  cutaway registration `ed0b4dd9`, followed by the 12-frame swordfish swim loop.
  October 26: Chase confirms house bouncing is fixed and NPC poses function;
  enemies now default to 3D because painted transitions still jitter. Bulb idle
  motion and door/focus corrections are delivered under T20; its current mixed
  default and acceptance card supersede the original comparison setup below.
  Fourteen RGBA sheets / 62 atlas frames; 148 headless comparison and 67 swordfish
  GPU checks pass. Earlier registration checkpoint: 168 comparison GPU checks;
  original delivery: 405 house-entry and 19 encounter/reset checks. Original gameplay/layout source
  matches `4448c06f`. Review [delivery and image pairs](art/lakeside_painted_2d_comparison.md)
  and [test card](next_test_session.md). Six enemy key poses, two NPC character
  poses and six bulb lifecycle poses are comparison animation; swordfish hover
  and dash glide use the added 12-frame cycle. Its attack transitions remain key
  poses. Full production
  animation, tower-resolution polish and any permanent replacements follow a
  recorded choice. T04 diagnostics remain open. Do not mark accepted until
  Chase's preferred categories and remaining polish are recorded.

## Parked until the current milestone is accepted

T19 delivery checkpoint: retain the central tower's 3D direction; roof-polish
implementation and automated verification are complete. Hands-on appearance
acceptance remains unchecked in the [T19 delivery](art/central_tower_3d_polish_v4.md).

- Swordfish friendly damage/redirection, multi-dash elite, Stillwater Tortoise
  and additional ecosystem mechanics: scope and obtain required approval first.
- New enemy types, explosive bird/moth ideas and combat/equipment expansion.
- Broad Blue-room production, installing a new tower, or replacing current art.
- Eave Runner v3 installation: superseded as the review target by Chase's T16
  request and installed v4. Retain v3 as historical source. Further v4 art polish
  is deferred; Chase accepted the current rough iteration for now.
- Lore/faction proposals remain documented proposals until explicitly approved.

These items are saved ideas, not an instruction to implement them now.

## Progress record and completion rules

- [x] Recovery baseline: `16b3bd3c`, committed and pushed; all pending source work
  saved. [Fresh verification](checkpoint_2026_10_21.md) records seven passing
  suites, five failing suites and one graphical-only unsupported check.
- [x] G00: write this ordered plan and persist the required Git checkpoints in
  `AGENTS.md`. Commit subject: `docs: establish focused todo list and required git checkpoints`.
  Use this document's Git history for its exact commit; no gameplay changes or
  new game tests are part of this planning task.

For each task add: `ID | state | tested commit | checks/results | Chase decision
or pending review | task commit | next action`. An exact commit subject can
identify a result in the same commit; add its hash on the next work-list update
instead of creating a second commit only to record the first commit's hash.

States: **Ready**, **In progress**, **Waiting on approval**, **Awaiting hands-on
review**, **Accepted**. A checked item needs its own acceptance evidence; a code
pass alone does not accept controls/art. New reports should record scene,
input/setup, observed vs expected behavior and severity. Prioritize lost control,
wrong damage, blocked routes and broken recovery before cosmetic polish.

## Manual test cards

Open the named scene in Godot and press F6 for focused room tests. Use F5/the main menu for the complete demo flow.

| Test card | Scene | What to exercise |
| --- | --- | --- |
| Lake movement | `Src/Environment/BlueBiome/Prototypes/Rooms/blue_lake_greybox.tscn` | Rest-to-swim, reversal, release input, up/down/diagonal travel, wall contact, slow/fast breach, immediate re-entry, dry pockets from each side; no stuck wet/dry state or underwater wall cling |
| Water combat | Same lake | Single tap, tap-buffered full chain, hold input, both facings, turning between strikes, swimming during attacks, floor contact, dash cancellation and surface exit; no unwanted pogo, repeated hits or body jumps |
| Water specials | Same lake | Neutral, left/right spin, low AP, movement during windup/recovery, wall stopping and water/land transitions; no extra AP spend or restarted damage windows on transition |
| Enemy encounters | Same lake | Fish tell/locked dash/recovery, hurt interruption, shoreline/pocket/wall containment; Reedhook dodge-behind, reach and ledges; Bellstriker combo spacing, escape and interruption; no idle-contact damage |
| Bellstriker focus | `Src/Enemies/Bellstriker/bellstriker_test.tscn` | Water-to-land leaps, land-to-water return, upright guard, jab/cross/smash, both facings, wrists/feet, harmless gaps, walls and reset |
| Air/ground regression | Lake or an appropriate dry test space | Ground combo 1/2/3, neutral/spin special, air forward/up/down and pogo; blade, VFX and actual hits agree; normal movement resumes cleanly |
| Bulb routes | `Src/Environment/BlueBiome/Prototypes/Rooms/blue_bulb_choice_room.tscn` | Four-direction melee recoil, dash lift both ways, remote pop without velocity change, ordinary contact, regeneration, upper chain, missed launch and return route |
| Environment experiment | `Src/Environment/BlueBiome/Prototypes/Rooms/blue_pavilion_3d_playtest.tscn`, plus `blue_deck_2m.tscn` in the same folder | Stairs, roof/deck contact, module seams, foreground occlusion, scale and frame time |
| Demo regression | Main menu -> Chamber of the First Weave | New/continue, tutorial, all three objectives/doors, boss/ending, Keep Exploring, pause/options/merchant/save camera recovery, repeated death, Knot recovery and reload |
| Input regression | Appropriate lake/chamber scenes | Keyboard and controller jump/dash/grapple/block/interact; switching input glyphs; menu cancel without triggering dash; AP recovery and Flow presentation |

Judge new attacks and tells at normal speed first. Slow motion helps locate a problem but cannot establish feel. Test save/reset in a scene that actually has a save point; restarting the lake is a different check. Use a disposable test save/profile for the demo regression.

## Existing automated checks to use

The October 21 checkpoint records the current passing, failing and unsupported checks. Use T04 to reconcile obsolete fixtures; do not treat the inventory below as a current pass report. Run relevant checks after a fix and broader checks for T10, keeping automated evidence separate from hands-on acceptance.

| Change area | Existing checks |
| --- | --- |
| Water/air attacks | `tools/combat/verify_water_combo.gd`, `verify_water_specials.gd`, `verify_lake_attack_refresh.gd` in that folder |
| Enemies | `tools/enemies/verify_tide_duelist.tscn`, `verify_reedhook.tscn`, `verify_bellstriker.tscn`; `tools/enemies/verify_bellstriker_animation.gd` |
| Water/room authoring | `tools/environment/verify_lake_authoring.gd`, `verify_lake_readability.gd`; `tools/environment/verify_room_greybox.tscn`, `verify_bulb_choices.tscn` |
| Pavilion/deck | `tools/environment/verify_blue_pavilion_3d.gd`, `verify_blue_deck_2m.gd` |
| Defense/input/grapple | `Src/Tests/PlayerCombat/player_defense_test.tscn`; `tools/input/verify_separate_controller_interact.tscn`; `tools/grapple/verify_base_grapple.tscn`, `verify_controller_grapple_aim_assist.tscn` |
| Demo reliability | `tools/ui/verify_menu_cancel_guard.tscn`, `verify_game_over_recovery.tscn`; `tools/save/verify_thread_knot_recovery.tscn`; `tools/tutorial/verify_tutorial_completion.tscn`; `tools/boss_testing/verify_proto_weaver_boss.tscn`; `tools/demo_ending/verify_demo_ending.tscn`; `tools/playtest_support/verify_playtest_support.tscn` |

For listed `.gd` scripts that extend `SceneTree`, use Godot's `--headless --path . --script res://<path>`. Run listed `.tscn` checks as scenes so their autoload-dependent setup initializes. Use an isolated user-data directory for checks that could persist settings/progress. Record new script errors separately from the historically documented log/certificate and shutdown warnings; do not assume all warnings are harmless.

## References

- [Blue roadmap](design/blue_biome_development_roadmap.md)
- [September lake feedback](design/lake_playtest_2026_09_25.md)
- [Current water combo and specials](art/water_combo_v1.md)
- [Authored air attacks and later runtime notes](art/manual_aerial_animation_guide.md)
- [Current Tide Duelist](art/tide_duelist_behavior.md)
- [Bellstriker revisions](art/bellstriker_v1.md)
- [Approved ecosystem prototype direction](design/blue_swordfish_ecosystem_and_environmental_combat.md)
- [September checkpoint validation](checkpoint_2026_09_26.md)

## November 20 woven low-poly world audition

**T49 | Awaiting hands-on review.** Chase approved exploring low-poly forms with
woven directional surface lines and authorized a small reusable test kit in-game.
This is the current scoped art audition; existing production priorities retain
their acceptance state.

The delivery contains one tree, green and blossom foliage, three rock shapes,
and a three-cell collision-free terrain TileSet (two top variants and fill).
`Src/Tests/Art/WovenWorld/woven_world_review.tscn` reuses all six stamps in two
arrangements with the actual modular wooden player and existing lake backdrops.
F6 runs the test; 1/2 switch views, T exposes joins, R resets. No production art
is replaced. Numerical checks pass: 37 headless, 40 Forward+, eight exact RGBA
terrain boundary comparisons and unchanged hashes for six save/settings files.
Actual 1920 x 1080 rendered views, full prompts, sources and preparation tools
are in [the delivery](../ArtSource/Deliveries/WovenWorldTestKit/README.md).

Review the woven detail at gameplay size, doll/environment fit, moss/boot
contact and visible repetition/blend bands. The three-cell terrain is a proof,
not a complete slope/corner autotile set. Godot's shader-cache permission and
shutdown resource/RID diagnostics remain recorded limitations. Visual acceptance
and production adoption are pending Chase's review. Task checkpoint subject:
`art: add woven world test kit and review scene`.

## November 20 woven world chunk follow-up

**T49 follow-up | Awaiting hands-on review.** Chase liked the woven low-poly
style and found the small repeating terrain to be the weakness. He requested
full-depth ground chunks, differently sized floating platforms and decoration
variants for a playable test. The first tile kit remains a comparison source;
this chunk approach is the current audition.

Delivered three deep ground pieces, four independently drawn platform sizes
(256/448/768/1024 px), a green tree, fern variant and blossom shrub. Each of the
ten new images has a native placeable scene with a measured cap/planting anchor.
`Src/Tests/Art/WovenWorld/woven_chunk_level.tscn` contains editable geometry and
decoration nodes, three ground chunks and six platforms, with the actual modular
player. 1/2/3 change review positions, C shows collision and R returns to start.
The unchanged movement supports both ground gaps and the optional upper path.

Validation: 105 headless checks and 109 Forward+ checks pass, including all
surface contacts, both ground jumps, double-jump entry, five upper jump links,
safe fall reset and three rendered views. Six save/settings CFG hashes are
unchanged. The ground is whole source art with no tiled fill or seam blending.
Source depth below the cap is 871–1059 px. Background coverage was corrected for
the exposed gaps. See [delivery, full prompts and images](../ArtSource/Deliveries/WovenWorldChunks/README.md).
Godot shader-cache permission and shutdown resource/RID diagnostics remain noted.
Visual acceptance and production adoption are pending Chase's review. Task
checkpoint subject: `art: add deep ground chunks and playable art route`.

## November 21 doll contact shadow

**T49 contact-shadow follow-up | Awaiting hands-on review.** Chase requested a
shadow under the doll to anchor it in the environment. The chunk-level audition
now has a soft cap-projected ellipse and smaller contact marks following the
actual animated feet. The shadow fades/shrinks with elevation, remains on the
receiving cap, clips at cliff edges, ignores overhead platforms and hides over
gaps. It uses a native unlit radial gradient. Player animation, collision and
production scenes are unchanged.

Chase's local scene edits/reverts are preserved outside this checkpoint. Review
startup now reuses a placed player/camera when present, preventing duplicates
and preserving authored follow/zoom, or creates the runtime pair when absent.
Verification: 123 headless and 128 Forward+ checks pass, including the full route
and shadow cases. The original review's fallback creation path passes 37 checks.
Fresh grounded/airborne captures and [delivery notes](../ArtSource/Deliveries/WovenWorldChunks/README.md)
record the result. Existing camera/cache/shutdown diagnostics remain documented.
Hands-on acceptance and production adoption are pending Chase's review. Task
checkpoint subject: `fix: ground art-test doll with contact shadows`.

Chase likes the overall style and vibrance. Platform foliage and shrubs remain
a cohesion issue; the next art refinement should unify greens, shading/detail
scale and planted edges. No foliage replacement is part of the shadow fix.
Save and checkpoint Chase's final reverted scene before changing art tasks.

## November 21 standing-plane and foliage refinement

**T49 refinement | Awaiting hands-on acceptance.** Chase clarified that tan only
identified the existing tops. Surfaces need visible front-to-back depth with the
standing datum inside their natural material, not a contrasting slice. This
material-agnostic direction is recorded in `docs/art/environment_art_style.md`.

Added an integrated grey-rock platform and two foliage silhouettes (irregular
planting base and hanging rim). The same chunk test auditions BridgeA and the
middle leaf cluster at runtime; V cycles foliage comparisons. Ground sprite
registration puts the fixed standing datum farther inside the visible top.
Stronger sole contacts follow the animated foot rows, with a soft shadow spread.
Original source assets, player physics and Chase's scene edits are preserved.
Wider foliage palette/detail cohesion remains pending.

Validation: 132 headless and 139 Forward+ checks passed, with integrated-top,
foliage-edge, route, airborne and collision captures. Six CFG hashes unchanged.
Known cache/shutdown diagnostics remain documented. See
[delivery notes and sources](../ArtSource/Deliveries/WovenWorldChunks/README.md).
Visual acceptance and production adoption remain pending. Task checkpoint
subject: `art: refine foliage edges and character grounding`.

## November 21 Ground A placement review

**T49 visual feedback | Direction recorded; further comparisons pending.** Chase
adjusted Ground A collision and reports that the boots now sit much closer to
being in the scene. The contact shadow helps. His screenshot is archived in the
[refinement delivery](../ArtSource/Deliveries/WovenWorldChunks/grounding_refinement/README.md)
and establishes the placement reference, without accepting every art candidate.
Both irregular foliage bases are preferable to the original hard bottom. All
props placed on platforms need intentional base contact without exposed cropped
edges. Dark player outlines may contribute to the remaining separation; compare
outline treatment before any broader player-rendering change. No outline or
asset replacement was made in this documentation checkpoint.

Chase's Ground A collider edit (4 px below the prior datum) and edited level are
preserved outside this commit. Existing automated reports predate that manual
edit; this update only records feedback and requires no runtime test. Task
checkpoint subject: `docs: record grounded placement and prop edge feedback`.
Save and checkpoint the manual scene/collider changes before another art pass.

## November 21 thin-outline audition

**T49 refinement | Thin width preferred by Chase; ink comparison available.**
Chase approved trying thinner/material-colored character outlines and then
reported that the thin treatment looks much better. The woven chunk test now
starts in thin material mode. O cycles original, thin dark and thin material;
V retains the foliage comparison. Main contours use half their original width,
retaining finer hand/hardware ratios and depth-tested per-object silhouettes.

The helper changes only instance-local outline material copies, restores the
originals exactly and handles newly loaded equipment visuals. Production player
source, shader assets and equipment definitions remain unchanged. The shadow
and collision overlay now read actual collider caps, including Chase's manual
Ground A adjustment; his ground asset and level edits remain uncommitted and
untouched. Ground-contact verification waits for the landing pose to settle.

Validation: 146 headless and 163 Forward+ checks passed with thirteen current
captures, including six matched outline views at verified 1x/2x zoom. Actor-only
render measurements confirm reduced silhouette area with thin width and fewer
near-black pixels with colored ink. Six CFG hashes and the user-edited player,
renderer, Ground A and level files remain unchanged. See
[comparison and measurements](../ArtSource/Deliveries/WovenWorldChunks/outline_review/README.md).
Existing editor-settings/cache/shutdown diagnostics remain documented. Exact
colored-versus-dark selection and production adoption remain open. Task
checkpoint subject: `art: audition thin material outlines in woven level`.
Save and checkpoint the manual ground/level edits before changing art tasks.

## November 21 proposed woven shoreline transition

**T49 level direction | Approved; first pass delivered below.** Chase
wants playable water, editor-visible scenery and a left-side chamber exit in
the woven chunk scene. Use chunks as large landmasses rising from the lake,
leading toward the Blue rooftops. Reuse existing polygon water/swimming and
native saved backdrop/light/player/camera nodes. Preserve manual collider and
placement edits, thin outlines and irregular foliage bases.

The [approved proposal](design/woven_shore_transition_proposal_2026_11_21.md)
lists files, the chamber-mouth/entry-spawn layout, initial waterline, swimming
preview scope and verification. Chase approved the scene restructuring required
by this scope. The first-pass delivery below records the implementation and
preserves the production chamber's ending/menu route for the audition.
Proposal checkpoint: `ef12573a` — `docs: propose editable woven shoreline transition`.
Manual scene/ground edits are now checkpointed with the shoreline delivery;
unrelated staging is preserved.

## November 21 editable shoreline first pass

**T49 transition level | Approved implementation delivered; hands-on review pending.**
Chase approved the linked shoreline scope. The same `woven_chunk_level.tscn`
now saves its backdrop/parallax, water, lighting, one actual player/camera and
chamber-side entry. Existing runtime ground/art registration is authored in the
scene. The level opens in Godot with these components visible before F6.

The waterline starts at Y=900. Two 96 px recovery stones at Y=948 let swimming
rise to dry footing, followed by a normal jump to the island. The current basin
floor is Y=1344; camera coverage stops at Y=1440 and recovery is below Y=1600.
The left chamber mouth is a dry, walkable existing-art blockout with an entry
spawn; the right rooftop marker identifies the future handoff. Production
chamber/menu/demo-ending routing remains as approved for this test pass.

Preserved and checkpointed Chase's existing island/decor transforms and all
three byte-identical manually adjusted ground colliders. Thin outlines, contact
shadows and V foliage comparison remain. R returns to chamber entry; 1/2/3
review islands. No core player, equipment or shared water shader changed.

Validation: 179 headless, 201 Forward+ and 37 older-review checks passed. Eighteen
actual game captures and a Godot editor overview are in the
[shoreline delivery](../ArtSource/Deliveries/WovenWorldChunks/shore_transition/README.md).
Six CFG hashes unchanged. Existing shader-cache/shutdown diagnostics and the
legacy glove helper's missing Swim_Idle message remain documented. Entrance
art polish, water/composition acceptance and live room connections remain for
review. Task checkpoint subject:
`level: add editable woven shoreline and chamber entrance`.

## November 23 Woven Shore and Outfit A

**T49 shoreline level | Playable finish delivered for hands-on review.** Outfit A and the Blender-fitted grapple glove replace the two fitted base visuals at checkpoint `b22443a3`. Existing equipped item IDs and Blue variant indices carry through.

The saved level opens under the woven cavern mouth and runs east past reflective water, rice terraces, two indigo farm shelters, and the dormant falls. The Eave Runner patrols the middle island and the Loom Heron guards the upper approach. Trees and foliage follow the existing faceted weave style. The existing village panorama and water rendering support the editable parallax, lighting and swim route.

The east road leads to the Village Rooftops landing. The second gap's underwater arch leads to the Flooded Cistern landing. Two sluices release the high gate to the Waterfall Lookout landing. Each uses the Interact action and offers a return to the shore. Sluice progress carries during the visit. The destination landings establish the room handoffs, with broader expansion and the production demo connection reserved for later.

The Godot checks passed on the development checkout. Traversal passed 179 headless and 201 rendered checks. The separate interaction suite passed 20 headless and 29 rendered checks, including all six scene changes and the lock sequence. Final captures, the generated PNGs and the full image prompts are recorded in the [Woven Shore delivery](../ArtSource/Deliveries/WovenWorldChunks/shore_finish/README.md). Task checkpoint subject is `level: finish woven shore and connect three routes`.

## November 23 Woven Shore painting workflow

**T49 direction reset | Stamp kit ready for painting.** Chase wants to compose the full shore in Krita. The earlier Godot route is a prototype. Build the roomy above-water and underwater layout in paint first, then implement real platforming, traversal, encounters, the puzzle and the exits against that layout. Trees, foliage and houses can be added as editable Godot objects.

The [painting delivery](../ArtSource/Deliveries/WovenPaintingKit/README.md) includes a 12,800 × 4,608 layered game-scale canvas and a 15-piece layered atlas. Both opened in Krita. The kit includes three ground pieces, three floating platforms, three modular cave pieces, three openings and three cave backgrounds. Fourteen images are new and one is the existing shore opening. PNG dimensions, alpha and atlas layer scaling were verified. The painting canvas is ready for Chase to compose.

The new character needs a separate export pass. Godot was loading the November 21 Outfit A export with older boots, while the newer November 23 source is the local Base Armor Fit Blender file. The boot spikes and finger gaps persist with outline shells disabled in a frozen comparison. See the delivery for the loaded asset paths and both images. Task checkpoint subject is `art: build Woven Shore painting stamp kit`.
