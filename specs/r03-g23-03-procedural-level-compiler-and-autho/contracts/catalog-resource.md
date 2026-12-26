# Contract: the stored catalog (proposed)

`AuroraGeode/Core/Resources/AuroraGeodeCurriculum.json`, copied by the target's `resources:` line, read with
`CurriculumText.resourceData(bundle: .module, name: "AuroraGeodeCurriculum")`.

## Form (schema 1)

The shared `CurriculumDocument` (existing) encoded with `CanonicalJSON.encoder` (sorted keys, no whitespace) plus one
LF. Top level: `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16 lowercase hexadecimal digits). Entry keys:

| Key | Value |
|---|---|
| `attempt`, `band`, `index`, `moveCount`, `repairs`, `slot`, `solutionCount`, `tier`, `work`, `world` | integers |
| `authored` | boolean |
| `contrast` | `{"move": {"direction", "kind", "source"}, "reason": <canonicalText>}` |
| `idea`, `note` | strings, absent when nil |
| `level` | the level's own canonical JSON object as a `StoredJSONValue` |
| `moves` | array of `{"direction", "kind", "source"}` (`AuroraGeodeEdit`'s existing `Codable` form) |
| `palette` | string |
| `target` | the target's `line`, for example "2.4/4,4.3/7" |
| `variety` | object of three numbers |

No certificate is stored.

## Digest

`CurriculumText.catalogDigest(id: "aurora-geode", lines:)`, one line per entry in order:
`<level.fingerprint> <moveCount> <target.line>`, with the stored level (id `ag-NNN`, budget moves + slack). Model value,
printed beside the actual one and never used as the pin:
`264830f1b872cc5517af91d4949a0f53836613e8c54d1dcfca7a60e15aae0455`. The first and last lines, from the scratch run:

```text
a4f88f089cb47c76e312770bc17270de1441bd417526a7b39a0b3e3619752dd1 2 1.2/4
4e4ff147b9b07714d56d733a6107ce0c132c9c894d61a29fdcf5ab510b23b1bf 6 5.2/4,1.2/6,6.3/3
```

## Decode order

`CurriculumDocument.decodeCatalog` (existing) reads the document, builds, then compares digests. The first failure is
thrown; no partial value.

| Step | Refused when | Error |
|---|---|---|
| S0 | unreadable bytes, missing or mistyped field, non-canonical seed | `resource` |
| S1 | schema other than 1 | `schema(n)` |
| S2 | id other than "aurora-geode" | `resource` |
| S3 | entry count other than 100 | `resource` |
| S4 | a band without exactly 20 entries, or an entry's band other than position / 20 | `resource` |
| S5 | index other than the position, or level id other than `ag-NNN` in order (read before the level is decoded) | `resource` |
| S6 | `AuroraGeodeLevel.decode` refuses the level's canonical bytes | `resource` |
| S7 | `certifiedImpossible` | `resource` |
| S8 | more than 2 free sources | `resource` |
| S9 | target line that does not parse, is not `isBoard`, or whose `physicalJudge` is not `solved` | `resource` |
| S10 | witness edits that do not replay to the target | `resource` |
| S11 | `moveCount` other than the number of edits | `resource` |
| S12 | level budget below the moves | `resource` |
| S13 | a geometry key or "ag-key" fingerprint shared by two entries | `resource` |
| S14 | digest mismatch | `digest` |

S6 … S12 run entry by entry; S13 after all entries. Within S5 … S12 also `resource`: an unknown idea name, an unknown
edit kind (refused by S0's decoding), idea and note not present exactly when `authored`, `authored` other than
index mod 20 < 2, a contrast whose stored reason is not the `canonicalText` of `physicalJudge` after its edit. These
follow Phase Garden's decoder and are placed after S12 of the same entry.

Target text is parsed strictly: the parsed setting's `line` must equal the stored text.

Not checked at load: uniqueness, ideas used, band order of moves, goals, world, tier, variety, attempt, repairs, work,
solution count, rejections. Tests prove them (spec §Stored catalog refusals).

Load cost: S13 builds 48 images for each three-source level (40 of 100), 16 or 8 for the others, about 2,700 level
encodings; its time is printed (`PROBE load`) and read against 1.0 s in a debug build (plan O6).

## Writing

`AuroraGeodeProbeTests/writeCurriculum` returns at once unless `VC_WRITE_CURRICULUM=1`. It compiles the whole catalog
(about 36 s in debug), writes the file beside the source found from `#filePath`, and prints the digest, whether the
model's is equal, the byte count and per-band figures. It is the one case exempt from the 30 s rule and is run alone
under `timeout 540`. The file is never edited by hand. Before the first write it holds `{}` and one LF, which `load()`
refuses with `resource`.

## Tests (`AuroraGeodeCurriculumTests`)

- Catalog facts: 100 entries, 20 per band, ids in order; moves never decrease among generated levels; medians 1, 2,
  3, 4, 5; free sources 1 on 72 and 2 on 28; world and tier; no idea early; authored ideas, "lacks" rule and
  notes; goals at most 2 per band; keys distinct.
- `encoded()` of the loaded catalog equals the resource bytes.
- Invalid manifests: bad id, four shapes, nine recipes, three free sources, `mostLocked` = sources, a note of 81
  characters, a recipe out of order, a recipe whose level lacks its idea (8 cases; the spec asks at least 6).
- 30 tampers, each changes one thing in the stored JSON and names its step:

| Step | Tampers | Step | Tampers |
|---|---|---|---|
| S0 | 4: not JSON, missing `entries`, mistyped `moves`, uppercase seed | S8 | 1: a three-source level with its lock removed |
| S1 | 2: schema 0, schema 2 | S9 | 4: unparsable, wrong count, locked source moved, other aurora |
| S2 | 1 | S10 | 3: edit dropped, edits reordered to an illegal step, edit on a locked source |
| S3 | 2: 99 and 101 entries | S11 | 1 |
| S4 | 1 | S12 | 1 |
| S5 | 2: index, level id | S13 | 2: a repeated level, a mirrored level |
| S6 | 3: solved start, side 11, target on an absent facet | S14 | 2: stored digest, one level's budget raised by one |
| S7 | 1 | | total 30 |

A tamper that would trip an earlier step is built so that all earlier steps pass; the test asserts the error case, and
for `resource` also the step, through an internal `refusal(of:)` that returns the step's name.
