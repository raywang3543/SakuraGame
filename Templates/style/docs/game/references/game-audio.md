# Audio design and listening

Use [audio planning](../../../../../Skills/plan-game/references/audio-planning.md) for source selection, naming, prompts and the library track. Map each cue to a player action or scene change. Include approved silence and music-free scenes. Preserve the [mandatory package requirements](../../../../../Skills/plan-game/references/plugins.md#mandatory-plugins) for every game.

## Music with a shared theme

For a new series, an existing master or a scene variation, start with [series production](game-music-series.md). Follow the guide for the current stage and the project's approved musical decisions. **Listen to the actual audio and give specific feedback during analysis and after every render under review.** A series work cannot pass [listening review](game-music-review.md) without both.

## Build a scene mix

| Layer | What to design | What to hear in play |
| --- | --- | --- |
| Music | Choose tempo, pulse, instrumentation, rests and a loop boundary that fits the action. Leave space at the pitch and rhythm of important cues. | A natural return across the seam, clear changes of tension and no accumulating beat drift. |
| Action effects | Give each family a recognizable attack, body and tail. Use a short transient for selection, a resonant body for impact and a controlled decay for distance. | Repeated actions stay distinct without harsh peaks. A confirmed hit sounds different from a miss. |
| Warning and speech | Establish priority, interruption rules and space around the key syllable or warning onset. Use consistent voice identity. | The warning remains intelligible during the busiest moment. Pair it with an appropriate visual signal for muted play. |
| Ambience | Match texture and density to location. Vary spacing without competing with timing-critical sounds. | Movement between areas changes the perceived space without abrupt cuts or doubled loops. |

For a rapid pickup chain, try a short rising motif and a reset after a gap. Limit repeated low-priority tails before raising the warning gain. When a major cue is masked, briefly reduce the competing layer and listen through its recovery. Check this at ordinary listening volume and again near the busiest encounter.

## Produce and integrate

Follow [music and sound effects](../../../../../Skills/implement-game/references/assets.md#music-and-sound-effects) for reuse and production with [audio-make](../../../../../Skills/audio-make/SKILL.md). Register final files through [GameAsset](../../../../../Books/packages/GameAsset.md#organize-and-bundle-assets). Map catalog IDs to [GameAudio](../../../../../Books/packages/GameAudio.md#playback-and-mixing) cues. Decide which effects can overlap, which one wins at capacity and when a track should continue, crossfade or restart.

For [adaptive music](../../../../../Books/packages/GameAudio.md#adaptive-music), register aligned stems as an `AdaptiveMusicCue`. Let the game select a preset and call `setStemMix` when the state changes. Verify that silent stems rejoin on beat, including after a seek or a loop. Try the [six-stem example](../../../catalog/briefs/apidemo/lib/adaptiveMusic/README.md).

Follow [session handling](../../../../../Books/packages/GameAudio.md#enable-audio-and-manage-sessions) for user activation, suspension, recovery and disposal. Exercise mute during a transition, restart during a long tail and resume after focus loss. A failed load should preserve playability and surface enough information for diagnosis.

## Listen to the result

Use the [scene recording plan](../../../../../Skills/plan-game/references/audio-planning.md#audio-acceptance), [developer checks](../../../../../Skills/implement-game/references/acceptance.md#in-game-audio-tests) and [independent listening procedure](../../../../../Skills/review-game/SKILL.md#firsthand-listening). Match cue onset, overlap and decay to recorded inputs. Listen through natural seams and recovery. For intentional silence confirm that the recording channel works. Apply the [audio criteria](../../../../../Books/QualityStandards.md#audio-scoring-and-disqualification-criteria) to each major scene.
