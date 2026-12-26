# Data Model: R03-G21-03 — Phase Garden curriculum (as installed)

All values are immutable `Sendable` structs or enums; integers only except the variety record. Exact signatures in
[contracts/curriculum.md](contracts/curriculum.md) and [contracts/lifts.md](contracts/lifts.md). Installed by the lift
commit 4b62b10b8 and the curriculum commit 2e2c62bfb (2026-12-26); reconciled with the installed code at T-050.

## VisualCoreMath (lift L1)

- `IndexPermutations`: `all(count:)` (count 0 … 8, else []; ascending lexicographic, identity first) and
  `next(after:)` (multiset-aware successor; nil after the last order).

## PhaseGardenCore (public)

- `PhaseGardenIdea`: gust, lock, trio, stamina, pollen, cascade, hold, endurance, octave, swarm (raw value = name).
- `PhaseGardenBandShape`: name, flowers, loop, periods, mostStamina, links, hold, sync, cap, prelocked, mostLocked,
  walk, moves, slack, attempts, ideas; `shapeProblem` names the first bad field.
- `PhaseGardenRecipe`: band, position, idea, note, search; `recipeProblem`: band 0 … 4, position 0 … 1, note 1 … 80
  characters, search 0 … 9,999.
- `PhaseGardenCurriculumManifest`: id, seed, shapes, authored; statics perBand 20, authoredPerBand 2, bandCount 5,
  maxNoteLength 80, maxIDLength 64, standard. Checked in order: the id a slug of 1 … 64 characters, then the shared
  `CurriculumManifestCheck` (5 shapes, 10 recipes), then each shape (`shapeProblem`), then each recipe
  (`recipeProblem(_:index:)`, band and position also equal to its index's).
- `PhaseGardenCurriculumEntry`: index, band, world, tier, slot, attempt, authored, level, target, moves, moveCount,
  solutionCount, work, repairs, contrast, idea, note, palette, variety; built by the compiler or the decoder only.
  `slot` is the generation position, not the place in band order: 0 or 1 for an authored entry, the filler position
  2 … 19 for a generated one (its level seed `derive(S, 20 · band + slot)`), so the 18 generated entries of a band
  carry a permutation of 2 … 19 (as `TimeLockLabyrinthCurriculum.swift:533-534`; analyze A1). `attempt` is the
  accepted attempt of a generated entry and the recipe's search index k of an authored one (the model's
  `catalog.py` `find_authored`, `attempt=k`; analyze A17).
- `PhaseGardenCurriculum`: id, seed, entries, rejections; statics schema 1, resourceName; `digest`; 100 entries,
  20 per band. The stored catalog's rejections (the generated attempts only): ambiguous 1,762, blocked 3,813,
  outOfBand 254, duplicate 1, equal to the model.
- `PhaseGardenCurriculumError`: manifest, shape, recipe, exhausted, schema, digest, resource; reason code
  "r3-g21.curriculum".

Band shapes (the spec's table, `standardShapes`; names first-bloom, three-flowers, pollen-links, long-hold,
full-loop): band 1 n 2, loop 3; band 2 n 3, loop 4; band 3 n 3, loop 5; band 4 n 3, loop 7; band 5 n 3, loop 8
(attempts 2,000, 2,000, 4,000, 6,000, 10,000; every other field as spec §Band shapes). No shape was narrowed at
implement (T-035): every band filled at the model's attempts (58, 42, 116, 363, 5,341), the worst slot (band 5, slot
19) at attempt 1,292 of 10,000.

Authored recipes (`standardAuthored`), search index k per i = 2 · band + position: 34, 4, 26, 0, 11, 41, 72, 634,
166, 921; ideas gust, lock, trio, stamina, pollen, cascade, hold, endurance, octave, swarm.

## Internal (compiler)

- `GardenSketch` (periods, phases, stamina, linkFrom, linkTo, linkNudge, loop, hold; `with(phases:stamina:)`; built
  from a level by `sketch(of:)`): level-free rules for the counter (research D2).
- `BloomFacts` (lone, cascade): idea facts of the target run.
- `GardenDraft` (sketch, draftLoop, syncTick, prelocked): one attempt's draft.
- `EarliestSync` (tick, ties, runs): the counter's answer.
- `Settled` (sketch with tight stamina, horizon, syncTick, hidden, ties, prelocked): after the counter.
- `Repaired` (locked, rounds): after `CurriculumRepair`.
- `KeyImage` (flowers, links, locked, loop, hold, horizon; `Encodable`): one relabeled image for the key.
- `Accepted` (level, slack, witness, repairs, slot, attempt; `placed(slot:attempt:)` gives the copy at a generation
  slot and attempt): one accepted level before ordering.
- Decoder helpers of `PhaseGardenCurriculum`: `Place` (index, band, id of one stored entry, read before any level is
  decoded), `StoredEdit`, `StoredContrast`, `StoredEntry` (its `entry()` runs S6 … S11).
- Test partitions `ProofRange` (band, slots; 8 cases) and `RecompileRange` (band, authored, slots, attempts as an
  `AttemptPart` {index, count}; 16 cases after `recompile-measure`): research D6, D7. A `ProofRange` slot is a
  band-order position (index mod 20); a `RecompileRange` slot is a generation slot, matched to the stored entry whose
  `slot` field equals it (analyze A1). The 18 generated entries of a band carry a permutation of 2 … 19 (band 5 in
  band order: 11, 12, 15, 9, 14, 6, 5, 18, 2, 17, 3, 8, 10, 4, 7, 13, 16, 19).

## Stored resource (`PhaseGardenCurriculum.json`, schema 1)

`CurriculumDocument` with canonical JSON (sorted keys, no whitespace, one trailing LF; 66,233 bytes as generated by
`resource-write`, digest `4bc248922103c802465cf96b2d4f0096fdbbe570bed1589a09e9cfbb78033bf9`, equal to the model):
`schema` 1, `id` "phase-garden", `seed` ("0000d30d11b5683c"), `digest`,
`entries` (100 `StoredEntry`: attempt, authored, band, contrast {move {slot, value}, reason}, idea, index, level
(the canonical level object of R03-G21-01), moveCount, moves [{slot, value}], note, palette, repairs, slot,
solutionCount, target (loop line, digits), tier, variety, work, world; `idea` and `note` absent unless authored),
`rejections`. Ids `pg-001` … `pg-100`. No certificate is stored.

Decoder refusals, in order (spec §Stored catalog refusals; each a typed `PhaseGardenCurriculumError`; bytes that are
not a catalog document at all give `.resource` before S1):

| Step | Refusal | Error |
|---|---|---|
| S1 | schema other than 1 | `.schema(found)` |
| S2 | catalog id other than "phase-garden" | `.resource` |
| S3 | entry count other than 100 | `.resource` |
| S4 | a band with other than 20 entries, or an entry whose band is not its position / 20 | `.resource` |
| S5 | an index other than its position, or an id not `pg-` + three digits in order | `.resource` |
| S6 | a level that does not decode (any R03-G21-01 refusal) | `.resource` |
| S7 | a flagged (`certifiedImpossible`) level | `.resource` |
| S8 | a target that does not decode as a loop of the level | `.resource` |
| S9 | a witness whose replay does not reach the target | `.resource` |
| S10 | a move count other than the witness's edits | `.resource` |
| S11 | a budget below the moves | `.resource` |
| S12 | a repeated key or fingerprint | `.resource` |
| S13 | a digest other than the entries' digest | `.digest` |

S3 … S5 run on the stored rows before any level is decoded (`checkPlaces`) and again on the decoded entries
(`checkPositions`). Between S11 and S12, still per entry and `.resource`: an unknown idea, a stored contrast other than
the target's first listed edit that breaks the sync (with that judgement's text), a witness that
`PhaseGardenReplay.verify` refuses; with S12 (`checkPositions`), an `authored` flag other than (index mod 20 < 2) or an
idea and note not present exactly when authored. The 30 tampers of `tamperedCatalogsAreRefusedInOrder` reach every
step.

Digest line per entry: `<level fingerprint> <moveCount> <target line>`; catalog digest
`CurriculumText.catalogDigest(id: "phase-garden", lines:)`; pg-001's line `ce378829… 1 222`, pg-100's
`bb497946… 6 11111121`, both equal to the model's.

## State transitions

```text
attempt seed ─► GardenDraft ─(blocked)──────────────────────────────► rejection
              └► Settled ─(blocked)─────────────────────────────────► rejection
                └► Repaired ─(ambiguous)────────────────────────────► rejection
                  └► walked start ─(walk, invalidLevel, outOfBand)──► rejection
                    └► accepted by CurriculumAcceptance ─(verdicts)─► rejection
                      └► ideas taught? ─(untaught)──────────────────► rejection
                        └► key, fp unseen? ─(duplicate)─────────────► rejection
                          └► Accepted ─► band order (moves, fp) ─► entry ─► catalog ─► resource
resource ─► decode ─(13 refusals, typed)─► PhaseGardenCurriculum
```
