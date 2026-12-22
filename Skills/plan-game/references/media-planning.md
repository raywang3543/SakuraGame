# Media sources and production handoff

Prepare image, video and audio handoffs and tasks. Establish each item's role before source, method and acceptance. Implementation handles licensing, acquisition and production. For planning references follow the [concept art workflow](art-references.md#generate-concept-art). Specify 3D models per [GLB asset rules](art-references.md#3d-games).

Read preparation in the [media workflow](../../../Templates/style/docs/media/workflow.md) and [source and naming conventions](../../../Templates/style/docs/media/references/materials.md). For new assets use [asset planning](../../../Templates/style/docs/media/references/planning.md) to define specifications, references and dependencies by medium. For local drawing with `svg-make` or [Piskel MCP](art-references.md#2d-frame-animation), skip provider discovery for that step. Plan any externally generated source poses separately. For provider generation read [provider discovery](../../../Templates/style/docs/media/references/setup.md) and preparation in [task setup and tracking](../../../Templates/style/docs/media/references/jobs.md), then consult the linked provider documentation for request specifications. For candidates plan acceptance and version records per [inspection and adoption](../../../Templates/style/docs/media/references/inspection.md).

## Choose sources by purpose

1. Reuse suitable approved or existing project versions first. For real events, people, brands or known works record trustworthy primary sources and permissions. Mark examples used only for layout, mood or technical guidance as references.
2. Keep UI, text, logos, values, subtitles and simple geometry editable in-game. Consider layered stills, parallax, camera work and native animation for subtle changes. Plan animation or video for necessary continuous motion and specify what stills cannot convey.
3. Without suitable assets, favor original production or generation for focal characters, key art, complex materials, music and signature sounds. Favor lightweight cues, background geometry and live effects. Respect code-only or silent constraints and still specify backgrounds, feedback and silence checks.
4. Filter existing assets by subject, style, purpose and license. Check tile and sprite sheets against configuration, textures and animation references. List sources, formats, licenses, fit and missing files. Distinguish sourcing tasks from new production.

## Define requirements and order

- Use stable IDs, recognizable names and explicit purposes. Preserve names and suffix variants by scene, state, angle or transformation. For new names prefer the user's language choice, then project naming language or brief language, then UI language. Link features, scenes, quantity, format, specifications and acceptance. Record known paths or pinned versions and derivations for reuse.
- Specify subject, identifying features, action, references, composition, light, color, aspect and reserved space. Establish a master reference for recurring subjects. For continuous action at the same angle select a matching frame from the preceding shot. For cuts derive the first frame from the master. Plan first frame, starting action, margins and aspect together. Budget core visuals first, then decoration.
- Mark dependencies and parallel batches. Register existing key sources first. Sequence new work from master reference to candidates, acceptance, version pinning and integration. During implementation, produce candidates alongside independent rule scaffolding. Define integration milestones for combined batches.

## Capabilities, budget, and failure handling

- Before batching generated media check the currently visible read-only capability catalog for each medium, particularly background removal, music, effects and speech. Follow [audio planning rules](audio-planning.md) for methods and defaults. For other generation consider configured providers unless specified. Use only returned capability/model IDs. Distinguish listed capabilities, account access and unresolved execution or cost. Mark unavailable checks pending and finish planning.
- For paid work provide a batch table covering purpose, medium, count or duration, reference versions and derivatives such as first frames, verified provider and model, cost or uncertainties, approvals and retry limits. Produce within existing authorization and confirm additional permissions by batch. Track planning, authorization, generation and candidate acceptance separately.
- Make unclear capabilities, licenses and account access prerequisites. Offer alternatives requiring user selection. Record verifiable job or request IDs. On timeout or uncertain results hand off original IDs and parameters for lookup or resumption. Preserve usable versions and respect authorization for paid repeats.

## Candidate selection and evidence

Plan separate candidate and integration checks. Check image cropping, proportions, edges, legibility and shared style. Compare animation start, middle and end for identity, alignment, looping and extra tracks. Preview audio candidates during production. Record selected IDs or paths and specifications. Connect scenes or events, listen in-game per [audio planning rules](audio-planning.md) and log developer tests. Mark missing, unauthorized and unreviewed assets accurately.
