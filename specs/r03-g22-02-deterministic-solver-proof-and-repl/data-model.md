# Data model: R03-G22-02 — Moire Observatory solver, proof and replay

Every entity below reads as installed (T-015, 2026-12-26; solver commit `a6597104c`); contracts/solver.md lists the
declarations. No VisualCore entity is added or changed.

## MoireObservatoryCore

| Entity | Fields | Rules |
|---|---|---|
| `MoireSolverError` | `budget(Int)`, `start(String)` | `ReasonCodedError`, reason code `r3-g22.solver`; budget (1 … 100,000,000) before the board; `start` carries `"board"` |
| `MoireContrast` | `move: MoireDialEdit`, `reason: MoireJudgement` | the first move of `MoireObservatoryPuzzle.moves(in: target)` whose setting does not solve; `reason` = `physicalJudge` (`missing`, `forbidden` or `strays`), never `solved` or `impossible` |
| `MoireWitness` | `target: MoireSetting`, `moves: [MoireDialEdit]`, `changedEntries: Int`, `solutionCount: Int`, `work: Int`, `contrast: MoireContrast?`, `certificate: ProductRefutation?`, `contradictsFlag: Bool` | public memberwise init (tests build tampered copies: contract §Behaviour `verify`); `moveCount = moves.count` (= `changedEntries`); `isUnique = solutionCount == 1`; `target` a board with `physicalJudge` `solved`; `moves` in variable order (free layer ascending, rotation before offset), no locked layer; `certificate` nil past 65,536 entries; `contradictsFlag = level.certifiedImpossible` |
| `MoireSolverResult` | `solved(MoireWitness)`, `trivial(MoireWitness)`, `unsolvable(work:certificate:)`, `undecided(work:)` | `trivial` exactly when the kept cost is 0; no `stranded` case |
| Search entry vector | `[Int]`, length 2F (F = free layers, 1 … 4), variable 2q in 0 … 7, variable 2q + 1 in 0 … p − 1 | variable 2q ↔ rotation of `freeLayers[q]`, 2q + 1 ↔ its offset; locked layers are not variables |
| Board | `MoireSetting` | `isBoard`: exactly `layerCount` rotations and offsets, each rotation 0 … 7, each offset 0 … p − 1 of its layer, every locked layer at its stored rotation and offset (a locked index outside the level gives false, never a trap); Π over free layers of 8 · p boards (768 for fx-small) |
| Certificate | `ProductRefutation` (`domainSizes`, entries `deadEnd(prefix:constraint:)` / `solution(_:)`) | `domainSizes == domainSizes(level)` (8 and p per free layer); constraint 0 (a target not lit; the only one on a proper prefix), 1 (a forbidden point a star) or 2 (strays above the allowance) on a full prefix; checked from the level alone |
| Node bound (arithmetic, tests) | free-layer periods p_1 … p_F | 1 + Σ_(k = 0 … F − 1) 8^k · 8 · (1 + p_(k+1)); 32,761 at the level limits (4 free layers of period 6); the whole tree Π-prefix sum is 6,324,921 there |
| Replay digest | `String`, 64 lowercase hex | `FingerprintChain` over the play's `fingerprint` before the first action and after each: actions + 1 fingerprints; `12dd59bc…` for the 22-action list, equal to the model, pinned (`pinnedReplayDigest`) after `host-core` and `host-core-r2` printed it identically, compared from `host-core-r3` on; action 7 with rotation 4 `52409c87…`, empty list `1fb6443b…`, the fx-small witness's 5 actions `e6b6ed95…` |
| R03-F07 parts | `(solution: [MoireDialEdit], shortest: Int, explored: Int)` | (moves, move count, work) |
| Search shape (internal) | `sizes: [Int]` from `searched` | equal to `domainSizes(level)`: 2F entries, 8 then p per free layer, 2 … 8 entries |

## Test fixtures (format)

| Item | Format |
|---|---|
| Fixed levels | `MoireObservatoryFixtures.fxSmall()` … `tight()`, `all()` (R03-G22-01, read-only; `MoireObservatoryTestFixtures.swift:57 … 140`) |
| Data-only levels | `MoireSolverFixtures.fxB3()` (fx-small's data with budget 3; fingerprint `1652acc2…`), `cxFlag()` (locked's data with `certifiedImpossible`; `ffed223f…`), `cxRing()` (sky 4 × 6, layers (3, 1, 0) (2, 4, 0) as (period, rotation, offset), l1 locked, target 1.0, forbidden 3.2, allowance 3, budget 1; `d9cbf271…`), `worst()` (sky 12 × 12, layers (6, 0, 0) (6, 1, 0) (6, 2, 0) (6, 3, 0), none locked, target 6.6, no forbidden point, allowance 0, budget 40; `01dd7b1c…`) through the level initializer |
| Seeded levels | `MoireSolverFixtures.sf(_ n: Int)`, n 1 … 12, through `make(_:width:height:periods:rotations:offsets:locked:targets:forbidden:allowance:budget:flagged:)` with id `sfID(_:)` ("r03-g22-sf-<nn>"); the literals of spec §Model predictions (points as flat `[x, y, …]` pairs); fingerprints of the model (`report.py`) |
| Expected rows | `MoireModelRow` (id, kind, edits `l<k> r<v>` / `l<k> o<v>`, solutions, work, node bound, entries, dead ends per constraint, target line, target judgement, contrast text), parsed in a loop by `rows()` from the 24 `;`-separated lines of `static let table` (wide and worst are asserted in their own tests) |
| Plain count | `MoireSolverFixtures.plainCount(_:)`: the settings of `IndependentSky.allSettings` whose `IndependentSky.judgement(level, setting)` starts with `solved:` (physical, flag ignored) |
| Plain reach | `IndependentSky.reachable(_:)` (R03-G22-01; from the stored start, keyed by `MoireSetting`): the fewest edits to every setting; the solver's edit count equals the least distance over the revealing settings. From the stored start only: a trivial start (another start that solves) cannot be a level (`startSolved`), so its 0 edits are checked as target == start, without a reach |
| Node bound | `MoireSolverFixtures.nodeBound(_:) -> Int` (the formula above over `level.freeLayers`' periods) and `wholeTree(_:) -> Int` (1 plus the running products of `domainSizes`) |
| Replay script | internal `enum MoireReplayScript` in `MoireObservatoryReplayTests.swift`: `static let table: [String]` (22 `;`-separated rows: kind, layer id, value, tick, expected result `ok` or the refusal reason, cue, setting line, edits, outcome text; contract §Tests), `static let actions: [MoireObservatoryAction]` (built in a loop by `build()` over `fields(_:)`), `static func actionSevenR4() -> [MoireObservatoryAction]`; the replay tests load their levels through the private `enum ReplayLevels` of the same file (each in a do-catch that records an issue) |

State transitions: none (pure functions). The play's transitions (R03-G22-01) are only replayed.

Validation order of `solve`: budget → board → search. Result order: shared refusal → `.budget` or `undecided(work: 0)`;
nil outcome → `undecided(work: 0)`; unfinished → `undecided(work:)`; no best → `unsolvable`; `setting(level, values:
best)` nil, `physicalJudge` not `solved`, `steps` nil or a step index outside the variables → `undecided(work:)`; cost
0 → `trivial`; else `solved`.
