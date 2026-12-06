# Contract: regression (R03-G06-09)

Proposals until built. The shared pieces (`RegressionFailure`, `RegressionCheck` with `replay`, `GoldenFrame`,
`GoldenFrameSet`, `GoldenManifest`, `GoldenFrameSuite`, `RegressionFixtures`, `ShaderSourcePins`, `SessionCheckpoint`,
`SessionTranscript`, `ParityGrid` with `inspect`, `FootprintCycles`, `CoreDriver` with `witnessRun`, `RegressionExpect`,
`TierChecks`, `PuzzleSaveAlteration`, `PuzzleSessionScript`, `PuzzleSessionTestHosting`, `ParityScene`,
`GoldenFrameRender`, `PuzzleMemoryCycles`, `RenderMemoryCycle`, `Settings.for_game`, `GameRegressionScriptCase`) are
used with the signatures of the R03-G02-09 … R03-G05-09 contracts, unchanged.

```swift
// GradientLocksmithCore (new edge: VisualCoreExperience, pure)
public enum LockRegression {
    /// The pinned SHA-256 of `LockCurriculum.load().digest` (the R03-G06-03 pin, 86a64718…cc80).
    public static let pinnedCurriculumDigest: String
    /// "catalog" (the shared `RegressionCheck.catalogItem`).
    public static let catalogItem: String
    /// witness, budget, fewest, moves, unique, target, digest.
    public static let parts: [String]
    /// Every failure of the catalog, sorted; empty when all 100 entries pass and the digest equals `digest`.
    public static func check(catalog: LockCurriculum, digest: String) -> [RegressionFailure]
    /// The failures of one entry: witness replay, budget, re-solve (fewest, moves, unique, target).
    public static func check(entry: LockCurriculumEntry) -> [RegressionFailure] }
// GradientLocksmithScene
public enum LockGolden { public static let frames: [GoldenFrame] }   // 21 frames, keys as data-model.md

// VisualCoreTestSupport (lift N1, additive)
extension FootprintCycles {
    /// The messages of `recordRun` over `cycles` cycles with `bound`, the isolated key `isolatedKey(game: name)`,
    /// `earlyStop` and `footprint`; what each round-three memory suite's frame returned.
    /// `environment`, `isolation` and `log` default as in `recordRun` (amended at implement, agent G).
    public static func recordMessages(name: String, cycles: Int, bound: Int, earlyStop: EarlyStop = .recordAndReturn,
                                      environment: [String: String] = ProcessInfo.processInfo.environment,
                                      isolation: isolated (any Actor)? = #isolation,
                                      log: (String) -> Void = { print($0) }, footprint: () -> Int?,
                                      body: (Int) async throws -> [String]) async rethrows -> [String] }
```

Fail-closed: a refused, undecided or unsolvable solve is `fewest`; an entry whose replay is refused is `witness`; a
missing, malformed or wrong-schema fixture fails by file and key; a `RECORD` pin fails with a `PROBE` line naming the
digest.

Script: `python3 scripts/gradient_locksmith_regression.py [--only host|sim27|sim26|memory|stills]
[--skip-simulator] [--dry-run]` prints `gradient-locksmith-regression <part>: PASS|FAIL (exit N; first failing:
<name>)|NOT RUN (<reason>)`, then `gradient-locksmith-regression: PASS|FAIL`; exit 0 only when every part that should
run ran and passed. Settings only; the runner is `scripts/experience_regression.py`. The package part joins at
R03-G06-10. The earlier games' commands and output are unchanged.
