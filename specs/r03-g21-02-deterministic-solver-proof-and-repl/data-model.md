# Data model: R03-G21-02 — Phase Garden solver, proof and replay

Every entity below was a proposal at plan time (2026-12-25) and is written here as installed (reconciled 2026-12-25,
T-R03G2102-030); contracts/solver.md lists the declarations as installed.

## VisualCoreSimulation (lift; one new public declaration)

| Entity | Fields | Rules |
|---|---|---|
| Unit-cost overload `CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)` | `sizes: [Int]`, `start: [Int]`, `budget: Int`, `keepLimit: Int`, `violated: ([Int]) -> Int?` (non-escaping) | nil before any work, `violated` never called, when `sizes.count ≠ start.count`, a size < 1 or a start index outside 0 ..< size; otherwise `ProductSearchError` rethrown unchanged (order domain, variables, budget, keep limit) |
| Unit cost rows (internal to the overload) | `costs[p]` of `sizes[p]` entries | 0 at `start[p]`, 1 elsewhere; Σ sizes integers; never stored after the call |
| `CheapestDialOutcome` (existing, unchanged fields) | `search`, `best`, `bestCost`, `bestChanged`, `steps` | from the unit overload: `bestCost == bestChanged`; `steps` one `(index, delta)` per changed entry, index ascending, `delta = best[index] − start[index]` (any non-zero value), `steps.count == bestChanged`; nil exactly when `best` is nil; `Sendable`, not `Equatable` (tuple `steps`): compared field by field, `steps` element by element |
| Synthetic judge (tests; `unitJudge(_:entryCount:)`, 11 tests in `CheapestDialSearchUnitTests` as installed) | sizes, prefix | constraint 0 first: a full vector whose sum is not a multiple of 5; then constraint 1: two neighbouring decided entries equal; otherwise nil |

## PhaseGardenCore

| Entity | Fields | Rules |
|---|---|---|
| `BloomSolverError` | `budget(Int)`, `start(String)` | `ReasonCodedError`, reason code `r3-g21.solver`; budget (1 … 100,000,000) before the board; `start` carries `"board"` |
| `BloomContrast` | `move: GustEdit`, `reason: BloomJudgement` | the first move of `PhaseGardenPuzzle.moves(in: target)` whose loop does not sync; `reason` = `physicalJudge` (`wilted(tick:flower:)` or `unsynced`), never `synced` or `impossible` |
| `BloomWitness` | `target: GustLoop`, `moves: [GustEdit]`, `changedEntries: Int`, `solutionCount: Int`, `work: Int`, `contrast: BloomContrast?`, `certificate: ProductRefutation?`, `contradictsFlag: Bool` | `moveCount = moves.count` (= `changedEntries`); `isUnique = solutionCount == 1`; `target` a board with `physicalJudge` `synced`; `moves` free slot ascending, no locked slot; `certificate` nil past 65,536 entries; `contradictsFlag = level.certifiedImpossible` |
| `BloomSolverResult` | `solved(BloomWitness)`, `trivial(BloomWitness)`, `unsolvable(work:certificate:)`, `undecided(work:)` | `trivial` exactly when the kept cost is 0; no `stranded` case |
| Search entry vector | `[Int]`, length F = free slots (1 … 8), values 0 … n (n = 2 … 4 flowers) | variable p ↔ free slot `freeSlots[p]`; 0 calm, v a gust on flower v − 1; locked slots are not variables |
| Board | `GustLoop` | `isBoard`: exactly `loop` values, each 0 … n, every locked slot equal to `level.gusts[slot]`; (n + 1)^F boards |
| Certificate | `ProductRefutation` (`domainSizes`, entries `deadEnd(prefix:constraint:)` / `solution(_:)`) | `domainSizes == domainSizes(level)`; constraint 0 (cannot sync with its hold by the horizon) or 1 (a wilt on the fixed part of the run); checked from the level alone |
| Replay digest | `String`, 64 lowercase hex | `FingerprintChain` over the play's `fingerprint` before the first action and after each: actions + 1 fingerprints; `b552787b…` for the 22-action list, the model's value, pinned as installed (`pinnedReplayDigest`) after two agreeing host runs; action 5 with `f2` `8af9bbfa…`, empty list `c72331ba…` |
| R03-F07 parts | `(solution: [GustEdit], shortest: Int, explored: Int)` | (moves, move count, work) |
| Search shape (internal) | `sizes: [Int]` from `searched` | equal to `domainSizes(level)`: F entries of n + 1, F ≤ `PhaseGardenLevel.maxLoop` whatever the horizon |

## Test fixtures (format)

| Item | Format |
|---|---|
| Fixed levels | `PhaseGardenFixtures.fxSmall()` … `tight()`, `all()` (R03-G21-01, read-only; `PhaseGardenTestFixtures.swift:58 … 139`) |
| Data-only levels | `BloomSolverFixtures.fxB2()` (fx-small with budget 2; fingerprint `d36bdda3…`), `cxFlag()` (cx-cascade with `certifiedImpossible`; `23528a0f…`), `cxLine()` (cycles 4, 8, 4; phases 1, 0, 1; stamina 2, 1, 2; links (0, 2, 1), (1, 0, 1); loop 4; start `3012`; hold 3; horizon 17; budget 2; `b3c0ab02…`) through the level initializer |
| Seeded levels | `BloomSolverFixtures.sf(_ n: Int)`, n 1 … 12, through `make(_:periods:phases:stamina:links:loop:start:locked:hold:horizon:budget:flagged:)` with id `sfID(_:)` ("r03-g21-sf-<nn>"); the literals of spec §Model predictions (links as `[from, to, nudge]` triples); fingerprints of the model (`report.py`) |
| Expected rows | `BloomModelRow` (id, kind, edits `s<k> <flower>`, solutions, work, entries, dead ends per constraint, target line, target judgement, contrast text), parsed in a loop by `rows()` from the 24 `;`-separated lines of `static let table` |
| Plain count | `BloomSolverFixtures.plainCount(_:)`: loops of `IndependentGarden.allLoops` whose `IndependentGarden.run(level, values).judgement` starts with `synced:` (physical, flag ignored) |
| Plain reach | `BloomSolverFixtures.plainReach(_:from:) -> [String: Int]`: from a full loop (`level.gusts` for the level's start), breadth-first over single edits written in the test (any free slot to any other value 0 … n), keyed by `IndependentGarden.line` of the full loop; fewest edits per loop |
| Wide at 20,000 | `BloomSolverFixtures.wideAt20k` (`static let`, optional through `try?`, computed once per process, thread-safe lazy initialisation): `searched(wide, start: nil, budget: 20,000)`; each of its four readers (all in the solver suite as installed) records an Issue when it is nil |
| Replay script | internal `enum BloomReplayScript` in `PhaseGardenReplayTests.swift`: `static let table: [String]` (22 `;`-separated rows: kind, slot id, flower id, tick, expected result `ok` or the refusal reason, loop line, edits, outcome text), `static let actions: [PhaseGardenAction]` (built in a loop by `build()` over `fields(_:)`), `static func actionFiveF2() -> [PhaseGardenAction]` (contract §Tests) |
| Lift cases | `[Int]` literals: sizes `[5, 5, 5]` with starts `[4, 3, 2]`, `[0, 1, 4]`; `[3, 4, 2, 5]` with `[2, 3, 1, 0]`; `[]`; malformed `([5, 5], [0])`, `([5, 5], [0, 5])`, `([5, 5], [0, -1])`, `([5, 0], [0, 0])`; refusals budget 0, 65 entries of size 1, keep limit −1 |

State transitions: none (pure functions). The play's transitions (R03-G21-01) are only replayed.

Validation order of `solve`: budget → board → search. Result order: shared refusal → `.budget` or `undecided(work: 0)`;
nil outcome → `undecided(work: 0)`; unfinished → `undecided(work:)`; no best → `unsolvable`; `gusts(level, values:
best)` nil, `physicalJudge` not `synced`, `steps` nil or a step index outside the variables → `undecided(work:)`;
cost 0 → `trivial`; else `solved`.
