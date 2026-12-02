# Generation and proof audit for Round 3 (R03-F07)

**Date**: 2026-12-02 · **Gate**: R03-F07 · **Prior completions**: R02-F23
([feature 223](../../specs/223-puzzle-contract-seed-generation-and-solver-certification/spec.md)) and R02-F24
([feature 224](../../specs/224-procedural-content-authoring-balancing-and-catalogs/spec.md)) ·
**Specification**: [R03-F07](../../specs/r03-f07-seeded-generation-uniqueness-and-pr/spec.md)

**Verdict:** the puzzle contract, validator and catalog digest existed, but the 25 Round 2 games each wrote their own
generator, witness and proof files. Round 3 gets one shared pipeline in VisualCoreSimulation. No new module was
created, because features 223 and 224 already put the framework there. The pipeline does five things:

- generates levels in a chained, seeded way;
- writes a witness for each level that re-certifies on decode;
- runs alteration counterexamples;
- proves band difficulty;
- gives each level seeded visual variety.

The reference catalog's digest is equal on the macOS host, the iOS 27.2 simulator and the iOS 26.5 simulator.

## Families and how their states become discrete

| Family (catalog `design.state_model`) | Games | Discrete state for certification |
|---|---|---|
| Wave mathematics | 12 | Frequency ratios and phases quantized to integers (R03-F03's integer harmonic kernel) |
| Chromatic logic | 7 | Hue indices in Z₁₂ with edge transfers |
| Temporal puzzles | 3 | Integer ticks; snapshots hashed canonically |
| Crystal solids | 3 | Exact integer half-spaces (R03-F03's `ExactPolytope`) |

Every family's rules conform to the existing `PuzzleRules`. Breadth-first certification is bounded by each level's
`FairnessBudget` node budget, so an unbounded search ends as `unproven` and is counted as a rejection.

## Reused and new pieces

These existing types are reused unchanged:

- `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator`, `PuzzleCertificate`, `FairnessBudget`, `PuzzleCatalog` (the digest),
  `PuzzleDifficulty` and `ProgressionRule.standard`;
- `SeededRandom`, `SeedDerivation`, `StableHash` and `ParameterHash`.

| New piece | File | What it gives a game |
|---|---|---|
| `LevelPipeline`, `LevelManifest`, `LevelBand` | VisualCoreSimulation/LevelPipeline.swift | Seeded generation; the maker sees the previous level; rejections counted per reason |
| `LevelWitness` | VisualCoreSimulation/LevelWitness.swift | Canonical witness (sorted keys, LF) embedding the level; decode re-certifies |
| `AlterationProof`, `ProgressionProof` | VisualCoreSimulation/LevelProofs.swift | Counterexamples (broken = verdict or shortest length changes) and band-mean difficulty |
| `LevelVarietyPlanner` | VisualCoreSimulation/LevelVariety.swift | Seeded palettes and values, hashed with `ParameterHash` |
| `WitnessFiles` | VisualCoreTestSupport/WitnessFiles.swift | Byte comparison of `NNN.witness.json` files; rewrites only on request |

Package change: VisualCoreSimulation now depends on VisualCoreParameters, a leaf module, so no cycle is introduced.
The VisualCoreSimulationTests target gained the same dependency.

## Reference results

- **Catalog.** A dial puzzle in Z₁₂ (1,728 states) is built as 5 bands × 4 levels, where band b needs exactly 2 + b
  moves.
  - All 20 levels certify.
  - Band sums of shortest lengths rise.
  - The only rejections are `tooShort` and `duplicate`.
  - The pinned digest is `9ca1e94abe48e9e7a8b1194d7785bd65eaa895da119a7e8ca996c74f7be08154`. It passes on the host
    (`host-sim`), on iOS 27.2 (`sim-27`) and on iOS 26.5 (`sim-26`).
- **Witnesses.**
  - All 20 round-trip byte for byte, and the nested level equals `PuzzleLevel.encoded()`.
  - Seven corruptions are refused, each with its own case: a changed top-level move, a changed nested move, a changed
    identity, schema 2, a wrong `shortest`, a wrong `explored`, and other rules.
- **Alterations.**
  - Every level is broken by `dropLast`, `replaceFirst` and a start shift.
  - A dead wall constraint is reported as `notBroken`; a live one is broken.
  - A one-move solution gives `notApplicable` and the weakness `applicable<3`.
- **Progression.**
  - The valid catalog passes.
  - `bandBelow`, `neighbour`, `bandCount`, `flat` and `bandOrder` are each refused as the only issue.
  - Exact band means are compared as integer cross products, for example 7/3 against 8/3.
- **Variety** (6 palettes and 2 ranges over 5 × 4 levels).
  - All values are in range.
  - No two neighbours share a palette.
  - Each band uses at least 3 palettes.
  - Each hash equals `ParameterHash.of` over the same inputs.
  - With 2 palettes, the band minimum is 2.
- **Witness files.** 9 tests: a difference is reported for an altered file, a missing file and an extra file; nothing
  is written outside rewrite mode; after a rewrite a second check reports 0 differences.

| Suite | Tests | Host time (`host-sim`) |
|---|---|---|
| `LevelPipeline` | 11 | 14.8 s, including the shared run of the 432 simulation tests |
| `LevelProofs` | 15 | 14.8 s, including the shared run of the 432 simulation tests |

No test asserts wall-clock time.

## Refusals

| Area | Cases |
|---|---|
| Manifest and band, each with its `r3-f07.*` reason code | empty bands, empty id, duplicate band name, 1,001 levels, count 0, attempts 0 and 10,001, empty band name |
| Generation | exhausted with `noCandidate`, `duplicate` or `invalidLevel`; a catalog refusal |
| Witness | malformed JSON, plus the seven corruptions above |
| Variety | no palettes, duplicate palette id, lower above upper, NaN bound, duplicate range name, empty scope |

## Deferred

Drawn level frames belong to each game's own gate; this feature supplies parameters, not frames. Whether players feel
the difficulty curve is a playtest question and is not measured here. There are no device items.

## Run-checks of gate R03-F07

| Check | Result |
|---|---|
| `baseline-host` | exit 0 |
| `package-edge` | exit 0 (VisualCoreSimulation builds with its new dependency) |
| `host-support` | exit 0 (14 tests) |
| `host-sim` | exit 0 (432 tests) |
| `sim-27`, `sim-26` | exit 0 (432 tests each) |
| `public-api` | exit 0 (73 declarations added, 0 removed, 0 undocumented) |
| `documented-api` | exit 0 |
