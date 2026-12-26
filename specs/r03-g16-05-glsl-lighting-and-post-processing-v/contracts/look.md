# Contract: R03-G16-05 — Color Vaults look (public declarations as installed)

Every declaration below carries `///` docs stating range, cost and determinism (checked by `check_public_api.py
--packages Packages/ExperiencesRound03/ColorVaults` with 0 undocumented). Reason code of every refusal:
`r3-g16.look`. Reconciled with the installed code at T-R03G1605-046 (2026-12-26): every name and signature below was
compared with the source at `HEAD` and is cited by file and line; no planned public name or signature changed at
implement (internal helpers added: `ColorVaultsShaders.setCounts`, `setBackdrop`, the `Uniform` names). The `///`
text is abridged here; the source carries the full range, cost and determinism lines.

## Shared VisualCore API

Three new public declarations ([lamp.md](lamp.md)): `LitShading.lamp(colour:albedo:base:specular:core:)`
(`LitShading+Lamp.swift:24`) with its GLSL twin `vc_litLamp` (`vc/lamp.glsl:7`), and the shared vector array setters
`ShaderProgram.setIfPresent(_:vec2Floats:)` and `setIfPresent(_:vec4Floats:)` (`ShaderProgram.swift:179`, `:189`;
implement amendment I1). Everything else is used unchanged (research §0).

## ColorVaultsScene — `Scene/ColorVaultsLook.swift`

Installed at `VaultLookError` :38, `VaultPalette` :55, `VaultVariety` :97, `VaultLook` :157 (`init` :200,
`glowGraph(reduceFlashing:)` :299), `VaultLookTable` :383 (`standard` :403, `look(tier:)` :411, `digest` :441,
`governor(level:budget:)` :453), `VaultPartClass` :527, `VaultProgram` :538. The ranges, caps and the encoding
header are internal statics (`VaultVariety`'s three ranges :99 … :103, `VaultLook.softStartAbove` and the other
caps :160 … :169, `VaultLookTable.encodingHeader` :385).

```swift
/// Why a Color Vaults look, variety or part coding was refused (reason code "r3-g16.look").
public enum VaultLookError: Error, Sendable, Equatable {
    /// A tier outside 0 … 3; the value given.
    case tier(Int)
    /// The first refused field ("floorTint", "light.keyIntensity", "backdrop.prism.inner.r", "glow.softStart",
    /// "filmOrder", "amplitudeSum", "variety.poolGlow", …) and the value found (NaN stays NaN).
    case range(field: String, value: Double)
    /// A part whose codes cannot be built ("vault", "gate 3", "lights", "targets").
    case codes(part: String)
    /// "r3-g16.look" for every case.
    public var reasonCode: String { get }
}

/// The five backdrop palettes of the curriculum, in encoding order.
public enum VaultPalette: String, Sendable, CaseIterable {
    case prism, amber, glacier, orchid, ember
    /// The palette named `name`; prism for an unknown name. Cost: O(1).
    public init(name: String)
}

/// The three checked variety values of a curriculum entry (ColorVaultsCompiler.swift:1083–1091 ranges).
public struct VaultVariety: Sendable, Equatable {
    /// Film share factor, 0.85 … 1.15 ("faceted glass highlight").
    public let glassSheen: Double
    /// Pool emission factor, 0.8 … 1.2 ("refracted pool emission").
    public let poolGlow: Double
    /// Pulse length factor, 0.9 … 1.1 ("light-tube animation pace").
    public let tubePulse: Double
    /// Checked values. - Throws: `.range(field: "variety.<name>", value:)` for the first value outside its range.
    public init(glassSheen: Double, poolGlow: Double, tubePulse: Double) throws(VaultLookError)
    /// (1, 1, 1): a level outside the curriculum.
    public static let neutral: VaultVariety
    /// The entry's values, or `.neutral` when `entry` is nil or any value is missing or refused (never throws).
    public init(entry: VaultCurriculumEntry?)
}

/// The look of one quality tier (data-model.md §VaultLook; ranges research D9).
public struct VaultLook: Sendable, Equatable {
    public let tier: Int
    public let light: LitLight
    public let floorTint: Double, tileTint: Double, filterAlbedo: Double, warnTint: Double
    public let poolLevel: Double, poolRadius: Double, poolFalloff: Double, solvedGain: Double
    public let tubeCore: Double, beaconCore: Double, starCore: Double, pointerCore: Double, dimLevel: Double
    public let filmMin: Double, filmMax: Double, filmIndex: Double, filmShare: Double
    public let pulseLength: Double, pulseAmplitude: Double, rhythmAmplitude: Double
    public let beatPeriod: Int
    /// Five checked backdrops in `VaultPalette.allCases` order.
    public let backdrops: [RadialGradient]
    /// The tier's glow, nil at tier 3.
    public let glow: GlowSetting?
    /// A checked look. - Throws: `VaultLookError`, the first failure in research D9's order.
    public init(tier: Int, light: LitLight, floorTint: Double, tileTint: Double, filterAlbedo: Double,
                warnTint: Double, poolLevel: Double, poolRadius: Double, poolFalloff: Double, solvedGain: Double,
                tubeCore: Double, beaconCore: Double, starCore: Double, pointerCore: Double, dimLevel: Double,
                filmMin: Double, filmMax: Double, filmIndex: Double, filmShare: Double, pulseLength: Double,
                pulseAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int, backdrops: [RadialGradient],
                glow: GlowSetting?) throws(VaultLookError)
    /// The palette's backdrop. Cost: O(1).
    public func backdrop(_ palette: VaultPalette) -> RadialGradient
    /// filmShare · glassSheen, capped at 1. Cost: O(1).
    public func filmShare(variety: VaultVariety) -> Double
    /// poolLevel · poolGlow. Cost: O(1).
    public func poolLevel(variety: VaultVariety) -> Double
    /// pulseLength · tubePulse. Cost: O(1).
    public func pulseLength(variety: VaultVariety) -> Double
    /// The tier's glow graph (nil at tier 3); Reduce Flashing halves the intensity and appends the shared flash
    /// limit. Cost: O(1).
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription?
}

/// The four tiers, their canonical encoding and digest (research D9).
public struct VaultLookTable: Sendable, Equatable {
    /// Tiers 0 … 3 in order.
    public let looks: [VaultLook]
    /// The standard table (spec §Input schema, tuned by the probe).
    public static let standard: VaultLookTable
    /// The look of `tier`. - Throws: `.tier(tier)` outside 0 … 3.
    public func look(tier: Int) throws(VaultLookError) -> VaultLook
    /// The canonical lines ("cv-look 1", the constants line, one line per tier). Cost: O(fields).
    public func lines() -> [String]
    /// The lines joined by "\n". Cost: O(fields).
    public func encoded() -> String
    /// SHA-256 hex of `encoded()`; pinned 5c9ae0cc9571f070fdfa753cf85f9e42a574f9b7dbb1b718246a6af0bd3d0b30
    /// (`ColorVaultsLookTests.swift:82`, checked by `ColorVaultsLookPinTests.lookDigestIsPinned` :2121).
    /// Cost: O(fields).
    public var digest: String { get }
    /// The governor of the shared rule (level 0 … 3, frame budget in seconds).
    /// - Throws: the shared `FrameTimeGovernorError`.
    public func governor(level: Int, budget: Double) throws -> FrameTimeGovernor
}

/// The shading class of a fragment (data-model.md §VaultPartClass).
public enum VaultPartClass: Int, Sendable, CaseIterable {
    case floorLit, floorDark, tileOpen, tileFilter, pointerPass, pointerClosed, tube, beaconHeld, beaconDim,
         starHeld, warn, backdrop
}

/// The GLSL program of a part kind; the backdrop is drawn first.
public enum VaultProgram: Int, Sendable, CaseIterable {
    case vault, gate, lights, targets, clashes, backdrop
    /// The program of a part kind. Cost: O(1).
    public init(kind: VaultPartKind)
}
```

## ColorVaultsScene — `Scene/VaultPartCodes.swift`

Installed at `VaultPartCodes` :37 (`scale` :39, `pointerCode` :41, `runs` :52, `coded` :80, `codedParts` :107; the
run builders `vaultRuns` :146, `gateRuns` :164, `lightsRuns` :199, `targetsRuns` :225 are internal) and
`VaultStateUniforms` :280 (maxima :282, `init` :311).

```swift
/// The per-vertex part codes of the Color Vaults parts (research D1): `VertexCode` in uv.x at scale 16.
public enum VaultPartCodes {
    /// The code scale: 16 (codes 0 … 12 used).
    public static let scale: Int
    /// The pointer's code in a gate part: 12.
    public static let pointerCode: Int
    /// The runs of `part` at the snapshot's detail row, in vertex order; nil for the clashes part.
    /// - Throws: `.codes(part:)` when the runs do not add up to the part's vertex count.
    public static func runs(_ part: VaultScenePart, snapshot: VaultSceneSnapshot,
                            level: ColorVaultsLevel) throws(VaultLookError) -> [VertexCodeRun]?
    /// The coded copy of `part` (tubes re-marked by `VertexCode.cappedTube`); nil for the clashes part.
    /// - Throws: `.codes(part:)` for a run mismatch or a `VertexCodeError` (mapped, never rethrown).
    public static func coded(_ part: VaultScenePart, snapshot: VaultSceneSnapshot,
                             level: ColorVaultsLevel) throws(VaultLookError) -> Mesh?
    /// Every part coded where possible; a part that cannot be coded is `VertexCode.uncoded` and named in `reason`.
    /// Never throws. Cost: O(vertices).
    public static func codedParts(_ snapshot: VaultSceneSnapshot,
                                  level: ColorVaultsLevel) -> (parts: [VaultScenePart], reason: String?)
}

/// The per-draw state values of one snapshot, from its records and judgement only (research D2).
public struct VaultStateUniforms: Sendable, Equatable {
    /// Rules maxima: 12 rooms, 11 tubes, 11 targets.
    public static let maxRooms: Int, maxTubes: Int, maxTargets: Int
    /// Per chamber (x, z, radius, hue), padded with zeros to 12.
    public let rooms: [SIMD4<Float>]
    /// Per chamber 1 when lit, padded to 12.
    public let roomLit: [Float]
    /// Per gate 1 … n − 1 (index = chamber; index 0 empty): 12 flags, 1 on the filter arc.
    public let tiles: [[Float]]
    /// Per gate (pass 0/1, chamber hue); index 0 unused.
    public let pointers: [SIMD2<Float>]
    /// Per lit inner chamber in chamber order (parent hue, shift δ), padded to 11.
    public let tubes: [SIMD2<Float>]
    /// Per targeted inner chamber in chamber order (stored target 0 … 12, holds 0/1), padded to 11.
    public let targets: [SIMD2<Float>]
    public let solved: Bool
    public let roomCount: Int, tubeCount: Int, targetCount: Int
    public let palette: VaultPalette
    public let variety: VaultVariety
    /// The states of `snapshot`; `level` gives the room layout (`ColorVaultsSceneCompiler.layout`). Cost:
    /// O(chambers²) for the layout, O(records) otherwise. Deterministic.
    public init(snapshot: VaultSceneSnapshot, level: ColorVaultsLevel, palette: VaultPalette,
                variety: VaultVariety)
}
```

## ColorVaultsScene — `Scene/VaultShading.swift` (CPU twin)

Installed at `VaultShading` :43 (constants :46 … :61, `constants` :65, `linear` :152, `color` :216, `backdropLinear`
:228, `backdrop` :235, `partClass` :253; `integerHue(_:)` :288 is internal). The constant values are those of
research D3 (no constant was tuned by the probe). `partClass` gives `.warn` for a lights code at or past
`tubeCount` (:271 … :272; implement amendment I2: "the warn class").

```swift
/// The CPU twin of the Color Vaults GLSL (research D3), term by term, in Double.
public enum VaultShading {
    public static let steel: SIMD3<Double>, frosted: SIMD3<Double>, red: SIMD3<Double>
    public static let albedo: Double, tubeAlbedo: Double, cap: Double, metalCap: Double, floorCap: Double
    public static let tileCap: Double, glassCap: Double, rimPower: Double, rimIntensity: Double
    public static let glowThreshold: Double, filmEdgePower: Double
    /// The constants in encoding order, for `LookEncoding.constantsLine`.
    public static let constants: [LookConstant]
    /// `HueWheel.z12.linear(step:)` (integer or fractional step). Cost: O(1).
    public static func hue(step: Double) -> SIMD3<Double>
    /// 1 − clamp(q ÷ poolRadius, 0, 1)^poolFalloff through the shared `RadialGradient`. Cost: O(1).
    public static func poolWeight(q: Double, look: VaultLook) -> Double
    /// (h ÷ Y(h)) · poolLevel · poolGlow · w(q) for an integer hue 0 … 11. Cost: O(1).
    public static func pool(hue: Int, q: Double, look: VaultLook, variety: VaultVariety) -> SIMD3<Double>
    /// filmMin + (filmMax − filmMin) · clamp(q, 0, 1). Cost: O(1).
    public static func filmThickness(q: Double, look: VaultLook) -> Double
    /// tint(steel, red, warnTint). Cost: O(1).
    public static func warnColour(look: VaultLook) -> SIMD3<Double>
    /// tubeCore · `TravellingWave.gain(core: 1, …, position: s, beat:)`. Cost: O(1).
    public static func tubeGain(s: Double, look: VaultLook, variety: VaultVariety, beat: Int) -> Double
    /// The linear colour of a class before the fit (research D3). `hue` is the integer hue of rooms, tiles,
    /// pointers and targets or the fractional tube step; `q` the pool distance; `s` the tube arc fraction.
    public static func linear(class partClass: VaultPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: VaultLook, hue: Double = 0, q: Double = 0, solved: Bool = false,
                              s: Double = 0, variety: VaultVariety = .neutral, beat: Int = 0) -> SIMD3<Double>
    /// `LitShading.encode(LitShading.fitted(linear(...)))`, sRGB 0 … 1.
    public static func color(class partClass: VaultPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: VaultLook, hue: Double = 0, q: Double = 0, solved: Bool = false,
                             s: Double = 0, variety: VaultVariety = .neutral, beat: Int = 0) -> SIMD3<Double>
    /// The palette's backdrop colour at q (linear), and its sRGB encoding.
    public static func backdropLinear(q: Double, look: VaultLook, palette: VaultPalette) -> SIMD3<Double>
    public static func backdrop(q: Double, look: VaultLook, palette: VaultPalette) -> SIMD3<Double>
    /// The class of a vertex of `kind` with `code` under `states` (gate parts: `gate` names the chamber).
    public static func partClass(kind: VaultPartKind, code: Int, states: VaultStateUniforms,
                                 gate: Int = 0) -> VaultPartClass
}
```

## ColorVaultsExperience (iOS) — `Experience/ColorVaultsShaders.swift`, `Experience/ColorVaultsLitDrawing.swift`

```swift
/// The GLSL ES 3.00 sources of the lit look (internal: tests use @testable import). ColorVaultsShaders.swift:98.
enum ColorVaultsShaders {
    enum Uniform { … }                                 // :102, the 23 uniform names (`u_mvp` … `u_radial`)
    static let partPrograms: [Int], backdropProgram: Int, programOrder: [Int]   // :154, :159, :163
    static let roomSlots: Int, tileSlots: Int, tubeSlots: Int, targetSlots: Int   // :166 … :172 (12, 12, 11, 11)
    static let vertex: String                          // :213, LitProgramUniforms.vertex
    static let backdropVertex: String                  // :217, RadialBackdropFrame.vertexSource
    static func fragment(program: VaultProgram) -> String          // :469
    static func fragmentName(program: VaultProgram) -> String      // :474, "color-vaults-<program>.frag"
    static func expanded(_ source: String, named name: String) throws -> String   // :491
    static let table: [Int: LitProgramSource]          // :497, LitProgramSource.table (built once)
    static func programSource(classIndex: Int) -> LitProgramSource   // :510, LitProgramSource.lookup over the table
    // Pure uniform values: roomFloats :520, tubeFloats :529, targetFloats :535, tileFloats :549, pointer :556,
    // counts(_:uncoded:) :566, glass :574, pool :580, core :586, film :592, wave :599, reducedBeat :606.
    // The writers are main-actor isolated: `ShaderProgram` is @MainActor (ShaderProgram.swift:30; analyze A2).
    @MainActor static func setLookUniforms(_ program: ShaderProgram, look: VaultLook, variety: VaultVariety) // :617
    @MainActor static func setStates(_ program: ShaderProgram, states: VaultStateUniforms, kind: VaultPartKind,
                                     gate: Int)        // :634; arrays through vec4Floats:, vec2Floats:, floats:
    @MainActor static func setCounts(_ program: ShaderProgram, states: VaultStateUniforms,
                                     uncoded: VaultPartKind)   // :658, an uncoded part's count written 0
    @MainActor static func setBeat(_ program: ShaderProgram, beat: Int, look: VaultLook)   // :665
    @MainActor static func setBackdrop(_ program: ShaderProgram, look: VaultLook, palette: VaultPalette,
                                       centre: SIMD2<Float>, halfDiagonal: Float)   // :672
}

/// A lit part's identity (internal): kind (nil for the backdrop quad) and index. ColorVaultsLitDrawing.swift:72.
struct VaultLitKey: Hashable, Sendable { let kind: VaultPartKind?; let index: Int; static let backdrop: VaultLitKey }

/// Draws a Color Vaults snapshot lit (backdrop, five part programs, the shared glow), on the main actor. :93.
@MainActor
public final class ColorVaultsLitDrawing: LitPartRenderScene {
    /// A drawing of `level` at `setting`. - Throws: the cache's `ColorVaultsSceneError` for a refused first snapshot.
    public init(level: ColorVaultsLevel, setting: VaultSetting, look: VaultLook, palette: VaultPalette,
                variety: VaultVariety, reduceFlashing: Bool = false) throws(ColorVaultsSceneError)   // :150
    // `fallbackReason` is not declared here: it comes from the shared `LitPartRenderScene` extension.
    /// The parts drawn uncoded and why; nil when every part is coded.
    public private(set) var codeReason: String?          // :99
    /// Why the last `update(setting:)` kept the previous picture; nil otherwise.
    public private(set) var sceneReason: String?         // :103
    public func update(setting: VaultSetting)            // :177
    public func setLook(_ look: VaultLook)               // :187
    public func setBeat(_ frameIndex: Int)               // :197, reduced modulo look.beatPeriod when drawn
    public func setReduceMotion(_ on: Bool)              // :205
    public func setReduceFlashing(_ on: Bool)            // :213
    public func releaseGPU()                             // :229
    // The four public witnesses of the public protocol `LitPartRenderScene` (LitPartRenderScene.swift:81; Polar
    // Waveglass's forms at PolarWaveglassLitDrawing.swift:170, :490, :618, :632; analyze A2). Each carries `///`.
    public var litLifecycle: any LitLifecycleControl<ColorVaultsGeometryDrawing> { get }   // :254
    public var litContent: VaultSceneSnapshot? { get }   // :257
    public func unlitDrawing() -> ColorVaultsGeometryDrawing?   // :353
    public func drawLit(_ context: RenderContext, content snapshot: VaultSceneSnapshot) throws   // :365
    /// The drawing inside a glow-wrapping effect scene (`EffectScene.glowWrapped`).
    public static func effectScene(level: ColorVaultsLevel, setting: VaultSetting, look: VaultLook,
                                   palette: VaultPalette, variety: VaultVariety,
                                   reduceFlashing: Bool) throws(ColorVaultsSceneError) -> EffectScene   // :268
    // Internal: `nonisolated static func code(_:snapshot:level:)` :282 (a refused part → `VertexCode.uncoded`
    // and its text, plain `catch`); test seams `useSnapshotForTesting(_:)` :312, `drawnBeat()`, `renderer(_:_:)`,
    // `backdropRenderer`, `programClass(_:_:)`, `coded`, `codings`.
}
extension ColorVaultsLitDrawing: GlowLitScene {
    /// The tier's glow (nil at tier 3), never scaled by a variety. `GlowLitScene` requires it static
    /// (GlowLitScene.swift:25; analyze A1).
    public static func glow(of look: VaultLook) -> GlowSetting?   // :405
}
```

Seams: `failSetupForTesting` and `failAfterBuildsForTesting` are the shared public switches that the
`LitPartRenderScene` extension forwards (LitPartRenderScene.swift:129, :137; no declaration of this file);
`useSnapshotForTesting(_:)` is internal (`ColorVaultsLitDrawing.swift:312`; a snapshot whose part lost a vertex:
`codeReason` set, the rest lit; `PROBE lit-code cv-021 lights … codes(part: "lights")` on both runtimes).

## Guarantees

- Deterministic: no time, randomness or noise; the beat is the only animation input; Reduce Motion holds beat 0.
- Colours and states portray the snapshot's records only; drawing never changes `ColorVaultsPlay.fingerprint`.
- The look digest is equal on the host, iOS 27.2 and iOS 26.5: `PROBE cv-look-digest 5c9ae0cc…0b30` in `host-look`,
  `host-look-a2`, `host-look-pin`, `sim-27` and `sim-26` (3 of 3 platforms).
- No GPU object survives `releaseGPU()`; a context loss rebuilds everything from CPU state.
- The public declaration count of the Color Vaults targets: `documented-decls` (T-037) reads "public declarations:
  390; undocumented: 0" against `documented-decls-before` 303, so this gate adds 87, equal to T-002's compile of the
  contract in a scratch copy (390 = 303 + 87; analyze's scan of the contract text had planned 391 = 303 + 88 because
  it counted `fallbackReason`, which the shared `LitPartRenderScene` extension supplies). The scan counts distinct
  normalised first lines per target folder (`module | kind | text`), so the figure comes from the scan.
