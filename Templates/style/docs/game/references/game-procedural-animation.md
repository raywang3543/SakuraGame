# Procedural motion for creatures and machines

For creatures and machines, choose the [motion source](game-3d-animation.md#choose-the-motion-source) first. Use the following hierarchy and phase examples for linked joints driven by [GameAnimation3D](../../../../../Books/packages/GameAnimation3D.md). The formulas are starting points for motion design.

## 1. Joint hierarchy and skinning

```
actor (unbound Node)  ← world position and facing
 └ body (bob)
    ├ chest → neck → head
    ├ tail_0 → tail_1 → tail_2 → tail_3
    ├ wing_L_inner → wing_L_outer   (and R)
    └ leg_LF_upper → leg_LF_lower   (×4)
```

- Place the local origin of each joint at its pivot. Offset the mesh below it. Bind the named joints with `SceneRig3D.bind` and apply rotations relative to the rest pose. Share immutable mesh data where supported and keep joint transforms independent per actor.
- Sample `Motion3D` at normalized phase. In the formula below use `t / T = phase` and convert angles from degrees to radians. Compute each offset from the intended reference pose to avoid accumulating drift.
- For flexible tails, tentacles and cloth, check skin weights on the exported GLB through a full bend. Inspect compression, twisting and the connection to the body.

## 2. Locomotion Recipes (`angle(t) = A * sin(2π * t / T + φ)`)

Use game time for pauses and slow motion. Vary amplitude smoothly with speed. Keep phase continuous when changing the period. For feet in contact with the ground, compare displacement against actual travel and adjust support duration.

| Creature | Skeleton | Locomotion formula |
|---|---|---|
| Winged (dragon, bird) | spine + 2-segment wings + tail | Wings sweep 35–45° each way. Outer joints lag by 0.15–0.25 cycle. Add counter-motion in the body and a trailing tail wave. |
| Quadruped (wolf, dog) | spine + neck/head + 4× 2-seg legs + tail | Diagonal pairs in counter-phase (LF+RH φ=0, RF+LH φ=π). Try half-amplitude lateral spine sway. |
| Hexapod (insect) | thorax + 6 legs | Alternate {L1,R2,L3} at φ=0 with {R1,L2,R3} at φ=π. |
| Octopod (spider) | cephalothorax + 8 legs | Alternate two groups of four. For a ripple gait instead offset adjacent leg phases by π/4. |
| Serpentine (snake) | 8–12 spine segments | Traveling wave `φ = i * 2π/N`, lateral ±20–30°, amplitude grows toward tail |
| Aquatic (fish) | spine + fins | Use a rear-weighted traveling wave. Try fin counter-motion at twice the frequency. |
| Slime or blob | Body pivot | For a vertical scale `sz = 1 + A*sin(ωt)` with `0 ≤ A < 1`, set `sx = sy = 1/sqrt(sz)` to preserve volume. Keep the base planted. |

For idle motion try a small breathing cycle, a slow head turn or a ripple near the tail. Choose amplitude and period from body mass and resting behavior.

## 3. Inspect a cycle

- Inspect different phases, for example `0.0, 0.23, 0.41, 0.68, 0.87`, so repeated samples do not hide oscillations. Inspect consecutive frames at release and landing. Follow the [in-game motion checks](game-3d-animation.md#verify-motion-in-play).
- Compare each segment with its parent during the fastest turn. A displaced joint suggests a pivot or hierarchy error. A planted foot that drifts suggests a mismatch between gait phase and ground speed.

## Dynamic bones and ragdolls

Use authored waves for repeating motion. For motion that must respond to acceleration, use [GameAnimation3D](../../../../../Books/packages/GameAnimation3D.md#constraints-and-dynamics) after animation and contact correction. Use metres, seconds and radians. Update the actor transform before solving so a moving attachment has inertia.

- Start with the attachment and one trailing chain. Increase stiffness for faster return, damping for less overshoot and gravity for sag. Limit swing at each link. After a sharp turn the tips should lag, then settle without stretching. Inspect sudden reversal, crouch and stop.
- Fit sphere or capsule proxies to the chest, hips and limbs. Bind moving proxies to the corresponding joint. Cover the visible thickness with particle radii and place enough joints to avoid long links crossing thin objects. Check overlap from the side and back at maximum bend. Use planes for floors.
- For a ragdoll, choose one connected subtree, put mass at joints and simulate its root as well as its limbs. Compare a central hit and an off-centre hit. Check branching shoulders and hips, floor contact, settling and a blended return. Use engine rigid bodies when props must receive an equal reaction.
- Compare the same motion at 30, 60 and 120 Hz, with a pause, long frame, teleport and restart. Keep a separate simulation per actor and remove stale velocity on discontinuities. Check the largest visible crowd before reducing detail.
