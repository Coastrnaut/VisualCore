# Data Model: R03-G21-03 — Phase Garden curriculum (plan)

All values are immutable `Sendable` structs or enums; integers only except the variety record. Exact signatures in
[contracts/curriculum.md](contracts/curriculum.md) and [contracts/lifts.md](contracts/lifts.md).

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
  maxNoteLength 80, maxIDLength 64, standard. Checked by `CurriculumManifestCheck`, then shapes, then recipes.
- `PhaseGardenCurriculumEntry`: index, band, world, tier, slot, attempt, authored, level, target, moves, moveCount,
  solutionCount, work, repairs, contrast, idea, note, palette, variety; built by the compiler or the decoder only.
  `slot` is the generation position, not the place in band order: 0 or 1 for an authored entry, the filler position
  2 … 19 for a generated one (its level seed `derive(S, 20 · band + slot)`), so the 18 generated entries of a band
  carry a permutation of 2 … 19 (as `TimeLockLabyrinthCurriculum.swift:533-534`; analyze A1). `attempt` is the
  accepted attempt of a generated entry and the recipe's search index k of an authored one (the model's
  `catalog.py` `find_authored`, `attempt=k`; analyze A17).
- `PhaseGardenCurriculum`: id, seed, entries, rejections; statics schema 1, resourceName; `digest`; 100 entries,
  20 per band.
- `PhaseGardenCurriculumError`: manifest, shape, recipe, exhausted, schema, digest, resource; reason code
  "r3-g21.curriculum".

Band shapes (the spec's table, `standardShapes`): band 1 n 2, loop 3; band 2 n 3, loop 4; band 3 n 3, loop 5;
band 4 n 3, loop 7; band 5 n 3, loop 8 (every other field as spec §Band shapes).

Authored recipes (`standardAuthored`), search index k per i = 2 · band + position: 34, 4, 26, 0, 11, 41, 72, 634,
166, 921; ideas gust, lock, trio, stamina, pollen, cascade, hold, endurance, octave, swarm.

## Internal (compiler)

- `GardenSketch` (periods, phases, stamina, linkFrom, linkTo, linkNudge, loop, hold): level-free rules for the
  counter (research D2).
- `BloomFacts` (lone, cascade): idea facts of the target run.
- `GardenDraft` (sketch, draftLoop, syncTick, prelocked): one attempt's draft.
- `EarliestSync` (tick, ties, runs): the counter's answer.
- `Settled` (sketch with tight stamina, horizon, syncTick, hidden, ties, prelocked): after the counter.
- `Repaired` (locked, rounds): after `CurriculumRepair`.
- `KeyImage` (flowers, links, locked, loop, hold, horizon): one relabeled image for the key.
- `Accepted` (level, slack, witness, repairs, slot, attempt): one accepted level before ordering.
- Test partitions `ProofRange` (band, slots) and `RecompileRange` (band, authored, slots, attempts): research D6,
  D7. A `ProofRange` slot is a band-order position (index mod 20); a `RecompileRange` slot is a generation slot,
  matched to the stored entry whose `slot` field equals it (analyze A1).

## Stored resource (`PhaseGardenCurriculum.json`, schema 1)

`CurriculumDocument` with canonical JSON (sorted keys, LF): `schema` 1, `id` "phase-garden", `seed`, `digest`,
`entries` (100 `StoredEntry`: attempt, authored, band, contrast {move {slot, value}, reason}, idea, index, level
(the canonical level object of R03-G21-01), moveCount, moves [{slot, value}], note, palette, repairs, slot,
solutionCount, target (loop line, digits), tier, variety, work, world), `rejections`. Ids `pg-001` … `pg-100`.

Decoder refusals, in order (spec §Stored catalog refusals; each a typed `PhaseGardenCurriculumError`; bytes that are
not a catalog document at all give `.resource` before S1):

| Step | Refusal | Error |
|---|---|---|
| S1 | schema other than 1 | `.schema(found)` |
| S2 | catalog id other than "phase-garden" | `.resource` |
| S3 | entry count other than 100 | `.resource` |
| S4 | a band with other than 20 entries | `.resource` |
| S5 | an id not `pg-` + three digits in order | `.resource` |
| S6 | a level that does not decode (any R03-G21-01 refusal) | `.resource` |
| S7 | a flagged (`certifiedImpossible`) level | `.resource` |
| S8 | a target that does not decode as a loop of the level | `.resource` |
| S9 | a witness whose replay does not reach the target | `.resource` |
| S10 | a move count other than the witness's edits | `.resource` |
| S11 | a budget below the moves | `.resource` |
| S12 | a repeated key or fingerprint | `.resource` |
| S13 | a digest other than the entries' digest | `.digest` |

Digest line per entry: `<level fingerprint> <moveCount> <target line>`; catalog digest
`CurriculumText.catalogDigest(id: "phase-garden", lines:)`.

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
