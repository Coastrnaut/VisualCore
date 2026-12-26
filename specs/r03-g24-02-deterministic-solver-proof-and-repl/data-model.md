# Data model: R03-G24-02 — Snowflake Foundry solver, proof and replay

Every entity below is a proposal until installed; contracts/solver.md lists the declarations. No VisualCore entity is
added or changed. Values are the g2402 model's (spec §Model predictions; prediction digest `a24fe8e1…`), each one
reproduced by the plan-time scratch compile (research §1).

## SnowflakeFoundryCore

| Entity | Fields | Rules |
|---|---|---|
| `SnowflakeFoundrySolverError` | `budget(Int)`, `start(String)` | `ReasonCodedError`, reason code `r3-g24.solver`; budget (1 … 100,000,000) before the board; `start` carries `"board"` |
| `SnowflakeFoundryContrast` | `move: SnowflakeFoundryEdit`, `reason: SnowflakeFoundryJudgement` | the first move of `SnowflakeFoundryPuzzle.moves(in: target)` whose rule does not solve; `reason` = `physicalJudge` (`missing` or `excess`), never `solved` or `impossible`; on the 19 solvable model levels the first listed move |
| `SnowflakeFoundryWitness` | `target: SnowflakeFoundryRule`, `moves: [SnowflakeFoundryEdit]`, `changedEntries: Int`, `solutionCount: Int`, `work: Int`, `contrast: SnowflakeFoundryContrast?`, `certificate: ProductRefutation?`, `contradictsFlag: Bool` | public memberwise init (tests build tampered copies); `moveCount = moves.count` (= `changedEntries`, 0 … 6); `isUnique = solutionCount == 1` (1 … 729); `target` a board with `physicalJudge` `solved`; `moves` in ascending dial order, one per changed free dial, no locked dial; `work` 1 … 1,093 for a valid level; `certificate` never nil for a valid level (at most 729 entries); `contradictsFlag = level.certifiedImpossible` |
| `SnowflakeFoundrySolverResult` | `solved(SnowflakeFoundryWitness)`, `trivial(SnowflakeFoundryWitness)`, `unsolvable(work:certificate:)`, `undecided(work:)` | `trivial` exactly when the kept cost is 0 (never from a level's own start); no `stranded` case |
| Search entry vector | `[Int]`, length F (free dials, 1 … 6), each 0 … 2 | variable i ↔ dial `freeDials[i]`, ascending; locked dials are not variables |
| Board | `SnowflakeFoundryRule` | `isBoard`: exactly 6 dials, each 0 … 2, every locked dial at its stored value (a locked index outside the level gives false, never a trap); 3^F boards (729 for fx-small, 81 for locked, 243 for cx-pinned, 9 for sf-12) |
| Certificate | `ProductRefutation` (`domainSizes`, entries `deadEnd(prefix:constraint:)` / `solution(_:)`) | `domainSizes == domainSizes(level)` (3 per free dial); constraint 0 (a target cell surely empty) or 1 (a cell outside the target surely ice) on any prefix; entries = dead ends + solutions; checked from the level alone |
| Node bound (arithmetic, tests) | F free dials | work = 1 + 3 · L (L the live proper prefixes) ≤ 1 + Σ_(k = 1 … F) 3^k (the whole tree) ≤ 1,093; largest found 898 (`r03-g24-worst`) |
| Replay digest | `String`, 64 lowercase hex | `FingerprintChain` over the play's `fingerprint` before the first action and after each: actions + 1 fingerprints; model `b014f566…` for the 22-action list on `r03-g24-locked`, pinned (`pinnedReplayDigest`) after `host-core` and `host-core-r2` print it identically; action 7 set to k3→2 `00b2a043…`; empty list `3b2e75fd…`; locked's witness (3 actions) `425de14c…` |
| R03-F07 parts | `(solution: [SnowflakeFoundryEdit], shortest: Int, explored: Int)` | (moves, move count, work) |
| Search shape (internal) | `sizes: [Int]` from `searched` | equal to `domainSizes(level)`: F entries of 3, 1 … 6 entries |

## Model levels (26; spec §Model predictions)

| Group | Levels | Results |
|---|---|---|
| R03-G24-01 fixed | fx-small, cx-symmetry, cx-reach, cx-twins, solo, locked, plain, thaw, wide, tight | 7 solved, 3 unsolvable; works 25, 10, 1, 25, 25, 13, 91, 49, 79, 37 |
| Data-only | cx-pinned, cx-short, cx-flag, worst | unsolvable (19); solved, `verify` false (25); solved, `contradictsFlag` (13); solved, 486 solutions (898) |
| Seeded (seed 2402) | sf-01 … sf-12 | 3 unsolvable (sf-02, -07, -09), 3 unique (sf-10, -11, -12), 6 several; works together 360 |

All 26: 19 solvable, 7 unsolvable, 628 solving rules, 10,620 rules over the free dials, works 1,670 together.

## Test fixtures (format)

| Item | Format |
|---|---|
| Fixed levels | `SnowflakeFoundryFixtures.fxSmall()` … `tight()`, `all()` (R03-G24-01, read-only; `SnowflakeFoundryTestFixtures.swift:86 … 162`) |
| Data-only levels | `SnowflakeFoundrySolverFixtures.cxPinned()` (tight's data with dial 5 locked at 2, flagged; `95faa7f6da886ae09f4c971c757fcde8ed9ccea118140fd41668040bbdb6a289`), `cxShort()` (fx-small's data with budget 3; `1fad8986f727e49b3c73c6221137ea8c4c235f78167d5e8d8825189954fd3749`), `cxFlag()` (locked's data, flagged; `02cbfc863cbd40bdfcc60c63bd4a93b55c150a69f3037a17f74636f1a8f2e5b3`), `worst()` (mould 1,1,1,1,1,1, seed 1.0, 7 ticks, start `111111`, no lock, target 1.0, budget 40; `2457ce1a0164c7f6027dcdf562694e2ee98499deb589b2b1cb06aaecdbcdbe6f`) through the level initializer |
| Seeded levels | `SnowflakeFoundrySolverFixtures.sf(_ n: Int)`, n 1 … 12, through `make(_:mould:seeds:ticks:start:locked:budget:flagged:target:)` with id `sfID(_:)` ("r03-g24-sf-<nn>"); the literals of spec §Model predictions (cells as "q.r" texts through `SnowflakeFoundryFixtures.cells`, sorted row-major); fingerprints of the model output (sf-01 `f411169b…` … sf-12 `c9dbdda8…`) |
| Expected rows | `SnowflakeFoundryModelRow` (id, kind, edits `k<n>-><v>`, budget, solutions, work, entries, dead ends per constraint, start line, start judgement, target line, contrast text, breadth-first discovered count, reach, verifies, flagged), parsed in a loop by `rows()` from the 26 `;`-separated lines of `static let table` |
| Plain count | `SnowflakeFoundrySolverFixtures.plainCount(_:)`: the rules of `SnowflakeFoundryFixtures.allRules` whose `SnowflakeFoundryPlain.judgeText(level, rule.dials)` is "solved" (physical, flag ignored) |
| Breadth-first oracle | `SnowflakeFoundrySolverFixtures.breadthFirst(_:)`: `PuzzleShortestPath.search(SnowflakeFoundryPuzzle(level:), from: level.startRule, budget: 729, isGoal: isSolved)`; length, target and discovered count, nil when exhausted (clarify Q14; test-only) |
| Node bound | `SnowflakeFoundrySolverFixtures.wholeTree(_:) -> Int` (1 + Σ 3^k over the free dials) and the live-prefix count of solver test 20 |
| Replay script | internal `enum SnowflakeFoundryReplayScript` in `SnowflakeFoundryReplayTests.swift`: `static let table: [String]` (22 `;`-separated rows: kind, dial id, value, tick, expected result `ok` or the refusal reason, cue, rule line, edits, outcome text; spec §Model predictions' replay table), `static let actions: [SnowflakeFoundryAction]` (built in a loop by `build()` over `fields(_:)`), `static func actionSevenV2() -> [SnowflakeFoundryAction]` |

State transitions: none (pure functions). The play's transitions (R03-G24-01) are only replayed.

Validation order of `solve`: budget → board → search. Result order: shared refusal → `.budget` or `undecided(work: 0)`;
nil outcome → `undecided(work: 0)`; unfinished → `undecided(work:)`; no best → `unsolvable`; `rule(level, values:
best)` nil, `physicalJudge` not `solved`, `steps` nil or a step index outside the variables → `undecided(work:)`; cost
0 → `trivial`; else `solved`.
