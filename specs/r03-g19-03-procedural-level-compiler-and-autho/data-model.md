# Data model: R03-G19-03 — Pendulum Timeglass curriculum

| Entity | Fields | Rules |
|---|---|---|
| `TimeglassRole` | `free` "f", `locked` "l" | a pattern is 1 … 4 roles with at least one `free`; `isLocked` true for `locked` (its hidden holds are drawn per slot and become level data) |
| `TimeglassIdea` | `hold`, `release`, `lock`, `dodge`, `duet`, `window`, `trio`, `reach`, `quartet`, `cycle` | introduced at band indices 0, 0, 1, 1, 2, 2, 3, 3, 4, 4 (bands 1 … 5 in prose); use as in spec §Ideas: `hold` a witness toggle that adds a hold (absent from the start's slot), `release` one that removes a hold, `lock` a locked pendulum, `dodge` a start whose `physicalJudge` is a contact, `duet` 2 or more free pendulums, `window` a window of 2 or more ticks, `trio` 3 or more pendulums, `reach` an amplitude of 3 or more, `quartet` 4 pendulums, `cycle` a loop of 5 or more |
| `TimeglassRecipe` | width, pivots, amplitudes, offsets, directions, marks, loop, window, locked, hidden, start, slack, idea?, note? | the level's lists in R03-G19-01's stored form (pendulum lists in index order, `window` [first, last], horizon = window last); `hidden` the hidden schedule (every pendulum's holds at the solution; a locked pendulum's holds are level data) and `start` the level's start holds, each a `TimeglassSchedule` of `loop` sorted slots; builds a level R03-G19-01 accepts at `start` (start ≠ hidden, checked first: "start"); `isBoard(hidden)` and `physicalJudge(level, hidden)` synced ("target"); slack 0 … 10; idea non-nil ("idea"); note 1 … 80 characters ("note", after "idea"); generated drafts carry start = hidden until the walk |
| `TimeglassBandShape` | name, patterns, loops, amplitudes, overlap, margin, ticks, before, after, mostLocked, walk, moves, slack, ideas, attempts | checked in this order: name 1 … 32 characters; patterns non-empty, each 1 … 4 roles with a `free`; loops non-empty, each 2 … 8; amplitudes within 1 … 4; overlap within 0 … 2; margin within 0 … 4; ticks within 1 … 120 with lowerBound ≥ the largest loop; before within 0 … 4 (spec §Input schema, research D4: and upperBound ≤ ticks.lowerBound); after within 0 … 4 (spec §Input schema: and ticks.upperBound + upperBound ≤ 120); mostLocked 0 … 3; walk within 1 … 40; moves within 1 … 12 with moves.upperBound ≤ walk.upperBound; slack 0 … 10; attempts 1 … 10,000; ideas any |
| `TimeglassCurriculumManifest` | id, seed, shapes (5), authored (10) | standard: "pendulum-timeglass", 0x0000_0a0f_b0d5_3eea (the archive's first-row seed `0a0fb0d53eea`); constants perBand 20, authoredPerBand 2, bandCount 5, maxNoteLength 80, maxIDLength 64; internal keyID "pt-key", keyBudget 40 |
| `TimeglassCurriculumEntry` | index, band, world, tier, slot, attempt, authored, level, target, moves, moveCount, solutionCount, work, repairs, contrast, idea?, note?, palette, variety | band = index / 20 (0 … 4); world = index / 10 + 1, tier = world; authored = index mod 20 < 2; level id `pt-NNN`, start the walked start, budget = moveCount + slack; target the hidden schedule; moves in `PendulumTimeglassRun.moves` order; moveCount = moves.count; solutionCount 1; work = witness.work; repairs 0 … 8; contrast required (P6) |
| `TimeglassCurriculumError` | manifest, shape(band:reason:), recipe(index:reason:), exhausted(band:level:rejections:), schema, digest, resource | reason code "r3-g19.curriculum"; `CurriculumFillFailure`, `CurriculumStoreFailure` (and so `CurriculumManifestFailure`) |
| `PendulumTimeglassCurriculum` | id, seed, entries (100), rejections | digest over `<fingerprint> <moveCount> <target.line>` per entry, id "pendulum-timeglass"; schema 1; resource "PendulumTimeglassCurriculum" |
| Draft (internal) | a `TimeglassRecipe` with start = hidden and the shape's slack | the output of `draft` (clarify "Draws of one attempt" 1 … 8); `generate` = `draft` (no twin test in this game) |
| Draft run (internal) | rows of positions per tick | `draftPositions`: row 0 = pivot + offset, then one `ShuttleStep.stepped()` per unheld pendulum per tick; equal to `PendulumTimeglassRun.positions(probeLevel, s)` on the shared ticks |
| Level-free judgement (internal) | a `TimeglassJudgement` | `draftJudge`: first contact, else first window tick with every bob on its mark, else unsynced, over ticks 0 … window last; equal to `physicalJudge(probeLevel, s)` wherever the probe level builds |
| Probe level (internal) | a `PendulumTimeglassLevel` | the recipe's level ("pt-key", budget 40) at the probe start = the hidden schedule after `firstToggle` (first free pendulum, slot 0); refused `startSolved` → `ambiguous(goal, [probe start])`; other refusal → `invalidLevel` |
| Domain vector (internal) | [Int], one 0/1 per (free pendulum, slot) | free pendulums ascending, slots ascending, 1 held (`domainSizes` order); `goal` of the hidden schedule; `schedule(_:values:)` its inverse with locked pendulums at their hidden holds |
| Key image (internal) | loop L, pendulums [[pivot, A, offset, direction, mark, locked, bits…]], width w, window [first, last] | two per recipe (identity, line mirror: p → w − 1 − p, m → w − 1 − m, o → −o, d → −d); hidden holds of locked pendulums as bits per slot, 0s for free ones; rows sorted ascending; encoded with sorted keys |

Indices: band indices are 0 … 4 in code, the stored `band` field and the idea introduction; prose bands 1 … 5.
Pendulums are indexed 0 … n − 1 in pivot order of the draft (pivots strictly increasing for generated levels; the
level rules do not require it). Pendulum ids "p<k>" (`PendulumTimeglassRun.pendulumID`); slots 0 … loop − 1; a toggle
adds or removes one pendulum from one slot. Ticks 0 … horizon; slot of the step from tick t is t mod loop.

State transitions: none (immutable values). The candidate pipeline: pattern, loop and T → pendulums → width → hidden
holds → clash-free run with marks at T → window → probed and repaired → walked → level → accepted → taught → unseen →
entry; each arrow may reject with the reasons of spec clarify Q2, in this order: `blocked`, `clash`, `invalidLevel`
(the probe level), the probe's `uncertified`, `targetFails`, `unsolvable`, `undecided`, the repair's `ambiguous`,
`walk`, `invalidLevel` (the level at the start), `targetFails`, `invalidLevel` (a thrown solver error), the shared
acceptance verdicts (`trivial`, `unsolvable`, `undecided`, `uncertified`, `ambiguous`, `targetFails`, `outOfBand`,
`overBudget`, `noContrast`, `unverified`), `untaught`, `duplicate`.

Stored entry (spec Q8): `attempt`, `authored`, `band`, `contrast` ({`move`: row ["p<k>", slot], `reason`: the
judgement's `canonicalText`}), `idea` and `note` (absent when nil), `index`, `level` (canonical level JSON object),
`moveCount`, `moves` (rows ["p<k>", slot]), `palette`, `repairs`, `slot`, `solutionCount`, `target` ({"holds":
[[…], …]}), `tier`, `variety`, `work`, `world`. Document: `digest`, `entries`, `id`, `rejections`, `schema` (1),
`seed` (16 lowercase hex digits). No certificate is stored.

Deterministic fixture format: the resource is `CurriculumDocument.encoded(using: CanonicalJSON.encoder)` (sorted keys,
no whitespace, one trailing LF, ASCII); a level object is byte-identical to `PendulumTimeglassLevel.canonicalData()`
without its LF once re-encoded; schedules print as `TimeglassSchedule.line` ("-" for an empty slot, slots joined by
"|"); seeds print as 16 lowercase hex digits (`CurriculumText.seedHex`).
