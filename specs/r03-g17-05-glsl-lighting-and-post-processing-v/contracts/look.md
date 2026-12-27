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
`vc_litLevelled` (`vc/level.glsl`). On branch A two more ([translucent.md](translucent.md)):
`LitPartDrawing.translucentClasses` and `SphereFraming.farToNear(_:eye:)`; on branch B R03-G18-05 has added them.
Everything else is used unchanged (research §0).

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
    /// The position in `allCases`, 0 … 4: the order of `OrchardLook.backdrops` and of the encoding. Cost: O(1).
    public var index: Int { get }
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
    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular terms.
    public let light: LitLight
    /// The lanterns' glass share towards their hue, 0 … 1.
    public let lanternTint: Double
    /// The prism bodies' glass share towards frosted white, 0 … 1.
    public let prismTint: Double
    /// The opacity of prismLit and prismDark, 0.35 … 0.6 (research D15; proposed 0.50 on every tier).
    public let prismAlpha: Double
    /// The warn colour's share from steel towards red, 0 … 1.
    public let warnTint: Double
    /// The ripe crystals' levelled luminance before fruitGlow, 0 … 2.
    public let fruitCore: Double
    /// The full crowns' levelled luminance before fruitGlow, 0 … 2.
    public let crownCore: Double
    /// The beams' lamp core before the pulse and the fade, 0 … 4.
    public let beamCore: Double
    /// The turnable pointers' lamp core, 0 … 1.
    public let pointerCore: Double
    /// The lamp core of badges and of the warn class, 0 … 1.
    public let badgeCore: Double
    /// The share of a lost beam's core left at its end, 0 … 0.5.
    public let tailLevel: Double
    /// The film thickness at the foot of a prism body, 100 … 800 nm, below ``filmMax``.
    public let filmMin: Double
    /// The film thickness at the top of a prism body and on every lantern, 100 … 800 nm.
    public let filmMax: Double
    /// The film's refractive index, 1.2 … 2 (the shared thin film's own range).
    public let filmIndex: Double
    /// The film's share before glassSheen, 0 … 1.
    public let filmShare: Double
    /// The pulse length before beamPulse, 0.05 … 1 of a beam.
    public let pulseLength: Double
    /// The travelling pulse's amplitude, 0 … 0.5.
    public let pulseAmplitude: Double
    /// The breathing amplitude, 0 … 0.3; with ``pulseAmplitude`` at most 0.8.
    public let rhythmAmplitude: Double
    /// The beat period, 60 … 720 frames.
    public let beatPeriod: Int
    /// Five backdrops in `OrchardPalette.allCases` order: every channel ≤ 0.05, one outer colour, radius and falloff.
    public let backdrops: [RadialGradient]
    /// The shared glow setting; nil at tier 3.
    public let glow: GlowSetting?
    /// A checked look; a number of backdrops other than five is refused as "backdrops" (research D9).
    /// - Throws: the first refusal in the order of research D9. Cost: O(1). Deterministic.
    public init(tier: Int, light: LitLight, lanternTint: Double, prismTint: Double, prismAlpha: Double,
                warnTint: Double,
                fruitCore: Double, crownCore: Double, beamCore: Double, pointerCore: Double, badgeCore: Double,
                tailLevel: Double, filmMin: Double, filmMax: Double, filmIndex: Double, filmShare: Double,
                pulseLength: Double, pulseAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int,
                backdrops: [RadialGradient], glow: GlowSetting?) throws(OrchardLookError)
    /// The palette's backdrop, `backdrops[palette.index]`. Cost: O(1).
    public func backdrop(_ palette: OrchardPalette) -> RadialGradient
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
    /// Lines "po-look 1", the constants line and one line per tier, each ended by "\n".
    public var encoding: String { get }
    /// SHA-256 hex of `encoding` (model at the proposed values: `cb7944c4…db7e`). Cost: O(encoding). Deterministic.
    public var digest: String { get }
    /// The shared `FrameTimeGovernor` over tiers 0 … 3 starting at `level`; `budget` is in seconds, finite and > 0
    /// (default 1/60, as the governor's own). - Throws: the shared `FrameTimeGovernorError`. Cost: O(1).
    public func governor(level: Int, budget: Double = 1.0 / 60.0) throws -> FrameTimeGovernor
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
    /// The number of codes of the shared `VertexCode`: 16 (codes 0 … 11 are used).
    public static let scale: Int
    /// The code runs of `part` at `detail` (emitters: lantern 2e, badge and marks 2e + 1; fruits: crystal 2i, badge and
    /// marks 2i + 1; prism: body 0, pointer 1; flares: crown j), nil for ground, foliage and beam parts.
    /// - Throws: `.codes(part:)` when the runs' total differs from the part's vertex count. Cost: O(objects).
    public static func runs(_ part: PhotonScenePart, snapshot: PhotonSceneSnapshot, level: PhotonOrchardLevel)
        throws(OrchardLookError) -> [VertexCodeRun]?
    /// The drawn copy of `part`: a coded part through `VertexCode.coded(_:runs:scale: 16)`; a beam part with its two
    /// caps re-marked by `VertexCode.cappedTube` (uv.y 0 and 1, start 0, the row's tube sides, m points), so uv.y is
    /// the arc fraction at every vertex; ground and foliage as compiled. A refused coded part is `VertexCode.uncoded`
    /// with `.codes(part:)`. A beam part whose vertex count is not (m + 2)(n + 1) gets uv.y 1 at every vertex with
    /// `.knots(beam:)`: its rings cannot be told from its caps, so all of it is drawn as the end of a lost beam
    /// (at most 0.25). Cost: O(vertices). Deterministic.
    public static func coded(_ part: PhotonScenePart, snapshot: PhotonSceneSnapshot, level: PhotonOrchardLevel)
        -> (mesh: Mesh, reason: OrchardLookError?)
}

extension OrchardPartCodes {
    /// A coded prism part split into its body (vertices 0 … 17) and its pointer (the rest), each keeping every vertex
    /// (`Mesh.subMesh(triangles:)`); an uncoded part is all body (nil pointer). Cost: O(triangles). Deterministic.
    public static func splitPrism(_ mesh: Mesh, coded: Bool) -> (body: Mesh, pointer: Mesh?)
    /// The prism indices in drawing order: `SphereFraming.farToNear` of the prisms' cell centres, which
    /// `PhotonOrchardSceneCompiler.cellCentre(_:_:)` places by the size of `level`. Cost: O(n log n). Deterministic.
    public static func bodyOrder(snapshot: PhotonSceneSnapshot, level: PhotonOrchardLevel, eye: Vec3) -> [Int]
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
    /// The fail-closed table of a beam whose knots were refused: no knots and beam (hue, 0, 0, 0), a lost beam without
    /// a sweep. With the drawn copy's uv.y of 1 (`OrchardPartCodes.coded`) the whole tube shows its end: tailLevel of
    /// the core, capped at 0.25. Cost: O(1).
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
    /// The hue 0 … 11 of each emitter, at most 4.
    public let emitters: [Double]
    /// Per fruit (target hue, 0 ripe / 1 dark / 2 bruised), at most 6.
    public let fruits: [SIMD2<Double>]
    /// Per reached fruit, in fruit order, (target hue, 0 full / 2 broken), at most 6.
    public let crowns: [SIMD2<Double>]
    /// Per prism (1 when entered, 1 when pinned, shift 0 … 11, the cell centre's y), at most 8.
    public let prisms: [SIMD4<Double>]
    /// One knot table per beam record, at most 4.
    public let beams: [OrchardBeamKnots]
    /// The entry counts (emitters, fruits, crowns, prisms).
    public let counts: SIMD4<Double>
    /// The first beam whose knots were refused (it holds `OrchardBeamKnots.failed(hue:)`), nil otherwise.
    public let knotReason: OrchardLookError?
    /// True exactly when the judgement text is "solved".
    public let solved: Bool
    /// The palette of the backdrop.
    public let palette: OrchardPalette
    /// The checked variety values.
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
    /// The metal of pinned pointers and the warn tint: (0.78, 0.80, 0.85).
    public static let steel: SIMD3<Double>
    /// The glass white: (0.90, 0.92, 0.95).
    public static let frosted: SIMD3<Double>
    /// The warning red: (1.0, 0.20, 0.15).
    public static let red: SIMD3<Double>
    /// The ground colour: (0.10, 0.12, 0.10).
    public static let soil: SIMD3<Double>
    /// The foliage colour: (0.066, 0.176, 0.088).
    public static let leaf: SIMD3<Double>
    /// The albedo of the capped classes: 0.30.
    public static let albedo: Double
    /// The albedo of beams, crystals and crowns: 0.15.
    public static let lampAlbedo: Double
    /// The lamp cap: 0.25 (never tuned).
    public static let cap: Double
    /// The dark class cap: 0.07 (never tuned).
    public static let metalCap: Double
    /// The cap of lanterns and entered prisms: 0.20 (never tuned).
    public static let glassCap: Double
    /// The cap of prisms no beam enters: 0.12 (never tuned).
    public static let darkGlassCap: Double
    /// The glass rim's power: 2.5.
    public static let rimPower: Double
    /// The glass rim's intensity: 0.35.
    public static let rimIntensity: Double
    /// The glow threshold every glowing class reaches: 0.55 (never tuned).
    public static let glowThreshold: Double
    /// The film's edge power: 0 (a flat film).
    public static let filmEdgePower: Double
    /// The fifteen constants above in this order: the constants line of the encoding.
    public static let constants: [LookConstant]
    /// The height of a prism body, 0.50 (R03-G17-04's mesh; geometry, not a look constant, so not encoded).
    public static let bodyHeight: Double
    /// The film height of a point of a prism body: clamp((y − centreY) ÷ bodyHeight + 0.5, 0, 1), 0 at the foot and 1
    /// at the top. The GLSL reads y from `v_world` and centreY from `u_prism`. Cost: O(1). Deterministic.
    public static func filmHeight(y: Double, centreY: Double) -> Double
    /// The wheel colour of an integer or fractional hue step (`HueWheel.z12.linear(step:)`). Cost: O(1).
    public static func hue(step: Double) -> SIMD3<Double>
    /// The warn colour: `GlassShading.tint(white: steel, colour: red, share: look.warnTint)`. Cost: O(1).
    public static func warnColour(look: OrchardLook) -> SIMD3<Double>
    /// The class of a vertex of part (`kind`, `index`) with `code` under `states`. A code at or past its count, or
    /// `coded` false (a part drawn uncoded), takes the part's non-emitting case: lantern (hue 0) for emitters, warn for
    /// fruits and flares, the body for a prism. Cost: O(1). Deterministic.
    public static func partClass(kind: PhotonPartKind, index: Int, code: Int, states: OrchardStateUniforms,
                                 coded: Bool = true) -> OrchardPartClass
    /// The class colour at a normal, toward the viewer, for one look and variety. Covers the fourteen surface classes:
    /// `hue` is read by lanterns, badges, crystals and crowns; `height` (0 … 1, ``filmHeight(y:centreY:)``) by
    /// prismLit and prismDark only (lanterns use filmMax); `beam`, `s` and `beat` by the beam. Cost: O(knots).
    /// Deterministic.
    public static func colour(_ part: OrchardPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: OrchardLook, variety: OrchardVariety, hue: Int, height: Double,
                              beam: OrchardBeamKnots?, s: Double, beat: Int) -> SIMD3<Double>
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
    /// Never throws: an unknown class gives the `#error` program that names the game, which the compiler refuses and
    /// the lifecycle answers with the flat fallback. `LitPartDrawing.init` takes this as its non-throwing closure.
    static func programSource(classIndex: Int) -> LitProgramSource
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
    /// Replaces the drawn setting; only parts whose mesh changed are copied again (the turned prism, the flares and the
    /// beams whose chains changed; knots and states are uniforms). A refusal sets `sceneReason`. No GL call.
    /// Cost: O(changed vertices).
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
    /// The shared lit lifecycle (`LitPartRenderScene`, LitPartRenderScene.swift:81); `fallbackReason`, `gpuParts`,
    /// `partBuilds`, `programBuilds` and `retiredCount` come from the protocol's extension. Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<PhotonOrchardGeometryDrawing> { get }
    /// What a lit frame draws: the handed snapshot. Cost: O(1).
    public var litContent: PhotonSceneSnapshot? { get }
    /// The flat drawing of the handed snapshot, set up when the lit path fails. Cost: O(parts).
    public func unlitDrawing() -> PhotonOrchardGeometryDrawing?
    /// Draws the backdrop, the opaque programs and the prism bodies far to near; called by the lifecycle after its
    /// sync. - Throws: what the shared drawing throws; the lifecycle then falls back. Cost: one draw per part.
    public func drawLit(_ context: RenderContext, content snapshot: PhotonSceneSnapshot) throws
    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam (internal): hands `snapshot` as if the cache had produced it, for a forced code or knot failure.
    func useSnapshotForTesting(_ snapshot: PhotonSceneSnapshot)
    /// Test seam (internal): the class order of the next frames; nil is `OrchardProgram.drawOrder`. The elbow test
    /// leaves the beam class out. The frame before the glow needs no seam: it is this drawing without its effect scene.
    var drawOrderForTesting: [Int]?
    #endif
    /// The drawing wrapped in the shared `EffectScene` with the tier's glow (`EffectScene.glowWrapped(content:glow:
    /// reduceFlashing:)`, EffectSceneGlow.swift:20); bypassed at tier 3. - Throws: what `init` throws.
    public static func effectScene(level: PhotonOrchardLevel, setting: PhotonSetting, look: OrchardLook,
                                   palette: OrchardPalette, variety: OrchardVariety,
                                   reduceFlashing: Bool) throws(PhotonOrchardSceneError) -> EffectScene
}

extension PhotonOrchardLitDrawing: GlowLitScene {
    /// The look's glow (`GlowLitScene`, GlowLitScene.swift:16; `litDrawing(of:)` and `apply(_:reduceFlashing:to:)` come
    /// from its extension). Cost: O(1).
    public static func glow(of look: OrchardLook) -> GlowSetting?
}
```

Count: `check_public_api.py` counts one declaration per `public` line and equal lines of one target once. The blocks
above, scanned beside the committed sources, give 424 (302 + 122), 0 undocumented.

## Guarantees

- Shaders portray truth only: every state uniform comes from the snapshot's records and judgement (D2); drawing
  leaves `PhotonOrchardPlay.fingerprint` unchanged (tested over the 5 still levels and po-047, po-025 starts).
- Fail closed: a look or variety refusal never reaches the GPU (the drawing uses the checked standard table and the
  neutral variety); a part code failure draws that part alone uncoded, with its count uniform 0 in its own draw (no
  false glow, no other prism touched); a knot failure draws that beam as the end of a lost beam in its emitter's hue, at
  most 0.25 (cannot fire, asserted); a shader build failure falls back to `PhotonOrchardGeometryDrawing` (opaque; no hue
  turn visible) with `fallbackReason`; a level mismatch keeps the previous picture.
- Uniform vectors per program ≤ 32 (model ≤ 25, research D6), printed as `PROBE uniform-vectors <program> <count>`.
- GPU equals CPU within 2/255 per channel on 19 parity grids (14 classes, 5 palettes) on iOS 27.2 (26.5 at X-R03-G17).
- Prism bodies are translucent (contracts/translucent.md): drawn last, far to near, without depth writes; the composite
  equals the twin's within 2/255 and is never brighter than both the body and what lies behind it. The drawing has no
  blend, cull or sort of its own.
- Determinism: no time, randomness or noise; the beat is the only animation input.
