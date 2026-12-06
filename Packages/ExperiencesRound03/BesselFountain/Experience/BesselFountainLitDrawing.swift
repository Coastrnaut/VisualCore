// BesselFountainLitDrawing — feature R03-G07-05 T-R03G0705-017 (agent E) (FR-R03G0705-001 … 004, 007, 009, 011;
// research D2, D3, D4, D6, D9, D10; data-model.md §State transitions; plan §Context lifecycle, §CPU renderer
// isolation; contracts/look.md §Bessel Fountain (iOS)). Draws one Bessel Fountain level at one setting lit through
// the shared keyed lit part drawing `LitPartDrawing<FountainLitKey>` of VisualCoreRendering: one `ShaderMeshRenderer`
// per part with its program class's program (`BesselFountainShaders`, `BF_PROGRAM` 0 rim, 1 emitter, 2 pump,
// 3 crowns, 4 lids, 5 sheet), plus one full-screen backdrop quad (program class 6), into the shared drawing's owned
// colour and depth target cleared black, opaque, depth test LESS, in the order backdrop (depth writes off), rim,
// emitters, pump, crowns, lids, sheet, then blitted to `context.framebuffer`. The camera is the given one, or
// `BesselFountainSceneCompiler.camera` of the drawn snapshot (as the flat drawing frames it) when none is given. The
// backdrop's centre `u_centre` is the projection of the snapshot's `boundsCentre` in framebuffer pixels and
// `u_halfDiagonal` half the framebuffer diagonal (`RadialBackdropFrame`, research D9). `effectScene(...)` wraps the
// drawing in the shared `EffectScene` with the look's glow (`EffectScene.glowWrapped`; for a look of
// `FountainLookTable.standard` its graph is `FountainLookTable.glowGraph(tier:reduceFlashing:)`).
//
// Snapshots and codes (research D3, D10): the drawing owns a `FountainSceneCache` of the level (R03-G07-04) and asks it
// for the snapshot at the drawn setting and the look's quality tier. Each part is handed as its lit copy by the
// per-part rule `FountainPartCodes.coded(_:level:setting:detail:)` (so that it equals `FountainPartCodes.codedParts`):
// the sheet as its height-ramped copy, the crowns with crown codes ÷ 32, the lids with slab codes ÷ 16, each emitter
// with stand and bead codes ÷ 16, the pump with tile codes ÷ 16; the rim unchanged. A copy is kept per part key with
// the mesh it was made from (the shared `CodedPartCache`) and is made again only when that part's mesh changed, so a
// setting change codes only the sheet, the emitters whose term changed and, when the pump use changed, the pump (the
// rim, crowns and lids keep their copies), and the shared drawing rebuilds only those renderers.
//
// State (research D4, D6): `FountainStateUniforms(level:setting:)` is derived once per drawn setting from the judge;
// the crown flags `u_crowns` are written per crowns draw, the slab flags `u_lids` per lids draw, the pump use `u_pump`
// per pump draw, each emitter's (mode count, level sign) `u_emitter` per emitter draw (its slot is the part index),
// and the applied rising gain in `u_glow` per sheet draw; the beat (`setBeat(_:)`, reduced mod the look's period; 0
// under `setReduceMotion(true)`) is `u_beat`. A state change or a beat is a uniform only. Drawing reads the level and
// the setting only; it never changes a Core value.
//
// Code failure (fail closed per part): a part the coding refuses is drawn lit with uv.x 0 on every vertex
// (`VertexCode.uncoded`: code 0, so a stand or tile draws metal, a crown dim, a slab clear and the sheet at ramp 0)
// and `codeReason` records why; every other part still draws lit and `fallbackReason` stays nil.
//
// GPU ownership is the shared drawing's: renderers belong to the context generation that made them, are built lazily
// on the first frame, after `releaseGPU()` (also run on the system's memory warning, observed from `setup` to
// `teardown`) and after a context loss; superseded renderers are retired (programs are shared per class) and the
// retire limit is the shared one (16).
//
// Fallback (fail closed): a renderer build that throws (program expansion, compile or link; a buffer), a draw that
// throws, or the setup seam sets `fallbackReason`, releases every lit GPU object and hands drawing to an owned
// `BesselFountainGeometryDrawing` (the R03-G07-04 flat drawing) set up on the same context, in the same frame; if that
// fails too it draws only the black clear. A new context (`setup`) drops the fallback and tries the lit path again. A
// snapshot the cache refuses sets `sceneReason` and keeps the previous picture (the black clear when none).
//
// Shared glue (CLAUDE.md rule 13): the drawing is a `LitPartRenderScene` and a `GlowLitScene`, so the forwarded
// switches and counters (`fallbackReason`, `fallback`, `gpuParts`, `partBuilds`, `programBuilds`, `retiredCount`,
// `failSetupForTesting`, `failAfterBuildsForTesting`), the `RenderScene` methods, `litDrawing(of:)` and
// `apply(_:reduceFlashing:to:)` come from those protocols' extensions.
#if os(iOS)
import BesselFountainCore
import BesselFountainScene
import CVisualCoreGL
import Foundation
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// A lit Bessel Fountain part's identity across snapshots: its kind and its index within the kind (internal; the key
/// of the shared lit part drawing and of the tests). A nil kind is the backdrop quad.
struct FountainLitKey: Hashable, Sendable {
    /// The part's kind; nil for the backdrop quad.
    let kind: FountainPartKind?
    /// The part's index: the slot for an emitter, 0 for the basin, the fountain, the crowns, the lids, the pump and the
    /// backdrop.
    let index: Int

    /// The key of the full-screen backdrop quad.
    static let backdrop: FountainLitKey = FountainLitKey(kind: nil, index: 0)
}

/// Draws a Bessel Fountain level at a setting lit by a `FountainLook` through the shared OpenGL ES path with depth
/// testing over a radial backdrop: a sheet of liquid light glowing with its height and rippling outward, gold crowns
/// that light when passed, frosted lid slabs that turn amber when touched, emitter beads coloured by mode and level
/// sign, a pump gauge whose used tiles glow amber and lit metal for the rim and stands, on the main thread; falls back
/// to the flat drawing when a program cannot be built.
///
/// Cost per frame: one draw per part plus the backdrop quad, a clear and a blit. Rebuilds are lazy and limited to
/// changed parts; a look within the same tier, a beat or a state change sets uniforms only. Deterministic: the same
/// level, setting, look, beat, camera, size and context give the same pixels; nothing reads time or randomness.
@MainActor
public final class BesselFountainLitDrawing: LitPartRenderScene {
    /// One part's lit copy and the mesh it was made from (the shared `CodedPartCache` entry).
    typealias CodedPart = CodedPartCache<FountainLitKey>.Entry

    /// Why at least one part is drawn with code 0 (uv.x 0 on every vertex) instead of its codes or ramp, as "codes:
    /// <kind> <index>: <error>; …" in part order; nil while every part is coded. Set by every hand-over of a snapshot.
    public private(set) var codeReason: String?

    /// Why the scene cache refused the last requested snapshot (the previous picture, or the black clear, is kept);
    /// nil while the drawn snapshot is the requested one.
    public private(set) var sceneReason: String?

    /// The camera of every frame; nil frames the drawn snapshot with `BesselFountainSceneCompiler.camera`. The flat
    /// fallback always uses `BesselFountainSceneCompiler.camera`.
    public var camera: OrbitCamera?

    /// The look whose uniforms and quality tier the next frame uses.
    public private(set) var look: FountainLook

    /// The requested setting of the level (one term per slot).
    public private(set) var setting: FountainSetting

    /// The beat of the next frame as given to `setBeat(_:)` (any integer; reduced mod `look.beatPeriod` when drawn).
    public private(set) var beat: Int = 0

    /// Whether Reduce Motion holds the drawn beat at 0.
    public private(set) var reduceMotion: Bool = false

    /// Whether the effect scene around this drawing runs with Reduce Flashing (recorded for the presentation; the
    /// drawing's own pixels do not depend on it).
    public private(set) var reduceFlashing: Bool

    /// The shared lit lifecycle (`LitPartRenderScene`): `fallbackReason`, the flat `fallback`, `gpuParts` (the
    /// backdrop quad included), the build counters (the parts are built in snapshot order, the backdrop quad last;
    /// `programBuilds` counts the six part classes and the backdrop in use) and the seams. Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<BesselFountainGeometryDrawing> { life }

    /// The snapshot handed to the shared drawing, or nil before the first accepted snapshot (internal; tests).
    private(set) var snapshot: FountainSceneSnapshot?
    /// The state uniforms of the drawn setting (internal; tests).
    private(set) var stateUniforms: FountainStateUniforms
    /// The basin's outer radius `u_reach` of the level (internal; tests).
    let reach: Double
    /// The shared per-key cache of lit part copies: a part is coded again only when its mesh changed.
    private var codedParts: CodedPartCache<FountainLitKey> = CodedPartCache<FountainLitKey>()
    /// The lit copies of the drawn snapshot by part key (internal; tests).
    var coded: [FountainLitKey: CodedPart] { codedParts.entries }
    /// The number of lit copies made since creation (internal; tests prove that only changed parts are coded).
    var codings: Int { codedParts.codings }

    private let level: BesselFountainLevel
    private var cache: FountainSceneCache
    private var stateSetting: FountainSetting
    private let parts: LitPartDrawing<FountainLitKey>
    /// The shared lit drawing lifecycle: setup, render with the flat fallback, teardown (`litLifecycle`).
    private let life: LitDrawingLifecycle<FountainLitKey, BesselFountainGeometryDrawing>

    /// A lit drawing of `level` at `setting` with `look`; `reduceFlashing` is recorded for the presentation. The state
    /// uniforms are derived and the snapshot at the look's tier is compiled and coded now; no GPU work happens before
    /// the host's `setup` and first frame. A setting the compiler refuses sets `sceneReason` (the drawing then shows
    /// the black clear). Cost: one scene compile plus O(part vertices + crowns + lids + slots).
    public init(level: BesselFountainLevel, setting: FountainSetting, look: FountainLook,
                reduceFlashing: Bool = false) {
        self.level = level
        self.setting = setting
        self.look = look
        self.reduceFlashing = reduceFlashing
        self.cache = FountainSceneCache(level: level)
        self.stateUniforms = FountainStateUniforms(level: level, setting: setting)
        self.stateSetting = setting
        self.reach = BesselFountainShaders.rippleReach(level: level)
        self.parts = LitPartDrawing<FountainLitKey>(label: "bessel-fountain-lit") { classIndex in
            BesselFountainShaders.programSource(classIndex: classIndex)
        }
        self.life = LitDrawingLifecycle<FountainLitKey, BesselFountainGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        refresh()
    }

    /// Replaces the drawn setting: requests the snapshot at the new setting and the look's tier, derives the state
    /// uniforms of the new setting and hands the parts to the shared drawing; only parts whose mesh changed are coded
    /// again (the sheet, changed emitters, the pump when its use changed), and the next frame rebuilds only their
    /// renderers. No GL call is made here. Cost: one cached snapshot, O(changed part vertices + crowns + lids + slots).
    public func update(setting: FountainSetting) {
        self.setting = setting
        refresh()
    }

    /// Replaces the look. Within the same quality tier only uniforms change; a new tier requests the snapshot at the
    /// new quality tier (only parts whose detail changed are coded and rebuilt). Cost: O(1), or one cached snapshot.
    public func setLook(_ look: FountainLook) {
        let tierChanged: Bool = look.tier != self.look.tier
        self.look = look
        if tierChanged { refresh() }
    }

    /// Sets the beat of the next frame (research D6): the caller's frame index modulo the beat period; any integer is
    /// reduced mod `look.beatPeriod` when drawn. A uniform only (nothing is rebuilt, no GL call). Cost: O(1).
    /// Deterministic.
    public func setBeat(_ beat: Int) {
        self.beat = beat
    }

    /// Turns Reduce Motion on or off: while on, the drawn beat is 0 whatever `setBeat(_:)` was given, so two frames are
    /// bit-identical. Cost: O(1). Deterministic.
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
    /// fallback's objects); the next frame rebuilds them from the CPU state. Objects of an ended context generation are
    /// only forgotten. Also run on the system's memory warning between `setup` and `teardown`. Idempotent.
    /// Cost: O(parts).
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
    }

    /// The renderer currently built for part (kind, index), or nil (internal; lets the tests prove which renderers an
    /// update keeps). Cost: O(1).
    func renderer(_ kind: FountainPartKind, _ index: Int) -> ShaderMeshRenderer? {
        parts.renderer(for: FountainLitKey(kind: kind, index: index))
    }

    /// The renderer currently built for the backdrop quad, or nil (internal; tests). Cost: O(1).
    var backdropRenderer: ShaderMeshRenderer? {
        parts.renderer(for: FountainLitKey.backdrop)
    }

    /// The program class part (`kind`, `index`) is drawn in (internal; tests); nil before the part was built.
    /// Cost: O(1).
    func programClass(_ kind: FountainPartKind, _ index: Int) -> Int? {
        parts.programClass(for: FountainLitKey(kind: kind, index: index))
    }

    // MARK: Effect scene

    /// The graph an `EffectScene` holds while its effects are bypassed (a look without glow): the shared
    /// `EffectGraphDescription.passThrough`.
    public static let passThroughGraph: EffectGraphDescription = EffectGraphDescription.passThrough

    /// The effect graph of `look`: its glow setting's `graph(reduceFlashing:)` (the emissive pass, plus the shared
    /// flash limit pass with half the intensity under Reduce Flashing), or `passThroughGraph` when the look has no
    /// glow. For a look of `FountainLookTable.standard` this equals `FountainLookTable.glowGraph(tier: look.tier,
    /// reduceFlashing:)` or the pass-through graph at tier 3. Cost: O(1). Deterministic.
    public static func graph(look: FountainLook, reduceFlashing: Bool) -> EffectGraphDescription {
        EffectScene.glowGraph(look.glow, reduceFlashing: reduceFlashing)
    }

    /// The lit drawing of `level` at `setting` with `look` wrapped in the shared `EffectScene` with the look's glow
    /// graph (`EffectScene.glowWrapped`); `bypassEffects` is set when the look has no glow; the scene's own limiter
    /// stays off (the graph carries it under Reduce Flashing). The drawing is the scene's `content`.
    /// Cost: as `init`; GPU work starts at the host's `setup`.
    public static func effectScene(level: BesselFountainLevel, setting: FountainSetting, look: FountainLook,
                                   reduceFlashing: Bool) -> EffectScene {
        let lit: BesselFountainLitDrawing = BesselFountainLitDrawing(level: level, setting: setting, look: look,
                                                                     reduceFlashing: reduceFlashing)
        return EffectScene.glowWrapped(content: lit, glow: look.glow, reduceFlashing: reduceFlashing)
    }

    // MARK: RenderScene

    /// What a lit frame draws (`LitPartRenderScene`): the handed snapshot; nil before the first accepted snapshot (the
    /// black clear draws). The `RenderScene` methods come from `LitPartRenderScene`: the black clear, the backdrop,
    /// then rim, emitters, pump, crowns, lids and sheet with depth testing, then the colour blit; the flat drawing
    /// while falling back. Cost: O(1).
    public var litContent: FountainSceneSnapshot? { snapshot }

    // MARK: Codes

    /// A part's mesh with uv.x 0 on every vertex and uv.y kept (code 0, ramp 0). Cost: O(vertices). Deterministic.
    nonisolated static func neutral(_ mesh: Mesh) -> Mesh {
        VertexCode.uncoded(mesh)
    }

    /// The lit copy of `part` at detail row `detail` by the shared per-part rule `FountainPartCodes.coded(_:level:
    /// setting:detail:)` (so that it equals `FountainPartCodes.codedParts`); the rim (no copy) keeps its mesh; a
    /// refused part gets `neutral(_:)` and its failure text. Cost: O(part vertices). Deterministic.
    nonisolated static func code(_ part: FountainScenePart, level: BesselFountainLevel, setting: FountainSetting,
                                 detail: FountainSceneDetail) -> CodedPart {
        do throws(FountainLookError) {
            let mesh: Mesh = try FountainPartCodes.coded(part, level: level, setting: setting, detail: detail)
                ?? part.mesh
            return CodedPart(source: part.mesh, mesh: mesh, failure: nil)
        } catch {
            return CodedPart(source: part.mesh, mesh: neutral(part.mesh), failure: "\(error)")
        }
    }

    /// The backdrop centre `u_centre` in framebuffer pixels: `centre` projected by `viewProjection` into a `width` ×
    /// `height` framebuffer (origin bottom left, as `gl_FragCoord`); the frame's centre when the point lies at or
    /// behind the eye (clip w ≤ 1e-9). Cost: O(1). Deterministic.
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
        let next: FountainSceneSnapshot
        do {
            next = try cache.snapshot(setting: setting, tier: look.tier)
        } catch {
            sceneReason = "scene: \(error)"
            return
        }
        sceneReason = nil
        hand(next)
    }

    /// Test seam: hands `snapshot` as if the cache had produced it (codes its parts, records `codeReason`); a later
    /// change of setting or tier asks the cache again. Cost: as one hand-over. No GL call.
    func useSnapshotForTesting(_ snapshot: FountainSceneSnapshot) {
        sceneReason = nil
        hand(snapshot)
    }

    /// Derives the state uniforms of the snapshot's setting (when it changed), codes the parts whose mesh changed,
    /// hands the lit copies in scene order and the backdrop quad last to the shared drawing, records `codeReason` and
    /// updates the fallback. No GL call.
    private func hand(_ snapshot: FountainSceneSnapshot) {
        if snapshot.setting != stateSetting {
            stateUniforms = FountainStateUniforms(level: level, setting: snapshot.setting)
            stateSetting = snapshot.setting
        }
        let rows: [FountainSceneDetail] = FountainSceneDetail.table
        let detail: FountainSceneDetail = rows[min(max(snapshot.detailTier, 0), rows.count - 1)]
        let level: BesselFountainLevel = self.level
        let setting: FountainSetting = snapshot.setting
        let pass: CodedPartCache<FountainLitKey>.Pass = codedParts.code(
            snapshot.parts,
            key: { (part: FountainScenePart) -> FountainLitKey in FountainLitKey(kind: part.kind, index: part.index) },
            source: { (part: FountainScenePart) -> Mesh in part.mesh },
            label: { (part: FountainScenePart) -> String in "\(part.kind.rawValue) \(part.index)" },
            coding: { (part: FountainScenePart) -> CodedPart in
                Self.code(part, level: level, setting: setting, detail: detail)
            })
        var list: [LitPart<FountainLitKey>] = []
        list.reserveCapacity(snapshot.parts.count + 1)
        for (part, entry) in zip(snapshot.parts, pass.entries) {
            list.append(LitPart(key: FountainLitKey(kind: part.kind, index: part.index), mesh: entry.mesh,
                                programClass: BesselFountainShaders.program(of: part.kind)))
        }
        list.append(LitPart(key: FountainLitKey.backdrop, mesh: BesselFountainShaders.backdropMesh,
                            programClass: BesselFountainShaders.backdropProgram))
        codeReason = pass.failureReason
        self.snapshot = snapshot
        parts.update(list)
        fallback?.update(snapshot)
    }

    // MARK: Lit frame

    /// The flat drawing of the handed snapshot that the shared lifecycle sets up when the lit path fails
    /// (`LitPartRenderScene`); nil before the first accepted snapshot (then no fallback is kept and `render` draws the
    /// black clear).
    public func unlitDrawing() -> BesselFountainGeometryDrawing? {
        snapshot.map { BesselFountainGeometryDrawing(snapshot: $0) }
    }

    /// Draws the backdrop and every part through the shared drawing in the program order with the per-draw uniforms:
    /// the look on every draw; the backdrop with depth writes off, its centre and half diagonal; parts with depth
    /// writes on, camera, beat and reach; the crowns their flags, the lids their flags, the pump its use, each emitter
    /// its (mode count, level sign) by slot, the sheet its applied rising gain. Called by the shared lifecycle after it
    /// synced the parts (`LitPartRenderScene`).
    /// - Throws: what the shared drawing's draw throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content snapshot: FountainSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let camera: OrbitCamera = self.camera ?? BesselFountainSceneCompiler.camera(snapshot)
        let cameraFrame: LitCameraFrame = LitProgramUniforms.frame(camera, width: width, height: height)
        let centre: SIMD2<Float> = Self.backdropCentre(snapshot.boundsCentre,
                                                       viewProjection: cameraFrame.viewProjection,
                                                       width: width, height: height)
        let halfDiagonal: Float = Self.halfDiagonal(width: width, height: height)
        let look: FountainLook = self.look
        let beat: Int = drawnBeat()
        let state: FountainStateUniforms = stateUniforms
        let reach: Double = self.reach
        try parts.draw(context: context, order: BesselFountainShaders.programOrder) { key, classIndex, program in
            BesselFountainShaders.setLookUniforms(program, look: look)
            if classIndex == BesselFountainShaders.backdropProgram {
                // Behind every part: depth tested against the clear, never written (the shared draw restores the mask).
                vcglDepthMask(GLboolean(GL_FALSE))
                BesselFountainShaders.setBackdropFrame(program, centre: centre, halfDiagonal: halfDiagonal)
                return
            }
            vcglDepthMask(GLboolean(GL_TRUE))
            BesselFountainShaders.setCamera(program, mvp: cameraFrame.mvp, eye: cameraFrame.eye)
            BesselFountainShaders.setBeat(program, beat: beat, look: look)
            BesselFountainShaders.setReach(program, reach: reach)
            switch classIndex {
            case BesselFountainShaders.emitterProgram:
                let slot: Int = key.index
                let modes: Int = state.modes.indices.contains(slot) ? state.modes[slot] : 0
                let sign: Int = state.sign.indices.contains(slot) ? state.sign[slot] : 0
                BesselFountainShaders.setEmitter(program, modes: modes, sign: sign)
            case BesselFountainShaders.pumpProgram:
                BesselFountainShaders.setPump(program, used: state.pumpUsed)
            case BesselFountainShaders.crownsProgram:
                BesselFountainShaders.setCrowns(program, flags: state.crowns)
            case BesselFountainShaders.lidsProgram:
                BesselFountainShaders.setLids(program, flags: state.lids)
            case BesselFountainShaders.sheetProgram:
                BesselFountainShaders.setGlow(program, look: look, rises: state.rises)
            default:
                break
            }
        }
    }
}

extension BesselFountainLitDrawing: GlowLitScene {
    /// The shared glow setting of `look` (`GlowLitScene`: `litDrawing(of:)` and `apply(_:reduceFlashing:to:)`, a
    /// governor step: the drawing's look, its Reduce Flashing record, the glow graph assigned only when it changes,
    /// `bypassEffects` and the scene's own limiter off). Cost: O(1).
    public static func glow(of look: FountainLook) -> GlowSetting? {
        look.glow
    }
}

/// The lit drawing reports its fallback and sheds its GPU objects through the shared `LitEffectSlot`'s
/// `LitFallbackReporting`: it already has `fallbackReason` (the shared lit lifecycle's) and `releaseGPU()` (every lit,
/// retired and fallback GPU object, rebuilt from the CPU state on the next frame), both on the main actor, so the
/// conformance adds no member.
///
/// Cost: none added; the members' own costs (O(1) and O(parts)). Deterministic.
extension BesselFountainLitDrawing: LitFallbackReporting {}
#endif
