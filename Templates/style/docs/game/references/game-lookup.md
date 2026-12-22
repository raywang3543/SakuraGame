# Research a design or implementation question

Follow [research before finalizing](../../../../../Skills/plan-game/references/design-workflow.md#2-research-before-finalizing) for when to search, where to record findings and how to proceed with incomplete evidence. Start with a decision the result could change. Simple, self-contained choices can use existing evidence.

| Trigger | Question to resolve | Evidence to seek |
| --- | --- | --- |
| Named reference or distinctive genre | What creates recognition and how does the player read the next move? | Observe layout, occlusion, viewpoint and timing. Separate visible behavior from inferred rules. Design an original expression of the mechanic. |
| 3D controls or physics | What happens on wall contact, a slope, drift release or a quick change of aim? | Compare contact normals, tangential motion, input curves and transition conditions at matched time steps. |
| 2D movement or stacking | What gives a jump tolerance, or keeps a resting stack stable? | Check gravity, input buffering, contact resolution and world units against a small reproducible case. |
| Generated puzzles or maps | How is a valid solution or connected route guaranteed? | Look for a constructive argument, reverse generation, solver checks and counterexamples. Verify the actual generated state. |
| Engine capability | Does the selected package support the requested behavior on the target device? | Check the selected package version, public API, [plugin guides](../../../../../Books/packages/) and local examples. Verify uncertain behavior against the matching Flutter, Flame or Flutter Scene version. |

## Turn observations into a check

For a kart drift, separate entry speed, steering input, lateral slip, exit condition and recovery time. Distinguish measured values from initial tuning estimates. Compare the same turn at two update rates with and without the drift input. A source describing a different coordinate convention needs an explicit conversion before comparison.

Use read-only research to understand mechanics and design. Record source, scope, observed behavior, adaptation and remaining uncertainty. For images and examples follow [reference registration](../../../../../Skills/plan-game/references/art-references.md#documentation-and-citations). For requested model acquisition follow [model sourcing](game-model-sourcing.md). Keep reuse rights separate from observations.
