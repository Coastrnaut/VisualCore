# Data model: R03-G01-03

| Entity | Fields | Rules |
|---|---|---|
| `HelixIdea` | `oneDial`, `ringOrder`, `twoDials`, `volume`, `twoSpirals`, `threeSpirals`, `spin`, `practice` | introduction order: band 1 oneDial, ringOrder; band 2 twoDials, volume; band 3 twoSpirals; band 4 threeSpirals; band 5 spin |
| `HelixBandShape` | `name`, `spirals`, `dialsPerSpiral: ClosedRange<Int>`, `steps: [Int]`, `maxSettingsPerSpiral` (≤ 256), `ringsPerSpiral`, `volumes`, `spin`, `moves`, `slack`, `harmonics`, `samples` (32), `attempts` (1 … 10,000) | values of spec clarification 4 and research D3 |
| `HelixVolumeSpec` | `centre: GridPoint`, `radius` | radius 1 … 262,144 |
| `HelixRecipe` | `spirals: [HelixSpiral]`, `dials: [HelixDial]` (start = the start setting), `target: [Int]`, `ringSamples: [[Int]]` (per spiral, strictly increasing, 0 … samples − 1), `ringMargin`, `volumes: [HelixVolumeSpec]`, `spin`, `slack`, `idea: HelixIdea?`, `note: String?` (≤ 80 chars) | target one entry per dial in range |
| `HelixCurriculumManifest` | `id` (slug), `seed: UInt64`, `shapes: [HelixBandShape]` (5), `authored: [HelixRecipe]` (10, 2 per band), `perBand` (20) | 5 · 20 = 100 |
| `HelixCurriculumEntry` | `index` (0 … 99), `band` (0 … 4), `level` (its JSON object), `target`, `turns: [HelixMove]`, `moves`, `solvingSettings`, `contrast` (dial, delta, block text), `idea?`, `note?`, `palette`, `variety: [String: Double]` | `moves == turns.count`; verify true |
| `HelixCurriculum` | `schema` (1), `id`, `seed`, `entries` (100), `rejections: [String: Int]`, `digest` | digest recomputed on decode |
| `HelixCurriculumError` | `manifest(String)`, `shape(band:reason:)`, `recipe(index:reason:)`, `exhausted(band:level:rejections:)`, `schema(Int)`, `digest`, `resource` | reason code `r3-g01.curriculum` |

Rejection reasons (keys of `rejections`): `noCandidate`, `invalidLevel`, `trivial`, `unsolvable`, `undecided`,
`targetFails`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `duplicate`.
