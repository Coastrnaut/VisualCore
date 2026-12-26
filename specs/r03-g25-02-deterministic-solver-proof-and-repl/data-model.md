# Data model: R03-G25-02 — Geode Locksmith solver, proof and replay

Every entity below is a proposal until installed; contracts/solver.md lists the declarations. No VisualCore entity is
added or changed. Values are the g2502 model's (spec §Model predictions; prediction digest `b0d6decd…`), each one
reproduced by the plan-time scratch compile (research §1).

## GeodeLocksmithCore

| Entity | Fields | Rules |
|---|---|---|
| `GeodeLocksmithSolverError` | `budget(Int)`, `start(String)` | `ReasonCodedError`, reason code `r3-g25.solver`; budget (1 … 100,000,000) before the board; `start` carries `"board"` |
| `GeodeLocksmithContrast` | `move: GeodeLocksmithEdit`, `reason: GeodeLocksmithJudgement` | the first move of `GeodeLocksmithPuzzle.moves(in: target)` whose state does not solve; `reason` = `physicalJudge` (`missing` or `excess`), never `solved` or `impossible`; on the 18 solvable model levels the first listed move (the first free ring +1) |
| `GeodeLocksmithWitness` | `target: GeodeLocksmithState`, `moves: [GeodeLocksmithEdit]`, `changedEntries: Int`, `solutionCount: Int`, `work: Int`, `contrast: GeodeLocksmithContrast?`, `certificate: ProductRefutation?`, `contradictsFlag: Bool` | public memberwise init (tests build tampered copies); `moveCount = moves.count` (0 … 18, the ring-and-line distance from the start); `changedEntries` the variables that differ (0 … 5; fx-small 4 edits over 3 entries); `isUnique = solutionCount == 1` (1 … 9,072); `target` a board with `physicalJudge` `solved`; `moves` ±1 edits in the shared steps' order (the normal's turns, the offset's shifts, then each free ring inside out), no locked ring; `work` 1 … 10,885 for a valid level; `certificate` never nil for a valid level (at most 9,072 entries); `contradictsFlag = level.certifiedImpossible` |
| `GeodeLocksmithSolverResult` | `solved(GeodeLocksmithWitness)`, `trivial(GeodeLocksmithWitness)`, `unsolvable(work:certificate:)`, `undecided(work:)` | `trivial` exactly when the kept cost is 0 (never from a level's own start); no `stranded` case |
| Search vector | `[Int]`, length 2 + free rings (2 … 5) | [normal 0 … 5, offset + R 0 … 2R, then free ring turns 0 … 5 inside out]; locked rings are not variables; `wraps` [true, false, true …] |
| Board | `GeodeLocksmithState` | `isBoard`: exactly R turns, each 0 … 5, every locked ring at its stored turn (a locked index outside the level is skipped, never a trap), a normal 0 … 5, an offset −R … R; 6 · (2R + 1) · 6^free boards (1,080 for fx-small, 180 for locked, 30 for cx-pinned, 9,072 for deep) |
| Certificate | `ProductRefutation` (`domainSizes`, entries `deadEnd(prefix:constraint:)` / `solution(_:)`) | `domainSizes == domainSizes(level)` ([6, 2R + 1, 6 …]); constraint 0 (a target cell surely missing) or 1 (a crystal surely in the key outside the target) on prefixes of length ≥ 2; entries = dead ends + solutions; checked from the level alone |
| Node bound (arithmetic, tests) | sizes s₀ … s_(n−1) | work = 1 + Σ over live proper prefixes of the next size ≤ 1 + Σ_(k = 1 … n) Π_(j < k) s_j (the whole tree): 1,297 for R = 2 with two free rings, 10,885 for R = 3 with three; largest found 3,145 (`r03-g25-worst`) |
| Edit distance (internal) | `editDistance(level, from:, to:) -> Int?` | Σ of `RingTurns.costRows(from: vector(from), sizes:, wraps:)` at vector(to); nil unless both are boards; equals the breadth-first distance over `GeodeLocksmithPuzzle` |
| Replay digest | `String`, 64 lowercase hex | `FingerprintChain` over the play's `fingerprint` before the first action and after each: actions + 1 fingerprints; model `ac62c557…` for the 27-action list on `r03-g25-locked`, pinned (`pinnedReplayDigest`) after `host-core` and `host-core-r2` print it identically; action 15 turned g1− `39a9eed1…`; empty list `157f6a5d…`; locked's witness (4 actions) `26fc2c3c…` |
| R03-F07 parts | `(solution: [GeodeLocksmithEdit], shortest: Int, explored: Int)` | (moves, move count, work) |
| Search shape (internal) | `sizes: [Int]` from `searched` | equal to `domainSizes(level)`: 2 … 5 entries |

## Model levels (26; spec §Model predictions)

| Group | Levels | Results |
|---|---|---|
| R03-G25-01 fixed | fx-small, cx-mass, cx-shape, cx-cleave, solo, locked, plain, deep, wide, tight | 7 solved, 3 unsolvable; works 145, 121, 121, 97, 55, 49, 97, 211, 175, 169 |
| Data-only | cx-pinned, cx-short, cx-flag, worst | unsolvable (37); solved, `verify` false (145); solved, `contradictsFlag` (49); unsolvable (3,145) |
| Seeded (seed 2502) | sd-01 … sd-12 | 3 unsolvable (sd-09, -10, -11), 3 unique (sd-01, -03, -12), 6 several; works together 1,812 |

All 26: 18 solvable, 8 unsolvable, 41 solving states, 79,806 states over the free coordinates, works 6,428 together,
certificates 5,351 entries together.

## Test fixtures (format)

| Item | Format |
|---|---|
| Fixed levels | `GeodeLocksmithFixtures.fxSmall()` … `tight()`, `all()` (R03-G25-01, read-only; `GeodeLocksmithTestFixtures.swift:85 … 160`) |
| Data-only levels | `GeodeLocksmithSolverFixtures.cxPinned()` (locked's data with both rings locked, flagged; `74f004640b102d1f1d22d20e40226a3832e83afd0362a46d31ce6dbf6cb4704a`), `cxShort()` (fx-small's data with budget 3; `b249cc15ccd19516d81d5f743810a9a00806b1b7e47a86eb24140b7f5811c218`), `cxFlag()` (locked's data, flagged; `4beb07fb6b6136a0d9495a209cbb05413291aaa4370d24f74f4ac54ba89d50c7`), `worst()` (R 3, the 30 crystals of spec §Model predictions, start `000/0/-3`, no lock, the 18-cell target of rings 1 and 2, budget 40, flagged; `539d8d2e566e7618e407ba30237fc3214ae473326ed3eabf094bf471b0642385`), each through `GeodeLocksmithFixtures.level(_:rings:crystals:start:locked:target:budget:certified:)` |
| Seeded levels | `GeodeLocksmithSolverFixtures.sd(_ n: Int)`, n 1 … 12, through `make(_:rings:crystals:start:locked:budget:flagged:target:)` with id `sdID(_:)` ("r03-g25-sd-<nn>"); the literals of spec §Model predictions (crystals and target as row-major "q.r" texts, the start a model line, locked rings as indices); fingerprints of the model output (sd-01 `76778d49…`, sd-02 `4b85c6a5…`, sd-03 `3986a9fc…`, sd-04 `170c3506…`, sd-05 `6f721e76…`, sd-06 `0cb2f2f3…`, sd-07 `cf0c9314…`, sd-08 `eb276b3d…`, sd-09 `6b1595f4…`, sd-10 `1339c0f9…`, sd-11 `fe712717…`, sd-12 `0ba990a9…`; the tests hold all 64 digits) |
| Expected rows | `GeodeLocksmithModelRow` (id, kind, edits `cut±` / `shift±` / `g<k>±`, budget, changed, solutions, work, entries, dead ends per constraint, start line, start judgement, target line, contrast text, breadth-first discovered count, reach, verifies, flagged), parsed in a loop by `rows()` from the 26 `;`-separated lines of `static let table` |
| Plain count | `GeodeLocksmithSolverFixtures.plainCount(_:)`: the states of `GeodeLocksmithFixtures.allStates` whose `GeodeLocksmithPlain.judgeText(level, state)` is "solved" (physical, flag ignored) |
| Breadth-first oracle | `GeodeLocksmithSolverFixtures.breadthFirst(_:)`: `PuzzleShortestPath.search(GeodeLocksmithPuzzle(level:), from: level.startState, budget: 9,072, isGoal: isSolved)`; length, target and discovered count, nil when exhausted (Q14; test-only) |
| Node bound | `GeodeLocksmithSolverFixtures.wholeTree(_:) -> Int` (1 + Σ_k Π_(j < k) s_j over `domainSizes`) and the live-prefix count of solver test 21 |
| Replay script | internal `enum GeodeLocksmithReplayScript` in `GeodeLocksmithReplayTests.swift`: `static let table: [String]` (27 `;`-separated rows: kind (`turnRing`, `turnCut`, `shiftCut`, `undo`, `redo`, `restart`, `commit`), ring id, step, tick, expected result `ok` or the refusal reason, cue, state line, edits, outcome text; spec §Model predictions' replay table), `static let actions: [GeodeLocksmithAction]` (built in a loop by `build()` over `fields(_:)`), `static func actionFifteenV2() -> [GeodeLocksmithAction]` |

State transitions: none (pure functions). The play's transitions (R03-G25-01) are only replayed.

Validation order of `solve`: budget → board → search. Result order: shared refusal → `.budget` or `undecided(work: 0)`;
nil outcome → `undecided(work: 0)`; unfinished → `undecided(work:)`; no best → `unsolvable`; `state(level, values:
best)` nil, `physicalJudge` not `solved`, `steps` nil or a step outside the variables or not ±1 → `undecided(work:)`;
cost 0 → `trivial`; else `solved`.
