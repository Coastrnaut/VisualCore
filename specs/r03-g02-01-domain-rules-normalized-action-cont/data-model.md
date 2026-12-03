# Data model: R03-G02-01

| Entity | Fields | Rules |
|---|---|---|
| `GridPoint` | `x`, `y`, `z` (Int) | |x|, |y|, |z| ≤ 262,144 for positions; ≤ 1,000,000 for stored points (refused otherwise) |
| `ClockGear` | `radius` (1 … 32,768), `lift` (−32,768 … 32,768), `ratio` (1 … 8), `phase` (0 … 65,535) | 1 … 8 gears |
| `PhaseDial` | `gear`, `steps` (power of two 4 … 1,024), `start` (0 … steps − 1) | at most one per gear; 0 … 8 |
| `RatioSelector` | `gear`, `allowed` (sorted distinct 1 … 8, 2 … 8 entries), `start` (index) | at most one per gear; 0 … 4 |
| `ClockNode` | `order`, `centre: GridPoint`, `radius` (1 … 262,144), `tick` (0 … 511) | orders gapless; ticks increase; hold windows disjoint mod 512; 1 … 12 |
| `ClockVolume` | `a`, `b: GridPoint`, `radius` (1 … 262,144) | 0 … 16 |
| `RippleClockworkLevel` | `schema` (1), `id` (slug ≤ 64), `gears`, `dials`, `ratios`, `nodes`, `volumes`, `budget` (1 … 50), `hold` (5), `certifiedImpossible` | ≥ 1 control; canonical encoding and fingerprint |
| `ClockSettings` | `dialSteps: [Int]`, `ratioIndices: [Int]` | the puzzle state |
| `ClockStatus` | `playing`, `solved`, `blocked(ClockBlock)`, `failed(ClockFailure)` | — |
| `ClockBlock` | `missedNode(order, tick)`, `touchedVolume(VolumeContact)` | one reason |
| `RippleClockworkState` | `levelFingerprint`, `settings`, `movesSpent`, `lastTick`, `status` | fingerprint excludes `lastTick` |
| `RippleClockworkAction` | `turn(dial, by)`, `set(dial, step)`, `shift(selector, by)`, `undo`, `redo`, `restart`, `commit`; each with `tick` | — |
| `ActionRejected` | `reason` (unknownControl, stepOutOfRange, ratioOutOfRange, invalidAmount, budgetExhausted, levelEnded, staleTick, nothingToUndo, nothingToRedo), `cue` (shakeDial, lockGear, flashBudget, none) | state unchanged |
| `ClockJudgement` | `nodeHolds: [Int]` (ticks inside, 0 … 5), `firstMiss: (order, tick)?`, `contact: VolumeContact?`, `depth` (k) | `isSolved` = all holds 5 and no contact |
| `VolumeContact` | `tick`, `subTick`, `volume` | first in that order |

Reason codes: `r3-g02.schema`, `r3-g02.id`, `r3-g02.gear`, `r3-g02.dial`, `r3-g02.ratio`, `r3-g02.controls`,
`r3-g02.node`, `r3-g02.volume`, `r3-g02.budget`, `r3-g02.hold`, `r3-g02.encoding`.
