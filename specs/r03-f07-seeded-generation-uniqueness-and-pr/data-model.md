# Data model: R03-F07

## Entities

| Entity | Fields | Rules |
|---|---|---|
| `LevelBand` | `name`, `count`, `attempts`, `budget: FairnessBudget`, `uniqueness: PuzzleUniqueness` | name non-empty and unique in a manifest; count ≥ 1; attempts 1…10,000 |
| `LevelManifest` | `id`, `seed: UInt64`, `bands` | id non-empty; ≥ 1 band; Σ count ≤ 1,000 |
| `GeneratedLevel<R>` | `level`, `certificate`, `band`, `index`, `attempts` | certificate valid |
| `LevelGeneration<R>` | `manifest`, `levels`, `rejections: [String: Int]`, `catalog: PuzzleCatalog<R>` | levels.count = Σ count; band order = manifest order |
| `AlterationOutcome` | `name`, `result: AlterationResult` (`broken`, `notBroken`, `notApplicable`) | — |
| `LevelWitness<R>` | `schema` (1), `rulesID`, `identity`, `level` (canonical JSON), `seed`, `band`, `index`, `solution`, `shortest`, `explored`, `counterexamples`, `varietyHash` | identity matches level; certificate valid and equal |
| `ProgressionReport` | `bandSums`, `bandCounts`, `issues` | valid ⇔ no issues |
| `VarietySpec` | `scope`, `palettes: [String]`, `ranges: [VarietyRange(name, lower, upper)]` | ≥ 1 palette, unique ids; names unique; lower ≤ upper, both finite |
| `LevelVariety` | `paletteIndex`, `paletteID`, `values: [String: Double]`, `hash` | values in range |

## Reason codes

| Code | Meaning |
|---|---|
| `r3-f07.manifest` | Invalid manifest |
| `r3-f07.band` | Invalid band |
| `r3-f07.exhausted` | A level ran out of attempts |
| `r3-f07.catalog` | The catalog could not be built |
| `r3-f07.witness.schema` | Unknown witness schema |
| `r3-f07.witness.malformed` | The witness could not be decoded |
| `r3-f07.witness.identity` | The identity does not match the level |
| `r3-f07.witness.certificate` | The level does not certify, or its certificate does not match |
| `r3-f07.variety` | Invalid variety specification |
