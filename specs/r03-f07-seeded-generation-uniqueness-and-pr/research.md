# Research: R03-F07 — Seeded generation, uniqueness and progression proof (Round 3)

## 0. Read-only audit (2026-12-02; signatures verified in source)

**VisualCoreSimulation (features 223 and 224):**

- `PuzzleRules`: `rulesID`, `moves(in:)`, `apply(_:to:) -> State?`, `isSolved(_:)`.
- `PuzzleLevel<Rules>`:
  - `init(rulesID:start:solution:uniqueness:budget:seed:) throws(PuzzleError)`.
  - Its identity is the SHA-256 of its canonical JSON.
  - `encoded()` and `decode(_:) throws(PuzzleError)`.
  - `schema` is 1.
- `PuzzleValidator.certify(_:rules:) -> PuzzleCertificate`, whose fields are `verdict`, `explored`, `shortest`,
  `solvedStates`, `shortestPaths` and `maxBranching`.
- `FairnessBudget`: at most 4,096 moves, branching up to 1,024, at most 1,000,000 nodes.
- `PuzzleGenerator.generate`.
- `PuzzleDifficulty(certificate:)`.
- `ProgressionRule.standard` (a drop of at most 1, a jump of at most 3) with `breach(_:)`.
- Catalog types:
  - `PuzzleCatalogEntry(level:difficulty:)`.
  - `PuzzleCatalog(id:entries:) throws(ContentError)` and `digest(id:identities:)`.
  - `PuzzleCatalogBuilder.build`.
  - `PuzzleCatalogChecker.check`.
- Errors: `ContentError` and `PuzzleError` (with `reasonCode`, `r2-f23.*`).

**Seeding and hashing:**

- `SeededRandom` (xoshiro256**: `double()`, `int(_:)`, …).
- `SeedDerivation.derive(_:label:)` and `derive(_:index:)`.
- `StableHash.sha256Hex`.
- `ParameterHash.of(scope:seed:paletteID:values:)`, which formats values with `%.9g`.

**Module dependencies:**

- VisualCoreSimulation depends on VisualCoreMath only.
- VisualCoreParameters has no dependencies.
- VisualCoreTestSupport depends on Math, Simulation, Experience, Persistence and Diagnostics.

**Round 2 practice:**

- All 25 games conform to `PuzzleRules`. None uses `PuzzleCatalogBuilder`, because each game chains a level from the
  previous one.
- Each game keeps its own Manifest, Generator, Solver, Witness, Difficulty and Catalog files.
- Witness files live at `docs/games/<slug>/levels/NNN.witness.json` and are rewritten when a per-game environment
  variable is set.

## Decisions

### D1: Extend VisualCoreSimulation, with a new edge to VisualCoreParameters

This follows clarification 1 and features 223 and 224.

Rejected:
- A new `VisualCorePuzzle` module, which would split the framework.
- `LevelVariety` in VisualCoreParameters, which would need the heavier edge to VisualCoreSimulation.

### D2: `LevelPipeline.generate` with a maker that sees the previous level

This is the pattern every Round 2 game uses.

- Level i uses the seed `derive(seed, index: i)`, and attempt k uses `SeededRandom(seed: derive(seed_i, index: k))`.
- Rejection reasons are counted by name:
  - `noCandidate`;
  - `invalidLevel` (`PuzzleLevel` refused the candidate);
  - the verdict's name (`notSolved`, `tooShort`, `tooLong`, `tooBranching`, `notUnique`, `unproven`, …);
  - `duplicate`.
- The resulting catalog is `PuzzleCatalog(id: manifest.id, entries:)`. Its digest is the existing one.

### D3: The witness embeds the level's canonical JSON

The spec's field list (identity, seed, band, index, solution, shortest, explored, counterexamples, variety hash) is
kept. The level's canonical JSON (`PuzzleLevel.encoded()`) is added as `level`, so decoding can re-certify the level
without the game's generator.

- Encoding is canonical: sorted keys, LF, one trailing newline.
- Decode checks four things:
  - schema = 1;
  - the identity equals the decoded level's identity;
  - the level certifies as valid;
  - `shortest` and `explored` equal the new certificate.

### D4: Alterations are values of `LevelAlteration`

A `LevelAlteration` has a name and a function that takes `(level, rules)` and returns the altered `(level, rules)`, or
nil when the alteration does not apply.

- An alteration is broken when the altered certificate differs from the original in verdict or in shortest length
  (clarification 3).
- An altered level that `PuzzleLevel` refuses to build counts as not applicable.
- The standard alterations are `dropLast` and `replaceFirst`.
- `AlterationProof.minimumApplicable` is 3.

### D5: Band proof

The band proof uses `PuzzleDifficulty.shortest`.

- **Band counts** must equal the manifest's counts.
- **Band means** are compared as integer cross products: they must not decrease, and the last band's mean must be
  above the first band's.
- **Neighbours:** `ProgressionRule.breach` applies over the whole sequence.
- **Order:** bands must be in manifest order.

### D6: Palette rule

This follows clarification 5. The values come from `SeededRandom(seed: derive(seed, label: "variety-values"))` in
declared order. The hash is `ParameterHash.of(scope:seed:paletteID:values:)`.

### D7: `WitnessFiles.check(directory:witnesses:rewrite:) throws -> [WitnessFileDifference]`

- File names are `001.witness.json` through `NNN.witness.json`.
- Each difference is classified as `missing`, `different` or `extra`.
- Files are written only when `rewrite` is true. Even then the differences are returned, and they describe the state
  before the rewrite.

## Pre-mortem

See plan.md.

## Implementation notes (2026-12-02)

- **N1 — Duplicates are judged by content.** Every level carries its own seed, which is part of the identity, so
  identities never repeat; the pipeline uses the module's internal `PuzzleLevel.contentKey` (identity without the
  seed), as `PuzzleCatalogBuilder` does.
- **N2 — Witness decode order.** Schema probe (`.schema(n)`), full decode through `PuzzleLevel`'s checked `Codable`
  path (`.malformed`; its "edited" refusal maps to `.identity`), identity/rules/seed/solution against the level
  (`.identity`), certification (`.certificate(verdict)`), then `shortest` and `explored`. Encoding uses `.sortedKeys`
  only, so the nested level is byte-identical to `PuzzleLevel.encoded()`.
- **N3 — Pinned reference digest** `9ca1e94a…f08154`, recorded from the first host run after the test's two runs
  agreed, and equal on iOS 27.2 and 26.5 (`sim-27`, `sim-26`).
- **N4 — Proof edges.** `.flat` is checked only with at least 2 non-empty end bands; a band index outside the manifest
  is a `.bandOrder` issue; band means use full-width `Int64` products.
- **N5 — Variety.** With a single palette the fallback must repeat it, and `issues` then reports every adjacent pair;
  empty names and palette ids are refused.
- **N6 — `WitnessFileDifference.init(name:kind:)`** was added (public) so a game's tests can state expected
  differences.
- **N7 — Test target.** `VisualCoreSimulationTests` gained a dependency on VisualCoreParameters for the variety tests.
