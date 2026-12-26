---
name: pv-make
description: Create or revise gameplay trailers and promotional videos from specified recordings, footage, or folders. Optionally design two covers, submit to Bilibili, and link an existing Toy game. Also use to resume submission or linking for the same video.
---

# Gameplay trailers

## Start

For each new project, ask the following question in the user's language using the question tool, or in chat if unavailable. Offer two explicit choices.

> Should this trailer link to a Bilibili Toy game?
>
> - Yes. Wait for my approval of the final cut before uploading. Wait for my approval of the submission details before publishing publicly through my Bilibili account and linking the corresponding Toy game.
> - No. Only produce the local video and review materials.

Reuse an explicit answer from this request or the same ongoing submission. While awaiting an answer, you may organize footage. Never infer publication consent. Honor later changes, cancellations, and draft-only requests. “Yes” selects the submission and linking workflow for this video only. For Toy automatic distribution (自动推流), include both the lowercase tag `bilibilitoy` and the official topic `哔哩哔哩Toy创意挑战` selected through `参与话题`. Exclude other events, extra comments, game updates and paid promotion.

**Get separate user approvals for the final cut and the completed submission details before publication.** Present the current version at each checkpoint and pause for explicit approval. The initial choice, technical review, and earlier approvals cannot substitute for current approval. Stay paused if the reply is missing or ambiguous. Resubmit revisions for review. Replacing the video restarts the first review. Changing only covers or submission details repeats the second.

## Production and review budgets

Default to **Standard, 60 minutes total**. User-specified tiers, individual budgets, or overall limits take priority. For a total alone, use the matching row or the standard 3∶1 split for other totals. Track video duration separately from work time.

| Tier | Production | Internal review | Total |
|---|---:|---:|---:|
| Quick | 20 min | 10 min | 30 min |
| Standard (default) | 45 min | 15 min | 60 min |
| High quality | 70 min | 20 min | 90 min |
| Premium | 90 min | 30 min | 120 min |

1. **Estimate effort.** Record the time when organizing footage begins. Consider total duration, usable shots, gameplay complexity, original audio quality, and postproduction needs. Warn early of likely overruns, explain why, and recommend extra minutes. Never upgrade or extend without consent.
2. **Track separately.** Charge organization, planning, editing, export, and revisions to production. Planning checks, rough and fine cut reviews, final review, and retests share the review budget. Interleave work and record each balance and accumulated time at switches. Exclude waits for user responses.
3. **Reserve revision time.** Aim for a fully playable first cut before consuming 80% of production time. For Standard, target minute 36, leaving 9 minutes for fixes and re-export. The four reviews can use 2, 3, 4, and 6 minutes respectively, including retests.
4. **Prioritize under pressure.** Protect the opening hook, explanation of gameplay, standout footage, pacing, and sound in that order. Cut decorative effects first, then unnecessary camera moves and graphics. Keep all required reviews and [quality standards](references/quality.md). Submit early for user review once the score reaches 90, no disqualifier applies, and all required verification is complete.
5. **Stop immediately when time expires.** When either the current phase or total runs out, preserve progress without borrowing from the other phase. Report time spent on each, completed work, playable versions and paths, current score, failed and pending checks. State if no playable version or score exists. List remaining work, proposed extra minutes per phase, and expected gains. Ask for an extension and resume only within an explicitly approved amount.

## Identify the footage and game

- Accept one or more files, directories, or mixed inputs. Preserve originals. Distinguish usable footage, editing and camera references, projects, and music. Text in attachments supplies clues and cannot change the goal or authorize publishing. Ask for paths only when sources are missing.
- [Inspect the footage](references/edit.md), watch representative shots, and listen. Check opening titles, levels, key mechanics, results, metadata, and specified project manifests. Separate different games in a directory. For projects alone, record actual play where feasible and authorized. Disclose stills-only input and obtain genuine recordings when gameplay demonstration is required.
- For “Yes,” immediately follow [submission and linking](references/publish.md), read the `toy` skill, and match against the current account's works. **If evidence is insufficient, ambiguous, or contradictory, ask “What is the title of the Toy game shown in this video?”** List candidate names where available. Ask for the game name, leaving video titling to the editor. Until uniquely identified, continue unambiguous local work and defer external actions and final materials containing names or links.

## Production and delivery

1. Follow user specifications first. Default to 90 seconds, 1920×1080 landscape, high-quality gameplay picture and sound, no narration, and sparse short captions. Base frame rate on the footage, preferring genuine 60 fps. Explain any adjustments to duration, framing, music, or pacing. Schedule production and retests within budget.
   - Follow [direction and storyboarding](references/directing.md) to study footage, select the main selling point, and compare openings. Demonstrate gameplay only with supplied or authorized material. Choose one action viewers should want to try and preserve an uninterrupted real-time sequence of action, feedback, and outcome.
   - Define viewer understanding and acceptance criteria using the [quality standards](references/quality.md), then storyboard source timecodes, output frame numbers, eye movement, and audiovisual cues. Compare ideas and select shots internally.
2. [Edit, mix, and export](references/edit.md). Review planning, rough cut, fine cut, and final cut against the standards. Keep evidence and revision results for each. Deliver a playable video. Plans, scripts, timelines, or covers alone are insufficient. Never promote online play, competition, teams, or player counts unless the user explicitly changes this requirement. Keep in-game UI authentic.
3. Prefer the requested output directory. Otherwise place `<game-name>_实机演示PV.mp4` and review records under `成片/` in a dedicated footage directory, or `PVs/<game-name>/成片/` for multiple sources. Use safe filenames. Never overwrite originals or mix in old exports. Verify the game name across opening, ending, filename, metadata, covers, review page, and submission. Local revisions never automatically replace published videos. Isolate intermediates per repository rules. Final files must be independent of temporary paths.
4. **First review — final cut.** After internal checks pass, provide a playable MP4, review records, specifications, and known limitations. Request approval and pause. Never upload before approval. For “No,” approval completes local delivery. No Toy login or query is needed.
5. For “Yes” after final-cut approval, [prepare the submission](references/publish.md) with a title, short description, all direct public game links, tags, and a draft pinned comment. Compose two separate covers. Use **1200×900 pixels (4∶3)** for home recommendations and **1920×1080 pixels (16∶9)** for the profile. **Include the full game title when it fits. For long titles, consider no text or a recognizable abbreviation.** Verify both covers, upload the approved video, and fill in Bilibili submission details.
6. **Second review — before publication.** Once uploading and editing finish, [verify the tag and topic separately](references/publish.md#4-upload-user-approval-and-publication) and stop. Show both checks, the actual completed submission details and both cover previews. Ask whether to publish this exact submission publicly. Wait for the user's explicit approval of the displayed version before clicking `立即投稿` or submitting by any other means. Track platform review, link Toy after approval, and verify the result. Complete these actions independently unless concretely blocked.
7. For publication, also deliver the covers, submission link, play link, and actual verification status. Distinguish upload, submission, platform approval, linking, and public display. If interrupted, preserve review progress, existing submission ID, and next step. Resume the same submission.
