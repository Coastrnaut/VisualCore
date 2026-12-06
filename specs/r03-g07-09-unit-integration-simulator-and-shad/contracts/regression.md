# Contract: regression (R03-G07-09)

Proposals until built. The shared pieces (`RegressionFailure`, `RegressionCheck` with `replay`, `GoldenFrame`,
`GoldenFrameSet`, `GoldenManifest`, `GoldenFrameSuite`, `RegressionFixtures`, `ShaderSourcePins`, `SessionCheckpoint`,
`SessionTranscript`, `ParityGrid` with `inspect`, `FootprintCycles` with `recordMessages`, `CoreDriver` with
`witnessRun`, `RegressionExpect`, `TierChecks`, `PuzzleSaveAlteration`, `PuzzleSessionScript`,
`PuzzleSessionTestHosting`, `ParityScene`, `GoldenFrameRender`, `PuzzleMemoryCycles`, `RenderMemoryCycle`,
`Settings.for_game`, `GameRegressionScriptCase`) are used with the signatures of the R03-G02-09 … R03-G06-09
contracts, unchanged.

```swift
// BesselFountainCore (new edge: VisualCoreExperience, pure)
public enum FountainRegression {
    /// The pinned SHA-256 of `FountainCurriculum.load().digest` (the R03-G07-03 pin, 0fad9415…fbcf).
    public static let pinnedCurriculumDigest: String
    /// "catalog" (the shared `RegressionCheck.catalogItem`).
    public static let catalogItem: String
    /// witness, budget, fewest, moves, unique, target, digest.
    public static let parts: [String]
    /// Every failure of the catalog, sorted; empty when all 100 entries pass and the digest equals `digest`.
    public static func check(catalog: FountainCurriculum, digest: String) -> [RegressionFailure]
    /// The failures of one entry: witness replay, budget, re-solve (fewest, moves, unique, target).
    public static func check(entry: FountainCurriculumEntry) -> [RegressionFailure] }
// BesselFountainScene
public enum FountainGolden { public static let frames: [GoldenFrame] }   // 21 frames, keys as data-model.md
```

Fail-closed: a refused, undecided or unsolvable solve is `fewest`; an entry whose replay is refused is `witness`; a
missing, malformed or wrong-schema fixture fails by file and key; a `RECORD` pin fails with a `PROBE` line naming the
digest.

Script: `python3 scripts/bessel_fountain_regression.py [--only host|sim27|sim26|memory|stills]
[--skip-simulator] [--dry-run]` prints `bessel-fountain-regression <part>: PASS|FAIL (exit N; first failing:
<name>)|NOT RUN (<reason>)`, then `bessel-fountain-regression: PASS|FAIL`; exit 0 only when every part that should
run ran and passed. Settings only; the runner is `scripts/experience_regression.py`. The presenter run and the
package part join at R03-G07-10. The earlier games' commands and output are unchanged.
