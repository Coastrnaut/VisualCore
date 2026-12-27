# Contract: regression (R03-G16-09)

Date: 2026-12-27. Every name marked "(new)" does not exist today. All other names were read in the source. `VC` =
`Packages/VisualCore/Sources`, `VCR` = `Packages/VisualCoreRendering/Sources`, `CV` =
`Packages/ExperiencesRound03/ColorVaults`.

Type check: sections 1, 2 and 7 (with one caller) were type-checked in Swift 6 mode, outside the repository, against
the modules of an existing host build. They compile. Nothing was run. The test-side signatures of sections 3 to 6 were
not compiled; they follow the Polar Waveglass files named there.

## 1. Catalog check (new file `CV/Core/ColorVaultsRegression.swift`)

```swift
import VisualCoreExperience

/// The regression check of the Color Vaults curriculum: named failures "level <id> <part>".
public enum ColorVaultsRegression {
    /// The pinned SHA-256 of `ColorVaultsCurriculum.load().digest` (the R03-G16-03 pin).
    public static let pinnedCurriculumDigest: String
    /// The catalog-wide item name: "catalog" (`RegressionCheck.catalogItem`).
    public static let catalogItem: String
    /// The part names in check order: witness, budget, fewest, moves, unique, target, digest.
    public static let parts: [String]
    /// Every failure of `catalog` against the expected `digest`, sorted by level, then part; empty when it passes.
    public static func check(catalog: ColorVaultsCurriculum, digest: String) -> [RegressionFailure]
    /// The failures of one entry, sorted by part; empty when it passes.
    public static func check(entry: VaultCurriculumEntry) -> [RegressionFailure]
    /// The final setting of the stored witness played as a player would, or nil when the replay fails.
    static func replay(_ entry: VaultCurriculumEntry) -> VaultSetting?
    /// The solver's witness from the level's start, or nil when the solve is refused, undecided or unsolvable.
    static func solved(_ level: ColorVaultsLevel) -> VaultWitness?
}
```

Value of the pin: `933083ea729d12b33b6a0353efe9b30479f7d4c5d5dffe13f7ce35da78a03498`, equal to
`ColorVaultsCurriculumTests.pinnedDigest` (`CV/CoreTests/ColorVaultsCurriculumTests.swift:75`); a test compares both.

The replay (amended at analyze, A4): `ColorVaultsReplay.actions` already ends with the check on tick n + 1, and
`RegressionCheck.replay` applies its `commit` after the last of `moves`. So `moves` is `actions.dropLast()`, `action`
returns the action as it is, and `commit` returns `actions.last`, as in `PolarWaveglassRegression.replay`. Given the
whole list as `moves`, the second check is refused as `levelEnded` and all 100 vaults fail. A turn count other than
`moveCount` returns nil before the replay.

The test target declares `extension ColorVaultsCurriculum: RegressionCurriculum {}` for `RegressionExpect.pair` (A12),
without `@retroactive`: the type is of the same package, and the compiler refuses the attribute there.

Meaning of the parts, per entry:

| Part | Fails when |
|---|---|
| `witness` | the turn count is not `moveCount`; a turn or the check is refused; the outcome is not `solved`; the moves spent are not `moveCount`; or the end setting is not the stored target |
| `budget` | `level.budget < moveCount` |
| `fewest` | the solve is refused, undecided or unsolvable, or its move count or changed-gate count differs from the stored one |
| `moves` | the solver's turns differ from the stored turns |
| `unique` | the solver counts other than one solving setting, or the stored count is not 1 |
| `target` | the solver's target or contrast differs from the stored one, or the replay solves at another setting |
| `digest` (item `catalog`) | the recomputed catalog digest differs from the expected one |

`moves`, `unique` and the solver's half of `target` are judged only when the solve gives a witness. A contrast
difference is named `target` (research D2).

Shared and own calls used:

| Call | Declared at |
|---|---|
| `RegressionCheck.catalog(_:digest:pinned:check:)` | `VC/VisualCoreExperience/RegressionCheck.swift:37` |
| `RegressionCheck.entry(level:failing:)` | same file, line 56 |
| `RegressionCheck.replay(from:moves:action:commit:apply:solved:movesSpent:expected:)` | same file, line 84 |
| `ColorVaultsCurriculum.witness(_:)` (internal) | `CV/Core/ColorVaultsCurriculum.swift:518` |
| `ColorVaultsReplay.actions(for:in:)` | `CV/Core/ColorVaultsReplay.swift:59` |
| `ColorVaultsSolver.solve(_:start:budget:)`, `defaultBudget` 4,000,000 | `CV/Core/ColorVaultsSolver.swift:159`, `:143` |

`ColorVaultsSolver.solve` has typed throws; it is caught with a plain `catch`.

## 2. Golden set (new file `CV/Scene/ColorVaultsGolden.swift`)

```swift
import VisualCoreExperience

/// The golden set of Color Vaults frames as data: 21 solved frames and the unsolved frame `start`.
public enum ColorVaultsGolden {
    /// The key of the hero frame: "hero" (`GoldenFrameSet.heroKey`).
    public static let heroKey: String
    /// The hero frame's level: "cv-100".
    public static let heroLevel: String
    /// The levels drawn at every tier, one per band: cv-001, cv-021, cv-041, cv-061, cv-081.
    public static let levels: [String]
    /// The quality tiers drawn per level: 4.
    public static let tiers: Int
    /// The beat of every frame: 0 (the frames' shared `tick` field).
    public static let beat: Int
    /// The edge of a solved frame in pixels: 256.
    public static let size: Int
    /// The key of the unsolved frame: "start".
    public static let startKey: String
    /// The level of the unsolved frame: "cv-081".
    public static let startLevel: String
    /// The edge of the unsolved frame in pixels: 1,024.
    public static let startSize: Int
    /// The 21 solved frames, level-major, the hero last (`GoldenFrameSet.frames`).
    public static let solvedFrames: [GoldenFrame]
    /// The frame `start`: cv-081 at its start setting, tier 0.
    public static let startFrame: GoldenFrame
    /// The 22 frames in manifest order: `solvedFrames`, then `startFrame`.
    public static let frames: [GoldenFrame]
}
```

`GoldenFrameSet.problems` (`VC/VisualCoreExperience/GoldenFrameSet.swift:86`) demands one size and the hero last. It is
therefore given `solvedFrames`; `startFrame` and the joined list are checked by plain expectations.

## 3. Golden frame suite (new file `CV/ExperienceTests/ColorVaultsGoldenFrameTests.swift`, iOS)

Swift Testing. Pattern: `PolarWaveglassGoldenFrameTests.swift`.

```swift
@Suite(.serialized) @MainActor struct ColorVaultsGoldenFrameTests {
    /// 22 frames, 13 fragment programs, 15 pinned texts.
    static let frameCount: Int = 22
    static let fragmentCount: Int = 13
    /// The pin name of the edited text of the alteration test.
    static let editedPinName: String = "color-vaults-targets.frag"
    /// The task that records the pins; while every pin is "RECORD" the shared body skips the pinned part.
    static let recordTask: String = "T-R03G1609-031"
    /// The level of the additional key of the alteration test (not in the golden set).
    static let extraLevel: String = "cv-099"
    /// The pinned SHA-256 of each expanded shader text by program name ("RECORD" until the write run).
    static let pins: [String: String]
    /// The render identity of `frame`.
    static func shot(_ frame: GoldenFrame) -> GoldenFrameShot
    /// The setting `frame` is drawn at: the level's start for `start`, else the stored target.
    static func setting(_ frame: GoldenFrame, entry: VaultCurriculumEntry) -> VaultSetting
    /// The lit drawing of `frame`: no glow, beat 0, marks and highlight off, the framing camera.
    static func drawing(_ frame: GoldenFrame, curriculum: ColorVaultsCurriculum) throws -> ColorVaultsLitDrawing
    /// The drawing's own problems (`GoldenFrameSuite.drawingProblems`).
    static func drawingProblems(_ frame: GoldenFrame, _ drawing: ColorVaultsLitDrawing) -> [String]
    /// The 15 expanded texts by pin name, with the issue of each that does not expand, still holds `#include` or
    /// `#error`, or differs from the text the drawing compiles.
    static func shaderSources() -> (sources: [(name: String, text: String)], issues: [String])

    @Test func goldenManifestNamesEveryFrame()
    @Test func goldenFramesMatchTheirPins() throws
    @Test func shaderSourcesMatchTheirPins()
    @Test func goldenAlterationsAreNamed() throws
}
```

- Texts: a fragment is `expanded(programSource(classIndex: i).fragment, named: fragmentName(classIndex: i))`
  (`CV/Experience/ColorVaultsShaders.swift:838`, `:818`, `:796`). `programSource` alone cannot fail: after a failed
  expansion it returns the raw text, and for an unknown class an `#error` text. `expanded` throws on an unknown
  include and leaves an expanded text as it is (research D12). The vertex stages are `expanded(vertex, named:
  vertexName)` and `expanded(backdropVertex, named: backdropVertexName)` (`:818`, `:343`, `:806`, `:347`, `:808`).
- Shared calls: `GoldenManifest.namingProblems`, `checkOrWrite`, `alterationPins`, `alterationProblems`
  (`VC/VisualCoreTestSupport/RegressionBodies.swift:32, 62, 79, 101`), `ShaderSourcePins.check` (`:190`),
  `GoldenFrameSuite.pinsOrIssue(bundle:…)` (`GoldenFrameSuite.swift:78`), `shaderSources(vertices:…)` (`:157`),
  `programs(count:name:)` (`:185`), `drawingProblems` (`GoldenDrawingChecks.swift:53`), `GoldenFrameRender.run`
  (`VCR/VisualCoreRendering/GoldenFrameRender.swift:74`).
- `ColorVaultsLitStillTests.entry`, `.palette`, `.variety` and `.look` may be used. `ColorVaultsLitStillTests.finish`
  (`:259`) and `.coded` (`:217`) must not: they assert with XCTest, and an XCTest assertion inside a Swift Testing
  test is not a failure of that test (research D5). Leaks are checked by `GoldenFrameRender` or with
  `#expect(host.destroyCountingLeaks() == 0)`.
- Alteration test (amended at analyze, A2, A3). Two parts:
  1. The shared body: `GoldenFrameSuite.committedPins(bundle:)`, `GoldenManifest.alterationPins` and
     `alterationProblems(frames:pins:extraKey:heroKey:shader:shaderPins:recordTask:)` with `Self.recordTask`. With
     `recordTask: nil` the write run would have one more failure, because a `RECORD` pin is never a mismatch. The body
     covers a missing, an additional and a malformed key, a changed hero digest and an appended comment.
  2. Own expectations for what the body lacks. A renamed key: the hero's value under another key gives exactly
     "missing key hero" and "extra key `<other>`" from `GoldenManifest.problems(_:wanted:)`. One digit: in-memory pins
     (`ShaderSourcePins.digest`) of all 15 texts; one decimal digit of the text `editedPinName` is changed (a text
     without a digit is an issue); `ShaderSourcePins.mismatches` over **all 15** texts gives exactly one problem, and
     it begins with "shader color-vaults-targets.frag:". Unedited, it gives none.

## 4. Parity at every tier (edit of `CV/ExperienceTests/ColorVaultsLookParityTests.swift`, XCTest)

```swift
struct ParityCase: Sendable {
    // … existing fields …
    /// The look tier the grid is drawn and computed at (0 for every earlier grid).
    var tier: Int = 0
}
/// The number of look tiers: 4.
static let tierCount: Int = 4
/// Each surface class's name in the new grids and the earlier case it copies.
static let classTierRepresentatives: [(className: String, base: String)]
/// `base` at `tier`, named "<class>-tier<t>".
static func atTier(_ base: ParityCase, className: String, tier: Int) -> ParityCase
/// The pair slot of a case: its class's raw value, nil for a backdrop grid.
static func pairSlot(_ parityCase: ParityCase) -> Int?
/// The 33 class grids of tiers 1 … 3 (`ParityGrid.tierCases`).
static func classTierCases() -> [ParityCase]

func testClassTierGridsMatchTheTwin() throws
func testEveryClassAndTierPairIsCovered()
```

`compareSurfaceGrids(_:label:)` takes `VaultLookTable.standard.look(tier: parityCase.tier)` per case, from a table made
once before the loop, in place of the one look of tier 0. No existing case, name, count or test changes. The second
test expects 33 new grids with 33 different pairs, none at tier 0; every name once; and, with the 13 earlier grids, all
44 pairs. A missing pair is named; a repeated one makes the count of different pairs smaller than 33.

The tier must be able to fail (amended at analyze, A1). One look feeds the shader and the twin, so a tier that is
ignored leaves both sides equal and all 33 grids pass. Therefore:

- `compareSurfaceGrids` expects `look.tier == parityCase.tier` for each case;
- `testClassTierGridsMatchTheTwin` expects 33 compared grids, and that the expected tables of `tube`, `floorLit` and
  `tileOpen` differ between tiers 1 and 2 and between tiers 2 and 3 (`expectedTable`, no further drawing). Tiers 0 and
  1 have equal surface looks; they differ in glow and mesh only, so no difference is expected between them.

Shared calls:
`ParityGrid.pair`, `everyPair`, `pairs`, `tierCases` (`VC/VisualCoreTestSupport/ParityTierPairs.swift:20, 28, 47, 70`).

## 5. Session (new file `CV/ExperienceTests/ColorVaultsSessionTests.swift`, iOS)

```swift
@MainActor final class ColorVaultsSessionHost: PuzzleSessionHosting, PuzzleSessionTestHosting {
    static let viewport: Vec2          // ColorVaultsInputTests.viewport, 390 × 844
    static let guideFrame: CGRect      // 0, 0, 390, 240
    static let frameSize: Int          // 128
    static let beat: Int               // 0
    static let tier: Int               // 0
    private(set) var driver: CoreDriver<ColorVaultsExperienceCore>
    let view: ColorVaultsInputView
    let guide: ColorVaultsGuideView
    let outputs: SceneOutputLog<VaultInteractionOutput>
    let announcements: SceneOutputLog<String>
    let drawing: ColorVaultsLitDrawing
    let renderHost: RenderHost
    let comfort: GuideComfort
    private(set) var tutorialStep: Int
    var guideStarted: Bool
    var refusalText: String?
    private(set) var cues: [String]
    var lastCode: String
    var drainedOutputs: Int
    /// A host over `core` at its play, with the level's palette and variety.
    init(core: ColorVaultsExperienceCore, palette: VaultPalette, variety: VaultVariety, guideStarted: Bool) throws
    /// `vault.turn [gate, direction]` or the shared `play.*` control of a play action, at its own tick.
    static func experienceAction(_ move: ColorVaultsAction) -> ExperienceAction
    static func cueName(_ cue: ActionRejected.Cue) -> String
}

@Suite(.serialized) @MainActor struct ColorVaultsSessionTests {
    static let experienceID: String = "r03-g16.color-vaults"
    static let names: [String]                 // the 12 checkpoints, in order
    static let tail: PuzzleSessionTail
    @Test func sessionMatchesThePinnedTranscript() async throws
}
```

The other members are the requirements of `PuzzleSessionHosting`
(`VC/VisualCoreTestSupport/PuzzleSessionScript.swift:27`) and `PuzzleSessionTestHosting`
(`PuzzleSessionTestHost.swift:32`), as in `PolarWaveglass/ExperienceTests/PolarWaveglassSessionTests.swift`. A gate id
is "g<k>", k from 1; `experienceAction` drops the letter. An id that is not of this form goes out as gate −1, which
the engine refuses. The input view does not call `ColorVaultsInteraction.accepted(_:play:)`; neither does the host, as
in Polar Waveglass. So only the panel's sentences are announced and recorded. The host sends no guide record.

## 6. Memory (new file `CV/ExperienceTests/ColorVaultsMemoryTests.swift`, iOS)

```swift
@Suite(.serialized) @MainActor struct ColorVaultsMemoryTests {
    static let name: String = "color-vaults"
    static let isolatedKey: String             // FootprintCycles.isolatedKey(game: name): COLOR_VAULTS_MEMORY_ISOLATED
    static let firstID: String = "cv-001"
    /// The tier of cycle 1 … 12: 0, 1, 2, 3, 0, …
    static func tier(cycle: Int) -> Int
    static func lit(_ core: ColorVaultsExperienceCore, cycle: Int, entry: VaultCurriculumEntry) throws
        -> PuzzleMemoryDrawing
    static func geometry(_ core: ColorVaultsExperienceCore, cycle: Int) throws -> PuzzleMemoryDrawing

    @Test func twelveCyclesReleaseTheDrawingsAndKeepTheFootprintBounded() async throws
}
```

`PuzzleMemoryCycles.run` (`VCR/VisualCoreRendering/PuzzleMemoryCycles.swift:95`) always hands tier 0 to `prepare`. The
suite's `prepare` closure ignores that value and uses `tier(cycle:)`; VisualCoreRendering does not change.
`RenderMemoryCycle.run` proves only that parts were rebuilt. That the picture is the same (spec US5, scenario 2) is
tested by `ColorVaultsLitStillTests.testLifecycleRedrawsTheFirstFrame` (`:960`), so no second test is written.

`lit` and `geometry` build from `core.qualityTier`, and `lit` expects `drawing.look.tier == core.qualityTier` and no
fallback reason (amended at analyze, A10). Without it twelve cycles at tier 0 would pass.

## 7. Lifts (VisualCoreTestSupport, additive, test-only)

```swift
extension PuzzleSessionScript {                                       // PuzzleSessionScript.swift
    /// The problems right after a stale action: its cue delivered once and the status text unchanged.
    public static func staleProblems(name: String, cues: [String], cuesBefore: Int, cue: String,
                                     shownText: String?, wantedText: String?) -> [String]
}

/// The freshly prepared core of one memory cycle.                    // new file PuzzleMemoryCore.swift
@MainActor
public enum PuzzleMemoryCore {
    /// A fresh core at `tier`, checked to open `levelID` there; each difference goes to `record`.
    public static func open<Core: PuzzleExperienceCore>(
        cycle: Int, tier: Int, seed: UInt64, levelID: String, qualityTier: (Core) -> Int, record: (String) -> Void
    ) async throws -> Core
}
```

- Messages, byte-equal to today's bodies: "`<name>`: the refusal's cue was not delivered: `<cues>`",
  "`<name>`: the stale tick shows no text", "cycle `<n>`: opened `<id>`", "cycle `<n>`: tier `<t>`".
- `qualityTier` is a closure because `ExperienceCore` declares the setter only
  (`VC/VisualCoreExperience/ExperienceCore.swift:40`).
- The host test of the tier needs a core with more than one tier (amended at analyze, A6): `TallyCore` has one tier and
  no setter, so an `open` that forgets `setQualityTier` passes on it. `PuzzleMemoryCoreTests.swift` declares a small
  `TieredTallyCore` over `TallyGame` with four tiers and a stored tier.
- Callers in this gate: Color Vaults and Polar Waveglass. Polar Waveglass calls the first from its `staleProblems`
  (`PolarWaveglassSessionTests.swift:413`) and the second from its `prepare` (`PolarWaveglassMemoryTests.swift:66`).

## 8. Script (new file `scripts/color_vaults_regression.py`)

```python
SETTINGS = Settings.for_game(
    "ColorVaults", "color-vaults",
    ("Guide", "HighlightParity", "Input", "LitStill", "LookParity", "PersistenceStill", "Still", "Session"),
    parts=("host", "sim27", "sim26", "memory", "stills"),
    description=__doc__,
)
```

`commands(root)` and `main(argv, root, run)` are the two thin functions of `polar_waveglass_regression.py`. `parts`
must be given: the default `GAME_PARTS` holds `package` (`scripts/experience_regression.py:53`), and `part_commands`
raises `ValueError` for `package` without an experience id. R03-G16-10 removes `parts` and adds the id.

## Fail-closed

- A thrown, undecided or unsolvable solve is `fewest`, never a pass.
- A missing, malformed or wrong-schema fixture fails by file and key. A `RECORD` pin fails and prints
  `PROBE shader-digest <name> <sha256>`. A text that does not expand is never pinned.
- A refused drawing, a fallback, a wrong tier or beat, a mark, a highlight or a camera of its own fails by frame key.
- An unreadable footprint stops the cycles with a named reason. The bound is applied only with the isolated switch.
- A part of the local command that was asked for and did not run is NOT RUN and makes the exit code 1. A part that was
  not asked for has no line and is never called passed.
