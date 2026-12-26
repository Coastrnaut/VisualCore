# Data model: R03-G20-02 — Time-Lock Labyrinth solver, proof and replay (as installed)

Reconciled with the installed sources and tests at T-032 (2026-12-25).

## VisualCoreSimulation (lifts)

| Entity | Fields | Rules |
|---|---|---|
| `BlockJudgementMemo` | `blockSize: Int`, `blocks: Int` (stored as max(0, blocks)), private kept `keys: [[Int]?]` and `judgements: [Int?]` (one per kept depth, at most min(blocks, 64)), `runs: Int` (`public private(set)`) | `Sendable`, `Equatable`; depth c = prefix.count / blockSize; c ≥ blocks → judge, not kept; equal key → reuse; else judge the whole prefix and replace; `runs` counts judge calls; `keptCount` 0 … min(blocks, 64); `blockSize` < 1 → judge every call, nothing kept; depths from 64 on → judge every call, not kept; the judge is passed per call and must be the same for one memo |
| `BlockToggle` | `block: Int`, `slot: Int`, `opens: Bool` | `Sendable`, `Hashable`; `opens` true for a step of +1 (0 → 1), false for −1 |
| `BinaryBlockOutcome` | `dial: CheapestDialOutcome`, `toggles: [BlockToggle]?` | `Sendable`; `dial` unchanged from `CheapestDialSearch.run`; `toggles` nil exactly when `dial.best` is nil or a step fails the guard (never expected); otherwise entry order, count = `dial.bestCost` |
| Synthetic judge (tests) | blockSize 3, blocks 3 | only whole blocks judged: 0 when a decided block is all 0, else 1 when two neighbouring decided blocks are equal, else nil |

## TimeLockLabyrinthCore

| Entity | Fields | Rules |
|---|---|---|
| `LabyrinthSolverError` | `budget(Int)`, `start(String)` | `ReasonCodedError`, reason code `r3-g20.solver`; budget (1 … 100,000,000) before the board; `start` carries `"board"` |
| `LabyrinthContrast` | `move: LabyrinthToggle`, `reason: LabyrinthJudgement` | the first toggle of `TimeLockLabyrinthPuzzle.moves(in: target)` whose patterns do not escape; `reason` = `physicalJudge` (`caught:<t>:<j>` or `stranded`), never `escaped` or `impossible` |
| `LabyrinthWitness` | `target: LabyrinthPatterns`, `moves: [LabyrinthToggle]`, `changedEntries: Int`, `solutionCount: Int`, `work: Int`, `contrast: LabyrinthContrast?`, `certificate: ProductRefutation?`, `contradictsFlag: Bool` | `moveCount = moves.count` (= `changedEntries`); `isUnique = solutionCount == 1`; `target` a board with `physicalJudge` `escaped`; `moves` in entry order, no locked gate; `certificate` nil past 65,536 entries; `contradictsFlag = level.certifiedImpossible` |
| `LabyrinthSolverResult` | `solved(LabyrinthWitness)`, `trivial(LabyrinthWitness)`, `unsolvable(work:certificate:)`, `undecided(work:)` | `trivial` exactly when the kept cost is 0; no `stranded` case |
| Search entry vector | `[Int]` of length F · loop (2 … 48), values 0 or 1 | entry e ↔ free gate `freeGates[e / loop]`, slot `e % loop`; 1 = open; locked gates are not entries |
| Board | `LabyrinthPatterns` | `isBoard`: gateCount lists, each `loop` values of 0/1, locked lists equal to their stored patterns; 2^(F · loop) boards |
| Certificate | `ProductRefutation` (`domainSizes`, entries `deadEnd(prefix:constraint:)` / `solution(_:)`) | `domainSizes` = `domainSizes(level)`; constraint 0 (late or stranded) or 1 (contact); checked from the level alone |
| Replay digest | `String`, 64 lowercase hex | `FingerprintChain` over the play's `fingerprint` before the first action and after each: actions + 1 fingerprints; the 21-action list on fx-small gives `892356c3cfcb8897762c83db004baa726c68bc3fdadb3344e01d8d4b1bcd4c4b` (pinned, equal to the model) |
| R03-F07 parts | `(solution: [LabyrinthToggle], shortest: Int, explored: Int)` | (moves, move count, work) |
| Timeline runs (internal) | `Int` | the memo's `runs` from `searched`; ≤ work |

## Test fixtures (format)

| Item | Format |
|---|---|
| Fixed levels | `LabyrinthFixtures.fxSmall()` … `tight()` (R03-G20-01, read-only) |
| Data-only levels | `LabyrinthSolverFixtures.cxFlag()` (cx-after's data with `certifiedImpossible` true; fingerprint `e39f33b38aca008e107a93ed0cb9415f87b3792c369c2d7c7310dcd00107fe99`; the model's `c73ff2714a0ee337b90ed981e13d048086b2f5ba5b889260e243e165d0b73a51` is the same data with the flag false), `fxB2()` (fingerprint `1576d67c…`) through the level initializer |
| Seeded levels | `LabyrinthSolverFixtures.sf(_ n: Int)`, n 1 … 20, through `make(_:columns:rows:route:gates:loop:locked:lockedPattern:sentinels:hold:horizon:budget:)` with id `sfID(_:)`; literals: columns, rows, route, gate indices, loop, locked + stored pattern, sentinel pivot/axis/A/offset/direction, hold, horizon, budget |
| Expected rows | `LabyrinthModelRow` (id, kind, toggles `g<k> s<slot>`, solutions, work, runs, entries, dead ends, target text, contrast text), parsed in a loop by `rows()` from the 31 `;`-separated lines of `static let table` |
| Plain count | `LabyrinthSolverFixtures.plainCount(_:)`: pattern sets of `LabyrinthFixtures.plainAllPatterns` whose `LabyrinthFixtures.plainJudge` (physical, flag ignored) reads `escaped:<tick>`; equals the solution count and the certificate's proven count on all 31 levels |
| Replay script | `LabyrinthReplayScript.table` (21 rows of kind, gate id, slot, tick), `actions`, `actionFiveSlotTwo()` |
| Lift cases | `[Int]` literals (`[0,0,0, 1,1,1, 0,1,0]`, `[1,0,0, 0,1,0, 0,0,1]`), budgets 700 / 701 / 0, blocks 0 with `[]`, 13 × 5 |

State transitions: none (pure functions). The play's transitions (R03-G20-01) are only replayed.

Validation order of `solve`: budget → board → search. Result order: shared refusal → `.budget` or `undecided(work: 0)`;
nil outcome → `undecided(work: 0)`; unfinished → `undecided(work:)`; no best → `unsolvable`; target not re-judged
`escaped` or toggles nil or block out of range → `undecided(work:)`; cost 0 → `trivial`; else `solved`.
