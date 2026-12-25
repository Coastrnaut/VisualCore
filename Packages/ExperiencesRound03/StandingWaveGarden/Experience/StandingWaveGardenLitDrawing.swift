// StandingWaveGardenLitDrawing — feature R03-G10-05 T-R03G1005-016 (agent C) (FR-R03G1005-001 … 007, 009, 011; research
// D1 … D6; plan §Context lifecycle, §CPU renderer isolation; contracts/look.md §Standing Wave Garden (iOS)). Draws one
// Standing Wave Garden level at one setting lit through the shared keyed lit part drawing
// `LitPartDrawing<GardenLitKey>` of VisualCoreRendering: one `ShaderMeshRenderer` per part with its program class's
// program (`StandingWaveGardenShaders`, `SWG_PROGRAM` 0 frame, 1 walls, 2 sockets, 3 thorns, 4 membranes, 5 seeds),
// plus one full-screen backdrop quad (program class 6), into the shared drawing's owned colour and depth target cleared
// black, opaque, depth test LESS, in the order backdrop (depth writes off), frame, walls, sockets, thorns, membranes,
// seeds, then blitted to `context.framebuffer`. The camera is the given one, or
// `StandingWaveGardenSceneCompiler.camera` of the drawn snapshot (as the flat drawing frames it) when none is given.
// The backdrop's centre `u_centre` is the projection of the snapshot's bounds centre
// (`GardenSceneSnapshot.boundsCentre`) in framebuffer pixels and `u_halfDiagonal` half the framebuffer diagonal
// (`RadialBackdropFrame`), its colours the palette's gradient (`GardenLook.backdrop(_:)`). `effectScene(...)` wraps the
// drawing in the shared `EffectScene` with the look's glow scaled by the glow variety (`EffectScene.glowWrapped` with
// `glow(of:variety:)`, i.e. `GardenLook.scaledGlow(variety:)` through the shared
// `GlowSetting.scaled(by:softStartAbove:)`; for a look of `GardenLookTable.standard` its graph is
// `GardenLookTable.glowGraph(tier:reduceFlashing:variety:)`).
//
// Snapshots and codes (research D1): the drawing owns a `GardenSceneCache` of the level (R03-G10-04) and asks it for
// the snapshot at the drawn setting and the look's quality tier. Each part is handed as its coded copy by the per-part
// rule `GardenPartCodes.coded(_:snapshot:level:)` (so that it equals `GardenPartCodes.codedParts`): the frame with wall
// mark codes ÷ 4, membranes with mode mark codes ÷ 4, the seeds, sockets and thorns ÷ 16; walls unchanged. A copy is
// kept per part key with the mesh it was made from (the shared `CodedPartCache`) and is made again only when that
// part's mesh changed, so a setting change codes only the changed membranes and walls and the seeds (the frame, the
// sockets and the thorns keep their copies), and the shared drawing rebuilds only those renderers.
//
// State (research D2): `GardenStateUniforms(snapshot:palette:variety:)` is derived from every handed snapshot's
// records; on every part draw the placed flags `u_placed`, the snagged flags `u_snagged`, the snapshot's counts
// `u_counts`, the solved factor inside `u_crest` and the seed size inside `u_core`; per membrane draw its bed's heights
// `u_heights`, `u_bed` (left wall, length) and its mode dial flag `u_adjustable`; per wall draw its wall's flag
// `u_adjustable`. The beat (`setBeat(_:)`, reduced mod the look's period; 0 under `setReduceMotion(true)`) gives the
// standing pulse `u_pulse` = `GardenShading.pulse(look:variety:beat:)`. A state change or a beat is a uniform only.
// Drawing reads the level, the setting and the snapshot only; it never changes a Core value, so the play fingerprint is
// untouched.
//
// Code failure (fail closed per part): a part the coding refuses is drawn lit with uv.x 0 on every vertex
// (`VertexCode.uncoded`: code 0, so the frame draws all metal, a membrane all strip, the seeds, sockets and thorns all
// metal; never a false glow) and `codeReason` records why; every other part still draws lit and `fallbackReason` stays
// nil.
//
// GPU ownership is the shared drawing's: renderers belong to the context generation that made them, are built lazily
// on the first frame, after `releaseGPU()` (also run on the system's memory warning, observed from `setup` to
// `teardown`) and after a context loss; superseded renderers are retired (programs are shared per class) and the
// retire limit is the shared one (16).
//
// Fallback (fail closed): a renderer build that throws (program expansion, compile or link; a buffer), a draw that
// throws, or the setup seam sets `fallbackReason`, releases every lit GPU object and hands drawing to an owned
// `StandingWaveGardenGeometryDrawing` (the R03-G10-04 flat drawing) set up on the same context, in the same frame; if
// that fails too it draws only the black clear. A new context (`setup`) drops the fallback and tries the lit path
// again. A snapshot the cache refuses at `init` is thrown; later refusals set `sceneReason` and keep the previous
// picture.
//
// Shared glue (CLAUDE.md rule 13): the drawing is a `LitPartRenderScene` and a `GlowLitScene`, so the forwarded
// switches and counters (`fallbackReason`, `fallback`, `gpuParts`, `partBuilds`, `programBuilds`, `retiredCount`,
// `failSetupForTesting`, `failAfterBuildsForTesting`), the `RenderScene` methods, `litDrawing(of:)` and
// `apply(_:reduceFlashing:to:)` come from those protocols' extensions. The glow of a governor step that keeps the
// level's glow variety is `applyVaried(_:reduceFlashing:to:)` (the shared `apply` takes the look's glow unscaled,
// because `GlowLitScene.glow(of:)` is static and knows no variety).
#if os(iOS)
import CVisualCoreGL
import Foundation
import StandingWaveGardenCore
import StandingWaveGardenScene
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// A lit Standing Wave Garden part's identity across snapshots: its kind and its index within the kind (internal; the
/// key of the shared lit part drawing and of the tests). A nil kind is the backdrop quad.
struct GardenLitKey: Hashable, Sendable {
    /// The part's kind; nil for the backdrop quad.
    let kind: GardenPartKind?
    /// The part's index: the bed for membranes, the wall for walls, 0 for the frame, seeds, sockets, thorns and the
    /// backdrop.
    let index: Int

    /// The key of the full-screen backdrop quad.
    static let backdrop: GardenLitKey = GardenLitKey(kind: nil, index: 0)
}

/// Draws a Standing Wave Garden level at a setting lit by a `GardenLook` through the shared OpenGL ES path with depth
/// testing over a radial backdrop in the level's palette: glass membranes whose crest lines glow in the palette's
/// colour brighter where the wave stands higher, with a standing pulse and a blaze when solved, film bands over the
/// antinodes, gold seeds in their sockets and dim amber ones outside, pale green sockets that hold a seed, red thorns a
/// rise brushes and dark frosted ones it clears, pale glass or steel walls and mode marks, soft white wall marks and
/// lit steel for the frame, on the main thread; falls back to the flat drawing when a program cannot be built.
///
/// Cost per frame: one draw per part plus the backdrop quad, a clear and a blit. Rebuilds are lazy and limited to
/// changed parts; a look within the same tier, a beat or a state change sets uniforms only. Deterministic: the same
/// level, setting, look, palette, variety, beat, camera, size and context give the same pixels; nothing reads time or
/// randomness.
@MainActor
public final class StandingWaveGardenLitDrawing: LitPartRenderScene {
    /// One part's coded copy and the mesh it was made from (the shared `CodedPartCache` entry).
    typealias CodedPart = CodedPartCache<GardenLitKey>.Entry

    /// Why at least one part is drawn with code 0 (uv.x 0 on every vertex) instead of its codes, as "codes: <kind>
    /// <index>: <error>; …" in part order; nil while every part is coded. Set by every hand-over of a snapshot.
    public private(set) var codeReason: String?

    /// Why the scene cache refused the last requested snapshot (the previous picture is kept); nil while the drawn
    /// snapshot is the requested one.
    public private(set) var sceneReason: String?

    /// The camera of every frame; nil frames the drawn snapshot with `StandingWaveGardenSceneCompiler.camera`. The flat
    /// fallback always uses `StandingWaveGardenSceneCompiler.camera`.
    public var camera: OrbitCamera?

    /// The look whose uniforms and quality tier the next frame uses.
    public private(set) var look: GardenLook

    /// The palette whose crest colour and backdrop the next frame draws (from the curriculum entry,
    /// `GardenPalette(name:)`).
    public let palette: GardenPalette

    /// The variety of the level (from the curriculum entry, `GardenVariety(entry:)`; `GardenVariety.neutral` outside
    /// it): the ripple scales the pulse amplitude, the glow the glow intensity (`glow(of:variety:)`), the seed size the
    /// placed seed's emissive core.
    public let variety: GardenVariety

    /// The requested setting of the level.
    public private(set) var setting: GardenSetting

    /// The beat of the next frame as given to `setBeat(_:)` (any integer; reduced mod `look.beatPeriod` when drawn).
    public private(set) var beat: Int = 0

    /// Whether Reduce Motion holds the drawn beat at 0.
    public private(set) var reduceMotion: Bool = false

    /// Whether the effect scene around this drawing runs with Reduce Flashing (recorded for the presentation; the
    /// drawing's own pixels do not depend on it).
    public private(set) var reduceFlashing: Bool

    /// The snapshot handed to the shared drawing (the drawn setting at the look's tier). Cost: O(1).
    public private(set) var snapshot: GardenSceneSnapshot

    /// The state uniforms of the drawn snapshot (`GardenStateUniforms(snapshot:palette:variety:)`). Cost: O(1).
    public private(set) var states: GardenStateUniforms

    /// The shared lit lifecycle (`LitPartRenderScene`): `fallbackReason`, the flat `fallback`, `gpuParts` (the
    /// backdrop quad included), the build counters (the parts are built in snapshot order, the backdrop quad last;
    /// `programBuilds` counts the six part classes and the backdrop) and the seams. Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<StandingWaveGardenGeometryDrawing> { life }

    /// The shared per-key cache of coded part copies: a part is coded again only when its mesh changed.
    private var codedParts: CodedPartCache<GardenLitKey> = CodedPartCache<GardenLitKey>()
    /// The coded copies of the drawn snapshot by part key (internal; tests).
    var coded: [GardenLitKey: CodedPart] { codedParts.entries }
    /// The number of coded copies made since creation (internal; tests prove that only changed parts are coded).
    var codings: Int { codedParts.codings }

    private let level: StandingWaveGardenLevel
    private var cache: GardenSceneCache
    private let parts: LitPartDrawing<GardenLitKey>
    /// The shared lit drawing lifecycle: setup, render with the flat fallback, teardown (`litLifecycle`).
    private let life: LitDrawingLifecycle<GardenLitKey, StandingWaveGardenGeometryDrawing>

    /// A lit drawing of `level` at `setting` with `look` in `palette` and `variety`; `reduceFlashing` is recorded for
    /// the presentation. The snapshot at the look's tier is compiled, coded and its state uniforms derived now; no GPU
    /// work happens before the host's `setup` and first frame.
    ///
    /// Range: any level, setting, checked look, palette and variety. Cost: one scene compile plus O(part vertices +
    /// Σ bed lengths + seeds + thorns). Deterministic.
    /// - Throws: the `StandingWaveGardenSceneError` of the scene cache when it refuses the setting or the tier.
    public init(level: StandingWaveGardenLevel, setting: GardenSetting, look: GardenLook, palette: GardenPalette,
                variety: GardenVariety = .neutral, reduceFlashing: Bool = false) throws {
        var cache: GardenSceneCache = GardenSceneCache(level: level)
        let first: GardenSceneSnapshot = try cache.snapshot(setting: setting, tier: look.tier)
        self.level = level
        self.setting = setting
        self.look = look
        self.palette = palette
        self.variety = variety
        self.reduceFlashing = reduceFlashing
        self.cache = cache
        self.snapshot = first
        self.states = GardenStateUniforms(snapshot: first, palette: palette, variety: variety)
        self.parts = LitPartDrawing<GardenLitKey>(label: "standing-wave-garden-lit") { classIndex in
            StandingWaveGardenShaders.programSource(classIndex: classIndex)
        }
        self.life = LitDrawingLifecycle<GardenLitKey, StandingWaveGardenGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        hand(first)
    }

    /// Replaces the drawn setting: requests the snapshot at the new setting and the look's tier, derives its state
    /// uniforms and hands the parts to the shared drawing; only parts whose mesh changed are coded again (the reshaped
    /// membranes, the moved walls, the seeds), and the next frame rebuilds only their renderers. A refusal sets
    /// `sceneReason` and keeps the previous picture. No GL call is made here.
    ///
    /// Range: any setting. Cost: one cached snapshot, O(changed part vertices + Σ bed lengths + seeds + thorns).
    /// Deterministic.
    public func update(setting: GardenSetting) {
        self.setting = setting
        refresh()
    }

    /// Replaces the look. Within the same quality tier only uniforms change; a new tier requests the snapshot at the
    /// new quality tier (only parts whose detail changed are coded and rebuilt). The glow of a wrapping effect scene
    /// follows through `apply(_:reduceFlashing:to:)` or `applyVaried(_:reduceFlashing:to:)`.
    ///
    /// Range: any checked look. Cost: O(1), or one cached snapshot. Deterministic.
    public func setLook(_ look: GardenLook) {
        let tierChanged: Bool = look.tier != self.look.tier
        self.look = look
        if tierChanged { refresh() }
    }

    /// Sets the beat of the next frame (research D5): the caller's frame index; any integer is reduced mod
    /// `look.beatPeriod` when drawn. A uniform only (nothing is rebuilt, no GL call).
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    public func setBeat(_ beat: Int) {
        self.beat = beat
    }

    /// Turns Reduce Motion on or off: while on, the drawn beat is 0 whatever `setBeat(_:)` was given, so two frames
    /// are bit-identical.
    ///
    /// Range: either value. Cost: O(1). Deterministic.
    public func setReduceMotion(_ on: Bool) {
        reduceMotion = on
    }

    /// Records the Reduce Flashing setting of the wrapping effect scene. Nothing is rebuilt.
    ///
    /// Range: either value. Cost: O(1). Deterministic.
    public func setReduceFlashing(_ reduceFlashing: Bool) {
        self.reduceFlashing = reduceFlashing
    }

    /// The beat a frame draws (internal; tests): 0 under Reduce Motion, else `beat` reduced into
    /// 0 … `look.beatPeriod` − 1. Cost: O(1). Deterministic.
    func drawnBeat() -> Int {
        reduceMotion ? 0 : TravellingWave.reducedBeat(beat, period: look.beatPeriod)
    }

    /// The standing pulse a frame writes as `u_pulse` (internal; tests): `GardenShading.pulse(look:variety:beat:)` at
    /// `drawnBeat()` (1 under Reduce Motion and on tier 3). Cost: O(1). Deterministic.
    func drawnPulse() -> Double {
        GardenShading.pulse(look: look, variety: variety, beat: drawnBeat())
    }

    /// Releases every GPU object the drawing holds (part, backdrop and retired renderers, the owned target, and the
    /// fallback's objects); the next frame rebuilds them from the CPU state. Objects of an ended context generation
    /// are only forgotten. Also run on the system's memory warning between `setup` and `teardown`. Idempotent.
    ///
    /// Cost: O(parts). Deterministic.
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
    }

    /// The renderer currently built for part (kind, index), or nil (internal; lets the tests prove which renderers an
    /// update keeps). Cost: O(1).
    func renderer(_ kind: GardenPartKind, _ index: Int) -> ShaderMeshRenderer? {
        parts.renderer(for: GardenLitKey(kind: kind, index: index))
    }

    /// The renderer currently built for the backdrop quad, or nil (internal; tests). Cost: O(1).
    var backdropRenderer: ShaderMeshRenderer? {
        parts.renderer(for: GardenLitKey.backdrop)
    }

    /// The program class part (`kind`, `index`) is drawn in (internal; tests); nil before the part was built.
    /// Cost: O(1).
    func programClass(_ kind: GardenPartKind, _ index: Int) -> Int? {
        parts.programClass(for: GardenLitKey(kind: kind, index: index))
    }

    // MARK: Effect scene

    /// The graph an `EffectScene` holds while its effects are bypassed (a look without glow): the shared
    /// `EffectGraphDescription.passThrough`.
    public static let passThroughGraph: EffectGraphDescription = EffectGraphDescription.passThrough

    /// The glow of `look` with its intensity scaled by `variety.glow` and capped at `GlowSetting.intensityCap` (1.5;
    /// FR-R03G1005-009), every other field kept (`GardenLook.scaledGlow(variety:)`, the shared
    /// `GlowSetting.scaled(by:softStartAbove:)`); nil when the look has no glow.
    ///
    /// Range: any look and variety. Cost: O(1). Deterministic.
    public static func glow(of look: GardenLook, variety: GardenVariety) -> GlowSetting? {
        look.scaledGlow(variety: variety)
    }

    /// The effect graph of `look` in `variety`: the graph of `glow(of:variety:)` (the emissive pass, plus the shared
    /// flash limit pass with half the intensity under Reduce Flashing), or `passThroughGraph` when the look has no
    /// glow. For a look of `GardenLookTable.standard` this equals `GardenLookTable.glowGraph(tier: look.tier,
    /// reduceFlashing:variety:)` or the pass-through graph at tier 3.
    ///
    /// Range: any look and variety. Cost: O(1). Deterministic.
    public static func graph(look: GardenLook, variety: GardenVariety = .neutral,
                             reduceFlashing: Bool) -> EffectGraphDescription {
        EffectScene.glowGraph(glow(of: look, variety: variety), reduceFlashing: reduceFlashing)
    }

    /// The lit drawing of `level` at `setting` with `look`, `palette` and `variety` wrapped in the shared
    /// `EffectScene` with the look's glow scaled by the glow variety (`EffectScene.glowWrapped` with
    /// `glow(of:variety:)`); `bypassEffects` is set when the look has no glow; the scene's own limiter stays off (the
    /// graph carries it under Reduce Flashing). The drawing is the scene's `content`.
    ///
    /// Range: as `init`. Cost: as `init`; GPU work starts at the host's `setup`. Deterministic.
    /// - Throws: what `init` throws.
    public static func effectScene(level: StandingWaveGardenLevel, setting: GardenSetting, look: GardenLook,
                                   palette: GardenPalette, variety: GardenVariety = .neutral,
                                   reduceFlashing: Bool) throws -> EffectScene {
        let lit: StandingWaveGardenLitDrawing = try StandingWaveGardenLitDrawing(level: level, setting: setting,
                                                                                 look: look, palette: palette,
                                                                                 variety: variety,
                                                                                 reduceFlashing: reduceFlashing)
        return EffectScene.glowWrapped(content: lit, glow: glow(of: look, variety: variety),
                                       reduceFlashing: reduceFlashing)
    }

    /// Switches `scene` to `look`, a governor step that keeps the level's glow variety: when its content is a
    /// `StandingWaveGardenLitDrawing`, that drawing's `setLook(_:)` and `setReduceFlashing(_:)`, then
    /// `EffectScene.applyGlow(glow(of: look, variety: drawing.variety), reduceFlashing:)` (the graph assigned only when
    /// it changes); another content gets the glow step with the neutral variety.
    ///
    /// Range: any look. Cost: O(1) plus what `setLook(_:)` costs. Deterministic.
    public static func applyVaried(_ look: GardenLook, reduceFlashing: Bool, to scene: EffectScene) {
        var variety: GardenVariety = .neutral
        if let lit = litDrawing(of: scene) {
            lit.setLook(look)
            lit.setReduceFlashing(reduceFlashing)
            variety = lit.variety
        }
        scene.applyGlow(glow(of: look, variety: variety), reduceFlashing: reduceFlashing)
    }

    // MARK: RenderScene

    /// What a lit frame draws (`LitPartRenderScene`): the handed snapshot. The `RenderScene` methods come from
    /// `LitPartRenderScene`: the black clear, the backdrop, then frame, walls, sockets, thorns, membranes and seeds
    /// with depth testing, then the colour blit; the flat drawing while falling back. Cost: O(1).
    public var litContent: GardenSceneSnapshot? { snapshot }

    // MARK: Codes

    /// A part's mesh with uv.x 0 on every vertex and uv.y kept (code 0). Cost: O(vertices). Deterministic.
    nonisolated static func neutral(_ mesh: Mesh) -> Mesh {
        VertexCode.uncoded(mesh)
    }

    /// The coded copy of `part` of `snapshot` by the shared per-part rule `GardenPartCodes.coded(_:snapshot:level:)`
    /// (so that it equals `GardenPartCodes.codedParts`); a wall (no copy) keeps its mesh; a refused part gets
    /// `neutral(_:)` and its failure text. Cost: O(part vertices). Deterministic.
    nonisolated static func code(_ part: GardenScenePart, snapshot: GardenSceneSnapshot,
                                 level: StandingWaveGardenLevel) -> CodedPart {
        do throws(GardenLookError) {
            let mesh: Mesh = try GardenPartCodes.coded(part, snapshot: snapshot, level: level) ?? part.mesh
            return CodedPart(source: part.mesh, mesh: mesh, failure: nil)
        } catch {
            return CodedPart(source: part.mesh, mesh: neutral(part.mesh), failure: "\(error)")
        }
    }

    /// The backdrop centre `u_centre` in framebuffer pixels: `centre` projected by `viewProjection` into a `width` ×
    /// `height` framebuffer (origin bottom left, as `gl_FragCoord`); the frame's centre when the point lies at or
    /// behind the eye. Cost: O(1). Deterministic.
    nonisolated static func backdropCentre(_ centre: Vec3, viewProjection: Mat4, width: Int,
                                           height: Int) -> SIMD2<Float> {
        RadialBackdropFrame.centre(centre, viewProjection: viewProjection, width: width, height: height)
    }

    /// Half the diagonal of a `width` × `height` framebuffer in pixels, `u_halfDiagonal`. Cost: O(1). Deterministic.
    nonisolated static func halfDiagonal(width: Int, height: Int) -> Float {
        RadialBackdropFrame.halfDiagonal(width: width, height: height)
    }

    // MARK: Snapshots

    /// Brings the handed snapshot to the requested setting and the look's tier; a refusal sets `sceneReason` and keeps
    /// the previous picture.
    private func refresh() {
        let next: GardenSceneSnapshot
        do {
            next = try cache.snapshot(setting: setting, tier: look.tier)
        } catch {
            sceneReason = "scene: \(error)"
            return
        }
        sceneReason = nil
        hand(next)
    }

    /// Test seam: hands `snapshot` as if the cache had produced it (codes its parts, derives its states, records
    /// `codeReason`); a later change of setting or tier asks the cache again. Cost: as one hand-over. No GL call.
    func useSnapshotForTesting(_ snapshot: GardenSceneSnapshot) {
        sceneReason = nil
        hand(snapshot)
    }

    /// Derives the state uniforms of the snapshot, codes the parts whose mesh changed, hands the coded copies in scene
    /// order and the backdrop quad last to the shared drawing, records `codeReason` and updates the fallback.
    /// No GL call.
    private func hand(_ snapshot: GardenSceneSnapshot) {
        states = GardenStateUniforms(snapshot: snapshot, palette: palette, variety: variety)
        let level: StandingWaveGardenLevel = self.level
        let pass: CodedPartCache<GardenLitKey>.Pass = codedParts.code(
            snapshot.parts,
            key: { (part: GardenScenePart) -> GardenLitKey in GardenLitKey(kind: part.kind, index: part.index) },
            source: { (part: GardenScenePart) -> Mesh in part.mesh },
            label: { (part: GardenScenePart) -> String in "\(part.kind.rawValue) \(part.index)" },
            coding: { (part: GardenScenePart) -> CodedPart in
                Self.code(part, snapshot: snapshot, level: level)
            })
        var list: [LitPart<GardenLitKey>] = []
        list.reserveCapacity(snapshot.parts.count + 1)
        for (part, entry) in zip(snapshot.parts, pass.entries) {
            list.append(LitPart(key: GardenLitKey(kind: part.kind, index: part.index), mesh: entry.mesh,
                                programClass: StandingWaveGardenShaders.program(of: part.kind)))
        }
        list.append(LitPart(key: GardenLitKey.backdrop, mesh: StandingWaveGardenShaders.backdropMesh,
                            programClass: StandingWaveGardenShaders.backdropProgram))
        codeReason = pass.failureReason
        self.snapshot = snapshot
        parts.update(list)
        fallback?.update(snapshot)
    }

    // MARK: Lit frame

    /// The flat drawing of the handed snapshot that the shared lifecycle sets up when the lit path fails
    /// (`LitPartRenderScene`). Cost: O(parts). Deterministic.
    public func unlitDrawing() -> StandingWaveGardenGeometryDrawing? {
        StandingWaveGardenGeometryDrawing(snapshot: snapshot)
    }

    /// Draws the backdrop and every part through the shared drawing in the program order with the per-draw uniforms:
    /// the look (with the solved factor, the seed size and the palette) on every draw; the backdrop with depth writes
    /// off, its centre (the projected bounds centre) and half diagonal; parts with depth writes on, camera, pulse, the
    /// placed and snagged flags and the counts; each membrane its bed's heights, bounds and mode dial flag; each wall
    /// its dial flag. Called by the shared lifecycle after it synced the parts (`LitPartRenderScene`).
    ///
    /// Cost: one draw per part plus the backdrop; O(97 + 24) uniform floats per membrane draw, O(24) per other part.
    /// Deterministic.
    /// - Throws: what the shared drawing's draw throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content snapshot: GardenSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let camera: OrbitCamera = self.camera ?? StandingWaveGardenSceneCompiler.camera(snapshot)
        let cameraFrame: LitCameraFrame = LitProgramUniforms.frame(camera, width: width, height: height)
        let centre: SIMD2<Float> = Self.backdropCentre(snapshot.boundsCentre,
                                                       viewProjection: cameraFrame.viewProjection,
                                                       width: width, height: height)
        let halfDiagonal: Float = Self.halfDiagonal(width: width, height: height)
        let look: GardenLook = self.look
        let pulse: Double = drawnPulse()
        let state: GardenStateUniforms = states
        try parts.draw(context: context, order: StandingWaveGardenShaders.programOrder) { key, classIndex, program in
            StandingWaveGardenShaders.setLookUniforms(program, look: look, states: state)
            if classIndex == StandingWaveGardenShaders.backdropProgram {
                // Behind every part: depth tested against the clear, never written (the shared draw restores the mask).
                vcglDepthMask(GLboolean(GL_FALSE))
                StandingWaveGardenShaders.setBackdropFrame(program, centre: centre, halfDiagonal: halfDiagonal)
                return
            }
            vcglDepthMask(GLboolean(GL_TRUE))
            StandingWaveGardenShaders.setCamera(program, mvp: cameraFrame.mvp, eye: cameraFrame.eye)
            StandingWaveGardenShaders.setPulse(program, pulse: pulse)
            StandingWaveGardenShaders.setStates(program, states: state)
            if classIndex == StandingWaveGardenShaders.membranesProgram {
                StandingWaveGardenShaders.setBed(program, states: state, bed: key.index)
            } else if classIndex == StandingWaveGardenShaders.wallsProgram {
                StandingWaveGardenShaders.setWall(program, states: state, wall: key.index)
            }
        }
    }
}

extension StandingWaveGardenLitDrawing: GlowLitScene {
    /// The shared glow setting of `look` with the neutral variety (`GlowLitScene`: `litDrawing(of:)` and
    /// `apply(_:reduceFlashing:to:)`, a governor step: the drawing's look, its Reduce Flashing record, the glow graph
    /// assigned only when it changes, `bypassEffects` and the scene's own limiter off). The level's glow variety is
    /// kept by `applyVaried(_:reduceFlashing:to:)`. Cost: O(1). Deterministic.
    public static func glow(of look: GardenLook) -> GlowSetting? {
        look.glow
    }
}

/// The lit drawing reports its fallback and sheds its GPU objects through the shared `LitEffectSlot`'s
/// `LitFallbackReporting`: it already has `fallbackReason` (the shared lit lifecycle's) and `releaseGPU()` (every lit,
/// retired and fallback GPU object, rebuilt from the CPU state on the next frame), both on the main actor, so the
/// conformance adds no member.
///
/// Cost: none added; the members' own costs (O(1) and O(parts)). Deterministic.
extension StandingWaveGardenLitDrawing: LitFallbackReporting {}
#endif
