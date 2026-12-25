# Data model: R03-G18-02 — Wavefront Weaver solver, proof and replay

| Entity | Fields | Rules |
|---|---|---|
| `WeaveSolverError` | `budget(Int)`, `start(String)` | reason code `r3-g18.solver`; budget checked before the board |
| `WeaveContrast` | `move: WeaveMove`, `reason: WeaveJudgement` | the first move from the target that un-weaves; `reason` is `physicalJudge` after it |
| `WeaveWitness` | `target: WeaveState`, `moves: [WeaveMove]`, `solutionCount`, `searchWork`, `states`, `contrast: WeaveContrast?`, `certificate: ProductRefutation?`, `contradictsFlag` | `moveCount = moves.count`; `isUnique = solutionCount == 1`; `work = searchWork + states`; `states` ≥ 1 |
| `WeaveSolverResult` | `solved(WeaveWitness)`, `trivial(WeaveWitness)`, `stranded(solutionCount:reachable:work:certificate:)`, `unsolvable(work:certificate:)`, `undecided(work:)` | order of spec clarification 3 |
| `PackedWeavePuzzle` (internal) | `level`; state `UInt64` | 10 bits per source: cell index (6 bits, x fastest), phase (4 bits); moves and apply delegate to the field |

State transitions: none (pure functions). The certificate is the shared `ProductRefutation` over
`WavefrontWeaverField.domainSizes(level)`; it is nil above 65,536 entries.
