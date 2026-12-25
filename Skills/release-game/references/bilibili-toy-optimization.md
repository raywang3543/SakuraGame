# Bilibili Toy package optimization

Apply this workflow only to the separate Toy workspace in [release-game](../SKILL.md#3-adapt-bilibili-toy-releases-toy-only). Keep the active project, shared SDK, other platforms and prior releases untouched. The release script builds the baseline. The measurements and optional optimizations below are additional steps.

## Remove network multiplayer

Apply this Toy release rule before the baseline build, including updates and packages already within budget. Honor an explicit request to retain network play for a specific release. Games without network play need no changes here.

1. Identify the existing offline path. Default to solo play and skip the solo versus network selector. Keep other offline choices, including same-device play. If the game requires peers or a server to run, report the dependency and resolve the offline gameplay design before claiming a playable build.
2. Remove LAN and online co-op or competitive entry points, matchmaking, rooms, invites, join codes, connection dialogs and related help. Reflow controls and repair keyboard and gamepad focus. Ensure old links and saved mode preferences cannot reopen network play.
3. Remove game-specific connection, signaling, synchronization, reconnect and server startup code from the copy. Drop multiplayer-only assets, configuration and unused dependencies such as `game_net` and `game_net_flutter` after checking shared uses. Preserve mandatory plugins, shared SDK files and unrelated Toy services such as leaderboards and creator support.
4. Verify the packaged game without a room or signaling server. Exercise start, play, completion, restart and return to menu. Check for hidden entry points, blocked waiting states, multiplayer HTTP requests, WebSocket connections and WebRTC attempts. Confirm multiplayer-only resources are absent from the ZIP. Record the mode changes and checks in the release notes and retain the changes in `toy-source.patch`.

## Serve UV buffers as .bin

Apply this compatibility step to every Toy build, including updates and packages already within budget. [Bilibili's developer FAQ](https://www.bilibili.com/opus/1241171666570051585) describes extension filtering. In 奇梦拼图 the ZIP passed local checks, but Toy preview returned HTTP 404 for `assets/packages/game_asset/assets/3d/textures/L01.uv`. The scene opened when the same bytes were served as `L01.bin`.

1. Use the standard `--platform toy` build. Before Flutter runs, [the Toy adapter](../../../Templates/SDK/bilibiliToy/toy_web.py) renames `.uv` files under the app and local packages' `assets/` directories to `.bin` in the disposable copy. It preserves bytes, updates explicit pubspec entries and matching path strings (including `'$id.uv'` to `'$id.bin'`), and leaves directory declarations intact. Existing releases already using `.bin` need no second conversion. Resolve name collisions in the separate Toy workspace before retrying.
2. Inspect custom path builders, generated indexes and raw web assets. Adapt any references outside the automatic mapping in the Toy copy and retain those edits in the release patch. Keep the original project and other platforms unchanged. Let Flutter regenerate both manifests because the suffix length changes. Never replace bytes in a length-prefixed manifest for this rename.
3. The adapter rejects leftover `.uv` files and checks the staged bytes and paths against the Web output, `AssetManifest.bin` and decoded `AssetManifest.bin.json`. After any further optimization, verify the same paths and bytes in the final ZIP. Exercise the first and a later affected scene under a cold-cache subpath. When an upload is requested, check the actual Toy preview for successful `.bin` requests, no `.uv` requests or 404s, and a playable scene before submission. Local preflight alone cannot test hosting filters.

## 1. Set the budget and measure

- Record the confirmed limit for the target account and any tighter user target in bytes. Distinguish hard limits from stretch goals. If the limit is unknown, use **50,000,000 bytes** as a conservative working budget and flag it as unconfirmed. Respect strict “under” targets. Track entry-file and extracted-size limits separately where applicable.
- Build the same content, modes, locales and rendering configuration intended for delivery. Retain the baseline ZIP and record the source revision or snapshot. For comparisons use the same device, browser, scenes and cache conditions.
- Run the following read-only check from the repository root. Set `RELEASE` to the directory containing this build's ZIP and `web/`, and `BUDGET` to the maximum acceptable byte count. For a strict target below 50,000,000 use 49,999,999. Run again on the final candidate.

```sh
RELEASE='Releases/<projectSlug>/toy/<timestamp>'
BUDGET=50000000
python3 -B - "$RELEASE" "$BUDGET" <<'PY'
from collections import Counter
from pathlib import Path
from zipfile import ZipFile
import sys

root, limit = Path(sys.argv[1]), int(sys.argv[2])
archive, = root.glob('*.zip')
web = root / 'web'
files = {p.relative_to(web).as_posix(): p for p in web.rglob('*') if p.is_file()}
size = archive.stat().st_size
print('ZIP bytes', size, 'budget', limit, 'remaining', limit - size)
with ZipFile(archive) as z:
    entries = [i for i in z.infolist() if not i.is_dir()]
    names = {i.filename for i in entries}
    if len(names) != len(entries) or names != files.keys() or 'index.html' not in names:
        sys.exit(f'Check duplicates, root index.html and differing paths: {names ^ files.keys()}')
    print('Unpacked bytes', sum(i.file_size for i in entries), 'index.html', z.getinfo('index.html').file_size)
    groups = Counter()
    for i in entries:
        if z.read(i) != files[i.filename].read_bytes():
            sys.exit('Content mismatch: ' + i.filename)
        groups[Path(i.filename).suffix.lower() or '(none)'] += i.compress_size
    print('Compressed payload by extension', groups.most_common())
    for i in sorted(entries, key=lambda x: -x.compress_size)[:15]:
        print(i.compress_size, i.filename)
if size > limit:
    sys.exit('Over budget')
PY
```

The ZIP file size includes headers and directory records. Use compressed member sizes to rank savings, grouping by actual use when extensions overlap. A large raw UV buffer may already compress well. If the baseline fits and no further reduction was requested, proceed to verification without lossy conversion.

## 2. Reduce the largest costs first

Start with reversible changes. Check unused assets, duplicate exports, development fixtures, source maps, symbols and alternative runtime builds. Trace dynamic names, manifests, worker requests, lazy levels and fallback paths before pruning. Retain required plugins, attribution, licenses and SDK behavior. Keep game resources local. Do not introduce a CDN, external asset host or runtime download to meet the budget. Distinguish required platform SDK calls from game asset requests.

Apply only relevant rows. Rebuild after each group and log the actual ZIP delta. Start each encoding trial from the best available original. Synchronize source assets, generated package copies, declarations, loaders and caches so the old and new files do not ship together.

| Resource | Change to try | Preserve and verify |
| --- | --- | --- |
| Music, ambience, effects | Prioritize long PCM loops and high-bitrate tracks. Trial a supported compressed format per role. Keep short timing-sensitive cues unchanged where savings are small. | Keep independent stems, channels, common start time, decoded loop duration, gain ramps, progress triggers, pause and resume. Listen across loop boundaries, transitions and the full mix. Check encoder delay and drift. |
| UI and scene art | Try WebP at native dimensions. Use lossless encoding for pixel art, hard edges or transparency that fails comparison. | Compare text, alpha fringes, gradients, atlas borders and silhouettes at actual display scale. Check both 2D and in-engine decoders. |
| 3D surface data | Keep existing bakes, geometry, UV precision and resolution first. Trial lossy encoding only for suitable maps. Keep lossless data where channel values carry exact semantics. | Preserve channel packing, linear or sRGB interpretation and alpha. Compare AO, normal direction, highlights, seams and shadows under identical cameras and moving light or rotation. Revert affected maps if detail shifts. |
| Fonts | Check redistribution and modification rights before subsetting. Include all supported locales, numbers, punctuation, fallback and error screens. Regenerate on copy changes. | Preserve shaping and layout. Provide coverage for dynamic names and other unknown text. Retain required notices and respect reserved font names. Disclose substitutions. |
| Code and modes | Exclude obsolete dependencies only after checking entry points and runtime usage. | Preserve the remaining gameplay, levels, controls and integrations after Toy mode selection. |

Prefer the least destructive combination that meets the target. Keep resolution, antialiasing, lighting, render backend and gameplay intact. Treat procedural regeneration as a separate design choice requiring startup, memory and visual comparisons. If acceptable options run out, report the remaining excess and specific trade-offs before reducing scope.

## 3. Check Flutter Web and rebuild the archive

1. Use the repository [Toy build adapter](../../../Templates/SDK/bilibiliToy/toy_web.py) and its local web resources. Inspect the generated bootstrap and actual requests before trimming CanvasKit variants, Graphite, audio WASM variants or workers. Exercise applicable fast and fallback paths. A desktop browser loading one variant does not prove the others are unused.
2. For Flutter Scene, verify the adapter's `.shaderbundle` to `.compiled.bin` mapping against the shipped files. Check matching `.wgsl.json` sidecars, shader indexes, compiled fragment assets and both `AssetManifest.bin` and its web JSON representation. Fix mismatches only when present. Regenerate length-prefixed manifests for changed path lengths. Avoid blanket extension substitutions. Verify WebGPU initialization and actual shader requests for relevant effects.
3. Keep postprocessing reproducible and confined to the new candidate. Repack the contents of `web/` with relative paths and root `index.html` using ZIP Deflate level 9 when helpful. Write a temporary archive, verify it, then promote it within this candidate. Keep source, backups, logs, test doubles, patches and instructions outside the payload. Repeat the byte and budget check on the delivered pair.

## 4. Verify and report

- Serve the extracted ZIP under a subpath with a cold cache. Check entry size, relative URLs, MIME handling, missing files and console errors. Block external asset requests and exercise SDK absence. Run the local Toy preflight when available. Complete the safe-area and input checks in the parent skill.
- Exercise changed assets across levels, difficulties, menus, gameplay, pause, completion and replay. Compare first visible frame and time to usable controls separately, including any intentional intro. Distinguish local timings, browser simulation and Bilibili App device results. Record outstanding visual or listening checks.
- Report baseline and final ZIP bytes, budget source, remaining bytes, unpacked size, major savings and quality changes. Save the source patch, asset conversion settings, tool versions, binary assets or reproducible recipes, postprocessing and checks alongside the release. Confirm a clean copy can reproduce the changes without temporary paths. A source-only diff cannot restore omitted binaries.

## Worked example — 奇梦拼图

These are trial settings from one ten-scene game. Choose settings for each game's assets and validate them again.

- Five synchronized music stems per scene stayed independent. Stereo MP3 at 32 kHz used 64 kbps for the opening stem and ambience and 48 kbps for the other stems. Combined audio assets went from 119.04 to 22.05 MB before ZIP compression.
- Native-resolution WebP quality was 90 for title and loading art, 86 for scene previews and 68 for the 3072 × 3072 surface maps. The maps went from 31.78 to 9.27 MB before ZIP compression. UV bytes and baked lighting were retained. The licensed Noto Sans SC subset covered this game's fixed strings.
- The build retained CanvasKit and Graphite. Players entered solo play directly after removal of the mode switch, rooms and invitations. The locally checked ZIP measured **48,158,748 bytes** with **1,841,252 bytes** remaining against a 50,000,000-byte budget. This result provides no guarantee of device compatibility or perceptually identical audio and textures.
