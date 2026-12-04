# Contract: regression (R03-G03-09)

Proposals until built. The shared pieces (`RegressionFailure`, `GoldenFrame`, `GoldenFrameSet`, `GoldenManifest`,
`ShaderSourcePins`, `SessionCheckpoint`, `SessionTranscript`, `FootprintCycles`, `RenderMemoryCycle`,
`StillImageEncoder.writePNG`) are used with the signatures of R03-G02-09's contract, unchanged.

```swift
// PrismSymphonyCore (new edge: VisualCoreExperience, pure)
public enum PrismRegression {
    /// The pinned SHA-256 of `PrismCurriculum.standard.digest`.
    public static let pinnedCurriculumDigest: String
    /// Every failure of the catalog, sorted; empty when all 100 entries pass and the digest equals `digest`.
    public static func check(catalog: PrismCurriculum, digest: String) -> [RegressionFailure]
    /// The failures of one entry: witness replay, budget, re-solve (fewest, turns, unique, target).
    public static func check(entry: PrismCurriculumEntry) -> [RegressionFailure] }
// PrismSymphonyScene
public enum PrismGolden { public static let frames: [GoldenFrame] }   // 21 frames, keys as data-model.md
```

Fail-closed: an undecided or failing solve is `fewest`; an entry whose replay is refused is `witness`; a missing,
malformed or wrong-schema fixture fails by file and key; a `RECORD` pin fails with a `PROBE` line naming the digest.

Script: `python3 scripts/prism_symphony_regression.py [--only host|sim27|sim26|memory|stills] [--skip-simulator]
[--dry-run]` prints `prism-symphony-regression <part>: PASS|FAIL (exit N; first failing: <name>)|NOT RUN (<reason>)`,
then `prism-symphony-regression: PASS|FAIL`; exit 0 only when every part that should run ran and passed. The settings
only; the runner is `scripts/experience_regression.py`. Parts: host, sim27, sim26, memory, stills (the package part
joins at R03-G03-10 with the package manifest). Ripple's and Helix's commands and output are unchanged.
