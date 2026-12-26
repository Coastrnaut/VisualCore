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
printed beside the actual one; the pin comes from two host runs and `AuroraGeodeCurriculumPinSetTests` asserts that it
equals:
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
| S13 | an idea tag that is none of the ten | `resource` |
| S14 | `authored` other than index mod 20 < 2, or `idea` and `note` not present exactly when `authored` | `resource` |
| S15 | a contrast edit that does not apply to the target, or a reason other than the `canonicalText` of `physicalJudge` after it | `resource` |
| S16 | a geometry key shared by two entries | `resource` |
| S17 | digest mismatch | `digest` |

S6 … S15 run entry by entry; S16 after all entries. An unknown edit kind is refused by S0's decoding. Equal "ag-key"
fingerprints imply equal keys (the identity image is among the images), so S16 compares keys only. S10 replays with
`PuzzleReplay.replayed` over `AuroraGeodePuzzle`, which carries no budget, so a budget below the moves reaches S12.

Target text is parsed strictly: the parsed setting's `line` must equal the stored text.

Not checked at load: uniqueness, that the witness is a shortest one, ideas used, band order of moves, goals, world,
tier, variety, attempt, repairs, work, solution count, rejections. Tests prove them (spec §Stored catalog refusals).

Load cost: no solve; S16 builds 48 images for each of the 40 three-source levels, 16 for the 40 two-source and 8 for
the 20 one-source levels, 2,720 level encodings. Budget: `load()` over all 100 entries at most 1.0 s on the host in a
debug build, measured by `load-measure` (`AuroraGeodeCurriculumTests/loadTimeIsPrinted`, `PROBE load`) and never
asserted. Above it S16's key recomputation moves to the host tests (the same refusal on the stored entries), then
S15's contrast; S1 … S14 and S17 stay.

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
- Model literals asserted: attempts per band 236, 309, 197, 872, 2,482 (from the generated entries' `attempt` + 1) and
  the stored rejection sums `ambiguous` 2,918, `duplicate` 1, `invalidLevel` 15, `outOfBand` 951, `repeatGoal` 5,
  `shape` 112, `untaught` 4 (4,006 = 4,096 attempts − 90 accepted).
- `loadTimeIsPrinted`: `load()` once, `PROBE load`, no time asserted.
- `encoded()` of the loaded catalog equals the resource bytes.
- Invalid manifests: bad id, four shapes, nine recipes, three free sources, `mostLocked` = sources, a note of 81
  characters, a recipe out of order, a recipe whose level lacks its idea (8 cases; the spec asks at least 6).
- 35 tampers, each breaks one rule in the stored JSON and names its step:

| Step | Tampers | Count |
|---|---|---|
| S0 | not JSON; missing `entries`; an unknown edit kind; uppercase seed | 4 |
| S1 | schema 0; schema 2 | 2 |
| S2 | another id | 1 |
| S3 | 99 entries; 101 entries | 2 |
| S4 | one entry's band | 1 |
| S5 | an index out of place; ag-001's level id "ag-1" | 2 |
| S6 | a start that already solves; side 11; a target on an absent facet | 3 |
| S7 | one level flagged | 1 |
| S8 | ag-061 with its only lock removed (three free sources) | 1 |
| S9 | an unparsable target; a target of the wrong source count; a locked source moved; a board that lights another aurora | 4 |
| S10 | the last edit dropped (`moveCount` with it); ag-082's last edit moved to the front (a step onto the locked s2 at (4, 4)); an edit on a locked source | 3 |
| S11 | `moveCount` + 1 | 1 |
| S12 | budget 1 on ag-021 (2 moves; budget 0 would already fail S6) | 1 |
| S13 | an unknown idea tag on ag-001 | 1 |
| S14 | ag-003 marked authored; ag-001 without its note | 2 |
| S15 | another reason; a contrast edit on a locked source | 2 |
| S16 | ag-003 copied into ag-004 (index and id kept in order); a mirrored copy of ag-063 in place of ag-064 (level, target, moves and contrast mirrored) | 2 |
| S17 | one digit of the stored digest; budget + 1 on one level with the old digest | 2 |
| | total | 35 |

Every tamper but the two of S17 carries a digest recomputed from its own content, so only the named step can refuse it.
A tamper that would trip an earlier step is built so that all earlier steps pass; the test asserts the error case, and
for `resource` also the step, through an internal `refusal(of:)` that returns the step's name.
