# Data model: R03-G02-02

| Entity | Fields | Rules |
|---|---|---|
| `ClockWitness` | `target: ClockSettings`, `moves: [ClockMove]`, `solvingSettings: UInt64` (saturating at 2⁶²), `work`, `contrast: ClockContrast?`, `noContrast: Bool` | `moveCount == cost(start, target)`; the moves reach the target; the target solves |
| `ClockContrast` | `move: ClockMove`, `reason: ClockBlock` | the moved setting does not solve |
| `ClockSolveResult` | `solved(ClockWitness)`, `trivial(ClockWitness)`, `unsolvable(work)`, `undecided(work)` | deterministic; no verdict past the budget |
| `ClockSolverError` | `budget(Int)`, `start(String)`; `reasonCode` "r3-g02.solver" | thrown before any work |
| Replay digest | String (64 lowercase hex) | initial fingerprint plus one per action |
