# Blue Wing timed route

Tested the integrated Godot 4.8 Mono working tree at 030f099a with AB, normal enemy spawns and solid ledges. Both B+C and the original painted collision awarded Balance at 100 HP. The B+C Vulkan recording and both headless replays agreed on these times. A scripted run establishes reachability. It does not estimate how long a new player will take to discover the route.

| Event | Tick | From first input | Trial remaining |
| --- | ---: | ---: | ---: |
| Upper ceiling (3) | 871 | 14.52 s | 45.00 s |
| East wall (2) | 1355 | 22.58 s | 36.93 s |
| Lower basin (1) | 1914 | 31.90 s | 27.62 s |
| Balance awarded | 1916 | 31.93 s | 27.62 s |

## Route

1. Start just inside the Blue gate. Jump, rising slash, grapple the first shelf lip and mantle. Zigzag up the middle shelves to the small shelf on the left. Allow about four seconds for action points to recover here. This is before the trial clock starts.
2. Jump from the right edge, rising slash, then air jump. Steer right briefly to catch the left end of the long upper bridge. Climb up. Jump and rising slash to reach the ceiling button. Use Interact.
3. Drop right, drift back left between shelves and air jump onto the small landing to the east. Cross the ridge and run down to the east wall. Use Interact.
4. Double back left, rising slash and air jump to mantle the shelf near the east wall. Jump and rising slash left over the crest. Roll left and jump out past the low floating island. Drop beside it and turn right to Interact at the basin.

## Garden retest

The garden and the original painting both passed the headless replay at the times above. The rendered garden run also finished at 100 HP with no out-of-bounds ticks. The 60 fps garden video uses a separate local frame writer. The timings and recording details below describe the earlier baseline.

- The garden shortens only the left end of the high bridge by 44 units. Releasing right at tick 729 now works. Holding it until 739 also works. Release earlier on the next jump at tick 833 to compensate for the new mantle position. The replay handles the difference between versions.
- Fix 510ec54d makes the button acknowledge a grapple hit. A separate live hook run on the original B+C bridge hit the ceiling button at tick 865, started the timer and entered retraction with no invalid bool call.
- Eight capture stops grounded the player in Blue. All 39 underside rays, movement, button clearance, roaming and reload checks passed.

## Baseline findings before the garden

- The timed portion took 17.38 s. Keep the 45 s for now. Starting low would put the hardest ascent on the clock.
- The left end of the upper bridge is unforgiving. On B+C, ending right input at tick 728 caught the edge. At 729 (four ticks later than the recorded route), the player hit the underside and fell back to the middle ledge, roughly 1,276 units below the intended landing. This is specific to this jump path. Try moving only the left end of the bridge 35 to 50 units right and retest the approach.
- The painted mantle leaves the player about 18 units farther right. The unadjusted B+C run-up missed the jump. Starting that run-up two ticks later worked. All other inputs are identical.
- A separate grapple test triggered the ceiling button and then raised an invalid bool constructor error. BaseGloves._notify_grapple_collider casts the result from BlueWingButton.activate_from_grapple, which returns void. The successful runs used Interact on all three buttons. No gameplay changes were made.
- For a later art pass, keep the slate inside the brass contour. Try selective yellow-green ferns, tiny flowers, a static rear layer and short responsive tufts in front. Test a 2 to 3 screen pixel overlap of the boot soles at gameplay zoom using the foreground lip. Keep collision and takeoff edges readable.

## Reproduce

From the integrated checkout in a fresh PowerShell session, run the following. Each process uses its own disposable profile. Remove `--headless` to watch the replay. Keep the game window free from other input.

```powershell
$godot = '..\Godot48Evaluation\Godot_v4.8-stable_mono_win64\Godot_v4.8-stable_mono_win64_console.exe'
foreach ($style in '--masonry', '--painted') {
    $env:BLUE_TRIAL_DIR = (New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([Guid]::NewGuid().ToString()))).FullName
    New-Item -ItemType File "$env:BLUE_TRIAL_DIR/blue-trial.marker" | Out-Null
    $env:APPDATA = $env:BLUE_TRIAL_DIR
    $env:LOCALAPPDATA = $env:BLUE_TRIAL_DIR
    $env:THREADBOUND_ISOLATED_DEMO_TEST = '1'
    & $godot --headless --fixed-fps 60 --audio-driver Dummy --script res://docs/verification/blue-masonry/replay.gd -- --no-debug-feedback $style
    if ($LASTEXITCODE -ne 0) { throw "Route failed $style" }
}
```

The [replay](replay.gd) sets the gate spawn before the scene enters the tree and skips the tutorial through the trial setup. It disables the trial's viewpoint jumps. After setup it uses Godot input actions and reads button signals and DemoProgress. No position writes, recovery warps, free action points, timer edits or invulnerability were used during traversal. It checks for unusually large movement outside native ledge hangs and climbs. B+C registered one physics tick outside the room contour on the descent (0.017 s against a 0.15 s recovery delay). The painted run registered none.

The recording samples every other rendered frame at 60 Hz for a 30 fps silent video. The replay script omits the frame writer. The headless engine logged the player shader sampler diagnostic and the engine reported resource cleanup warnings at exit. Check for three BUTTON events, BALANCE, COMPLETE true and exit code 0. This test covers the gate through the award, excluding hub entry, the return trip and other button orders.
