# Contract: regression (R03-G04-09)

Proposals until built. The shared pieces (`RegressionFailure`, `RegressionCheck`, `GoldenFrame`, `GoldenFrameSet`,
`GoldenManifest`, `RegressionFixtures`, `ShaderSourcePins`, `SessionCheckpoint`, `SessionTranscript`, `ParityGrid`,
`FootprintCycles`, `GoldenFrameRender`, `RenderMemoryCycle`, `StillImageEncoder.writePNG`) are used with the
signatures of the R03-G02-09 and R03-G03-09 contracts, unchanged; the pieces lifted by this feature are listed in
[research.md](../research.md) §D9.

```swift
// HarmonicArchipelagoCore (new edge: VisualCoreExperience, pure)
public enum ArchipelagoRegression {
    /// The pinned SHA-256 of `ArchipelagoCurriculum.load().digest` (the R03-G04-03 pin).
    public static let pinnedCurriculumDigest: String
    /// Every failure of the catalog, sorted; empty when all 100 entries pass and the digest equals `digest`.
    public static func check(catalog: ArchipelagoCurriculum, digest: String) -> [RegressionFailure]
    /// The failures of one entry: witness replay, budget, re-solve (fewest, tunes, unique, target).
    public static func check(entry: ArchipelagoCurriculumEntry) -> [RegressionFailure] }
// HarmonicArchipelagoScene
public enum ArchipelagoGolden { public static let frames: [GoldenFrame] }   // 21 frames, keys as data-model.md
```

Fail-closed: a refused, undecided or unsolvable solve is `fewest`; an entry whose replay is refused is `witness`; a
missing, malformed or wrong-schema fixture fails by file and key; a `RECORD` pin fails with a `PROBE` line naming the
digest.

Script: `python3 scripts/harmonic_archipelago_regression.py [--only host|sim27|sim26|memory|stills]
[--skip-simulator] [--dry-run]` prints `harmonic-archipelago-regression <part>: PASS|FAIL (exit N; first failing:
<name>)|NOT RUN (<reason>)`, then `harmonic-archipelago-regression: PASS|FAIL`; exit 0 only when every part that
should run ran and passed. The settings only; the runner is `scripts/experience_regression.py`. Parts: host, sim27,
sim26, memory, stills (the package part joins at R03-G04-10 with the package manifest). The earlier games' commands
and output are unchanged.
