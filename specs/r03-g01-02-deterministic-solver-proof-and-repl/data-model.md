# Data model: R03-G01-02

| Entity | Fields | Rules |
|---|---|---|
| `HelixWitness` | `target: [Int]`, `turns: [HelixMove]`, `moves`, `solvingSettings: UInt64` (saturating at 2⁶²), `work`, `contrast: HelixContrast?`, `noContrast: Bool` | `moves == turns.count`; the turns solve |
| `HelixContrast` | `move: HelixMove`, `reason: HelixBlock` | the setting does not solve |
| `HelixSolveResult` | `solved(HelixWitness)`, `trivial(work)`, `unsolvable(work)`, `undecided(work)` | deterministic |
| `HarmonicHelixSolverError` | `budget(Int)`, `start(String)`; `reasonCode` "r3-g01.solver" | — |
| `HelixReplayDigest` | String (64 lowercase hex characters) | initial fingerprint plus one per action |
