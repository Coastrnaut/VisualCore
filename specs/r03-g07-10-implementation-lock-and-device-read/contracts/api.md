# Contract: API (R03-G07-10)

Proposals until built. The shared pieces of R03-G04-10 (L1 … L11), R03-G05-10 (P1 … P8) and R03-G06-10 (Q1 … Q8,
S1 … S7: `PuzzleTutorialText`, `GuideTutorialState`, `PuzzleMessenger.sendMoves`, `PuzzleCoreParts.refusedCopy`,
`index(_:limit:)`, `presenterRefusal`, `ScenarioScript.playWitness`, `sendAlternating`, `spendAndFail`,
`failByPatterns`, `SchemaOneExampling`, `LevelSceneCacheSlot`, `PuzzleInputHosting` with
`SingleViewHost.installInput`, `LevelListView.follow`, `PuzzleGuideWiring.wire`, `ExperienceShellKit.win` /
`curriculumEntry`, `PresenterChecks.forcedLitFallback`, `FaultChecks.keyboardHandoff`) are used with their
signatures unchanged.

## Shared lifts of this feature (research.md R2)

```swift
// VisualCoreRendering (B1): steps called where each game's copied lines stood; the game's uniforms stay between
// syncOrbit and renderNoting.
extension LitEffectSlot {
    /// Tears the slot down and clears `drawn` when an effect exists for another level; true when it did.
    @discardableResult
    public func dropIfLevelChanged(_ levelID: String, drawn: inout String?, context: RenderContext) -> Bool
    /// Calls `update` when `meshChanged(drawnKey, key)`, then stores `key` as `drawnKey`.
    public func syncMesh(_ key: Key?, meshChanged: (Key?, Key?) -> Bool, update: (Lit) -> Void)
    /// Calls `apply` with the effect scene and stores `tier` when it differs from `drawnTier`.
    public func syncTier(_ tier: Int, apply: (Scene) -> Void)
    /// Calls `camera` with the drawing and stores `orbit` when it is non-nil and differs from `drawnOrbit`.
    public func syncOrbit(_ orbit: BoundedOrbit?, camera: (Lit) -> Void)
    /// Renders `scene`, notes the frame (`noteRendered`) and calls `fallbackFlipped` when the lit drawing's
    /// fallback state changed during the render.
    public func renderNoting(_ scene: Scene, lit: Lit, context: RenderContext, frame: FrameInfo,
                             fallbackFlipped: () -> Void) throws
}

// VisualCoreExperience (B2, B3)
extension ScenarioScript {
    /// Requires `atStart` and not `startSolved`, picks the first pair whose move applies (`solvesAfter` non-nil) and
    /// leaves the level unsolved, and spends `remaining` moves alternating it, then commits (`spendAndFail`); a
    /// failed `require` when no pair qualifies.
    public mutating func failOnFirstUnsolvedPair<Move>(_ pairs: [(move: Move, back: Move)], atStart: Bool,
                                                       startSolved: Bool, solvesAfter: (Move) -> Bool?,
                                                       command: (Move) -> (control: String, values: [Double]),
                                                       remaining: Int, failedCode: String)
    /// Requires `atStart` and a first pair, then alternates it `remaining` times (`sendAlternating`).
    public mutating func sweepFirstPair<Move>(_ pairs: [(move: Move, back: Move)], atStart: Bool,
                                              command: (Move) -> (control: String, values: [Double]),
                                              remaining: Int, firstSteps: Int)
    /// `ordered` when `precheck`, `ordered.count <= movesLeft`, every move applies from `start` in order and the
    /// end state is `reached`; otherwise `fallback`. Pure.
    public static func orderedIfLegal<Move, State>(_ ordered: [Move], fallback: [Move], start: State, movesLeft: Int,
                                                   precheck: Bool, apply: (Move, State) -> State?,
                                                   reached: (State) -> Bool) -> [Move]
}
```

Final names and argument labels are settled at implement (amendments recorded in research and tasks); behaviour and
the byte-identical guards are as research.md R2 states.

## Bessel Fountain (new)

```swift
// BesselFountainScene (the shape of Gradient Locksmith's built R03-G06-10 files)
public enum BesselFountainFrameProbes {
    public static let pair: BackdropFrameProbes                    // two backdrop points of class "dark"
    public static let probes: [String: String]
    public static var frameProbes: [FrameProbe] { get }
}
public enum BesselFountainScenarios: ArchivedScenarioMoving {
    public typealias Core = BesselFountainExperienceCore
    public static let experienceID: String                         // r03-g07.bessel-fountain
    public static let frameProbes: [String: String]
    public static let plan: ArchivedScenarioPlan?                  // R03-G07, bf-, the 80 archived seeds
    public static func opening(id: ExperienceID) -> ScenarioScript<Core>?
    public static func nudge(_ script: ScenarioScript<Core>) -> Command
    public static func nudgeBack(_ script: ScenarioScript<Core>) -> Command
    public static func zeroTickInjections(_ script: ScenarioScript<Core>) -> [Command]
    public static func nanInjections(_ script: ScenarioScript<Core>) -> [Command]
    public static func negativeInjections(_ script: ScenarioScript<Core>) -> [Command]
    public static func excessInjections(_ script: ScenarioScript<Core>) -> [Command]
    public static let moves: ArchivedScenarioMoves<Core>          // win, gesture, sorted, sweep, fail, watch, refusals
}
extension BesselFountainExperienceCore: SchemaOneExampling { }     // schema-one example of bf-001

// BesselFountainExperience (iOS)
public enum BesselFountainExperience {
    public static let id: ExperienceID                             // r03-g07.bessel-fountain
    @MainActor public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                                       reduceFlashing: Bool) -> any Experience
}
@MainActor public final class BesselFountainPresenter: ExperiencePresenter { … }
```

`BesselFountainLitDrawing` conforms to `LitFallbackReporting` (it already has `fallbackReason`).
`BesselFountainInputView` adopts `PuzzleInputHosting`. No GLSL change; no change to the 16 pinned sources.

## Scripts

- `scripts/check_package_manifest.py`: one more `EXPERIENCES` row `r03-g07.bessel-fountain` (package
  `Packages/ExperiencesRound03/BesselFountain`, curriculum `Core/Resources/BesselFountainCurriculum.json`, shader
  table `pinnedShaderDigests` of `ExperienceTests/BesselFountainGoldenFrameTests.swift`, the 16 names `vertex`,
  `backdrop-vertex` and `bessel-fountain-{rim, emitter, pump, crowns, lids, sheet, backdrop, emitter-highlight,
  crowns-highlight, lids-highlight, crowns-clue, lids-clue, crowns-highlight-clue, lids-highlight-clue}.frag`, output
  `docs/apps/bessel-fountain/package-manifest.json`); `PIN_ENTRY`'s name class gains `.` (an addition: every earlier
  name still matches, research R5).
- `scripts/check_device_rows.py`: unchanged; accepts the id from its inputs.
- `scripts/release_check.py`: steps `package-manifest-r03-g07` and `device-rows-r03-g07`; UI chunk key unique.
- `scripts/bessel_fountain_regression.py`: parts host, sim27, sim26, memory, stills, package (the package part runs
  `check_package_manifest.py --experience r03-g07.bessel-fountain`).
