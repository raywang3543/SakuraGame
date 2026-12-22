# Character, controls and camera

Choose the profile that matches the interaction in each state. A real-time game may also have a discrete equipment screen. Record the primary profile in the [core design](../../../../../Skills/plan-game/references/plan-contract.md#game-designmd) and map each promised input method through the [control tables](../../../../../Skills/plan-game/references/plan-contract.md#ui-control-mappings). Use [GameInput](../../../../../Books/packages/GameInput.md) for input adaptation.

| Profile | Useful for |
| --- | --- |
| [discrete-ui](#discrete-ui) | Cards, tiles, turn choices and drag targets |
| [realtime-2d](#realtime-2d) | Moving, aiming, jumping or stacking in a plane |
| [realtime-3d](#realtime-3d) | Traversing, driving, flying or aiming in depth |

## discrete-ui

- Distinguish selected, available, obstructed and hidden objects at peak density. Leave enough of a partly covered tile visible to infer its role. Keep truly hidden information concealed.
- Place related costs, capacity and consequences where the player makes the choice. Use the [permitted interface](../../../../../Books/QualityStandards.md#clean-gameplay-visuals) and check the smallest supported view with the longest labels.
- Define focus order, preview, commit, cancel and invalid-drop behavior. Verify that a double tap or a second pointer cannot commit twice. Check cancellation when the pointer leaves the playfield or focus changes.
- For a board without an avatar, verify the affected cell, remaining moves and resulting board. Compare the same move using every selected input path.

## realtime-2d

- Define the collider, visible outline, floor contact and camera lead separately. Match forgiving regions to the action. Check narrow platforms, high speeds, moving surfaces and corner collisions.
- Use [starting values](../../../../../Skills/plan-game/references/mechanics.md#controls-camera-and-space) for jump grace and buffering where relevant. Test a press just before landing and just after leaving a ledge. Compare short and long holds.
- Define how opposing directions combine. Preserve held modifiers while directions change. Clear held input on focus loss or cancellation. Decide whether a pause consumes queued actions.
- Repeat a route at different display rates. Compare travel distance and collision results. Inspect sprite anchors, edge visibility and warnings at the intended scale.

## realtime-3d

- Size passages from the actor, gear and camera envelope. Test walking, jumping, flying and vehicle movement independently. Check wall sliding, slope limits and unintentional climbs. Keep positions and velocities finite during spawning and knockback.
- Damp the follow point and camera rotation. Test a reversal under a low ceiling, crossing an opponent at close range and backing into a corner. Pull the camera clear without exposing the backs of walls. Recheck framing on resize and in each planned orientation.
- For guided aim or steering, define acquisition, release and recovery. Compare valid targets at the edge of range, behind cover and on different elevations. Keep hit decisions in the simulation.
- Use [environment checks](game-3d-environment-modeling.md) for traversal, [motion checks](game-3d-animation.md#verify-motion-in-play) for actors and [device-specific checks](../../../../../Skills/plan-game/references/acceptance.md#on-device-xr-testing) for XR. Resolve uncertain physics through [targeted research](game-lookup.md).
