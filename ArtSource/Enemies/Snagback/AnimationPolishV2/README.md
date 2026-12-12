# Snagback animation and charge polish v2

Chase approved this pass on December 11, 2026. The walk and charge are new sixteen-pose studies. Collision is a twelve-pose impact and settling sequence. All source sheets were generated and cleaned with the built-in imagegen tool. prompts.json records the exact generation and cleanup prompts.

Source PNGs preserve the generated RGBA pixels. The runtime atlases split the source into equal grid cells, padding shorter cells with transparency. No source poses are blended or duplicated to increase the frame count. registration.json records cell sizes, ground anchors and the per-frame torso offsets applied by Godot. Walk and charge registration uses a fixed spool/torso template, leaving leg articulation in the generated poses. Collision retains its authored compression and recoil.

Walk plays at sixteen poses per second at normal patrol speed and follows movement speed during pursuit. Charge plays at thirty-two poses per second with a 650 px/s committed sprint. The charge has a one-second maximum duration. Collision plays once, reaching its last crouch at 0.8 seconds and holding through the one-second wall stun. The initial brace holds the first charge pose for 0.6 seconds.

Brace and sprint armor accept HP damage and lethal hits while skipping stagger, incoming knockback, visual hurt recoil and incoming-hit pause. Walk, missed-charge recovery and wall-stun hits use the existing hurt response. A wall strike has a larger physical recoil, a short impact pause, the existing heavy stomp sound, camera feedback and a fading dust burst.

The walk and charge previews use the same registered offsets as the runtime sprite. GIF timing approximates the engine playback with integer ten-millisecond delays. Collision's preview repeats for review while the gameplay animation plays once. Frame consistency, foot contact and feel remain subject to Chase's in-game review.

Validation passed all 32 focused Snagback checks and all 174 complete Blue Shore checks at normal timing. The focused suite exercises HP loss through brace/charge armor, suppression of stagger/knockback/incoming-hit pause, direction commitment, physical wall recoil, effect cleanup, punish-window preservation, reset, lethal hits and actual Jump/Dash inputs. Standing in the charge path damages the actual player. The normal-timing suite passes the Momentum checks that earlier accelerated runs reported as failures. Shutdown resource warnings remain in Godot.

The five-second in-game recording and screenshots are in LocalOnly/Snagback/PolishV2. It was captured at 30 fps and 1.4 camera zoom, then inspected through Video Understanding frames. The recording contains no audio track. Impact audio uses the existing enemy_stomp_attack_heavy sound in the running game. The footage shows a level walk/run body, fast travel into the wall, a backward recoil and a held low crouch. Generated pose and foot-contact quality remains open for hands-on review.
