# Threadbound Demo 2.0 | Playtest audit, December 26, 2026

**Hold the public demo.** I could earn two fragments while largely ignoring the activities their doors advertised. The third looks out of reach on the painted map. The player character is worth another pass, but fixing its appearance would leave the biggest problem intact. Right now, playing well and finishing the level often pull in different directions.

The best reason to play Threadbound is the possibility of **fighting your way across a room without ever breaking your stride**. A puppet that gains control as its strings tighten is a much sharper image than another sword fighter collecting percentage bonuses. The moving combo, grapple, air attacks, Momentum and Flow give you enough to test that promise now.

## What I actually tested

Godot 4.8 stable Mono, Forward+, 1920 by 1080 captures, integrated checkout at 3a12276e with local imports and project settings. I used isolated Windows profiles and scripted game inputs at a fixed 60 frames per simulated second. I stopped between input sequences to read frames and state. This is a rendered playtest and timing study. It cannot judge sound, real-time input latency, controller comfort or a blind human player's difficulty.

I started New Journey, performed the tutorial drills, killed the opener, took Rising Thread, meditated and attempted the ascent. I repositioned to the first Blossom after failing the climb. I used its menu, dropped through the opening, traveled right to Blue, read and opened its door, fought and died. I tested Continue and retry, sampled Red and Yellow from positioned starts, tested Blue switches individually, and used fragment flags to enter the boss encounter. I died in its opening phase. I also sampled the 50-minute preset in Red. No clean full clear, later boss phases, ending or balanced build comparison. The input driver failed to simulate analog up-aim, so I draw no conclusion about upward grapple reliability.

The stock [painted run verifier](../../../tools/environment/verify_painted_demo_run.gd) passed **79 checks with zero failures** on this checkout. Its Blue check invokes activation directly. It grants the fragments before opening the boss door. Both are useful logic tests. Neither proves traversal.

## Fix before asking outsiders to finish

### 1. Blue appears to block completion

![Blue switch positions relative to the connected terrain and encounter bounds](blue.png)

I could interact with switch 2 and start the 45-second Trial of Balance. Switches 1 and 3 failed the live level's connected-route test and were classified as Chamber. Placing the player near them triggered recovery or invalid positioning. I checked the world coordinates against every segment of RoomContour1 in the [painted layout](../../../Src/Environment/World/painted_chamber_layout.tscn).

| Switch | World position | Nearest contour edge | Result |
| --- | --- | --- | --- |
| 1 | 8807, -1551 | 1,313 units | Outside |
| 2 | 7277, -1024 | 204 units | Inside |
| 3 | 6702, -4604 | 1,137 units | Outside |

The base grapple scene sets reach to 450. Even the nearest edges are far from the outside switches. Two encounter markers also land at (-2878, 1786) and (-4058, 2946), across the map in Yellow. I saw an enemy near the latter when I triggered switch 2. Check all six markers, including floor support for walkers.

**Acceptance** — Start at the door with normal gear. Activate all three within the timer through gameplay, see each success and the remaining count, collect Balance and leave. Let one attempt expire and repeat. Verify each encounter enemy spawns inside Blue. Keep a geometry check alongside the direct activation test.

### 2. The boss loses attacks

In one opening fight I recorded six null calls in [Threadling._fire_shot](../../../Src/Enemies/Threadling/threadling.gd#L217). The tethered pair's parent was BossArena/Enemies, a plain Node. Casting that to Node2D leaves no object for to_local. Those shots fail before being added. A separate [spacing effect error](../../../Src/Enemies/ProtoWeaver/proto_weaver_spacing_vfx.gd#L88) tried changing monitoring during an overlap signal. Exit also logged leaked resources. I did not isolate their cause.

Fix both paths, then retest bolt origin, damage, cleanup, death and retry before tuning boss health. The two thin tethers are a strong image. Make the line visibly tense before a shot so players can associate cause and danger. At melee range the boss legs swallow the doll, and a large black band consumes the lower arena. Keep the player readable at overlap and use that wasted screen space to show the threats above.

### 3. The doors make promises the rooms break

- **Red** says to defeat every enemy. The current pickup has no kill requirement. Starting at the Blossom, I moved about 230 units left and claimed Power with zero kills. A separate walk from the entrance confirmed the short rise before the Blossom. A player who trusts that inscription can waste time clearing replenishing enemies. Change the instruction first. Make taking the fragment cleanly through a dangerous formation the interesting choice. Preserve the fast route.
- **Yellow** gave the clearest evidence of a design problem. From the open gate I held left, paused on a platform, then held left again. Essence arrived in about nine seconds of run-clock time with 100 HP, zero kills and no teleport. The portals look like the whole point of the room. Give one a visible destination and a worthwhile shortcut, flank or return route. Keep the walking route and compare which one newcomers choose.
- **Blue** started its pressure clock and spawned a Threadling while I was still at READ. I lost 18 HP during the opening sequence. A lore notification and the feedback panel covered part of the door copy. Move the first threat beyond the threshold or delay its attack until control returns. Show the switch count beside the trial timer. Two unexplained clocks make urgency hard to judge.

[Door, pickup, death and boss captures](route.jpg) are in reading order. Red's pickup frame came from behind a closed door via test positioning, which explains the dark mask. The ordinary approach removed it.

## The first five minutes

The title sells a small articulated being inside a warm sanctuary beneath an enormous suspended needle. The level opens with tester instructions, three HUD descriptions, movement, three jumps, two air jumps, two dashes, two grapple throws, three attacks into empty space, a special and a menu prompt before the first live target. The player can pass the grapple lesson without learning how to climb to the Blossom.

I twice caught the right lip around (243, -3398). Jump and movement away left me hanging while the prompt still asked for jumps. Down and away released me. This is recoverable. It looks like a broken jump counter. Teach the release in context or make the opening lip forgiving. Show the Blossom and a believable anchor in one camera frame. The current line points offscreen. My double jump from the right shelf fell short.

**Try this sequence in a prototype.** Give control immediately. Put the first Threadling on the route to the ledge. Let a moving hit earn the card. Let the player see the kill resolve. Teach grapple by reaching the Blossom, then reveal the wings during the drop. Delay a HUD explanation until that resource matters. Compare first meaningful hit, first independent grapple landing and first voluntary replay with the current opening.

### Rewards fight each other

- At 49 HP the first kill credited 8 EXP, paused with the sword hitbox active and put cards over the impact. Within 18 frames of selecting Rising Thread I had 31 HP while the safety and meditation lesson was appearing. Another attempt stayed at 100. An in-flight hit is plausible. Its source is unconfirmed. Reproduce with a bolt already traveling, resolve or clearly telegraph danger on resume, and preserve a short visible defeat beat.
- My first offer was +10% Momentum gain, +5 percentage points of crit or +10 Resistance. The next opener included Second Wind, Silken Step and Efficient Stitch. The latter gives a reason to experiment with AP immediately. Guarantee at least one first choice whose effect can be demonstrated in the next few seconds. Save crit cap exceptions for inspection.
- The first card teaches Weaves. The Blossom then calls a different purchase WEAVE, opens MEDITATION and spends a Knot. REFLECT has focus while the tutorial asks for WEAVE. I could heal before spending and still had to Reflect again. The prompt switched to Reflect while the stat page was still open. Focus the requested action and explain the lifetime of both rewards.
- I bought Health from 100 to 123, reflected and later died. Continue returned to the Blossom at 100 HP with zero Weaves. Retry returned to the pit. Red's collected fragment remained absent after a scene retry. Tell the player what survives death, retry and Continue before asking them to spend. Verify stat retention separately against the intended rules.

[Title, ledge, cards, Blossom, Blue, Yellow and boss at gameplay scale](readability.jpg)

## Should the doll stay?

**Keep the concept and rig for a controlled test. The current in-game presentation is unconvincing.** On the title screen the joints, bare head and curled posture read as a vulnerable object. In play I see a small tan head, blue shirt, boots, round shield and short bright sword. The Threadling's dark fringe and single pale eye communicate its identity faster. The ornate doors have more visual authority than the hero.

![Stationary attacks, moving chain and special captured in the running level](motion.jpg)

Read across each row. The first shows the stationary wind-up and three separate swings at my input cadence. The next four show the run and moving chain. The final row shows the descending finish, reset and two special frames. Crops enlarge the poses for inspection.

- **Keep the running chain.** The rising blade, horizontal return and folded downward finish give it direction. Holding right carried me from x -385 to +400 while attacking. The body could keep traversing the platform. This was the most distinctive part of the test.
- **Give the player a readable rhythm.** Three taps spaced 25 and 27 frames apart produced similar overhead crescents. Faster moving attacks reached combo steps 0, 1 and 2. This does not establish a broken combo. It shows how easily a reasonable cadence can hide the good animation. Check the queue window and communicate the next beat through the recovery pose. The pale ribbon remains visible in some samples after hit monitoring ends. Fade its leading edge with contact and leave the trailing fibers faint.
- **Make aim legible.** On retry I moved left, released, then attacked. The facing value changed from -1 to +1 with the cursor on the other side. The sword missed the enemy on my left. This is consistent with aim-driven facing. A small wind-up cue at the weapon hand would explain the reversal before commitment.
- **Make Thread Smash feel heavy.** I read a protective bubble and a centered flash. The menu lesson had already appeared during its wind-up. Hold a compressed pose, snap the weapon into the ground and let fibers kick sideways from the contact point. Keep the feet planted for the release. Show the next instruction after recovery.
- **Give the doll its own movement language.** Test a wrist that leads a fraction ahead of the elbow under tension, a trailing loose hand in the air, and a brief slack settle on landing. Preserve input response. Reduce fine armor noise, group the head and shoulders into a stronger light shape, and try one long, unmistakable thread accent. The [demo scene](../../../Src/Environment/World/Chamber%20Of%20The%20First%20Weave%20-%20Demo%202.0.tscn) disables level lighting and sets outline width to zero. Compare a selective rim and contact shadow against the current pass before commissioning a new mesh.

## Art direction and the reason to come back

The brass edging, carved doors, Blossom and Wayfarer's Loom are the strongest world assets. The long stretches of flat tan haze, repeated pale towers, shiny continuous borders and empty black undersides make much of the route look like a diagram. The wings change trim color faster than they change atmosphere. Keep the brass at interactable joints. Quiet the rest. Give each wing a recognizable distant silhouette and local light, then test whether players can identify it from a grayscale crop. Remove boss kill keys, test rates, build controls and capture hints from player-facing footage.

**The pitch I would test** — *A living puppet turns movement into power. Grapple through a fight, cut on the way past, and spend the momentum to survive the next one.*

Use one existing stretch of room. Show a cautious ground clear and a flowing aerial clear of the same enemies. Make the fast route visibly carry the player to the next useful landing. Let one earned Weave change the route on the second attempt. If both recordings look like the same sword swing with different damage numbers, the pitch has failed.

Before buying new art, show five unfamiliar players a muted ten-second clip at gameplay scale. Ask what the hero is, what powered the last move and where they would go next. Then hand them the room twice without coaching. Record whether they voluntarily change route, chain movement into a hit and ask to try again. My proposed bar is four recognizing a puppet and three independently attempting a movement attack on replay. If the silhouette still fails after lighting and pose changes, test a redesigned model against the same footage.

These are recommendations for review. No implementation, art replacement, release acceptance or worklist completion is implied.
