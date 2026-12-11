# Contract: regression (R03-G08-09)

Proposals until built. The shared pieces (`RegressionFailure`, `RegressionCheck` with `replay`, `GoldenFrame`,
`GoldenFrameSet`, `GoldenManifest`, `GoldenFrameSuite`, `RegressionFixtures`, `ShaderSourcePins`,
`SessionCheckpoint`, `SessionTranscript`, `ParityGrid` with `inspect`, `FootprintCycles` with `recordMessages` and
`isolatedKey(game:)`, `CoreDriver` with `witnessRun`, `RegressionExpect`, `RegressionCurriculum`, `TierChecks`,
`PuzzleSaveAlteration`, `PuzzleSessionScript`, `PuzzleSessionHosting`, `PuzzleSessionTestHosting`, `ParityScene`,
`GoldenFrameRender`, `PuzzleMemoryCycles`, `RenderMemoryCycle`, `ProcessMemory`, `Settings.for_game`,
`GameRegressionScriptCase`) are used with the signatures of the R03-G02-09 … R03-G07-09 contracts, unchanged. Any
lift decided by research D11 is additive and gets its own contract section before the wave.

```swift
// PhasePrismCore (new edge: VisualCoreExperience, pure)
public enum PrismRegression {
    /// The pinned SHA-256 of `PrismCurriculum.load().digest` (the R03-G08-03 pin, eff12637…6279).
    public static let pinnedCurriculumDigest: String
    /// "catalog" (the shared `RegressionCheck.catalogItem`).
    public static let catalogItem: String
    /// witness, budget, fewest, moves, unique, target, digest.
    public static let parts: [String]
    /// Every failure of the catalog, sorted; empty when all 100 entries pass and the digest equals `digest`.
    public static func check(catalog: PrismCurriculum, digest: String) -> [RegressionFailure]
    /// The failures of one entry: witness replay, budget, re-solve (fewest, moves, unique, target).
    public static func check(entry: PrismCurriculumEntry) -> [RegressionFailure]
}
// PhasePrismScene
public enum PrismGolden {
    public static let heroKey: String          // "hero"
    public static let heroLevel: String        // "pp-100"
    public static let levels: [String]         // pp-001, pp-021, pp-041, pp-061, pp-081
    public static let tiers: Int               // 4
    public static let beat: Int                // 0
    public static let size: Int                // 256
    public static let frames: [GoldenFrame]    // 21 frames, keys as data-model.md
}
```

Test-only (no public API): `extension PrismCurriculum: RegressionCurriculum {}` in `PhasePrismRegressionTests`, as
the seven earlier games declare theirs in their Core test files.

Fail-closed: a thrown, undecided or unsolvable solve is `fewest`; an entry whose replay is refused or whose commit is
not `solved` is `witness`; a missing, malformed or wrong-schema fixture fails by file and key; a `RECORD` pin fails
with a `PROBE shader-digest <name> <sha256>` line. Typed-throws calls (`PrismCurriculum.load()`,
`PhasePrismSolver.solve`) are caught with a plain `catch` (no `catch let e as T`).

Script: `python3 scripts/phase_prism_regression.py [--only host|sim27|sim26|memory|stills] [--skip-simulator]
[--dry-run]` prints `phase-prism-regression <part>: PASS|FAIL (exit N; first failing: <name>)|NOT RUN (<reason>)`,
then `phase-prism-regression: PASS|FAIL`; exit 0 only when every part that should run ran and passed. Settings only;
the runner is `scripts/experience_regression.py`. The presenter run and the package part join at R03-G08-10. The
seven earlier games' commands and output are unchanged.

## Lifts Q1 and Q2 (research D11; VisualCoreTestSupport, additive, test-only)

- Q1, `extension ParityGrid` in `ParityTierPairs.swift`:
  - `static func pair(slot: Int, tier: Int, tierCount: Int) -> Int` (`slot * tierCount + tier`);
  - `static func everyPair(slots: [Int], tierCount: Int) -> Set<Int>`;
  - `static func pairs<Case>(_ cases: [Case], tierCount: Int, slot: (Case) -> Int?, tier: (Case) -> Int)
    -> Set<Int>` (a nil slot is skipped);
  - `static func tierCases<Case>(representatives: [(className: String, base: String)], in cases: [Case],
    tiers: Range<Int>, name: (Case) -> String, make: (Case, String, Int) -> Case) -> [Case]` (per representative,
    the first case named `base`, then `make(base, className, tier)` per tier in order; a missing base is skipped).
- Q2, `GoldenFrameSuite`:
  - `shaderSources(vertices:fragments:expand:)`: several vertex stages (name, expand) and the fragment programs in
    one call; sources in the order vertices then fragments, issues in the same order as the earlier two calls; the
    one-vertex form forwards its non-escaping `vertex` through `withoutActuallyEscaping`;
  - `programs(count:name:)`: the fragment program list `(name, program)` for programs 0 ..< count.
- Adopted by Color Alchemy Spires, Gradient Locksmith and Bessel Fountain with every test name, case name, `#expect`
  text, `PROBE` line, shader pin, fixture and still unchanged; final argument labels are settled at implement and
  recorded in research D11.
