# Review the gameplay view

Use this guide for visual diagnosis during planning, development and review. Apply the [formal scene scoring criteria](../../../../../Books/QualityStandards.md#art-scoring-and-disqualification-criteria) to the current build. The [review procedure](../../../../../Skills/review-game/SKILL.md#review-procedure) governs independent evidence, the other required checks and the verdict.

## Select comparable views

For each major scene choose the first playable view, a representative action, the densest state and recovery. Include the camera directions and devices in the plan. Use matching viewpoints and lighting for comparisons. Capture motion through contact or interruption. Inspect the frame at normal play size before enlarging details.

## Diagnose what players see

| Question | Evidence and likely cause |
| --- | --- |
| Where does attention go first? | Compare the subject, goal and nearest hazard in the first frame and at peak density. Check [shape, contrast and lighting](game-stylization.md) if a background detail wins. |
| Do adjacent assets belong together? | Inspect the player beside held gear, a major obstacle and a landmark. Compare outline, surface detail and edge treatment. For 3D use [model checkpoints](game-3d-model-review.md#production-checkpoints). |
| Does depth remain readable? | Compare occlusion and scale in near, middle and distant layers. Move through the scene. Look for seam flashes, repeated props, floating bases and sudden detail changes. |
| Does the material hold up? | Compare light and shadow, stable and moving highlights and transparent boundaries. Isolate [surface response](game-3d-materials.md#5-review-the-finished-material) or [texture seams](game-textures.md) before changing the lighting. |
| Is the action continuous? | Replay start, contact, cancellation and recovery. Check [sprite anchors](game-2d-animation.md#verify-the-delivered-motion) or [3D motion](game-3d-animation.md#verify-motion-in-play). Confirm effects leave the next decision visible. |
| Does the camera help the player? | Follow reversals, tight spaces, resize and rapid transitions. Inspect [camera clearance](game-3c-modules.md#realtime-3d), horizon stability and target framing. |
| Can players use every permitted control? | Check [approved UI](../../../../../Books/QualityStandards.md#clean-gameplay-visuals) in each state. Inspect long labels, focus, touch clearance, safe areas and overlapping effects at peak density. |

## Isolate the stage responsible

A suit of armor that looks detached during a turn can have three different causes. Check the static fit first. If it holds, compare the parent joint and attachment offset at the end poses. If both endpoints hold, inspect intermediate frames for a competing layer or a late constraint update. Retest the same turn at gameplay distance with the rest of the scene active.

## Record and retest

Record scene, build, viewpoint, action, frame or timestamp, expected result, observation and impact. For each defect identify the earliest responsible stage. Repeat the original shot and affected neighboring actions after a fix. Compare normal load, peak load and recovery. Use [developer comparison](../../../../../Skills/implement-game/references/acceptance.md#compare-in-game-visuals) for iteration and [verification decisions](game-gates.md) for evidence gaps.

For an explicitly requested playable ad, use the [ad checks](game-playable-ad.md#review-the-ad) in addition to the scene criteria. For sound use [in-game listening](game-audio.md#listen-to-the-result). For gameplay, controls, performance and release requirements follow the [acceptance checklist](../../../../../Skills/review-game/references/checklist.md).
