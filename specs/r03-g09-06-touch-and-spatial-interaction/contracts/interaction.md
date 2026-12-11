# Contract: R03-G09-06 — Polar Waveglass interaction

This is the Swift boundary of [plan.md](plan.md). Types are in [../data-model.md](../data-model.md) and the lift in
[../research.md](../research.md) D8. Updated to the implemented names on 2026-12-11 (implement round 1).
Existing shared and game signatures were read on 2026-12-11.

## VisualCoreScenes (pure lift L1, new file `PickShape+Codes.swift`)

```swift
extension PickShape {
    /// L1a: `.box(min:max:)` of `VertexCode.bounds(of: mesh, codes: codes, scale: scale)`; nil for `.empty`.
    public static func codedBox(_ mesh: Mesh, codes: ClosedRange<Int>, scale: Int) -> PickShape?
    /// L1b: `.mesh(mesh.subMesh(triangles: VertexCode.triangles(of: mesh, codes: codes, scale: scale)))`; nil when
    /// no triangle carries a code in `codes`.
    public static func codedMesh(_ mesh: Mesh, codes: ClosedRange<Int>, scale: Int) -> PickShape?
}
```

Phase Prism's private `codedBox(_:code:scale:)` becomes a call to `PickShape.codedBox(_:codes: code...code, scale:)`.

## PolarWaveglassScene (pure)

```swift
public enum PolarControl: Sendable, Hashable { case dial(PolarVariable), crest(Int), gate(Int), shard(Int), spoke(Int) }
public enum PolarPick: Sendable, Equatable { case control(PolarControl), spoke(Int), disk, frame, none }
public enum PolarSelection: Sendable, Equatable { case dial(PolarVariable), crest(Int), gate(Int), shard(Int) }
public struct PolarPendingStep: Sendable, Equatable { public let variable: PolarVariable; public let count: Int }
public enum PolarFeedback: Sendable, Equatable { case cue(ActionRejected.Cue), announce(String) }

public struct PolarInputSettings: Sendable, Equatable {
    public static let standard: PolarInputSettings                   // 24, 22, 0.5
    public let stepTravel: Double, touchRadius: Double, highlightGain: Double
    public init(stepTravel: Double, touchRadius: Double, highlightGain: Double) throws(PolarInputError)
}
public enum PolarInputError: Error, Sendable, Equatable {
    case setting(name: String, value: Double)
    public var reasonCode: String { get }                           // "r3-g09.input"
}

public enum PolarWaveglassPicking {
    public static let frameID: Int, diskID: Int, tubeID: Int        // 0, 1, 10
    public static let crestBase: Int, lensBase: Int, gateBase: Int, shardBase: Int   // 20, 100, 200, 300
    public static let twistRadius: Double                           // 0.28 (the pointer length)
    public static let twistAxis: Vec3                               // (0, 0, 1)
    public static func id(_ control: PolarControl) -> Int
    public static func pickables(_ snapshot: PolarSceneSnapshot, level: PolarWaveglassLevel) -> [Pickable]
    public static func elementPickables(_ snapshot: PolarSceneSnapshot, level: PolarWaveglassLevel) -> [Pickable]
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: PolarWaveglassLevel, snapshot: PolarSceneSnapshot,
                            touchRadius: Double) -> PolarPick
    public static func spoke(nearest point: Vec3) -> Int?               // nil for a non-finite point or the centre
    public static func twist(lens: Int, level: PolarWaveglassLevel, viewport: Vec2, camera: OrbitCamera,
                             minimumExtent: Double) -> RingTwist?
    public static func target(_ pick: PolarPick, level: PolarWaveglassLevel, setting: PolarSetting,
                              snapshot: PolarSceneSnapshot) -> TwistTarget<PolarControl>
}

public struct PolarWaveglassInteraction: Sendable {
    public let level: PolarWaveglassLevel
    public let settings: PolarInputSettings
    public internal(set) var selection: PolarSelection?
    public internal(set) var pending: PolarPendingStep?
    public var orbit: BoundedOrbit { get }
    public var camera: OrbitCamera { get }
    public init(level: PolarWaveglassLevel, snapshot: PolarSceneSnapshot,
                settings: PolarInputSettings = .standard, aspect: Double = 1)
    public func previewSetting(_ play: PolarWaveglassPlay) -> PolarSetting?
    /// Stores the reading snapshot; a selected crest follows its spoke (re-indexed, or cleared when that spoke is no
    /// longer a crest; T-R03G0906-030).
    public mutating func refresh(snapshot: PolarSceneSnapshot, play: PolarWaveglassPlay)
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: PolarSceneSnapshot,
                                play: PolarWaveglassPlay, tick: Int) -> PolarInteractionOutput
    public mutating func time(now: Double) -> PolarInteractionOutput
    public mutating func cancel() -> PolarInteractionOutput
    public mutating func reframe(viewport: Vec2)
    public mutating func command(_ command: PolarKeyCommand, play: PolarWaveglassPlay,
                                 snapshot: PolarSceneSnapshot, tick: Int) -> PolarInteractionOutput
    public mutating func accessibility(_ action: ControlAction, control id: Int, play: PolarWaveglassPlay,
                                       snapshot: PolarSceneSnapshot, tick: Int) -> PolarInteractionOutput
    public func accepted(_ action: PolarWaveglassAction, play: PolarWaveglassPlay,
                         snapshot: PolarSceneSnapshot) -> [PolarFeedback]
    public func rejected(_ rejection: ActionRejected, action: PolarWaveglassAction,
                         play: PolarWaveglassPlay) -> [PolarFeedback]
    /// D4: the action for a commit of `count` on `variable`, nil unless `SteppedCommit.unitStep` and `stepped` agree.
    public static func commitAction(_ variable: PolarVariable, count: Int, level: PolarWaveglassLevel,
                                    setting: PolarSetting, tick: Int) -> PolarWaveglassAction?
}

public enum PolarWaveglassInputMap {
    public static let history: SceneHistoryCommandMap<PolarKeyCommand>
    public static let bindings: [SceneKeyBinding<PolarKeyCommand>]
    public static func command(input: String, modifiers: SceneKeyModifiers) -> PolarKeyCommand?
    public static func controls(level: PolarWaveglassLevel, play: PolarWaveglassPlay,
                                snapshot: PolarSceneSnapshot) -> [ObjectControl]
    public static func dialLabel(_ variable: PolarVariable) -> String
    public static func dialValue(_ variable: PolarVariable, level: PolarWaveglassLevel,
                                 setting: PolarSetting) -> String
    public static func crestValue(_ crest: Int, snapshot: PolarSceneSnapshot, level: PolarWaveglassLevel) -> String
    public static func gateValue(_ gate: Int, snapshot: PolarSceneSnapshot) -> String
    public static func shardValue(_ shard: Int, snapshot: PolarSceneSnapshot) -> String
    public static func spokeText(_ spoke: Int, snapshot: PolarSceneSnapshot) -> String
    public static func refusalText(_ reason: ActionRejected.Reason, action: PolarWaveglassAction?,
                                   play: PolarWaveglassPlay) -> String?
    public static func blockedText(_ variable: PolarVariable) -> String
    public static func commitText(_ outcome: PolarWaveglassPlay.Outcome, level: PolarWaveglassLevel) -> String?
    // Implemented additions: selectDialFirst, impossibleText, dials(_:), crestLabel, gateLabel, shardLabel,
    // dialReading, crestReading, gateReading, shardReading, endedText(_:).
}

// `command(_:play:snapshot:tick:)` and `accessibility(_:control:play:snapshot:tick:)` are implemented in
// PolarWaveglassInputMap.swift as an extension of PolarWaveglassInteraction (the Phase Prism layout).

extension WaveglassShading {
    // linear(…, highlight: Double = 0) and color(…, highlight: Double = 0): 0 is the R03-G09-05 path bit for bit.
    public static func highlightRole(_ partClass: WaveglassPartClass, look: WaveglassLook,
                                     palette: WaveglassPalette = .moonglass) -> SIMD3<Double>
}
```

- `PolarWaveglassPlay` is the play of R03-G09-01 (`PolarWaveglassPlay.swift`). Its `setting`, `outcome`, `moves`,
  `tick`, `canUndo` and `canRedo` are what the interaction reads.
- Crest, gate and shard texts read the snapshot's records and `WaveglassStateUniforms(snapshot:level:)` bead states, so
  they
  agree with the drawing.
- `handle` picks only at the first `began` of a touch: one pick per touch-down.
- The fail-closed paths are in plan.md.

## PolarWaveglassExperience (iOS)

```swift
public struct PolarWaveglassViewState: Sendable, Equatable {
    public let play: PolarWaveglassPlay
    public let snapshot: PolarSceneSnapshot
}
@MainActor public final class PolarWaveglassInputView: SceneInteractionView<PolarWaveglassInteraction> {
    public init(settings: PolarInputSettings = .standard)
    public func update(level: PolarWaveglassLevel, snapshot: PolarSceneSnapshot, play: PolarWaveglassPlay,
                       tick: Int? = nil)
}
extension PolarWaveglassLitDrawing {
    public func setHighlight(_ selection: PolarSelection?, gain: Double)
}
```

- The uniforms `u_highlight`, `u_highlightCode` and `u_highlightCodeHigh` (`HighlightUniforms.set(_:strength:codes:)`)
  exist only in the highlight variants: the lens, gates, shards and rim programs compiled with `#define PW_HIGHLIGHT`,
  as classes 7 … 10.
- A selection draws its part in the variant with the codes of data-model.md §Highlight coverage.
- Every other part keeps its R03-G09-05 program, so the five lit stills stay byte-identical with nothing selected.
