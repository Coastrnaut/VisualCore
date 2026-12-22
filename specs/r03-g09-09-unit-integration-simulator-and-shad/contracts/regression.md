# Contract: regression (R03-G09-09)

Proposals until built. The shared pieces (`RegressionFailure`, `RegressionCheck` with `replay`, `GoldenFrame`,
`GoldenFrameSet`, `GoldenManifest`, `GoldenFrameSuite` with `shaderSources(vertices:fragments:expand:)` and
`programs(count:name:)`, `RegressionFixtures`, `ShaderSourcePins`, `SessionCheckpoint`, `SessionTranscript`,
`ParityGrid` with `inspect` and the pair bookkeeping, `FootprintCycles` with `recordMessages` and `isolatedKey(game:)`,
`CoreDriver` with `witnessRun`, `RegressionExpect`, `RegressionCurriculum`, `TierChecks`, `PuzzleSaveAlteration`,
`PuzzleSessionScript`, `PuzzleSessionHosting`, `PuzzleSessionTestHosting`, `SceneAccessibilitySummary`,
`ParityScene`, `GoldenFrameRender`, `PuzzleMemoryCycles`, `RenderMemoryCycle`, `ProcessMemory`, `Settings.for_game`,
`GameRegressionScriptCase`) are used with the signatures of the R03-G02-09 … R03-G08-09 contracts, unchanged.

```swift
// PolarWaveglassCore (VisualCoreExperience already linked)
public enum PolarRegression {
    /// The pinned SHA-256 of `PolarCurriculum.load().digest` (the R03-G09-03 pin, c34251b0…667d15b).
    public static let pinnedCurriculumDigest: String
    /// "catalog" (the shared `RegressionCheck.catalogItem`).
    public static let catalogItem: String
    /// witness, budget, fewest, moves, unique, target, digest.
    public static let parts: [String]
    /// Every failure of the catalog, sorted; empty when all 100 entries pass and the digest equals `digest`.
    public static func check(catalog: PolarCurriculum, digest: String) -> [RegressionFailure]
    /// The failures of one entry: witness replay, budget, re-solve (fewest, moves, unique, target).
    public static func check(entry: PolarCurriculumEntry) -> [RegressionFailure]
}
// PolarWaveglassScene
public enum PolarGolden {
    public static let heroKey: String          // "hero"
    public static let heroLevel: String        // "pw-100"
    public static let levels: [String]         // pw-001, pw-021, pw-041, pw-061, pw-081
    public static let tiers: Int               // 4
    public static let beat: Int                // 0
    public static let size: Int                // 256
    public static let frames: [GoldenFrame]    // 21 frames, keys as data-model.md
}
```

Test-only (no public API): `extension PolarCurriculum: RegressionCurriculum {}` in `PolarWaveglassRegressionTests`,
as the eight earlier games declare theirs in their Core test files.

Fail-closed: a thrown, undecided or unsolvable solve is `fewest`; an entry whose replay is refused or whose commit is
not `solved` is `witness`; a missing, malformed or wrong-schema fixture fails by file and key; a `RECORD` pin fails
with a `PROBE shader-digest <name> <sha256>` line. Typed-throws calls (`PolarCurriculum.load()`,
`PolarWaveglassSolver.solve`) are caught with a plain `catch` (no `catch let e as T`).

Script: `python3 scripts/polar_waveglass_regression.py [--only host|sim27|sim26|memory|stills] [--skip-simulator]
[--dry-run]` prints `polar-waveglass-regression <part>: PASS|FAIL (exit N; first failing: <name>)|NOT RUN
(<reason>)`, then `polar-waveglass-regression: PASS|FAIL`; exit 0 only when every part that should run ran and
passed. Settings only; the runner is `scripts/experience_regression.py`. The package part joins at R03-G09-10. The
eight earlier games' commands and output are unchanged.

## Lifts R1 and R2 (research D11; VisualCoreTestSupport, additive, test-only)

- R1, in `PuzzleSessionTestHost.swift`:
  - `extension PuzzleSessionTestHosting { func moves(fromOutput start: Int) -> [Move] }`: the moves of every recorded
    output from index `start` on, in order, through `moves(of:)`; `start` at or past the end gives `[]`; a negative
    start counts from 0.
  - Adopted by Phase Prism, Bessel Fountain, Gradient Locksmith, Color Alchemy Spires, Harmonic Archipelago and Prism
    Symphony in place of their `actions(of:from:)` bodies, every call site's result unchanged.
- R2, in `GoldenFrameSuite.swift` (or a new `GoldenDrawingChecks.swift`):
  - `public struct GoldenDrawingState: Sendable, Equatable` with the fields of data-model.md §Lifted values and a
    memberwise initializer;
  - `static func drawingProblems(label: String, frame: GoldenFrame, state: GoldenDrawingState) -> [String]`: in
    order `"<label>: scene <reason>"`, `"<label>: <codeReason>"`, `"<label>: beat <b>, not <tick>"`,
    `"<label>: look tier <t>"`, `"<label>: the clues are on"`, `"<label>: a part is highlighted"`,
    `"<label>: celebration factor <f>, not 1"`, `"<label>: a camera overrides the framing"`, each only when it
    applies.
  - Adopted by Phase Prism, Bessel Fountain and Gradient Locksmith (identical bodies); Color Alchemy Spires and
    Harmonic Archipelago adopt only if the shared texts reproduce theirs byte for byte (checked at implement,
    research D11).
- Both have `///` docs, host tests in VisualCoreTestSupportTests, the API baseline and the documented-API check.
  Adopters keep every test name, `#expect` text, `PROBE` line, pin, fixture and still unchanged; final labels are
  settled at implement and recorded in research D11.
