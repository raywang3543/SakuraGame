# Design specifications and production handoff

Connect rules, visuals, data and acceptance through one player decision. Choose genre-relevant content before structure and length. Give producers a short pitch covering audience, distinction, scale, biggest risk and validation order.

## 1. Design around the core choice

Show how a beginner understands the goal, acts, pays a cost, reads the result and decides again. Explain expert strategy changes. Describe session opening, development, ending, motivation to return, persistent and reset states and how long-term content changes decisions.

| Genre | Priority questions | Production evidence |
| --- | --- | --- |
| Real-time, action, racing, rhythm | When do inputs apply or cancel? How do players read results? | Input and feedback timeline, camera and distance scale, consecutive keyframes, recovery |
| Strategy, cards, turns | Why does order matter? How do effects resolve? | Turn order, valid targets, trigger priorities, stepwise resolution of two choices |
| Management, building, growth | When do bottlenecks appear? How does investment change returns? | Production, consumption, capacity, periodic balances, damping and extreme backlog scenarios |
| Puzzles, exploration, levels | How do players find clues? Can they get stuck or skip steps? | Spatial diagram, clue dependencies, solution, mistakes, resets and reachability |
| Narrative, relationships | Why choose? How do consequences emerge? | Dialogue samples, conditions, flags, merging branches, volume, endings and save/load tests |
| Multiplayer or asynchronous | Who owns state? How are conflicts, exits and rejoins handled? | Session state, visibility rights, sync order, reconnection and fairness tests |

Combine rows for hybrids. Add charts specific to unique mechanics. Omit absent metagame, payments, combat or networking.

## 2. Rules, content, and data

- Define each core system's purpose, entry, exit, preconditions, commands, transitions, timing, cost, conflict resolution, success and failure feedback, interruption and recovery. Cover edge cases such as refunds on cancellation and repeated inputs.
- Supply a launch inventory with IDs, roles, differences, unlocks, strategies, volume, assets, dependencies and completion. For repeated content include a full example, template, variant rules and item parameters. Identify outstanding text, levels and asset production.
- Tie worldbuilding to play and art. Include period, conflict, scene logic, motivation, terminology, narrative pacing and samples as needed. Keep essential visual meaning for abstract games.
- Give each entity a stable ID. Use editable UTF-8 TSV, CSV or JSON and a dictionary of types, units, ranges, defaults, nulls, enums, foreign keys, sources and versions. Derive text and diagram values from shared configuration.
- Specify variables, precedence, rounding, caps, stacking, random distributions and time units. Compare two paths from one start with intermediate values, outcomes and opportunity costs. Check extremes, boundaries, unreachable states, infinite profit and dominant solutions. Document samples and assumptions and provide simulation seeds or reproduction steps.
- Independently recalculate a key result from configuration. For qualitative games verify branch entry and exit, visible information and restored save results.

**Example**. For immediate delivery versus waiting for a premium, fix orders, inventory, capacity and deadline. Show daily revenue, slots taken by new orders, overflow and losses for both paths. Test event ordering at the deadline. Align the order timer, warehouse values, sound, configuration and test case at that instant. Choose a similarly testable question for each project.

## 3. Art and sound

Set target devices and framing, perspective, camera range, subject size, depth layers, materials, values, palette, contours and information hierarchy. Translate visual principles from references into original work. Show typical play followed by peak information load. Keep camera, positions and identities consistent across a sequence except for actual changes.

| Artifact | Visible or measurable details |
| --- | --- |
| Direction and target images | Style and palette boundaries, display scale, subject, targets and visible information |
| Scene or level drawings | Composition, spatial logic, dimensions, traversal, interaction, layers, occlusion and details |
| Character, prop, icon or part sheets | Recognition at scale, variants, states, anchors, layers and reuse |
| Action sequences and effects | Before, action and response with duration, position, occlusion and end conditions |
| UI mockups | Real copy and values, key controls, selected and disabled states, layout and safe areas |

Use available drawing tools for real images. Keep precise text, numbers, routes and states editable. Retain original dimensions and figure IDs. Check readability at device size and keep decoration clear of play. Distinguish concepts, technical drawings, stills and production assets. When blocked provide a usable layout or specification, label the substitute and explain gaps.

Plan music mood, tempo, timbre, loop points and transitions by phase. Specify events, triggers, concurrent priorities, attenuation or mixing, mute and visual alternatives for ambience, interaction, action and voice. Label samples by duration and use. List asset IDs, placement, quantity, size or duration, format, variants, reuse, owner, production requirements, acceptance and permitted uses. Separate internal references from deliverables.

## 4. UI, input, and continuity

Diagram first launch, core experience, results, exit and return. Show screen entry, visible information, controls, states, transitions, back navigation, empty and disabled states and error recovery. Identify what must survive saves, interruptions and reentry.

Tabulate command, device inputs, context, trigger, feedback, cancellation and conflicts. Specify platform timing, movement thresholds and priority. Check intent across supported devices, accidental touches, occlusion, scaling, legibility and accessibility alternatives. List only supported devices.

## 5. Production and business assessment

Link gameplay, drawings, configuration and tests to tasks. List role, dependencies, inputs, outputs, effort range and basis, and completion criteria. Reconcile asset counts times unit effort with totals. Separate person-days from calendar time and account for parallel work, dependencies, outsourcing, integration and rework. State currency, rates, inclusions and uncertainty.

Give deliverables, performance targets, validation and stop conditions by phase. Prioritize cuts for constrained resources with savings and experience costs. For distribution or sales specify channels, price assumptions, player value, risks and validation. Separate market evidence from forecasts. Avoid guarantees on sales, retention or device performance.
