# 2D sprite animation

Start from the approved action, camera and [art direction](game-stylization.md). Follow [2D asset selection](../../../../../Skills/plan-game/references/art-references.md#2d-games) for formats, reuse and production methods. For pixel art assess [sprite stacking](../../../../../Skills/plan-game/references/art-references.md#sprite-stacking-in-2d-pixel-art-games) first.

## Choose the representation

| Motion | Useful approach |
| --- | --- |
| A sign swings, a wheel turns or a panel slides | Separate parts at their pivots and animate their local transforms in Dart. Specify the rest position, limits and easing. |
| A character changes silhouette | Draw or generate aligned key poses from the same reference. Add breakdowns for weight transfer, impact and recovery. |
| A vehicle changes direction or pitch | Evaluate the top-down footprint and height data against the stacking rules. Check clearance and independent parts at every required angle. |
| A complex motion needs many changing contours | When the approved method uses video, extract selected frames into a sheet during production. |
| A brief sparkle, trail or pulse | Compare a small frame set with time-driven particles or a shader at peak density. |

For conventional art, reuse suitable approved sources or work from the specified concept crops. When the [2D selection rules](../../../../../Skills/plan-game/references/art-references.md#2d-games) call for `svg-make`, follow the [SVG and PNG workflow](../../../../../Skills/implement-game/references/assets.md#create-2d-images-with-svg-make). Keep editable inputs in the production workspace. Drive the final exported parts and frames from game state.

## Design a pose sequence

Mark the reference point, facing, contact phase, frame duration and loop or final pose. Keep the complete silhouette inside a common canvas with room for the widest pose. For a walk, compare left contact, compression, passing pose and right contact. For a strike, reserve time for anticipation, a clear contact frame and a readable recovery.

Choose timing from the action. An economical pixel walk might begin with 8–12 frames at 8–12 frames per second. A larger painted character can use more intermediate poses. Change exposure times to strengthen the contact or settle. Advance by elapsed game time and check animation against actual movement speed.

## Edit pixel sequences in Piskel

Follow the [selection rules](../../../../../Skills/plan-game/references/art-references.md#2d-frame-animation) and [Piskel MCP workflow](../../../../../Skills/implement-game/references/assets.md#2d-frame-by-frame-animation-with-piskel) for changing pixel silhouettes. Draw directly or import aligned frames. Compare adjacent poses with onion skin and inspect the full strip with `preview`. Hold a planted foot in place relative to the ground as the body moves. Reserve repeated frames for deliberate holds.

Piskel uses one FPS and converts imported pixels to binary alpha. Keep soft edges in a workflow that preserves them. Compare the exported sequence with the game at actual speed, including the last-to-first transition for loops. Test one-shots through their exit state.

## Extract frames when video is the source

1. Use a clear key pose at the correct scale. Keep framing, background, facing and camera fixed unless the action requires a turn. Request one action and preserve any held prop. Choose a key color absent from the subject if transparency needs extraction.
2. Inspect beginning, middle and end. Reject clipping and unintended camera motion. Compare a low-resolution sequence to find a complete cycle, then decode the selected frames at delivery resolution. Compare position and direction at the seam and remove a duplicated endpoint only for loops.
3. Extract alpha per frame. Clear enclosed holes, remove color spill and preserve designed edge softness. Inspect hair, thin equipment and gaps between limbs against contrasting backgrounds.
4. Compute a common crop from the union of visible bounds. Preserve authored offsets inside uniform padded cells with a stable pivot. Record grid order, dimensions and timings. Use nearest-neighbor sampling for pixel art.

## Verify the delivered motion

Follow [asset integration](../../../../../Skills/implement-game/references/assets.md#runtime-integration) and the [2D host guide](../../../../../Books/packages/engine2d.md). Inspect the packaged animation at play size during start, loop, interruption and restart.

| Symptom | First check |
| --- | --- |
| Stationary feet bounce | Compare the crop, ground anchor and cell offset across frames. |
| A loop pauses for a beat | Compare endpoint duplication, frame durations and the wrap index. |
| Pixel edges shimmer | Check sampling, nonintegral scale and camera alignment. |
| A colored fringe appears | Examine the matte and spill around the silhouette before compositing. |
| The attack and consequence disagree | Align the visible contact with the simulation event under different display rates. |
