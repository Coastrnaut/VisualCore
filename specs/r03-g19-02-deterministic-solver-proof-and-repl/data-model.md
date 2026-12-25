# Data model: R03-G19-02 — Pendulum Timeglass solver, proof and replay

| Entity | Fields | Rules |
|---|---|---|
| `TimeglassSolverError` | `budget(Int)`, `start(String)` | `ReasonCodedError`, reason code `r3-g19.solver`; budget (1 … 100,000,000) checked before the board; `start` carries `"board"` |
| `TimeglassContrast` | `move: TimeglassToggle`, `reason: TimeglassJudgement` | the first toggle of `PendulumTimeglassPuzzle.moves(in: target)` whose schedule does not synchronize; `reason` is `physicalJudge` of it (`contact:<t>:<i>,<j>` or `unsynced`), never `synced` or `impossible` |
| `TimeglassWitness` | `target: TimeglassSchedule`, `moves: [TimeglassToggle]`, `changedEntries: Int`, `solutionCount: Int`, `work: Int`, `contrast: TimeglassContrast?`, `certificate: ProductRefutation?`, `contradictsFlag: Bool` | `moveCount = moves.count` (= `changedEntries`, every entry costs 0 or 1); `isUnique = solutionCount == 1`; `target` is a board and `physicalJudge(target)` is `synced`; `moves` in entry order; `certificate` nil above 65,536 entries; `contradictsFlag = level.certifiedImpossible` |
| `TimeglassSolverResult` | `solved(TimeglassWitness)`, `trivial(TimeglassWitness)`, `unsolvable(work:certificate:)`, `undecided(work:)` | `trivial` exactly when the kept cost is 0 (the start synchronizes); no `stranded` case (every schedule is reachable) |
| `TimeglassJudgementMemo` (internal) | `level`, `loop`, per depth c = 0 … F − 1 a kept `(key: [Int], judgement: Int?)`, `runs: Int` | at most F ≤ 4 kept entries, keys of at most 24 entries; a full vector is judged and not kept; `runs` counts `firstViolation` calls |
| Search entry vector | `[Int]` of length F · loop (2 … 32), values 0 or 1 | entry e ↔ free pendulum `freePendulums[e / loop]`, slot `e % loop`; 1 = held; locked pendulums are not entries |
| Board | `TimeglassSchedule` | `PendulumTimeglassPuzzle.isBoard`: `loop` lists, each strictly ascending, indices 0 … n − 1, locked pendulums exactly at their start slots; 2^(F · loop) boards per level |
| Certificate | `ProductRefutation` (`domainSizes`, `entries` of `deadEnd(prefix:constraint:)` / `solution(_:)`) | `domainSizes` equal `PendulumTimeglassRun.domainSizes(level)`; constraint 0 or 1; checked from the level alone |
| Replay digest | `String`, 64 lowercase hex | `FingerprintChain` over the play's `fingerprint` before the first action and after each one: actions + 1 fingerprints |
| R03-F07 parts | `(solution: [TimeglassToggle], shortest: Int, explored: Int)` | (moves, move count, work) |

State transitions: none (pure functions). The play's own transitions (R03-G19-01) are only replayed.

Validation order of `solve`: budget → board → search. Result order: unfinished → `undecided`; finished with no
solution → `unsolvable`; a kept vector that fails the re-judgement → `undecided`; cost 0 → `trivial`; else `solved`.
