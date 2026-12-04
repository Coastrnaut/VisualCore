# Data model: R03-G03-01

Shared (`VisualCoreMath`):

| Entity | Fields | Rules |
|---|---|---|
| `HueStep` | `rawValue` (0 … 11) | failable `init?(_:)`; `init(wrapping:)` for any `Int`; `adding(_:)`, `difference(to:)` (−5 … 6), `distance(to:)` (0 … 6), `glyph`, `name` |
| `HueGlyph` | `shape` (0 … 3: circle, triangle, square, diamond), `marks` (1 … 3) | injective over the 12 steps |
| `ChordKind` | `major`, `minor`, `diminished`, `augmented`, `suspended`, `quartal` | intervals {0,4,7}, {0,3,7}, {0,3,6}, {0,4,8}, {0,5,7}, {0,5,10}; `steps(root:)`, `roots(sounding:)` |

Game (`PrismSymphonyCore`):

| Entity | Fields | Rules |
|---|---|---|
| `SpectralPrism` | `allowed` (sorted distinct 1 … 11; 1 entry fixed, 2 … 11 adjustable), `start` (index) | 1 … 24; ≥ 1 adjustable |
| `SpectralVoice` | `source` (0 … 11), `path` ([prism], 1 … 12, no prism twice) | exactly 3 (A, B, C) |
| `VoicePosition` | `voice` (0 … 2), `k` (0 … path length) | k = 0 is the source |
| `ChordJunction` | `at` ([k_A, k_B, k_C]), `kind: ChordKind`, `root` (0 … 11 or nil = any) | 1 … 6; non-decreasing per voice; none alike; last at path ends |
| `NeighbourPair` | `a`, `b: VoicePosition` | different voices; no repeat in either order; not implied; 0 … 32 |
| `PrismSymphonyLevel` | `schema` (1), `id` (slug ≤ 64), `prisms`, `voices`, `junctions`, `neighbours`, `budget` (1 … 50), `hold` (5), `certifiedImpossible` | canonical encoding and fingerprint |
| `PrismSettings` | `indices: [Int]` | the puzzle state |
| `PrismStatus` | `playing`, `solved`, `blocked(PrismBlock)`, `failed(PrismFailure)` | — |
| `PrismBlock` | `unsoundedChord(junction)`, `conflict(VoicePosition, VoicePosition)` | one reason |
| `PrismFailure` | `noMovesLeft`, `impossible` | — |
| `PrismSymphonyState` | `levelFingerprint`, `settings`, `movesSpent`, `lastTick`, `status` | fingerprint excludes `lastTick` |
| `PrismSymphonyAction` | `turn(prism, by)`, `set(prism, index)`, `undo`, `redo`, `restart`, `commit`; each with `tick` | — |
| `ActionRejected` | `reason` (unknownControl, fixedPrism, indexOutOfRange, invalidAmount, budgetExhausted, levelEnded, staleTick, nothingToUndo, nothingToRedo), `cue` (shakePrism, lockPrism, flashBudget, none) | state unchanged |
| `PrismJudgement` | `hues` ([[HueStep]] per voice), `junctions` ([sounded roots] per junction), `conflicts` ([pair]) | `isSolved` = every junction sounded and no conflict |

Reason codes: `r3-g03.schema`, `r3-g03.id`, `r3-g03.prism`, `r3-g03.voice`, `r3-g03.junction`, `r3-g03.neighbour`,
`r3-g03.budget`, `r3-g03.hold`, `r3-g03.encoding`.
