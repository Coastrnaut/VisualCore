# Contract: regression (R03-G05-09)

Proposals until built. The shared pieces (`RegressionFailure`, `RegressionCheck` with `replay`, `GoldenFrame`,
`GoldenFrameSet` with `problems`, `GoldenManifest` with `checkOrWrite` and `alterationProblems`, `RegressionFixtures`,
`ShaderSourcePins` with `check`, `SessionCheckpoint`, `SessionTranscript` with `checkOrWrite`, `ParityGrid`,
`FootprintCycles` with `recordRun`, `CoreDriver`, `RegressionExpect`, `TierChecks`, `ParityScene`, `GoldenFrameRender`,
`RenderMemoryCycle`, `StillImageEncoder.writePNG`, `Settings.for_game`) are used with the signatures of the
R03-G02-09 … R03-G04-09 contracts, unchanged; any piece lifted by this feature is listed in
[research.md](../research.md) §D9.

```swift
// ColorAlchemySpiresCore (new edge: VisualCoreExperience, pure)
public enum SpireRegression {
    /// The pinned SHA-256 of `SpireCurriculum.load().digest` (the R03-G05-03 pin, 9b05a9f4…84a3).
    public static let pinnedCurriculumDigest: String
    /// "catalog" (the shared `RegressionCheck.catalogItem`).
    public static let catalogItem: String
    /// witness, budget, fewest, moves, unique, target, digest.
    public static let parts: [String]
    /// Every failure of the catalog, sorted; empty when all 100 entries pass and the digest equals `digest`.
    public static func check(catalog: SpireCurriculum, digest: String) -> [RegressionFailure]
    /// The failures of one entry: witness replay, budget, re-solve (fewest, moves, unique, target).
    public static func check(entry: SpireCurriculumEntry) -> [RegressionFailure] }
// ColorAlchemySpiresScene
public enum SpireGolden { public static let frames: [GoldenFrame] }   // 21 frames, keys as data-model.md
```

Witness replay (research D3): a fresh `ColorAlchemySpiresPlay` of the entry's level; each stored move in order at
ticks 0, 1, 2, …, a place `[cell, kind]` as `.place(cell:kind:tick:)` and a lift `[cell, -1]` as `.lift(cell:tick:)`;
then `.commit`; the status must be solved with exactly `moveCount` moves spent and the stacks equal to the target.

Fail-closed: a refused, undecided or unsolvable solve is `fewest`; an entry whose replay is refused is `witness`; a
missing, malformed or wrong-schema fixture fails by file and key; a `RECORD` pin fails with a `PROBE` line naming the
digest.

Script: `python3 scripts/color_alchemy_spires_regression.py [--only host|sim27|sim26|memory|stills]
[--skip-simulator] [--dry-run]` prints `color-alchemy-spires-regression <part>: PASS|FAIL (exit N; first failing:
<name>)|NOT RUN (<reason>)`, then `color-alchemy-spires-regression: PASS|FAIL`; exit 0 only when every part that
should run ran and passed. The settings only; the runner is `scripts/experience_regression.py`. Parts: host, sim27,
sim26, memory, stills (the package part joins at R03-G05-10 with the package manifest). The earlier games' commands
and output are unchanged.
