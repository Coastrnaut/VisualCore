# Data model: R03-G23-02 — Aurora Geode solver, proof and replay

As installed by the solver commit `0135a624e` (reconciled 2026-12-26, T-R03G2302-033; contracts/solver.md gives every
first line and its installed line number). Committed inputs are cited by file and line.

## Inputs (committed, R03-G23-01)

| Entity | Where | Used for |
|---|---|---|
| `AuroraGeodeLevel` | `AuroraGeodeLevel.swift:165`; init `:219 … 221` | the level: crystal W × H (4 … 10), cuts, sources, locked indices, 8 target masks, edit budget ≤ 40, `certifiedImpossible` |
| `AuroraGeodeSetting` | `:113` (unchecked, `:117 … 120`; `line` `:124`) | a board: one `AuroraGeodeSource` (`:88`, x, y, aim; `text` "x.y/aim" `:104`) per level source |
| `AuroraGeodeEdit` | `:144` (`source`, `kind` `.turn`/`.step` `:134`, `direction`) | a puzzle move |
| `AuroraGeodeJudgement` | `AuroraGeodeCrystal.swift:57` (`solved`, `dark`, `stray`, `impossible`; `canonicalText` `:69`) | verdict of a setting |
| `AuroraGeodeCrystal` | `:110` | `domainSizes` `:266`, `setting(_:values:)` `:282`, `firstViolation` `:296`, `violates` `:306`, `physicalJudge` `:202`, `moves` `:213`, `applied` `:236`, `isInterior` `:153`, `sourceID` `:313` |
| `AuroraGeodePuzzle` | `AuroraGeodePuzzle.swift:18` | `PuzzleRules` over settings and edits; `isSolved` `:57` |
| `AuroraGeodePlay`, `AuroraGeodeAction` | `AuroraGeodePlay.swift:125`, `:31` | replay and witness play; `fingerprint` `:203 … 213` |

## Variables of the enumeration

For free source q (ascending `level.freeSources`, `AuroraGeodeLevel.swift:334`): variable 2q is its aim (domain 8),
variable 2q + 1 its interior-point index (domain n = `interior(level).count`, row-major, 7 … 81). Locked sources are
not variables. `setting(_:values:)` maps a full vector back (locked sources as stored); a shared point is allowed there
and refuted by constraint 0. Constraints: 0 shared point, 1 dark band (full prefix only), 2 stray band.

## New entities

### `AuroraGeodeSolverError` (public enum)

| Case | When | Reason code |
|---|---|---|
| `budget(Int)` | budget outside 1 … 100,000,000, or the shared enumeration's `.budget` | `r3-g23.solver` |
| `start(String)` | `start` (or the level start) is no board; payload "board" | `r3-g23.solver` |

### `AuroraGeodeContrast` (public struct)

`move: AuroraGeodeEdit`, `reason: AuroraGeodeJudgement` (never `solved` or `impossible`).

### `AuroraGeodeWitness` (public struct)

| Field | Meaning |
|---|---|
| `target` | the solved setting the walk found (least edits; first in discovery order) |
| `moves` | the edits from the origin to `target` |
| `solutionCount` | solving settings counted by the enumeration |
| `searchWork` | enumeration nodes |
| `states` | settings discovered by the walk |
| `contrast` | one edit from `target` that no longer solves, with its physical judgement; nil if none |
| `certificate` | the enumeration's refutation (nil above 65,536 entries) |
| `contradictsFlag` | `level.certifiedImpossible` while a witness exists |
| `moveCount`, `isUnique`, `work` | computed: `moves.count`, `solutionCount == 1`, `searchWork + states` |

### `AuroraGeodeSolverResult` (public enum)

| Case | Meaning |
|---|---|
| `solved(witness)` | a witness of at least one edit |
| `trivial(witness)` | the origin already solves (never from a level's own start) |
| `stranded(solutionCount:reachable:work:certificate:)` | solving settings exist, none reachable from the origin; reachable ≤ the walk's budget (the rest), equal to it when exactly that many settings fill the queue (cx-boxed at budget 89: 8 of 8) |
| `unsolvable(work:certificate:)` | no solving setting; the certificate proves it when kept |
| `undecided(work:)` | the budget ran out, or a step that cannot fire failed |

### Internal observation

`searched(_:start:budget:)` (`AuroraGeodeSolver.swift:179`) → `(result, sizes, search: ProductSearchOutcome?, walk:
ShortestPathOutcome<…>?, walkBudget: Int?)`; `search` nil when the enumeration refused, `walk` nil when the walk did not
run or refused, `walkBudget` nil when the walk was not called (rest below 1, no solution, unfinished enumeration).

## Work, budgets and limits

| Quantity | Value | Source |
|---|---|---|
| `defaultBudget` | 1,000,000 | clarify Q9, Q12; FR-R03G2302-005 |
| `maxBudget` | 100,000,000 | clarify Q9; FR-R03G2302-011 |
| `certificateLimit` | 65,536 | clarify Q5 |
| enumeration nodes | 1 + Σ L_q · (8 + 8n) | spec §Budget versus levels |
| two-free-source bound | 425,745 + 414,720 = 840,465 | model `report.py` |
| one-free-source bound | 657 + 648 = 1,305 | model |
| `r03-g23-worst` | 425,745 nodes at the default budget (arithmetic and model); tested at 10,000 → `undecided(work: 10000)` (1,516 ms in `probe`, 3.6 … 4.9 s in the parallel 110-test runs) | amendment P1 |
| `r03-g23-wide` | 397,550,497 nodes; tested at 10,000 → `undecided(work: 10000)` (2,771 ms in `probe`, 7.3 … 9.2 s in the parallel runs); at 1,000 → `undecided(work: 1000)` | model live prefixes 1, 89, 7,764, 663,684 |
| largest kept certificate in the tests | cx-detour, 1,741 entries | model row, asserted |
| largest walk in the tests | fx-small, 1,573 discovered settings | model row, asserted |

## Test levels (data-only; in `AuroraGeodeSolverFixtures`)

Level data in the initializer's order (`AuroraGeodeLevel.swift:219 … 221`); cuts NE, NW, SW, SE; targets by compass
index E, NE, N, NW, W, SW, S, SE (bit b = band b). Values from the model's `data.py`; fingerprints from `report.py`.

| Level | W × H | Cuts | Sources (x.y/aim) | Locked | Targets | Budget | Flag | Fingerprint |
|---|---|---|---|---|---|---|---|---|
| `r03-g23-cx-boxed` | 4 × 4 | 0, 0, 0, 0 | `1.1/0`, `2.1/0`, `1.2/0`, `2.2/0` | 1, 2, 3 | 7, 0, 7, 0, 0, 0, 1, 0 | 3 | no | `4d617598e72e60ce1fa782bf628c23284e0e3588f575c9827497037109cdf853` |
| `r03-g23-cx-detour` | 5 × 4 | 2, 0, 0, 0 | `1.1/1`, `2.2/5`, `3.1/2` | 1 | 0, 7, 6, 0, 3, 0, 6, 0 | 3 (parameter) | no | `f82980bbb180276c75e962a8d40614b34a20670db251cef88d93a57de4b3dbb9` |
| `r03-g23-cx-flag` | locked's data | | | | | | yes | `6ee0d60d377010c850bd24a8cd0cd39124a49cb72e84ecf60df942de32b8d88f` |
| `r03-g23-worst` | 10 × 10 | 0, 0, 0, 0 | `1.1/0`, `2.1/0` | none | 7, 0, 7, 0, 7, 0, 7, 0 | 40 | no | `3f91b0995bcec19be557adb6730486305133064715f1ae52ca677db96ca5b6e7` |

The 12 seeded levels `r03-g23-sf-01` … `-12`: data and results as the spec's seeded table (§Model predictions), full
fingerprints from the model's `report.py` (sf-01 `41b3e423…` … sf-12 `2dd5e961…`), written as literals by agent C.
Every data-only and seeded level loaded with the model's fingerprint on the first run
(`testLevelsLoadWithTheModelFingerprints` prints `PROBE fingerprint <id> <hex>` for the 16).

## Replay data

- `AuroraGeodeReplayScript.actions()`: the 24 actions of spec §Replay on `r03-g23-locked`; `expected`: one text per
  action (accepted with the edit count and setting, or the rejection reason and cue).
- Digests (model, each reproduced by the Swift code): list
  `daf06bf548e0a05f75d1390edb2b4f2c828ec817bf1fbb5585e1747d4c77edaa` (pinned in `AuroraGeodeReplayTests` after
  `host-core` and `host-core-r2` printed it, compared from `host-core-r3` on), action 7 aim 3
  `07363ab5ce972efeea3adacbd59eabe8ccb40d831dda02e5dc4f9798bc383d21`, empty
  `8eafab8eb3d41e729f503fe146d68796039341ed1a8aa4a28d0e1ebf28639e99`, locked's witness
  `0dfb5c23b4f199b93f788f62fbf720e66ca583464dd20a9d24e76fcddfbbf839` (the last three printed beside the computed values
  with "agrees", never pinned).
- The replay tests load their levels through the file's `private enum ReplayLevels` (the 24 small levels solved once
  per process); `AuroraGeodeReplayScript.table` holds the 24 action rows from which `actions()` is built in a loop;
  `expected` is its own literal list (5 fields: reason or "ok", cue, setting line, edits spent, outcome).

## State transitions

None stored. The solver is a function; the play's state machine is R03-G23-01's (`AuroraGeodePlay.apply`, `:219`).
