# Contract: R03-G18-05 — Wavefront Weaver look (proposed public declarations)

Every declaration below is a proposal: no `Weave…Look`, `WeaveShading`, `WeavePartCodes` or `WavefrontWeaverLitDrawing`
exists at `1769e6c06`. Each carries `///` docs with range, cost and determinism
(`check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver`, 0 undocumented). Reason code of every
refusal: `r3-g18.look`. The shape follows Color Vaults' installed look and Photon Orchard's contract; neither game is
imported. A public name that changes at implement is recorded in tasks.md and reconciled here.

## Shared VisualCore API

**No new declaration.** `LitPartDrawing.translucentClasses` and `SphereFraming.farToNear(_:eye:)` are used as
R03-G17-05's `contracts/translucent.md` states them (branch B, amendment A7, [shaders.md](shaders.md) §Adoption).
`LitShading.levelled` is not used (spec clarify Q5).

## WavefrontWeaverScene — `Scene/WavefrontWeaverLook.swift` (agent A)

```swift
/// Why a Wavefront Weaver look, variety or part coding was refused (reason code "r3-g18.look").
public enum WeaveLookError: Error, Sendable, Equatable {
    /// A tier outside 0 … 3; the value given.
    case tier(Int)
    /// The first refused field ("shellAlpha", "backdrops", "glow.softStart", "variety.nodeGlow", …) and its value.
    case range(field: String, value: Double)
    /// A part whose codes cannot be built ("source 1", "shells 0").
    case codes(part: String)
    /// "r3-g18.look" for every case.
    public var reasonCode: String { get }
}

/// The five backdrop palettes of the curriculum, in encoding order (`WavefrontWeaverCompiler.varietySpec` order).
public enum WeavePalette: String, Sendable, CaseIterable {
    case shallows, lagoon, twilight, abyss, aurora
    /// The position in `allCases`, 0 … 4: the order of `WeaveLook.backdrops` and of the encoding. Cost: O(1).
    public var index: Int { get }
    /// The palette named `name`; shallows for an unknown name. Cost: O(1).
    public init(name: String)
}

/// The three checked variety values of a curriculum entry.
public struct WeaveVariety: Sendable, Equatable {
    /// Bead core factor, 0.8 … 1.2 ("nodeGlow").
    public let nodeGlow: Double
    /// Shell opacity factor, 0.85 … 1.15 ("shellOpacity").
    public let shellOpacity: Double
    /// Pulse length factor, 0.9 … 1.1 ("wavePace").
    public let wavePace: Double
    /// Checked values. - Throws: `.range(field: "variety.<name>", value:)` for the first value outside its range.
    public init(nodeGlow: Double, shellOpacity: Double, wavePace: Double) throws(WeaveLookError)
    /// (1, 1, 1): a level outside the curriculum.
    public static let neutral: WeaveVariety
    /// The entry's values, or `.neutral` when `entry` is nil or any value is missing or refused (never throws).
    public init(entry: WeaveCurriculumEntry?)
}

/// The look of one quality tier.
public struct WeaveLook: Sendable, Equatable {
    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular terms.
    public let light: LitLight
    /// The shells' opacity at a crest before shellOpacity, 0 … 0.6.
    public let shellAlpha: Double
    /// The share of the crest opacity left at a trough, 0 … 1.
    public let alphaFloor: Double
    /// The shells' share towards their source's hue, 0 … 1.
    public let shellHueShare: Double
    /// The shells' emission before the cap, 0 … 1.
    public let shellGlow: Double
    /// The intensity of the glass rim of shells and ball bodies, 0 … 2.
    public let shellRim: Double
    /// The beads' lamp core before nodeGlow, 0 … 2.
    public let nodeCore: Double
    /// The woven rings' lamp core, 0 … 2.
    public let ringCore: Double
    /// The lamp core of every ring that is not woven and of the warn classes, 0 … 1.
    public let ringDim: Double
    /// The oscillators' lamp core before the chase, 0 … 1.
    public let oscCore: Double
    /// The turnable hands' lamp core, 0 … 1.
    public let handCore: Double
    /// The ball bodies' share from frosted towards the hue, 0 … 1.
    public let bodyTint: Double
    /// The warn colour's share from steel towards red, 0 … 1.
    public let warnTint: Double
    /// The pulse length before wavePace, 0.05 … 1, in units of six shells (research D9).
    public let pulseLength: Double
    /// The outward pulse's amplitude, 0 … 0.5.
    public let pulseAmplitude: Double
    /// The oscillator chase's amplitude, 0 … 0.5.
    public let chaseAmplitude: Double
    /// The beads' breathing amplitude, 0 … 0.3.
    public let rhythmAmplitude: Double
    /// The beat period, 60 … 720 frames.
    public let beatPeriod: Int
    /// Five backdrops in `WeavePalette.allCases` order: every channel ≤ 0.05. One outer colour, radius and falloff is
    /// a property of the standard table, not checked by `init`.
    public let backdrops: [RadialGradient]
    /// The shared glow setting; nil at tier 3.
    public let glow: GlowSetting?
    /// A checked look; a number of backdrops other than five is refused as "backdrops".
    /// - Throws: the first refusal in the order of research D14. Cost: O(1). Deterministic.
    public init(tier: Int, light: LitLight, shellAlpha: Double, alphaFloor: Double, shellHueShare: Double,
                shellGlow: Double, shellRim: Double, nodeCore: Double, ringCore: Double, ringDim: Double,
                oscCore: Double, handCore: Double, bodyTint: Double, warnTint: Double, pulseLength: Double,
                pulseAmplitude: Double, chaseAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int,
                backdrops: [RadialGradient], glow: GlowSetting?) throws(WeaveLookError)
    /// The palette's backdrop, `backdrops[palette.index]`. Cost: O(1).
    public func backdrop(_ palette: WeavePalette) -> RadialGradient
    /// nodeCore · variety.nodeGlow. Cost: O(1).
    public func nodeLevel(variety: WeaveVariety) -> Double
    /// shellAlpha · variety.shellOpacity, the opacity at a crest. Cost: O(1).
    public func crestOpacity(variety: WeaveVariety) -> Double
    /// pulseLength · variety.wavePace. Cost: O(1).
    public func pulseLength(variety: WeaveVariety) -> Double
    /// The glow graph (nil at tier 3); Reduce Flashing halves the intensity and adds the shared flash limit.
    /// Cost: O(1).
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription?
    /// The canonical encoding line of this tier (research D7). Cost: O(fields).
    public var encodingLine: String { get }
}

/// The four tiers, their digest and the frame-time governor.
public struct WeaveLookTable: Sendable, Equatable {
    /// Tiers 0 … 3 in order.
    public let looks: [WeaveLook]
    /// The proposed values (spec §Input schema); the pinned digest is fixed by the RECORD rule.
    public static let standard: WeaveLookTable
    /// The look of `tier`. - Throws: `.tier(tier)` outside 0 … 3.
    public func look(tier: Int) throws(WeaveLookError) -> WeaveLook
    /// Lines "ww-look 1", the constants line and one line per tier, each ended by "\n".
    public var encoding: String { get }
    /// SHA-256 hex of `encoding` (model: `c5a4dbef…74c4`). Cost: O(encoding). Deterministic.
    public var digest: String { get }
    /// The shared `FrameTimeGovernor` over tiers 0 … 3 starting at `level`; `budget` is in seconds, finite and > 0
    /// (default 1/60). - Throws: the shared `FrameTimeGovernorError`. Cost: O(1).
    public func governor(level: Int, budget: Double = 1.0 / 60.0) throws -> FrameTimeGovernor
}

/// The fifteen surface classes of the spec and the backdrop.
public enum WeavePartClass: Int, Sendable, CaseIterable {
    case bed, rock, ringLit, ringBlaze, ringDark, frameQuiet, frameBurning, bodyBall, bodyBlock, oscillator, handTurn,
         handLocked, shell, nodeBead, nodeFault, backdrop
}

/// One program per part kind group and one for the backdrop (research D6).
public enum WeaveProgram: Int, Sendable, CaseIterable {
    case ground = 0, marks, source, shells, nodes, backdrop
    /// The classes given to `LitPartDrawing.translucentClasses`: [shells].
    public static let translucent: Set<Int>
    /// The class order of a frame: backdrop, ground, source, shells, marks, nodes (research D5).
    public static let drawOrder: [Int]
    /// The program of a snapshot part kind (ground and rocks share `ground`). Cost: O(1).
    public init(kind: WavefrontPartKind)
}
```

## WavefrontWeaverScene — `Scene/WeavePartCodes.swift` (agent A)

```swift
/// The part coding rules: runs by R03-G18-04's merge order and the shared builders' vertex counts (research D1).
public enum WeavePartCodes {
    /// The number of codes of the shared `VertexCode`: 16 (codes 0 … 5 are used).
    public static let scale: Int
    /// The most drawn radii of one source: 6, also the unit of the pulse position (research D9).
    public static let maxRadii: Int
    /// The code runs of `part`: source body 0, oscillator 1, hand 2; shells radius i; nil for the other kinds.
    /// `level` (the snapshot's fingerprint) gives the lattice size and wave number that `crestShell` needs.
    /// - Throws: `.codes(part:)` when the runs' total differs from the part's vertex count. Cost: O(facets).
    public static func runs(_ part: WavefrontScenePart, snapshot: WavefrontSceneSnapshot,
                            level: WavefrontWeaverLevel) throws(WeaveLookError) -> [VertexCodeRun]?
    /// The drawn copy: coded parts through `VertexCode.coded`, the other kinds as compiled; a refused part is
    /// `VertexCode.uncoded` with its reason. Cost: O(vertices). Deterministic.
    public static func coded(_ part: WavefrontScenePart, snapshot: WavefrontSceneSnapshot,
                             level: WavefrontWeaverLevel) -> (mesh: Mesh, reason: WeaveLookError?)
}

/// The state uniforms of one snapshot (research D2).
public struct WeaveStateUniforms: Sendable, Equatable {
    /// (sizeX, sizeY, sizeZ, source count).
    public let lattice: SIMD4<Double>
    /// Every cell's interference value v = I ÷ 8n in cells order, x fastest (2 … 64 values).
    public let field: [Double]
    /// Every cell's mark code: 0 none, 1 lit target, 2 dark target, 3 quiet forbidden, 4 burning forbidden.
    public let marks: [Int]
    /// Per source (hue step, phase, 1 when anchored, 1 when locked).
    public let sources: [SIMD4<Double>]
    /// Per source its cell's world centre.
    public let centres: [SIMD3<Double>]
    /// Per source its drawn radius count, 0 … 6.
    public let radii: [Int]
    /// True exactly when the judgement text is "woven".
    public let woven: Bool
    /// The palette of the backdrop.
    public let palette: WeavePalette
    /// The checked variety values.
    public let variety: WeaveVariety
    /// The uniforms of `snapshot`; `level` (the same fingerprint) gives the target and forbidden cells, whose states
    /// the snapshot records hold in the same order. The drawing refuses another fingerprint before it calls this.
    /// Cost: O(cells + records). Deterministic.
    public init(snapshot: WavefrontSceneSnapshot, level: WavefrontWeaverLevel, palette: WeavePalette,
                variety: WeaveVariety)
    /// The flat float arrays `u_field` and `u_marks`, 64 values each through `UniformArrayPadding.padded(_:count:)`.
    public var uploads: [String: [Float]] { get }
    /// The source indices of the shells parts far to near: `SphereFraming.farToNear` of `centres`, without the sources
    /// whose `radii` entry is 0 (they have no shells part). Cost: O(n log n).
    public func shellOrder(eye: Vec3) -> [Int]
}
```

## WavefrontWeaverScene — `Scene/WeaveShading.swift` (CPU twin; agent A)

```swift
/// The CPU twin of every class and the backdrop: linear RGB before `LitShading.fitted` (research D4).
public enum WeaveShading {
    /// Locked hands, quiet frames, block bodies and the warn tint: (0.78, 0.80, 0.85).
    public static let steel: SIMD3<Double>
    /// The glass white: (0.90, 0.92, 0.95).
    public static let frosted: SIMD3<Double>
    /// The warning red: (1.0, 0.20, 0.15).
    public static let red: SIMD3<Double>
    /// Beads and rings: (0.98, 0.94, 0.82).
    public static let pearl: SIMD3<Double>
    /// The bed: (0.06, 0.08, 0.10).
    public static let seabed: SIMD3<Double>
    /// The rocks: (0.30, 0.29, 0.28).
    public static let stone: SIMD3<Double>
    /// The ramp at v = −1: (0.10, 0.12, 0.35).
    public static let trough: SIMD3<Double>
    /// The ramp at v = 0: (0.30, 0.62, 0.72).
    public static let still: SIMD3<Double>
    /// The ramp at v = 1: (0.70, 0.92, 0.98).
    public static let crest: SIMD3<Double>
    /// The hue steps of sources 0 … 3: 6, 9, 3, 1.
    public static let hueSteps: [Int]
    /// The albedo of glass, steel, rings and warn classes: 0.30.
    public static let albedo: Double
    /// The albedo of beads and oscillators: 0.15.
    public static let lampAlbedo: Double
    /// The lamp and shell cap: 0.25 (never tuned).
    public static let cap: Double
    /// The dark class cap: 0.07 (never tuned).
    public static let metalCap: Double
    /// The ball bodies' cap: 0.20 (never tuned).
    public static let glassCap: Double
    /// The block bodies' share towards their hue: 0.2.
    public static let blockTint: Double
    /// The glass rim's power: 2.5.
    public static let rimPower: Double
    /// The glow threshold every glowing class reaches: 0.55 (never tuned).
    public static let glowThreshold: Double
    /// The constants above in this order (the hue steps as four numbers): the constants line of the encoding.
    public static let constants: [LookConstant]
    /// The 3-stop ramp at v, clamped to −1 … 1. Cost: O(1).
    public static func ramp(_ v: Double) -> SIMD3<Double>
    /// The hue of source `index` 0 … 3 (`HueWheel.z12.linear(wrapping:)`). Cost: O(1).
    public static func hue(source index: Int) -> SIMD3<Double>
    /// The warn colour: `GlassShading.tint(white: steel, colour: red, share: look.warnTint)`. Cost: O(1).
    public static func warnColour(look: WeaveLook) -> SIMD3<Double>
    /// The cell of a world point: the inverse of `LatticeLayout.cellCentre`, half up, clamped. Cost: O(1).
    public static func cell(at point: Vec3, size: GridPoint) -> GridPoint
    /// The class of a fragment of part (`kind`, `index`) with `code` in cell `cell`. `coded` false is the body for a
    /// source. Cost: O(1). Deterministic.
    public static func partClass(kind: WavefrontPartKind, index: Int, code: Int, cell: GridPoint,
                                 states: WeaveStateUniforms, coded: Bool = true) -> WeavePartClass
    /// The class colour at a normal, toward the viewer. `source` is read by bodies, oscillators and shells; `v` by
    /// shells; `gain` by oscillators, shells and beads. `.backdrop` is no surface and gives
    /// black (0, 0, 0): callers use `backdrop(q:palette:look:)`. Cost: O(1). Deterministic.
    public static func colour(_ part: WeavePartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: WeaveLook, variety: WeaveVariety, source: Int, v: Double,
                              gain: Double) -> SIMD3<Double>
    /// The outward pulse's gain on radius code `code`: position (code + 0.5) ÷ 6; 1 when `count` is 0. Cost: O(1).
    public static func pulseGain(code: Int, count: Int, look: WeaveLook, variety: WeaveVariety, beat: Int) -> Double
    /// The chase's gain at angle θ on a ring of phase `phase`: position θ ÷ 2π − phase ÷ 12 + 1/4. Cost: O(1).
    public static func chaseGain(theta: Double, phase: Int, look: WeaveLook, beat: Int) -> Double
    /// The beads' breathing gain. Cost: O(1).
    public static func beadGain(look: WeaveLook, beat: Int) -> Double
    /// The opacity: min(1, crestOpacity · (alphaFloor + (1 − alphaFloor)(v + 1) ÷ 2)) for a shell, else 1. Cost: O(1).
    public static func opacity(_ part: WeavePartClass, v: Double, look: WeaveLook, variety: WeaveVariety) -> Double
    /// The palette's backdrop at radius q (`RadialGradient.color(at:)`). Cost: O(1).
    public static func backdrop(q: Double, palette: WeavePalette, look: WeaveLook) -> SIMD3<Double>
}
```

The twin has a public `cell(at:size:)` because its GLSL copy is in another module's program and the parity test
compares both. It is one consumer; a second game that inverts the layout lifts it beside `LatticeLayout.cellCentre`.

## WavefrontWeaverExperience (iOS) — `Experience/WavefrontWeaverLitDrawing.swift` (agent C)

```swift
/// Draws a level at a state lit, with codes, states, beat and backdrop, through the shared glow; falls back to
/// `WavefrontWeaverGeometryDrawing` and records why.
@MainActor public final class WavefrontWeaverLitDrawing: LitPartRenderScene {
    /// The shared cache's reason over every part whose codes could not be built (drawn uncoded), in part order:
    /// "codes: <part>: <failure>; …"; nil while every part is coded.
    public private(set) var codeReason: String?
    /// The reason the last update was refused (a scene error, or a snapshot of another level's fingerprint); the
    /// previous picture stays.
    public private(set) var sceneReason: String?
    /// The camera to draw with; nil is `WavefrontWeaverSceneCompiler.camera` of the drawn snapshot.
    public var camera: OrbitCamera?
    /// A drawing of `level` at `state`; no GPU work before the host's `setup`. Cost: one compile plus O(vertices).
    /// - Throws: the cache's `WavefrontWeaverSceneError` for a refused first snapshot.
    public init(level: WavefrontWeaverLevel, state: WeaveState, look: WeaveLook, palette: WeavePalette,
                variety: WeaveVariety, reduceFlashing: Bool = false) throws(WavefrontWeaverSceneError)
    /// Replaces the drawn state; only parts whose mesh changed are copied again. A refusal sets `sceneReason`. No GL.
    public func update(state: WeaveState)
    /// A new look; recompiles no program, takes the snapshot of the new detail row when the tier differs.
    public func setLook(_ look: WeaveLook)
    /// The beat frame index (reduced modulo the look's beat period on the CPU). Cost: O(1).
    public func setBeat(_ frameIndex: Int)
    /// Reduce Motion: the beat is written as 0. Cost: O(1).
    public func setReduceMotion(_ on: Bool)
    /// Reduce Flashing: recorded for the presentation (the wrapper rebuilds the glow graph). Cost: O(1).
    public func setReduceFlashing(_ on: Bool)
    /// Releases every GPU object; rebuilt on the next frame. Idempotent.
    public func releaseGPU()
    /// The shared lit lifecycle (`LitPartRenderScene`, LitPartRenderScene.swift:81). Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<WavefrontWeaverGeometryDrawing> { get }
    /// What a lit frame draws: the handed snapshot. Cost: O(1).
    public var litContent: WavefrontSceneSnapshot? { get }
    /// The flat drawing of the handed snapshot, set up when the lit path fails. Cost: O(parts).
    public func unlitDrawing() -> WavefrontWeaverGeometryDrawing?
    /// Draws one frame; called by the lifecycle after its sync. - Throws: what the shared drawing throws.
    public func drawLit(_ context: RenderContext, content snapshot: WavefrontSceneSnapshot) throws
    /// The drawing wrapped in the shared `EffectScene` with the tier's glow; bypassed at tier 3.
    /// - Throws: what `init` throws.
    public static func effectScene(level: WavefrontWeaverLevel, state: WeaveState, look: WeaveLook,
                                   palette: WeavePalette, variety: WeaveVariety,
                                   reduceFlashing: Bool) throws(WavefrontWeaverSceneError) -> EffectScene
}

extension WavefrontWeaverLitDrawing: GlowLitScene {
    /// The look's glow (`GlowLitScene`, GlowLitScene.swift:16). Cost: O(1).
    public static func glow(of look: WeaveLook) -> GlowSetting?
}
```

Internal seams, inside `#if DEBUG || VISUALCORE_AUTOMATION`: `useSnapshotForTesting(_:)` (a forced code failure, and a
foreign snapshot: it runs the same fingerprint check as every hand-over, because the public API cannot reach it),
`drawOrderForTesting: [Int]?` (the frame without shells of SC-002 and US1 AC3) and `renderer(_:_:)` (buffer identity).
The frame before the glow needs no seam: it is this drawing without its effect scene.

## Declaration count

292 public declarations today (measured on `1769e6c06` with `check_public_api.py --packages`); 406 with this contract
(the same scan over the game's sources plus the Swift blocks above; equal lines of one module count once), 0
undocumented. The Swift above was scanned, not compiled. The analyze step of 2026-12-26 added a `level` parameter to
`runs` and `coded` (analyze A23); no declaration was added or removed, so 406 stands.
