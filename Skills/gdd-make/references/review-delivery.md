# Review and delivery

For a commercial GDD, extract requirements, exclusions, platforms, priorities and review scope at kickoff. Use the [GDD budget](../SKILL.md#production-and-review-budgets) for the three rounds below. Record actual time, remaining balances and unresolved checks with the review findings. Charge revisions to production and their verification to review. For a single change inspect affected files only.

## Review in stages

When delegation is allowed and full acceptance needed, use an independent reviewer subagent. The designer revises. The reviewer reads actual files, finds issues independently and rechecks. Provide brief, priorities, references, paths and scope without steering conclusions. Reviewers must leave production files untouched and never delegate further. When independent review is unavailable state actual self-review coverage.

1. **Representative experience**. Inspect typical and high-load images before reading. Check goals, controls, scale, feedback and hierarchy. Flag style drift, scale errors, occlusion, incorrect values and platform mismatch. Trace one choice across images, rules and outcomes. Fix direction early before errors spread.
2. **Full draft and tables**. Compare launch content and exclusions against requirements. Trace configuration through visuals, rules, tasks and tests, then back from an image. Recalculate one key path and boundary. Check reachability, asset effort and schedule. Open exports and cite pages and figures.
3. **Recheck**. Prioritize production blockers, contradictions, inaccurate core visuals and false conclusions. Verify fixes and related areas in revised files. List unresolved issues, impact and causes in delivery notes. Discard obsolete verdicts.

Record round, object and location, issue, impact, priority, revision, evidence and status. List future team tests separately as pending. Identify independent review, self-review, automated checks and unverified work.

## Readiness by discipline

| Reader | Spot check |
| --- | --- |
| Player | Do images and prompts convey goals, available actions and consequences? |
| Designer | Can they add content from a template and identify affected tables and diagrams? |
| Programmer | Can they compute the next state from inputs, initial state and configuration, including invalid actions? |
| Art and audio | Can they identify scale, events, timing, counts and first sample standards? |
| QA | Do prerequisites, steps, expected values and tolerances yield a definite verdict? |
| Producer | Can they estimate staffing, cost, dependencies, risks and possible cuts? |

## Organize and verify files

Use the [delivery location](../SKILL.md#delivery-location), creating directories as needed. Keep only this delivery folder by default. Keep temporary output, drafts and internal originals elsewhere. Use simple stable Chinese names. Include the following as appropriate.

- **Reading guide**. Identify project, version, main file, reading order, editing, IDs, units, assumptions, usage limits and outstanding work.
- **Game design document**. Provide a PDF with clickable contents, bookmarks, pagination and a navigable figure and table index. Attach editable sources, by default offline HTML with relative assets. Add a one-page control guide and source if needed.
- **Art, drawings and audio**. Keep original sizes. Distinguish original designs, research-only references and planned assets. Keep restricted references in local research and describe sources and permitted use in the guide.
- **Data and engineering**. Supply editable configuration, dictionaries, calculations, inventories, asset briefs, UI flows, input mappings, tasks, estimates, milestones, risks and tests. Include reproduction steps as needed. Match document IDs.
- **Review**. Keep review and retest records. Exclude rejected editions of the full document.

## Export checks

Render every exported PDF page, inspect all thumbnails and zoom in on key figures, dense tables, page breaks and suspect pages. Test links, fonts, cropping, overlap, proportions and small text. Programmatically check parsing, IDs, foreign keys, ranges, formulas and totals. Report only completed checks.

Verify the main document, offline resources and relative links. For a GDD also check the reading guide, full-size drawings and configuration. Without an explicit packaging request, deliver the document and folder links and stop before packaging.

## Optional packaging

Package only on explicit request for a bundle or ZIP. Check every file for distribution eligibility. Use the [packaging script](../scripts/package.py) from any working directory. Set `S` to the directory containing this skill’s `SKILL.md` and `DELIVERY` to the prepared delivery folder. Use absolute paths for both.

```sh
P="$S/../.venv/bin/python"
"$P" -B "$S/scripts/package.py" "$DELIVERY"
```

For `<project>/交付资料/` the default archive is `<project>/<project>_开发资料.zip`. Other folders default to a sibling `<folder>.zip`. Pass a second argument for a different ZIP path outside the delivery folder. For research reports, use a descriptive name such as `<topic>_调研报告.zip`. The script adds a SHA-256 manifest and rereads entries for verification, leaving sources intact. Use `--replace` only for a confirmed obsolete bundle of this project. The script cannot judge completeness, suitability for distribution or layout.

Extract the new ZIP in a temporary directory and verify the main document, offline resources, relative links and any included drawings or configuration. Retain the delivery folder and include the verified ZIP link.
