# Contract: R03-G17-05 — Photon Orchard look (proposed public declarations)

Every declaration below is a proposal (no `Orchard…` type, `PhotonOrchardShaders` or `PhotonOrchardLitDrawing` exists
at `55bc531ba`, research §0). Each carries `///` docs stating range, cost and determinism (checked by
`check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard`, 0 undocumented). Reason code of every
refusal: `r3-g17.look`. The shape follows Color Vaults' installed look (`ColorVaultsLook.swift`, `VaultPartCodes.swift`,
`VaultShading.swift`, `ColorVaultsShaders.swift`, `ColorVaultsLitDrawing.swift` at `55bc531ba`); Photon Orchard never
imports Color Vaults. Internal helpers may be added at implement; a public name or signature that changes is recorded
in tasks.md as an implement amendment and reconciled here.

## Shared VisualCore API

One new public declaration ([level.md](level.md)): `LitShading.levelled(_:luminance:)` with its GLSL twin
`vc_litLevelled` (`vc/level.glsl`). Everything else is used unchanged (research §0).

## PhotonOrchardScene — `Scene/PhotonOrchardLook.swift` (agent B)

```swift
/// Why a Photon Orchard look, variety, part coding or beam knot table was refused (reason code "r3-g17.look").
public enum OrchardLookError: Error, Sendable, Equatable {
    /// A tier outside 0 … 3; the value given.
    case tier(Int)
    /// The first refused field ("lanternTint", "light.keyIntensity", "backdrop.dusk.inner.r", "glow.softStart",
    /// "filmOrder", "amplitudeSum", "tailLevel", "variety.fruitGlow", …) and the value found (NaN stays NaN).
    case range(field: String, value: Double)
    /// A part whose codes cannot be built ("emitters", "fruits", "prism 2", "flares").
    case codes(part: String)
    /// A beam part whose vertex count does not match its record's bends at the snapshot's detail row.
    case knots(beam: Int)
    /// "r3-g17.look" for every case.
    public var reasonCode: String { get }
}

/// The five backdrop palettes of the curriculum, in encoding order (`PhotonOrchardCompiler.varietySpec` order).
public enum OrchardPalette: String, Sendable, CaseIterable {
    case dawn, verdant, prism, dusk, aurora
    /// The palette named `name`; prism for an unknown name. Cost: O(1).
    public init(name: String)
}

/// The three checked variety values of a curriculum entry (PhotonOrchardCompiler.swift:1305–1317 ranges).
public struct OrchardVariety: Sendable, Equatable {
    /// Crystal and crown emission factor, 0.8 … 1.2 ("fruitGlow").
    public let fruitGlow: Double
    /// Film share factor, 0.85 … 1.15 ("glassSheen").
    public let glassSheen: Double
    /// Pulse length factor, 0.9 … 1.1 ("beamPulse").
    public let beamPulse: Double
    /// Checked values. - Throws: `.range(field: "variety.<name>", value:)` for the first value outside its range.
    public init(fruitGlow: Double, glassSheen: Double, beamPulse: Double) throws(OrchardLookError)
    /// (1, 1, 1): a level outside the curriculum.
    public static let neutral: OrchardVariety
    /// The entry's values, or `.neutral` when `entry` is nil or any value is missing or refused (never throws).
    public init(entry: PhotonCurriculumEntry?)
}

/// The look of one quality tier: light, tints, cores, film, pulse, beat, five backdrops and the glow.
public struct OrchardLook: Sendable, Equatable {
    public let tier: Int
    public let light: LitLight
    public let lanternTint: Double, prismTint: Double, warnTint: Double                 // 0 … 1
    /// The opacity of prismLit and prismDark (research D15; proposed 0.50 on every tier).
    public let prismAlpha: Double                                                       // 0.35 … 0.6
    public let fruitCore: Double, crownCore: Double                                     // 0 … 2
    public let beamCore: Double                                                         // 0 … 4
    public let pointerCore: Double, badgeCore: Double                                   // 0 … 1
    public let tailLevel: Double                                                        // 0 … 0.5
    public let filmMin: Double, filmMax: Double, filmIndex: Double, filmShare: Double    // 100 … 800 nm, 1.2 … 2, 0 … 1
    public let pulseLength: Double, pulseAmplitude: Double, rhythmAmplitude: Double     // 0.05 … 1, 0 … 0.5, 0 … 0.3
    public let beatPeriod: Int                                                          // 60 … 720 frames
    public let backdrops: [OrchardPalette: RadialGradient]                              // every channel ≤ 0.05
    public let glow: GlowSetting?                                                       // nil at tier 3
    /// A checked look. - Throws: the first refusal in the order of research D9. Cost: O(1). Deterministic.
    public init(tier: Int, light: LitLight, lanternTint: Double, prismTint: Double, prismAlpha: Double,
                warnTint: Double,
                fruitCore: Double, crownCore: Double, beamCore: Double, pointerCore: Double, badgeCore: Double,
                tailLevel: Double, filmMin: Double, filmMax: Double, filmIndex: Double, filmShare: Double,
                pulseLength: Double, pulseAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int,
                backdrops: [OrchardPalette: RadialGradient], glow: GlowSetting?) throws(OrchardLookError)
    /// fruitCore · variety.fruitGlow (0.56 … 0.84 at the proposed values). Cost: O(1).
    public func fruitLevel(variety: OrchardVariety) -> Double
    /// crownCore · variety.fruitGlow. Cost: O(1).
    public func crownLevel(variety: OrchardVariety) -> Double
    /// filmShare · variety.glassSheen, clamped to 0 … 1. Cost: O(1).
    public func filmShare(variety: OrchardVariety) -> Double
    /// pulseLength · variety.beamPulse. Cost: O(1).
    public func pulseLength(variety: OrchardVariety) -> Double
    /// The glow graph (nil at tier 3); Reduce Flashing scales the intensity (0.50, 0.45, 0.40) and adds the shared
    /// flash limit. Cost: O(1).
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription?
    /// The canonical encoding line of this tier (research D9). Cost: O(fields).
    public var encodingLine: String { get }
}

/// The four tiers, their digest and the frame-time governor.
public struct OrchardLookTable: Sendable, Equatable {
    /// Tiers 0 … 3 in order.
    public let looks: [OrchardLook]
    /// The proposed values (research D3, D7); the pinned digest is fixed by the RECORD rule.
    public static let standard: OrchardLookTable
    /// The look of `tier`. - Throws: `.tier(tier)` outside 0 … 3.
    public func look(tier: Int) throws(OrchardLookError) -> OrchardLook
    /// Lines "po-look 1", the constants line and one line per tier, joined by "\n".
    public var encoding: String { get }
    /// SHA-256 hex of `encoding` (model at the proposed values: `7a439407…39ac`). Cost: O(encoding). Deterministic.
    public var digest: String { get }
    /// The shared `FrameTimeGovernor` over tiers 0 … 3 starting at `level`, budget in ms (16.7 by default).
    public func governor(level: Int, budget: Double) throws -> FrameTimeGovernor
}

/// The fourteen surface classes of the spec and the backdrop.
public enum OrchardPartClass: Int, Sendable, CaseIterable {
    case ground, foliage, lantern, badge, prismLit, prismDark, pointerTurn, pointerPinned,
         crystalRipe, crystalDark, warn, crownHeld, crownBlaze, beam, backdrop
}

/// One program per part kind and one for the prism pointers (research D6, D15).
public enum OrchardProgram: Int, Sendable, CaseIterable {
    case ground = 0, foliage, emitters, prism, fruits, beam, flares, backdrop, pointers
    /// The classes given to `LitPartDrawing.translucentClasses`: [prism].
    public static let translucent: Set<Int>
    /// The class order of a frame: backdrop, ground, foliage, emitters, pointers, fruits, beam, flares, prism.
    public static let drawOrder: [Int]
    /// The program of a snapshot part kind (a prism part's body; its split pointer uses `pointers`). Cost: O(1).
    public init(kind: PhotonPartKind)
}
```

## PhotonOrchardScene — `Scene/OrchardPartCodes.swift` (agent B)

```swift
/// The part coding rules: runs by R03-G17-04's merge order and the shared builders' vertex counts (research D1).
public enum OrchardPartCodes {
    /// The code runs of `part` at `detail` (emitters: lantern 2e, badge and marks 2e + 1; fruits: crystal 2i, badge and
    /// marks 2i + 1; prism: body 0, pointer 1; flares: crown j), nil for ground, foliage and beam parts.
    /// - Throws: `.codes(part:)` when the runs' total differs from the part's vertex count. Cost: O(objects).
    public static func runs(_ part: PhotonScenePart, snapshot: PhotonSceneSnapshot, level: PhotonOrchardLevel)
        throws(OrchardLookError) -> [VertexCodeRun]?
    /// The coded copy (`VertexCode.coded(_:runs:scale: 16)`) or `VertexCode.uncoded` with the reason.
    /// Cost: O(vertices). Deterministic.
    public static func coded(_ part: PhotonScenePart, snapshot: PhotonSceneSnapshot, level: PhotonOrchardLevel)
        -> (mesh: Mesh, reason: OrchardLookError?)
}

extension OrchardPartCodes {
    /// A coded prism part split into its body (vertices 0 … 17) and its pointer (the rest), each keeping every vertex
    /// (`Mesh.subMesh(triangles:)`); an uncoded part is all body (nil pointer). Cost: O(triangles). Deterministic.
    public static func splitPrism(_ mesh: Mesh, coded: Bool) -> (body: Mesh, pointer: Mesh?)
    /// The prism indices in drawing order: `SphereFraming.farToNear` of the prisms' cell centres. Cost: O(n log n).
    public static func bodyOrder(snapshot: PhotonSceneSnapshot, eye: Vec3) -> [Int]
}

/// The knot table of one beam (research D4): per bend (s_in, s_out, unreduced hue step entering, shift).
public struct OrchardBeamKnots: Sendable, Equatable {
    /// At most 8 knots (the rules' bend limit); the curriculum uses at most 3.
    public let knots: [SIMD4<Double>]
    /// The emitter's hue step, the bend count, the last leg's start s_L (0 without a bend) and 1 when it arrives.
    public let beam: SIMD4<Double>
    /// The knot table of beam record `index`. - Throws: `.knots(beam:)` when the beam part's vertex count is not
    /// (m + 2)(n + 1). Cost: O(bends). Deterministic.
    public init(index: Int, snapshot: PhotonSceneSnapshot, level: PhotonOrchardLevel) throws(OrchardLookError)
    /// The fail-closed table of a beam whose knots were refused: no knots and beam (hue, 0, 0, 0), so it is drawn as a
    /// lost beam (fade over the whole tube, capped from its midpoint). Cost: O(1).
    public static func failed(hue: Int) -> OrchardBeamKnots
    /// The unreduced hue step at arc fraction s (a fraction inside a sweep). Cost: O(knots).
    public func step(at s: Double) -> Double
    /// The fade factor f(s): 1, or linear to `tailLevel` along a lost beam's last leg. Cost: O(1).
    public func fade(at s: Double, tailLevel: Double) -> Double
    /// True where a lost beam's class is capped at 0.25 (s ≥ (s_L + 1) ÷ 2). Cost: O(1).
    public func capped(at s: Double) -> Bool
}

/// The state uniforms of one snapshot (research D2).
public struct OrchardStateUniforms: Sendable, Equatable {
    public let emitters: [Double]               // hue per emitter, ≤ 4
    public let fruits: [SIMD2<Double>]          // (target hue, 0 ripe / 1 dark / 2 bruised), ≤ 6
    public let crowns: [SIMD2<Double>]          // (target hue, 0 full / 2 broken) of reached fruits, ≤ 6
    public let prisms: [SIMD4<Double>]          // (entered, pinned, shift, centre y), ≤ 8
    public let beams: [OrchardBeamKnots]        // per beam record, ≤ 4
    /// The first beam whose knots were refused (it holds `OrchardBeamKnots.failed(hue:)`), nil otherwise.
    public let knotReason: OrchardLookError?
    public let solved: Bool
    public let palette: OrchardPalette
    public let variety: OrchardVariety
    /// The uniforms of `snapshot` for `level` (whose fingerprint equals `snapshot.levelFingerprint`).
    /// Never throws: a refused knot table is replaced and named in `knotReason`; a level mismatch is the caller's
    /// `sceneReason`. Cost: O(records + bends).
    public init(snapshot: PhotonSceneSnapshot, level: PhotonOrchardLevel, palette: OrchardPalette,
                variety: OrchardVariety)
    /// The flat float arrays uploaded to the programs, padded with `UniformArrayPadding.padded(_:count:)`.
    public var uploads: [String: [Float]] { get }
}
```

## PhotonOrchardScene — `Scene/OrchardShading.swift` (CPU twin; agent B)

```swift
/// The CPU twin of every class and the backdrop: linear RGB before `LitShading.fitted` (research D3, D5).
public enum OrchardShading {
    /// The constants of the constants line (steel, frosted, red, soil, leaf, albedo 0.30, lamp albedo 0.15, cap 0.25,
    /// metal cap 0.07, glass cap 0.20, dark-glass cap 0.12, rim power 2.5, rim intensity 0.35, glow threshold 0.55,
    /// film edge power 0).
    public static let constants: [LookConstant]
    /// The class colour at a normal, toward the viewer, for one look, variety and state. Covers the fourteen surface
    /// classes; `beam` takes the knots, the arc fraction and the beat. Cost: O(knots). Deterministic.
    public static func colour(_ part: OrchardPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: OrchardLook, variety: OrchardVariety, hue: Int, beam: OrchardBeamKnots?,
                              s: Double, beat: Int, solved: Bool) -> SIMD3<Double>
    /// The ripe crystal: lamp(levelled(h, 1), lampAlbedo, base, spec, fruitLevel), uncapped.
    public static func crystal(hue: Int, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: OrchardLook,
                               variety: OrchardVariety) -> SIMD3<Double>
    /// The crown: the crystal's term at crownLevel, capped 0.25 unless `solved`.
    public static func crown(hue: Int, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: OrchardLook,
                             variety: OrchardVariety, solved: Bool) -> SIMD3<Double>
    /// The beam core beamCore · TravellingWave.gain(…) · fade at s. Cost: O(1).
    public static func beamGain(s: Double, knots: OrchardBeamKnots, look: OrchardLook, variety: OrchardVariety,
                                beat: Int) -> Double
    /// The opacity of a class: `look.prismAlpha` for prismLit and prismDark, 1 for every other class. The fragment
    /// writes `vec4(encode(fit(colour)) * opacity, opacity)`. Cost: O(1).
    public static func opacity(_ part: OrchardPartClass, look: OrchardLook) -> Double
    /// The palette's backdrop at radius q (`RadialGradient.color(at:)`). Cost: O(1).
    public static func backdrop(q: Double, palette: OrchardPalette, look: OrchardLook) -> SIMD3<Double>
}
```

## PhotonOrchardExperience (iOS) — `Experience/PhotonOrchardShaders.swift`, `PhotonOrchardLitDrawing.swift` (agent D)

```swift
/// The GLSL sources of the nine programs (research D6), expanded through `LitProgramSource.table`.
enum PhotonOrchardShaders {                         // internal
    /// The fragment body: includes vc/lighting, glass, glassfilm, hue, wave, radial, code, lamp, level, fit, color;
    /// `po_shadeLinear` branches on `PO_PROGRAM`; defines no `vc_` function.
    static let fragmentBody: String
    /// The program table, built once per process. Cost: O(programs).
    static let table: [Int: LitProgramSource]
    /// The program of a class index through `LitProgramSource.lookup(… game: "Photon Orchard" …)`.
    static func programSource(classIndex: Int) throws -> LitProgramSource
}

/// Draws a level at a setting lit, with codes, states, knots, beat and backdrop, through the shared glow; falls back
/// to `PhotonOrchardGeometryDrawing` and records why. Shape of `ColorVaultsLitDrawing`
/// (ColorVaultsLitDrawing.swift:93).
@MainActor public final class PhotonOrchardLitDrawing: LitPartRenderScene {
    /// The first part whose codes (drawn uncoded) or beam whose knots (drawn lost) could not be built, else nil.
    public private(set) var codeReason: String?
    /// The reason the last update was refused (a scene error); the previous picture stays.
    public private(set) var sceneReason: String?
    /// A drawing of `level` at `setting` with `look` in `palette` and `variety`. The snapshot at the look's tier is
    /// taken from a `PhotonSceneCache(level:)` (PhotonOrchardSceneCompiler.swift:1014,
    /// `snapshot(setting:tier:)` :1059), coded and its state uniforms derived now; no GPU work before the host's
    /// `setup`. Cost: one scene compile plus O(part vertices + records).
    /// - Throws: the cache's `PhotonOrchardSceneError` for a refused first snapshot.
    public init(level: PhotonOrchardLevel, setting: PhotonSetting, look: OrchardLook, palette: OrchardPalette,
                variety: OrchardVariety, reduceFlashing: Bool = false) throws(PhotonOrchardSceneError)
    /// Replaces the drawn setting; only parts whose mesh changed are coded again (the turned prism, the flares); beams
    /// need no coding (knots are uniforms). A refusal sets `sceneReason`. No GL call. Cost: O(changed vertices).
    public func update(setting: PhotonSetting)
    /// A new look (tier change through the governor): recompiles no program, re-derives the snapshot at the new detail
    /// row when it differs. Cost: as `update`.
    public func setLook(_ look: OrchardLook)
    /// The beat frame index (reduced modulo the look's beat period on the CPU). Cost: O(1).
    public func setBeat(_ frameIndex: Int)
    /// Reduce Motion: the beat is written as 0. Cost: O(1).
    public func setReduceMotion(_ on: Bool)
    /// Reduce Flashing: recorded for the presentation (the glow graph is rebuilt by the wrapper). Cost: O(1).
    public func setReduceFlashing(_ on: Bool)
    /// Releases every GPU object (programs, coded copies, retired renderers); rebuilt on the next frame. Idempotent.
    public func releaseGPU()
    /// `LitPartRenderScene` (LitPartRenderScene.swift:81): `litLifecycle`, `litContent`, `unlitDrawing()` (the flat
    /// `PhotonOrchardGeometryDrawing` of the same snapshot), `drawLit(_:content:)`; `fallbackReason`, `gpuParts`,
    /// `partBuilds`, `programBuilds`, `retiredCount` come from the protocol extension.
    /// The drawing wrapped in the shared `EffectScene` with the tier's glow (`EffectScene.glowWrapped(content:glow:
    /// reduceFlashing:)`, EffectSceneGlow.swift:20); bypassed at tier 3. - Throws: what `init` throws.
    public static func effectScene(level: PhotonOrchardLevel, setting: PhotonSetting, look: OrchardLook,
                                   palette: OrchardPalette, variety: OrchardVariety,
                                   reduceFlashing: Bool) throws(PhotonOrchardSceneError) -> EffectScene
    /// The look's glow (`GlowLitScene`, GlowLitScene.swift:16). Cost: O(1).
    public static func glow(of look: OrchardLook) -> GlowSetting?
}
```

## Guarantees

- Shaders portray truth only: every state uniform comes from the snapshot's records and judgement (D2); drawing
  leaves `PhotonOrchardPlay.fingerprint` unchanged (tested over the 5 still levels and po-047, po-025 starts).
- Fail closed: a look or variety refusal never reaches the GPU (the drawing uses the checked standard table and the
  neutral variety); a part code failure draws that part uncoded with its count uniform 0 (no false glow); a knot
  failure draws that beam as a lost beam in its emitter's hue (cannot fire, asserted); a shader build failure falls back
  to `PhotonOrchardGeometryDrawing` (opaque; no hue turn visible) with `fallbackReason`; a level mismatch keeps the
  previous picture.
- Uniform vectors per program ≤ 32 (model ≤ 25, research D6), printed as `PROBE uniform-vectors <program> <count>`.
- GPU equals CPU within 2/255 per channel on 19 parity grids (14 classes, 5 palettes) on iOS 27.2 (26.5 at X-R03-G17).
- Prism bodies are translucent (contracts/translucent.md): drawn last, far to near, without depth writes; the composite
  equals the twin's within 2/255 and is never brighter than both the body and what lies behind it. The drawing has no
  blend, cull or sort of its own.
- Determinism: no time, randomness or noise; the beat is the only animation input.
