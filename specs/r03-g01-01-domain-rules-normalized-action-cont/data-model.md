# Data model: R03-G01-01

| Entity | Fields | Rules |
|---|---|---|
| `GridPoint` | `x`, `y`, `z` (Int) | within 1,000,000 in magnitude |
| `HelixSpiral` | `x: [Harmonic]`, `y: [Harmonic]`, `rise` (1 … 1,953), `samples` (2 … 512) | 1 … 8 harmonics per axis, kernel ranges |
| `HelixDial` | `spiral`, `axis` (x or y), `harmonic`, `steps` (power of two 4 … 1,024), `start` (0 … steps − 1) | points to an existing harmonic |
| `HelixRing` | `spiral`, `order`, `centre: GridPoint`, `radius` (1 … 262,144) | orders 0, 1, 2 … without gaps per spiral |
| `HelixVolume` | `a`, `b: GridPoint`, `radius` (1 … 262,144) | — |
| `HarmonicHelixLevel` | `schema` (1), `id` (slug ≤ 64), `spirals` (1 … 3), `dials` (1 … 8), `rings` (1 … 12), `volumes` (0 … 16), `budget` (1 … 50), `hold` (6), `spin` (0 … 1,024), `certifiedImpossible` | canonical encoding and fingerprint |
| `HelixStatus` | `playing`, `solved`, `blocked(HelixBlock)`, `failed(HelixFailure)` | — |
| `HarmonicHelixState` | `levelFingerprint`, `steps: [Int]`, `movesSpent`, `lastTick`, `status` | fingerprinted |
| `HarmonicHelixAction` | `kind` (turn(dial, by), set(dial, step), undo, redo, restart, commit), `tick` | — |
| `ActionRejected` | `reason` (unknownDial, stepOutOfRange, budgetExhausted, levelEnded, staleTick, nothingToUndo, nothingToRedo), `cue` (shakeDial, flashBudget, none) | — |
| `HelixJudgement` | `ringPasses: [[Bool]]`, `inOrder: [Bool]`, `volumeContact: (spiral, segment, volume)?`, `holdTicks` | — |

Reason codes are `r3-g01.schema`, `r3-g01.id`, `r3-g01.spiral`, `r3-g01.harmonic`, `r3-g01.dial`, `r3-g01.ring`,
`r3-g01.volume`, `r3-g01.budget`, `r3-g01.spin` and `r3-g01.encoding`.
