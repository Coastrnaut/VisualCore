// PhasePrismLitDrawing — feature R03-G08-05 T-R03G0805-013 (agent C) (FR-R03G0805-001 … 004, 007, 009, 011;
// research D1 … D6; plan §Context lifecycle, §CPU renderer isolation; contracts/look.md §Phase Prism (iOS)). Draws one
// Phase Prism level at one setting lit through the shared keyed lit part drawing `LitPartDrawing<PrismLitKey>` of
// VisualCoreRendering: one `ShaderMeshRenderer` per part with its program class's program (`PhasePrismShaders`,
// `PP_PROGRAM` 0 frame, 1 cages, 2 chambers, 3 sources, 4 rings, 5 lights), plus one full-screen backdrop quad
// (program class 6), into the shared drawing's owned colour and depth target cleared black, opaque, depth test LESS,
// in the order backdrop (depth writes off), frame, cages, chambers, sources, rings, lights, then blitted to
// `context.framebuffer`. The camera is the given one, or `PhasePrismSceneCompiler.camera` of the drawn snapshot (as
// the flat drawing frames it) when none is given. The backdrop's centre `u_centre` is the projection of the
// snapshot's `boundsCentre` in framebuffer pixels and `u_halfDiagonal` half the framebuffer diagonal
// (`RadialBackdropFrame`), its colours the palette's gradient (`PrismLook.backdrop(_:)`). `effectScene(...)` wraps the
// drawing in the shared `EffectScene` with the look's glow (`EffectScene.glowWrapped`; for a look of
// `PrismLookTable.standard` its graph is `PrismLookTable.glowGraph(tier:reduceFlashing:)`).
//
// Snapshots and codes (research D1): the drawing owns a `PrismSceneCache` of the level (R03-G08-04) and asks it for
// the snapshot at the drawn setting and the look's quality tier. Each part is handed as its coded copy by the per-part
// rule `PrismPartCodes.coded(_:snapshot:level:)` (so that it equals `PrismPartCodes.codedParts`): lights with facet
// codes ÷ 64, rings ÷ 32, cages ÷ 16, chambers and sources with piece codes ÷ 8; the frame unchanged. A copy is kept
// per part key with the mesh it was made from (the shared `CodedPartCache`) and is made again only when that part's
// mesh changed, so a setting change codes only the lights, the turned chambers and the sources whose harmonic changed
// (the frame, rings and cages keep their copies), and the shared drawing rebuilds only those renderers.
//
// State (research D2): `PrismStateUniforms(snapshot:level:palette:)` is derived from every handed snapshot's records;
// per light draw the packet's 48 intensities `u_intensity` and its colour `u_packet` (the light's index is its
// packet), per source draw its colour, per chamber draw its dial `u_dial`, per rings draw the ring flags `u_rings`, per
// cages draw the cage flags `u_cages`, and on every draw the solved flag `u_solved` and the grid `u_layers`, `u_lanes`.
// The beat (`setBeat(_:)`, reduced mod the look's period; 0 under `setReduceMotion(true)`) is `u_beat`. A state change
// or a beat is a uniform only. Drawing reads the level, the setting and the snapshot only; it never changes a Core
// value, so the play fingerprint is untouched.
//
// Code failure (fail closed per part): a part the coding refuses is drawn lit with uv.x 0 on every vertex
// (`VertexCode.uncoded`: code 0, so a light draws metal, a ring dim, a cage dark, a chamber all glass and a source all
// emitter; never a false glow) and `codeReason` records why; every other part still draws lit and `fallbackReason`
// stays nil.
//
// GPU ownership is the shared drawing's: renderers belong to the context generation that made them, are built lazily
// on the first frame, after `releaseGPU()` (also run on the system's memory warning, observed from `setup` to
// `teardown`) and after a context loss; superseded renderers are retired (programs are shared per class) and the
// retire limit is the shared one (16).
//
// Fallback (fail closed): a renderer build that throws (program expansion, compile or link; a buffer), a draw that
// throws, or the setup seam sets `fallbackReason`, releases every lit GPU object and hands drawing to an owned
// `PhasePrismGeometryDrawing` (the R03-G08-04 flat drawing) set up on the same context, in the same frame; if that
// fails too it draws only the black clear. A new context (`setup`) drops the fallback and tries the lit path again. A
// snapshot the cache refuses at `init` is thrown; later refusals set `sceneReason` and keep the previous picture.
//
// Shared glue (CLAUDE.md rule 13): the drawing is a `LitPartRenderScene` and a `GlowLitScene`, so the forwarded
// switches and counters (`fallbackReason`, `fallback`, `gpuParts`, `partBuilds`, `programBuilds`, `retiredCount`,
// `failSetupForTesting`, `failAfterBuildsForTesting`), the `RenderScene` methods, `litDrawing(of:)` and
// `apply(_:reduceFlashing:to:)` come from those protocols' extensions.
#if os(iOS)
import CVisualCoreGL
import Foundation
import PhasePrismCore
import PhasePrismScene
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// A lit Phase Prism part's identity across snapshots: its kind and its index within the kind (internal; the key of
/// the shared lit part drawing and of the tests). A nil kind is the backdrop quad.
struct PrismLitKey: Hashable, Sendable {
    /// The part's kind; nil for the backdrop quad.
    let kind: PrismPartKind?
    /// The part's index: the chamber for chambers, the packet for sources and lights, 0 for the frame, rings, cages
    /// and the backdrop.
    let index: Int

    /// The key of the full-screen backdrop quad.
    static let backdrop: PrismLitKey = PrismLitKey(kind: nil, index: 0)
}

/// Draws a Phase Prism level at a setting lit by a `PrismLook` through the shared OpenGL ES path with depth testing
/// over a radial backdrop in the level's palette: packet-coloured beads glowing with each facet's exact intensity and
/// a shimmer travelling down the crystal, gold rings that blaze when their bead is full, red cages where a packet
/// lights a trap, frosted chamber glass whose film shows the dial, packet-coloured sources and lit steel for the frame
/// and marks, on the main thread; falls back to the flat drawing when a program cannot be built.
///
/// Cost per frame: one draw per part plus the backdrop quad, a clear and a blit. Rebuilds are lazy and limited to
/// changed parts; a look within the same tier, a beat or a state change sets uniforms only. Deterministic: the same
/// level, setting, look, palette, beat, camera, size and context give the same pixels; nothing reads time or
/// randomness.
@MainActor
public final class PhasePrismLitDrawing: LitPartRenderScene {
    /// One part's coded copy and the mesh it was made from (the shared `CodedPartCache` entry).
    typealias CodedPart = CodedPartCache<PrismLitKey>.Entry

    /// Why at least one part is drawn with code 0 (uv.x 0 on every vertex) instead of its codes, as "codes: <kind>
    /// <index>: <error>; …" in part order; nil while every part is coded. Set by every hand-over of a snapshot.
    public private(set) var codeReason: String?

    /// Why the scene cache refused the last requested snapshot (the previous picture is kept); nil while the drawn
    /// snapshot is the requested one.
    public private(set) var sceneReason: String?

    /// The camera of every frame; nil frames the drawn snapshot with `PhasePrismSceneCompiler.camera`. The flat
    /// fallback always uses `PhasePrismSceneCompiler.camera`.
    public var camera: OrbitCamera?

    /// The look whose uniforms and quality tier the next frame uses.
    public private(set) var look: PrismLook

    /// The palette whose backdrop the next frame draws (from the curriculum entry, `PrismPalette(name:)`).
    public let palette: PrismPalette

    /// The requested setting of the level.
    public private(set) var setting: PrismSetting

    /// The beat of the next frame as given to `setBeat(_:)` (any integer; reduced mod `look.beatPeriod` when drawn).
    public private(set) var beat: Int = 0

    /// Whether Reduce Motion holds the drawn beat at 0.
    public private(set) var reduceMotion: Bool = false

    /// Whether the effect scene around this drawing runs with Reduce Flashing (recorded for the presentation; the
    /// drawing's own pixels do not depend on it).
    public private(set) var reduceFlashing: Bool

    /// The snapshot handed to the shared drawing (the drawn setting at the look's tier). Cost: O(1).
    public private(set) var snapshot: PrismSceneSnapshot

    /// The state uniforms of the drawn snapshot (`PrismStateUniforms(snapshot:level:palette:)`). Cost: O(1).
    public private(set) var states: PrismStateUniforms

    /// The shared lit lifecycle (`LitPartRenderScene`): `fallbackReason`, the flat `fallback`, `gpuParts` (the
    /// backdrop quad included), the build counters (the parts are built in snapshot order, the backdrop quad last;
    /// `programBuilds` counts the six part classes and the backdrop in use) and the seams. Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<PhasePrismGeometryDrawing> { life }

    /// The shared per-key cache of coded part copies: a part is coded again only when its mesh changed.
    private var codedParts: CodedPartCache<PrismLitKey> = CodedPartCache<PrismLitKey>()
    /// The coded copies of the drawn snapshot by part key (internal; tests).
    var coded: [PrismLitKey: CodedPart] { codedParts.entries }
    /// The number of coded copies made since creation (internal; tests prove that only changed parts are coded).
    var codings: Int { codedParts.codings }

    private let level: PhasePrismLevel
    private var cache: PrismSceneCache
    private let parts: LitPartDrawing<PrismLitKey>
    /// The shared lit drawing lifecycle: setup, render with the flat fallback, teardown (`litLifecycle`).
    private let life: LitDrawingLifecycle<PrismLitKey, PhasePrismGeometryDrawing>

    /// A lit drawing of `level` at `setting` with `look` over the backdrop of `palette`; `reduceFlashing` is recorded
    /// for the presentation. The snapshot at the look's tier is compiled, coded and its state uniforms derived now; no
    /// GPU work happens before the host's `setup` and first frame. Cost: one scene compile plus O(part vertices +
    /// facets + rings + cages).
    /// - Throws: the `PhasePrismSceneError` of the scene cache when it refuses the setting or the tier.
    public init(level: PhasePrismLevel, setting: PrismSetting, look: PrismLook, palette: PrismPalette,
                reduceFlashing: Bool = false) throws {
        var cache: PrismSceneCache = PrismSceneCache(level: level)
        let first: PrismSceneSnapshot = try cache.snapshot(setting: setting, tier: look.tier)
        self.level = level
        self.setting = setting
        self.look = look
        self.palette = palette
        self.reduceFlashing = reduceFlashing
        self.cache = cache
        self.snapshot = first
        self.states = PrismStateUniforms(snapshot: first, level: level, palette: palette)
        self.parts = LitPartDrawing<PrismLitKey>(label: "phase-prism-lit") { classIndex in
            PhasePrismShaders.programSource(classIndex: classIndex)
        }
        self.life = LitDrawingLifecycle<PrismLitKey, PhasePrismGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        hand(first)
    }

    /// Replaces the drawn setting: requests the snapshot at the new setting and the look's tier, derives its state
    /// uniforms and hands the parts to the shared drawing; only parts whose mesh changed are coded again (lights,
    /// turned chambers, sources whose harmonic changed), and the next frame rebuilds only their renderers. A refusal
    /// sets `sceneReason` and keeps the previous picture. No GL call is made here. Cost: one cached snapshot,
    /// O(changed part vertices + facets + rings + cages).
    public func update(setting: PrismSetting) {
        self.setting = setting
        refresh()
    }

    /// Replaces the look. Within the same quality tier only uniforms change; a new tier requests the snapshot at the
    /// new quality tier (only parts whose detail changed are coded and rebuilt). Cost: O(1), or one cached snapshot.
    public func setLook(_ look: PrismLook) {
        let tierChanged: Bool = look.tier != self.look.tier
        self.look = look
        if tierChanged { refresh() }
    }

    /// Sets the beat of the next frame (research D4): the caller's frame index; any integer is reduced mod
    /// `look.beatPeriod` when drawn. A uniform only (nothing is rebuilt, no GL call). Cost: O(1). Deterministic.
    public func setBeat(_ beat: Int) {
        self.beat = beat
    }

    /// Turns Reduce Motion on or off: while on, the drawn beat is 0 whatever `setBeat(_:)` was given, so two frames
    /// are bit-identical. Cost: O(1). Deterministic.
    public func setReduceMotion(_ on: Bool) {
        reduceMotion = on
    }

    /// Records the Reduce Flashing setting of the wrapping effect scene. Nothing is rebuilt. Cost: O(1).
    public func setReduceFlashing(_ reduceFlashing: Bool) {
        self.reduceFlashing = reduceFlashing
    }

    /// The beat a frame writes as `u_beat` (internal; tests): 0 under Reduce Motion, else `beat` reduced into
    /// 0 … `look.beatPeriod` − 1. Cost: O(1). Deterministic.
    func drawnBeat() -> Int {
        reduceMotion ? 0 : TravellingWave.reducedBeat(beat, period: look.beatPeriod)
    }

    /// Releases every GPU object the drawing holds (part, backdrop and retired renderers, the owned target, and the
    /// fallback's objects); the next frame rebuilds them from the CPU state. Objects of an ended context generation
    /// are only forgotten. Also run on the system's memory warning between `setup` and `teardown`. Idempotent.
    /// Cost: O(parts).
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
    }

    /// The renderer currently built for part (kind, index), or nil (internal; lets the tests prove which renderers an
    /// update keeps). Cost: O(1).
    func renderer(_ kind: PrismPartKind, _ index: Int) -> ShaderMeshRenderer? {
        parts.renderer(for: PrismLitKey(kind: kind, index: index))
    }

    /// The renderer currently built for the backdrop quad, or nil (internal; tests). Cost: O(1).
    var backdropRenderer: ShaderMeshRenderer? {
        parts.renderer(for: PrismLitKey.backdrop)
    }

    /// The program class part (`kind`, `index`) is drawn in (internal; tests); nil before the part was built.
    /// Cost: O(1).
    func programClass(_ kind: PrismPartKind, _ index: Int) -> Int? {
        parts.programClass(for: PrismLitKey(kind: kind, index: index))
    }

    // MARK: Effect scene

    /// The graph an `EffectScene` holds while its effects are bypassed (a look without glow): the shared
    /// `EffectGraphDescription.passThrough`.
    public static let passThroughGraph: EffectGraphDescription = EffectGraphDescription.passThrough

    /// The effect graph of `look`: its glow setting's graph (the emissive pass, plus the shared flash limit pass with
    /// half the intensity under Reduce Flashing), or `passThroughGraph` when the look has no glow. For a look of
    /// `PrismLookTable.standard` this equals `PrismLookTable.glowGraph(tier: look.tier, reduceFlashing:)` or the
    /// pass-through graph at tier 3. Cost: O(1). Deterministic.
    public static func graph(look: PrismLook, reduceFlashing: Bool) -> EffectGraphDescription {
        EffectScene.glowGraph(look.glow, reduceFlashing: reduceFlashing)
    }

    /// The lit drawing of `level` at `setting` with `look` and `palette` wrapped in the shared `EffectScene` with the
    /// look's glow graph (`EffectScene.glowWrapped`); `bypassEffects` is set when the look has no glow; the scene's
    /// own limiter stays off (the graph carries it under Reduce Flashing). The drawing is the scene's `content`.
    /// Cost: as `init`; GPU work starts at the host's `setup`.
    /// - Throws: what `init` throws.
    public static func effectScene(level: PhasePrismLevel, setting: PrismSetting, look: PrismLook,
                                   palette: PrismPalette, reduceFlashing: Bool) throws -> EffectScene {
        let lit: PhasePrismLitDrawing = try PhasePrismLitDrawing(level: level, setting: setting, look: look,
                                                                 palette: palette, reduceFlashing: reduceFlashing)
        return EffectScene.glowWrapped(content: lit, glow: look.glow, reduceFlashing: reduceFlashing)
    }

    // MARK: RenderScene

    /// What a lit frame draws (`LitPartRenderScene`): the handed snapshot. The `RenderScene` methods come from
    /// `LitPartRenderScene`: the black clear, the backdrop, then frame, cages, chambers, sources, rings and lights
    /// with depth testing, then the colour blit; the flat drawing while falling back. Cost: O(1).
    public var litContent: PrismSceneSnapshot? { snapshot }

    // MARK: Codes

    /// A part's mesh with uv.x 0 on every vertex and uv.y kept (code 0). Cost: O(vertices). Deterministic.
    nonisolated static func neutral(_ mesh: Mesh) -> Mesh {
        VertexCode.uncoded(mesh)
    }

    /// The coded copy of `part` of `snapshot` by the shared per-part rule `PrismPartCodes.coded(_:snapshot:level:)`
    /// (so that it equals `PrismPartCodes.codedParts`); the frame (no copy) keeps its mesh; a refused part gets
    /// `neutral(_:)` and its failure text. Cost: O(part vertices). Deterministic.
    nonisolated static func code(_ part: PrismScenePart, snapshot: PrismSceneSnapshot,
                                 level: PhasePrismLevel) -> CodedPart {
        do throws(PrismLookError) {
            let mesh: Mesh = try PrismPartCodes.coded(part, snapshot: snapshot, level: level) ?? part.mesh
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
        let next: PrismSceneSnapshot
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
    func useSnapshotForTesting(_ snapshot: PrismSceneSnapshot) {
        sceneReason = nil
        hand(snapshot)
    }

    /// Derives the state uniforms of the snapshot, codes the parts whose mesh changed, hands the coded copies in scene
    /// order and the backdrop quad last to the shared drawing, records `codeReason` and updates the fallback.
    /// No GL call.
    private func hand(_ snapshot: PrismSceneSnapshot) {
        states = PrismStateUniforms(snapshot: snapshot, level: level, palette: palette)
        let level: PhasePrismLevel = self.level
        let pass: CodedPartCache<PrismLitKey>.Pass = codedParts.code(
            snapshot.parts,
            key: { (part: PrismScenePart) -> PrismLitKey in PrismLitKey(kind: part.kind, index: part.index) },
            source: { (part: PrismScenePart) -> Mesh in part.mesh },
            label: { (part: PrismScenePart) -> String in "\(part.kind.rawValue) \(part.index)" },
            coding: { (part: PrismScenePart) -> CodedPart in
                Self.code(part, snapshot: snapshot, level: level)
            })
        var list: [LitPart<PrismLitKey>] = []
        list.reserveCapacity(snapshot.parts.count + 1)
        for (part, entry) in zip(snapshot.parts, pass.entries) {
            list.append(LitPart(key: PrismLitKey(kind: part.kind, index: part.index), mesh: entry.mesh,
                                programClass: PhasePrismShaders.program(of: part.kind)))
        }
        list.append(LitPart(key: PrismLitKey.backdrop, mesh: PhasePrismShaders.backdropMesh,
                            programClass: PhasePrismShaders.backdropProgram))
        codeReason = pass.failureReason
        self.snapshot = snapshot
        parts.update(list)
        fallback?.update(snapshot)
    }

    // MARK: Lit frame

    /// The flat drawing of the handed snapshot that the shared lifecycle sets up when the lit path fails
    /// (`LitPartRenderScene`).
    public func unlitDrawing() -> PhasePrismGeometryDrawing? {
        PhasePrismGeometryDrawing(snapshot: snapshot)
    }

    /// Draws the backdrop and every part through the shared drawing in the program order with the per-draw uniforms:
    /// the look and the solved flag on every draw; the backdrop with depth writes off, its centre and half diagonal;
    /// parts with depth writes on, camera, beat and grid; the cages their flags, each chamber its dial, each source its
    /// packet's colour, the rings their flags, each light its packet's colour and 48 intensities. Called by the shared
    /// lifecycle after it synced the parts (`LitPartRenderScene`).
    /// - Throws: what the shared drawing's draw throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content snapshot: PrismSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let camera: OrbitCamera = self.camera ?? PhasePrismSceneCompiler.camera(snapshot)
        let cameraFrame: LitCameraFrame = LitProgramUniforms.frame(camera, width: width, height: height)
        let centre: SIMD2<Float> = Self.backdropCentre(snapshot.boundsCentre,
                                                       viewProjection: cameraFrame.viewProjection,
                                                       width: width, height: height)
        let halfDiagonal: Float = Self.halfDiagonal(width: width, height: height)
        let look: PrismLook = self.look
        let palette: PrismPalette = self.palette
        let beat: Int = drawnBeat()
        let state: PrismStateUniforms = states
        let layers: Int = level.layers, lanes: Int = level.lanes
        try parts.draw(context: context, order: PhasePrismShaders.programOrder) { key, classIndex, program in
            PhasePrismShaders.setLookUniforms(program, look: look, states: state, palette: palette)
            if classIndex == PhasePrismShaders.backdropProgram {
                // Behind every part: depth tested against the clear, never written (the shared draw restores the mask).
                vcglDepthMask(GLboolean(GL_FALSE))
                PhasePrismShaders.setBackdropFrame(program, centre: centre, halfDiagonal: halfDiagonal)
                return
            }
            vcglDepthMask(GLboolean(GL_TRUE))
            PhasePrismShaders.setCamera(program, mvp: cameraFrame.mvp, eye: cameraFrame.eye)
            PhasePrismShaders.setBeat(program, beat: beat, look: look)
            PhasePrismShaders.setGrid(program, layers: layers, lanes: lanes)
            switch classIndex {
            case PhasePrismShaders.cagesProgram:
                PhasePrismShaders.setCages(program, flags: state.cages)
            case PhasePrismShaders.chambersProgram:
                let chamber: Int = key.index
                let dial: Float = state.dials.indices.contains(chamber) ? state.dials[chamber] : 0
                PhasePrismShaders.setDial(program, dial: dial.isFinite ? Int(dial.rounded()) : 0)
            case PhasePrismShaders.sourcesProgram:
                PhasePrismShaders.setPacket(program, look: look, packet: key.index)
            case PhasePrismShaders.ringsProgram:
                PhasePrismShaders.setRings(program, flags: state.rings)
            case PhasePrismShaders.lightsProgram:
                let packet: Int = key.index
                PhasePrismShaders.setPacket(program, look: look, packet: packet)
                let values: [Float] = state.intensities.indices.contains(packet) ? state.intensities[packet] : []
                PhasePrismShaders.setIntensities(program, values: values)
            default:
                break
            }
        }
    }
}

extension PhasePrismLitDrawing: GlowLitScene {
    /// The shared glow setting of `look` (`GlowLitScene`: `litDrawing(of:)` and `apply(_:reduceFlashing:to:)`, a
    /// governor step: the drawing's look, its Reduce Flashing record, the glow graph assigned only when it changes,
    /// `bypassEffects` and the scene's own limiter off). Cost: O(1).
    public static func glow(of look: PrismLook) -> GlowSetting? {
        look.glow
    }
}

/// The lit drawing reports its fallback and sheds its GPU objects through the shared `LitEffectSlot`'s
/// `LitFallbackReporting`: it already has `fallbackReason` (the shared lit lifecycle's) and `releaseGPU()` (every lit,
/// retired and fallback GPU object, rebuilt from the CPU state on the next frame), both on the main actor, so the
/// conformance adds no member.
///
/// Cost: none added; the members' own costs (O(1) and O(parts)). Deterministic.
extension PhasePrismLitDrawing: LitFallbackReporting {}
#endif
