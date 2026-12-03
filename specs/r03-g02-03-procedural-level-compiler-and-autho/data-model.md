# Data model: R03-G02-03

| Entity | Fields | Rules |
|---|---|---|
| `ClockIdea` | `oneDial`, `nodeOrder`, `twoDials`, `volume`, `ratio`, `threeDials`, `twoRatios`, `practice` | introduction: band 1 oneDial, nodeOrder; band 2 twoDials, volume; band 3 ratio; band 4 threeDials; band 5 twoRatios |
| `ClockBandShape` | `name`, `gears: ClosedRange<Int>`, `dials` (count), `steps: [Int]`, `selectors` (count), `ratioChoices` (list length), `nodes: ClosedRange<Int>`, `volumes: ClosedRange<Int>`, `moves: ClosedRange<Int>`, `slack`, `margin`, `clearance`, `attempts` (1 … 10,000) | values of spec clarification 4 and research D2/D3; setting count ≤ 2,048 |
| `ClockVolumeSpec` | `tick` (0 … 511), `offset: GridPoint`, `axis: GridPoint`, `radius` | radius 1 … 262,144; ends derived from the target position at `tick` |
| `ClockRecipe` | `gears: [ClockGear]`, `dials: [PhaseDial]` (start = the start setting), `ratios: [RatioSelector]` (start = the start setting), `target: ClockSettings`, `nodeTicks: [Int]` (increasing, windows disjoint), `margin`, `volumes: [ClockVolumeSpec]`, `slack`, `idea: ClockIdea?`, `note: String?` (≤ 80 chars) | target one entry per control, in range |
| `ClockCurriculumManifest` | `id` (slug), `seed: UInt64`, `shapes: [ClockBandShape]` (5), `authored: [ClockRecipe]` (10, 2 per band), `perBand` (20) | 5 · 20 = 100 |
| `ClockCurriculumEntry` | `index` (0 … 99), `band` (0 … 4), `level`, `target`, `moves: [ClockMove]`, `moveCount`, `solvingSettings`, `contrast` (move, block text), `idea?`, `note?`, `palette`, `variety: [String: Double]` | `moveCount == moves.count`; verify true |
| `ClockCurriculum` | `schema` (1), `id`, `seed`, `entries` (100), `rejections: [String: Int]`, `digest` | digest recomputed on decode |
| `ClockCurriculumError` | `manifest(String)`, `shape(band:reason:)`, `recipe(index:reason:)`, `exhausted(band:level:rejections:)`, `schema(Int)`, `digest`, `resource` | reason code `r3-g02.curriculum` |

Rejection reasons (keys of `rejections`): `noCandidate`, `invalidLevel`, `targetFails`, `trivial`, `unsolvable`,
`undecided`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `duplicate`.

Feature use of a level (spec clarification 4): `nodeOrder` with ≥ 2 nodes; `twoDials` with ≥ 2 dials; `volume` with
≥ 1 volume; `ratio` with ≥ 1 selector; `threeDials` with 3 dials; `twoRatios` with 2 selectors; `oneDial` always.
