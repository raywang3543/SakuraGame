# thesession.org API and ABC header generation

The Session offers an unauthenticated read-only API. See <https://thesession.org/api/>.

## Endpoints

| Purpose | Request |
| --- | --- |
| Search tunes | `GET https://thesession.org/tunes/search?q=<keyword>&format=json&perpage=50&page=1` |
| Tune details including settings | `GET https://thesession.org/tunes/<id>?format=json` |

`perpage` is capped at 50. Use `page` for pagination. The script fetches one page and trims to `--limit`.

## Search response

```json
{
  "q": "cooley's", "total": 10, "pages": 4,
  "tunes": [
    {"id": 1, "name": "Cooley's", "alias": null, "type": "reel",
     "url": "https://thesession.org/tunes/1",
     "member": {"id": 1, "name": null, "url": "..."}}
  ]
}
```

`type` identifies the form (`reel`, `jig`, `hornpipe`, `waltz`, `slip jig`, `polka`, `air` and others).
Apply `--type` client-side for reliability when API search parameters vary.

## Detail response

```json
{
  "id": 27, "name": "Drowsy Maggie", "type": "reel",
  "aliases": ["Drowsey Maggie", "..."],
  "settings": [
    {"id": 27, "key": "Edorian",
     "abc": "|:E2BE dEBE|...|",
     "url": "https://thesession.org/tunes/27#setting27",
     "member": {"name": "Jeremy"}, "date": "..."}
  ]
}
```

**`abc` contains the body only** without `X:/T:/M:/L:/K:` headers. The script constructs headers before passing notation to music21.

## ABC header rules

```
X:1
T:<name>
M:<inferred from type>
L:1/8
Q:<inferred from type>
K:<converted from settings[].key>
```

### Tempo (type → Q:)

The API omits tempo. Without `MetronomeMark`, music21/scoreproof renders at 120 BPM,
often slow for 6/8 and 9/8. Supply conventional tempi by form.

| type | Q: | type | Q: |
| --- | --- | --- | --- |
| reel / march / barndance / fling / country dance / swing / tune / polka / waltz / mazurka | `1/4=120` | jig / slide / slip jig | `3/8=116` |
| hornpipe / set dance | `1/4=108` | quadrille | `3/8=112` |
| strathspey | `1/4=96` | air | `1/4=72` |
| highland | `1/4=112` | slow air | `1/4=66` |
| carol | `1/4=96` | song / ballad | `1/4=76` |
| Unknown | `1/4=120` | | |

music21 interprets `Q:3/8=116` as dotted quarter = 116, equivalent to quarter = 174 in MIDI.
Override with `--tempo`. Local scores and music21 corpus entries retain existing tempo information. Reports flag missing markings.

### Meter (type → M:)

| type | M: | type | M: |
| --- | --- | --- | --- |
| reel / hornpipe / strathspey / march / barndance / highland / fling / set dance / country dance / air / slow air / song / ballad / swing / carol / tune | `4/4` | jig / slide / quadrille | `6/8` |
| polka | `2/4` | slip jig | `9/8` |
| waltz / mazurka | `3/4` | Unknown | `4/4` with warning |

### Key (key → K:)

Examples of `key` include `Edorian`, `Dmajor`, `Amixolydian`, `Gminor` and `Bb`.
Split tonic and mode with `^([A-G][b#]?)(.*)$` and apply the mappings below.

Map `major/maj` to `major` and `minor/min/m` to `minor`. Preserve `dorian`, `mixolydian`, `phrygian`, `lydian`, `locrian`, `aeolian` and `ionian`. Default empty modes to `major`. Unknown modes use `major` with a warning.
For example `Edorian` becomes `K:E dorian`.

### Handling `!` in the body

The API marks line breaks with `!` as in `...:|! d2fd ...`. The music21 ABC parser tolerates these.
`Drowsy Maggie` parsed correctly with 87 notes in 12 bars without cleanup.

### Important field lines in the body

Some settings **begin with field lines** joined by `!` to the rest of the body. These can collide with generated headers,
as in one setting of `Cooley's`.

```
K:Cmin! |:F|CGGC G2 CG|...
```

Appending directly after `K:E minor` causes music21 to consume **everything** after the second `K:` as key data,
producing **zero notes without an error** and blank output despite `clean` / `exact` reports.

`fetch_score.py` handles this in `split_leading_fields()`.

1. Split on `!` and extract initial fields such as `X:`, `T:`, `M:`, `L:`, `Q:` and `K:`.
2. **Prefer body values** over generated equivalents because contributor notation can differ from API `key`.
   Record discrepancies in report notes, for example that body K:Cmin overrides E minor.
3. Preserve additional fields (`C:`, `R:`, `N:`) before `K:`. Always replace `X:` with `X:1`.
4. Rejoin the remaining body unchanged. Keep `!` intact to protect decorations such as `!trill!`.

`materialise()` fails when parsing yields zero notes so empty scores cannot complete the pipeline.
For local inputs `pipeline.py` also checks note count after loading.

## Etiquette and rights

- Scripts send a `User-Agent`, use a 30-second timeout and `sleep 0.4s` after detail requests. Avoid concurrent bursts.
- For bulk use the official GitHub dump instead of crawling the API.
- Community tunes have **individual rights**. Check permissions before publication or redistribution as the report reminds you.

## Search strategy

Default `--source auto` starts with thesession.org for folk repertoire and supplements with the music21 corpus
for classical and scholarly works. Candidates include `source`. Use `--pick` to select an index in the combined list.
