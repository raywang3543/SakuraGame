> See [reference sources and licenses](../../../../../Skills/plan-game/references/art-references.md#参考库索引与来源).

# Procedural motion for creatures and machines

Use these phase and joint patterns for creatures and machines. Follow [3D animation](game-3d-animation.md) for both humanoids and other actors. A single moving part can use a local transform in `engine3d`. Drive procedural joints with [GameAnimation3D](../../../../../Books/packages/GameAnimation3D.md) in Dart.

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
- Sample `Motion3D` at normalized phase. For the formula below use `t / T = phase` and convert degrees to radians. Write local values for this sample so the previous frame cannot accumulate drift.
- For flexible tails, tentacles and cloth, check skin weights on the exported GLB through a full bend. Inspect compression, twisting and the connection to the body.

## 2. Locomotion Recipes (`angle(t) = A * sin(2π * t / T + φ)`)

Evaluate from game time (so pauses/slow-mo work) and scale gait amplitude smoothly by continuous speed rather than snapping between states. Keep gameplay authority in rules/physics — animation is presentation only.

| Creature | Skeleton | Locomotion formula |
|---|---|---|
| Winged (dragon, bird) | spine + 2-segment wings + tail | Wings ±35–45°, outer lags inner by 0.15–0.25 cycle; body bobs counter-phase to downstroke; tail wave |
| Quadruped (wolf, dog) | spine + neck/head + 4× 2-seg legs + tail | Diagonal pairs in counter-phase (LF+RH φ=0, RF+LH φ=π); half-amplitude lateral spine sway |
| Hexapod (insect) | thorax + 6 legs | Alternating tripod: {L1,R2,L3} φ=0, {R1,L2,R3} φ=π |
| Octopod (spider) | cephalothorax + 8 legs | Two counter-phase tetrapod groups; adjacent legs offset by π/4 |
| Serpentine (snake) | 8–12 spine segments | Traveling wave `φ = i * 2π/N`, lateral ±20–30°, amplitude grows toward tail |
| Aquatic (fish) | spine + fins | Rear-weighted traveling wave; fins counter-flap at 2× frequency |
| Slime / blob | none or 1 root | Volume-preserving squash/stretch: `sz = 1 + A*sin(ωt)`, `sx = sy = 1/sqrt(sz)` + synced bounce |

Idle for any creature: subtle breathing (`±2–4°`, ~4 s cycle), slow head sway, gentle tail/wing micro-wave.

## 3. Visual QC & Rigged Non-Humanoid GLBs

- Verify motion in playtesting using a burst of 4 frames 110 ms apart labeled `gait` (or non-uniform phase samples `0.0, 0.23, 0.41, 0.68, 0.87` so captures do not alias the period) to confirm phases differ and joints stay connected.
- For a supplied or generated rigged GLB follow [animated GLB checks](../../../../../Skills/implement-game/references/assets.md#animated-glb-checks) and verify contacts, timing and recovery in the running game.
