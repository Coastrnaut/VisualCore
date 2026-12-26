# Contract: R03-G19-05 — Pendulum Timeglass look (Swift declarations, proposed)

Everything here is **proposed** (nothing is built) unless a file and line is cited. Every public declaration carries
`///` docs stating range, cost and determinism (`check_public_api.py --packages
Packages/ExperiencesRound03/PendulumTimeglass`, 0 undocumented). Reason code of every refusal: `r3-g19.look`. The
GLSL side is [shaders.md](shaders.md), the lift [tick-blend.md](tick-blend.md). Formulas marked **A1 … A5** follow the
spec amendment of the same name (applied at checklist, 2026-12-26).

## `Scene/PendulumTimeglassLook.swift` (agent B)

```swift
/// Why a look, variety or part coding was refused (reason code "r3-g19.look").
public enum TimeglassLookError: Error, Sendable, Equatable {
    /// A tier outside 0 … 3; the value given.
    case tier(Int)
    /// The first refused field ("bedAlbedo", "light.keyIntensity", "palette.brass", "backdrop.brass.inner.r",
    /// "glow.softStart", "filmOrder", "amplitudeSum", "variety.ghostGlow", …) and the value found (NaN stays NaN).
    case range(field: String, value: Double)
    /// A part whose codes cannot be built ("marks 0", "dial 2", "pendulum 1", "cursor 0", "verdict 0").
    case codes(part: String)
    /// "r3-g19.look" for every case.
    public var reasonCode: String { get }
}

/// The five curriculum palettes in encoding order (the order of `varietySpec`, PendulumTimeglassCompiler.swift:1071).
public enum TimeglassPalette: String, Sendable, CaseIterable {
    case brass, sandglass, twilight, nocturne, aurora
    /// The palette named `name`; nocturne for an unknown name. Cost: O(1).
    public init(name: String)
}

/// The three checked variety values of a curriculum entry.
public struct TimeglassVariety: Sendable, Equatable {
    /// Present emission factor, 0.8 … 1.2.
    public let ghostGlow: Double
    /// Factor of the fading part of the ghost weight, 0.85 … 1.15.
    public let echoOpacity: Double
    /// Pace of the transition and the beat, 0.9 … 1.1.
    public let swingPace: Double
    /// Checked values. - Throws: `.range(field: "variety.<name>", value:)` for the first value outside its range.
    public init(ghostGlow: Double, echoOpacity: Double, swingPace: Double) throws(TimeglassLookError)
    /// (1, 1, 1): a level outside the curriculum.
    public static let neutral: TimeglassVariety
    /// The entry's values, or `.neutral` when `entry` is nil or a value is missing or refused (never throws).
    public init(entry: TimeglassCurriculumEntry?)
}

/// The look of one quality tier (data-model.md §TimeglassLook).
public struct TimeglassLook: Sendable, Equatable {
    public let tier: Int
    public let light: LitLight
    public let bedAlbedo: Double, brassAlbedo: Double, steelAlbedo: Double
    public let bedCore: Double, brassCore: Double, steelCore: Double
    public let bobTint: Double, sandTint: Double, glassTint: Double, echoShare: Double
    public let ghostLife: Double, ghostCurve: Double, ghostFloor: Double
    public let presentLevel: Double, markLevel: Double, ringLevel: Double
    public let dimLevel: Double, heldCore: Double, slotGain: Double
    public let filmMin: Double, filmMax: Double, filmIndex: Double, filmShare: Double
    public let pulseLength: Double, pulseAmplitude: Double, rhythmAmplitude: Double
    public let beatPeriod: Int, transitionFrames: Int
    /// Five checked palettes of four stops and five backdrops, both in `TimeglassPalette.allCases` order.
    public let palettes: [Palette], backdrops: [RadialGradient]
    /// The tier's glow, nil at tier 3.
    public let glow: GlowSetting?
    /// A checked look; the parameters are the fields above in this order.
    /// - Throws: `TimeglassLookError`, the first failure in research D8's order.
    public init(tier: Int, light: LitLight, /* … every field above, same order … */
                glow: GlowSetting?) throws(TimeglassLookError)
    /// The four linear colours of `palette` (stop k = pendulum k), from `Palette.linearStops`. Cost: O(1).
    public func colours(_ palette: TimeglassPalette) -> [SIMD3<Double>]
    /// The palette's backdrop. Cost: O(1).
    public func backdrop(_ palette: TimeglassPalette) -> RadialGradient
    /// N: 0 when `transitionFrames` is 0, else round(transitionFrames ÷ swingPace), 16 … 20 for the standard table;
    /// never 1 … 15 (a scaled value below 16 is raised to 16). Cost: O(1).
    public func transitionLength(variety: TimeglassVariety) -> Int
    /// round(beatPeriod ÷ swingPace), 218 … 267 for the standard table. Cost: O(1).
    public func beatPeriod(variety: TimeglassVariety) -> Int
    /// The tier's glow graph (nil at tier 3) through `GlowSetting.graph(reduceFlashing:)`. Cost: O(1).
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription?
}

/// The four tiers, their canonical encoding and digest.
public struct TimeglassLookTable: Sendable, Equatable {
    /// Tiers 0 … 3 in order; the count is what `qualityTiers` declares later.
    public let looks: [TimeglassLook]
    /// The standard table (spec §Input schema with the model corrections M1 … M9).
    public static let standard: TimeglassLookTable
    /// The look of `tier`. - Throws: `.tier(tier)` outside 0 … 3.
    public func look(tier: Int) throws(TimeglassLookError) -> TimeglassLook
    /// "pt-look 1", the constants line, one line per tier (spec §Canonical encoding). Cost: O(fields).
    public func lines() -> [String]
    /// The lines concatenated (`lines().joined()`): every `LookEncoding.line` already ends in LF. Cost: O(fields).
    public func encoded() -> String
    /// SHA-256 hex of `encoded()` (`LookEncoding.digest`); the model predicts 79133aac…c756d. Cost: O(fields).
    public var digest: String { get }
    /// The governor of the shared rule. - Throws: the shared `FrameTimeGovernorError`.
    public func governor(level: Int, budget: Double) throws -> FrameTimeGovernor
}

/// The shading class of a fragment: the 15 surface classes of SC-001 and the backdrop.
public enum TimeglassPartClass: Int, Sendable, CaseIterable {
    case bed, shadow, brass, steel, bob, glyph, markLit, rail, sectorHeld, sectorFree,
         echoPast, echoPresent, echoFuture, ringSynced, contact, backdrop
}

/// The GLSL program of a part; the raw value is `PT_PROGRAM`. The backdrop is drawn first.
public enum TimeglassProgram: Int, Sendable, CaseIterable {
    case machinery, marks, dial, echoes, pendulum, cursor, verdict, backdrop
    /// ground, frame and window → machinery; every other kind its own program. Cost: O(1).
    public init(kind: TimeglassPartKind)
}
```

The constants (spec §Input schema, last sentence) are owned by `TimeglassShading`; the look file reads them for its
constants line. The encoding helpers (`LookEncoding`, `LookConstant`, `encodingFields`, `FieldRangeCheck`) are shared.

## `Scene/TimeglassPartCodes.swift` (agent B)

```swift
/// The present the look is drawn at: a compiled tick and the eased share of the step after it.
public struct TimeglassPresent: Sendable, Equatable {
    /// The tick whose snapshot is drawn (the lower tick during a transition).
    public let tick: Int
    /// The share of the step to `tick + 1`, 0 ..< 1; exactly 0 at rest.
    public let share: Double
    /// τ = tick + share. Cost: O(1).
    public var tau: Double { get }
    /// At rest on `tick`. Cost: O(1).
    public init(tick: Int)
    /// The blend's present: at rest on `blend.restingTick` when it has one, else (`blend.lower`, `blend.progress`).
    /// Cost: O(1). Deterministic.
    public init(blend: TickBlend)
}

/// The part codes: `VertexCode` in uv.x at scale 16, and the echo band rule.
public enum TimeglassPartCodes {
    /// The code scale: 16 (codes 0 … 8 used).
    public static let scale: Int
    /// The runs of `part` in vertex order on the snapshot's detail row; nil for ground, frame, window, echoes and
    /// the contact frame. - Throws: `.codes(part:)` when the runs do not add up to the part's vertex count.
    public static func runs(_ part: TimeglassScenePart, snapshot: TimeglassSceneSnapshot,
                            level: PendulumTimeglassLevel) throws(TimeglassLookError) -> [VertexCodeRun]?
    /// The coded copy of `part`; nil where `runs` is nil. - Throws: `.codes(part:)` (a `VertexCodeError` is mapped).
    public static func coded(_ part: TimeglassScenePart, snapshot: TimeglassSceneSnapshot,
                             level: PendulumTimeglassLevel) throws(TimeglassLookError) -> Mesh?
    /// Every part coded where possible; a part that cannot be coded is `VertexCode.uncoded` and named in `reason`.
    /// Never throws. Cost: O(vertices).
    public static func codedParts(_ snapshot: TimeglassSceneSnapshot,
                                  level: PendulumTimeglassLevel) -> (parts: [TimeglassScenePart], reason: String?)
    /// The tick of an echo vertex: floor((0.20 − z) ÷ 0.5 + 0.5). Range: any finite undeformed z. Cost: O(1).
    public static func echoTick(z: Double) -> Int
}

/// Every state the look shows, from the snapshot's records and the present only.
public struct TimeglassStateUniforms: Sendable, Equatable {
    /// 4 pendulums, 8 slots (the rules maxima).
    public static let maxPendulums: Int, maxSlots: Int
    public let present: TimeglassPresent
    public let horizon: Int, loop: Int, pendulumCount: Int
    /// Δ_k = (X(x_k(a + 1)) − X(x_k(a))) · share per pendulum, padded with zeros to 4.
    public let shifts: [Double]
    /// Per pendulum the rod's (pivot x, reach X(x_k(a)) − pivot x, Δ_k, width gain) (A4), padded to 4. With the
    /// unclamped shear weight (1.84 − y) ÷ 1.22 the rod's radius stays 0.03 on every frame.
    public let rods: [SIMD4<Double>]
    /// −0.5 · share: the cursor rail's slide in z.
    public let slide: Double
    /// 2π · share ÷ L: the pointers' turn in radians.
    public let turn: Double
    /// Per pendulum the 8 held flags of its dial record (0 past the loop), padded to 4 × 8.
    public let held: [[Bool]]
    /// The slots in use, a mod L and (a + 1) mod L; their weights are 1 − share and share.
    public let slots: SIMD2<Int>
    /// Per pendulum the on-mark weight: m(a) · (1 − share) + m(a + 1) · share, padded to 4.
    public let onMark: [Double]
    /// 0 none, 1 synced, 2 contact, from the verdict record's prefix only.
    public let verdict: Int
    public let locked: [Bool]
    /// The states of `snapshot` at `present`. A present whose tick is not the snapshot's, or a share at the
    /// horizon, is drawn at rest on the snapshot's tick (share 0). Cost: O(records). Deterministic.
    public init(snapshot: TimeglassSceneSnapshot, level: PendulumTimeglassLevel, present: TimeglassPresent)
    /// max(0, 1 − |t − τ|). Cost: O(1).
    public func presence(tick: Int) -> Double
    /// clamp(τ − t, 0, 1): 1 on the past side, 0 at and after the present, linear in between (A1). Cost: O(1).
    public func sand(tick: Int) -> Double
}
```

Positions come from the echo records (`TimeglassEchoRecord.positions`, PendulumTimeglassScene.swift:65), x from the
public `PendulumTimeglassSceneCompiler.lineX(_:_:)` (:128), held flags from the dial part's records text, marks from
the level. At rest `onMark` equals the pendulum record's `onMark` (tested).

## `Scene/TimeglassShading.swift` (agent B) — the CPU twin

```swift
/// The CPU twin of the Pendulum Timeglass GLSL (research D3, D4), term by term, in Double.
public enum TimeglassShading {
    public static let brass, steel, frosted, sand, slate, red: SIMD3<Double>
    public static let lampAlbedo, cap, bedCap, shadowCap, rimPower, rimIntensity, glowThreshold, filmEdgePower,
                      pivotHeight, rodSpan, tickPitch, bandOrigin: Double
    /// The constants in encoding order, for `LookEncoding.constantsLine`.
    public static let constants: [LookConstant]
    /// min(1, ghostFloor + (1 − ghostFloor) · ghostFade(|t − τ|) · echoOpacity) (M3). Cost: O(1).
    public static func ghostWeight(age: Double, look: TimeglassLook, variety: TimeglassVariety) -> Double
    /// The sand pulse's gain: `TravellingWave.gain(core: 1, wave: pulseAmplitude · sand, length: pulseLength,
    /// rhythm: 0, position: t ÷ H, beat:, period:)` (A2). Cost: O(1).
    public static func pulse(tick: Int, horizon: Int, sand: Double, look: TimeglassLook, beat: Int,
                             period: Int) -> Double
    /// The breath of a present echo: the same gain with wave 0 and rhythm `rhythmAmplitude`. Cost: O(1).
    public static func breath(look: TimeglassLook, beat: Int, period: Int) -> Double
    /// c ÷ Y(c) · level (`LitShading.levelled` once R03-G17-05 has landed; research D5). Cost: O(1).
    public static func emission(_ colour: SIMD3<Double>, level: Double) -> SIMD3<Double>
    /// The film thickness at bob height y: filmMin + (filmMax − filmMin) · clamp((y − 0.40) ÷ 0.44, 0, 1) (A5), the
    /// range from `PendulumTimeglassSceneCompiler.bobY` ∓ `bobRadius`. Cost: O(1).
    public static func filmThickness(y: Double, look: TimeglassLook) -> Double
    /// The linear colour of a class before the fit. Inputs a class does not use are ignored.
    public static func linear(class partClass: TimeglassPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: TimeglassLook, inputs: TimeglassShadeInputs) -> SIMD3<Double>
    /// `LitShading.encode(LitShading.fitted(linear(...)))`, sRGB 0 … 1.
    public static func color(class partClass: TimeglassPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: TimeglassLook, inputs: TimeglassShadeInputs) -> SIMD3<Double>
    /// The palette's backdrop at q, linear and encoded.
    public static func backdropLinear(q: Double, look: TimeglassLook, palette: TimeglassPalette) -> SIMD3<Double>
    public static func backdrop(q: Double, look: TimeglassLook, palette: TimeglassPalette) -> SIMD3<Double>
    /// The class of a vertex of `kind` with `code` (echoes: at undeformed height z) under `states`.
    public static func partClass(kind: TimeglassPartKind, index: Int, code: Int, z: Double,
                                 states: TimeglassStateUniforms) -> TimeglassPartClass
    /// The deformed position and (unnormalised) normal of a pendulum or cursor vertex; every other kind unchanged.
    public static func deformed(kind: TimeglassPartKind, index: Int, code: Int, position: SIMD3<Double>,
                                normal: SIMD3<Double>,
                                states: TimeglassStateUniforms) -> (position: SIMD3<Double>, normal: SIMD3<Double>)
}

/// The scalar inputs of one shaded point; defaults give a resting, neutral point.
public struct TimeglassShadeInputs: Sendable, Equatable {
    public var colour: SIMD3<Double>, night: SIMD3<Double>
    public var weight: Double, sand: Double, presence: Double, onMark: Double
    /// 0 … 1: the slot-in-use weight; the drawn gain is 1 + (slotGain − 1) · slotUse.
    public var slotUse: Double
    public var pulse: Double, breath: Double, ghostGlow: Double, filmThickness: Double
    public init(colour: SIMD3<Double>, night: SIMD3<Double>, weight: Double, sand: Double, presence: Double,
                onMark: Double, slotUse: Double, pulse: Double, breath: Double, ghostGlow: Double,
                filmThickness: Double)
}
```

Class formulas are spec §Classes; the deformation is research D4. `echoPast`, `echoPresent` and `echoFuture` share one
formula and differ by `sand` and `presence` only. Every albedo · base + core sum goes through `LitShading.lamp`, the
brass too (`specular: .zero`, then + brass · spec), so row `pt-no-lamp-copy` can pass.

## `Experience/PendulumTimeglassLitDrawing.swift` (agent D, iOS)

```swift
/// Draws a Pendulum Timeglass snapshot lit (backdrop, seven part programs, the shared glow), on the main actor.
@MainActor
public final class PendulumTimeglassLitDrawing: LitPartRenderScene {
    /// - Throws: the cache's `PendulumTimeglassSceneError` for a refused first snapshot.
    public init(level: PendulumTimeglassLevel, schedule: TimeglassSchedule, tick: Int, look: TimeglassLook,
                palette: TimeglassPalette, variety: TimeglassVariety,
                reduceFlashing: Bool = false) throws(PendulumTimeglassSceneError)
    /// The parts drawn uncoded and why; nil when every part is coded.
    public private(set) var codeReason: String?
    /// Why the last update kept the previous picture; nil otherwise.
    public private(set) var sceneReason: String?
    /// Another schedule or tick, at rest (a cut).
    public func update(schedule: TimeglassSchedule, tick: Int)
    /// Frame `frame` of `length` of the step between adjacent ticks; `length` nil takes the look's length for the
    /// variety. Non-adjacent ticks, a bad frame, length 0 or Reduce Motion cut to `end`.
    public func setTransition(from start: Int, to end: Int, frame: Int, length: Int? = nil)
    public func setLook(_ look: TimeglassLook)
    /// The frame index; reduced modulo the variety's beat period when drawn.
    public func setBeat(_ frameIndex: Int)
    public func setReduceMotion(_ on: Bool)
    public func setReduceFlashing(_ on: Bool)
    public func releaseGPU()
    // The witnesses of `LitPartRenderScene` (LitPartRenderScene.swift:81), each with `///`.
    public var litLifecycle: any LitLifecycleControl<PendulumTimeglassGeometryDrawing> { get }
    public var litContent: TimeglassSceneSnapshot? { get }
    public func unlitDrawing() -> PendulumTimeglassGeometryDrawing?
    public func drawLit(_ context: RenderContext, content snapshot: TimeglassSceneSnapshot) throws
    /// The drawing inside a glow-wrapping effect scene (`EffectScene.glowWrapped`).
    public static func effectScene(level: PendulumTimeglassLevel, schedule: TimeglassSchedule, tick: Int,
                                   look: TimeglassLook, palette: TimeglassPalette, variety: TimeglassVariety,
                                   reduceFlashing: Bool) throws(PendulumTimeglassSceneError) -> EffectScene
}
extension PendulumTimeglassLitDrawing: GlowLitScene {
    /// The tier's glow (nil at tier 3), never scaled by a variety (static, GlowLitScene.swift:25).
    public static func glow(of look: TimeglassLook) -> GlowSetting?
}
```

`update` while Reduce Motion is on, and `setReduceMotion(true)` during a transition, cut to the requested end tick.
Internal: `TimeglassLitKey` (kind, nil for the backdrop, and index), `nonisolated static func code(_:snapshot:level:)`
(plain `catch`, never `catch let e as T`), `drawnBeat()`, the seam `useSnapshotForTesting(_:)` inside
`#if DEBUG || VISUALCORE_AUTOMATION`. `failSetupForTesting` and `failAfterBuildsForTesting` come from the shared
extension (LitPartRenderScene.swift:129, :137). The fallback draws the snapshot of the lower tick undeformed.

## Guarantees

- Deterministic: τ, the beat and the records are the only inputs; Reduce Motion holds beat 0 and cuts.
- Forward frame i and backward frame N − i hand equal `TimeglassPresent` values to the same code path: byte-equal
  frames on one runtime.
- Drawing never changes `PendulumTimeglassPlay.fingerprint` (PendulumTimeglassPlay.swift:188).
- No GPU object survives `releaseGPU()`; a context loss rebuilds everything from CPU state.
- `TimeglassLookTable.standard.looks.count == TimeglassSceneDetail.table.count` (4) is a host test now; the experience
  core that a later gate adds declares the same number as `qualityTiers`, with its own test.
