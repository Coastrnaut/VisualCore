// ColorAlchemySpiresLitDrawing — feature R03-G05-05 T-R03G0505-020 (agent E) (FR-R03G0505-001 … 006, 008, 010, 011;
// research D3, D4, D5, D6, D8; data-model.md §ColorAlchemySpiresLitDrawing; plan §Context lifecycle, §CPU renderer
// isolation; contracts/look.md). Draws one Color Alchemy Spires level lit through the shared keyed lit part drawing
// `LitPartDrawing<SpireLitKey>` of VisualCoreRendering: one `ShaderMeshRenderer` per part with its program class's
// program (`ColorAlchemySpiresShaders`, `CAS_PROGRAM` 0 spire for plinth, fixed and tray parts, 1 rock, 2 beam), plus
// one full-screen backdrop quad (program class 3), into the shared drawing's owned colour and depth target cleared
// black, opaque, depth test LESS, in the order backdrop (depth writes off), spire, rock, beam, then blitted to
// `context.framebuffer`. The camera is the given one, or `ColorAlchemySpiresSceneCompiler.camera` of the drawn
// snapshot (as the Lambert drawing frames it) when none is given. The backdrop's centre `u_centre` is the projection of
// the snapshot's bounding-sphere centre in framebuffer pixels and `u_halfDiagonal` half the framebuffer diagonal, so
// q = 1 at a corner seen from the centre of the frame. `effectScene(...)` wraps the drawing in the shared `EffectScene`
// with the look's glow graph.
//
// Snapshots and codes (FR-R03G0505-002, 003; research D4, D5): the drawing owns a `SpireSceneCache` of the level and
// asks it for the snapshot at the drawn stacks and the look's quality tier. Each part is handed as its coded copy:
// plinth, fixed and tray parts through `SpireDiscCodes.coded(_:level:stacks:)` (uv.x = code ÷ 8), beams through
// `SpireBeamShading.coded(_:cells:sides:)` (part flags in uv.x, the arc kept in uv.y; cells from the beam's
// `SpireBeamUniform`, sides from the snapshot's detail row), rocks unchanged — the per-part form of
// `SpireDiscCodes.codedParts`. A coded copy is kept per part key with the mesh it was made from and is made again only
// when that part's mesh changed, so a stacks change codes only the changed plinths and the tray (beams, rocks and fixed
// spires keep their copies) and the shared drawing rebuilds only those renderers.
//
// Beam state (FR-R03G0505-004, 005; research D6, D8): `SpireBeamUniforms(level:stacks:)` is derived once per drawn
// stacks and written per beam draw (`u_hues`, `u_target`, `u_cells`, `u_held`); the turns `SpireBeamUniforms.turns` of
// the level are written per spire draw (`u_turns`); the beat (`setBeat(_:)`, reduced mod the look's period; 0 under
// `setReduceMotion(true)`) is `u_beat`. A state change or a beat is a uniform only: nothing is rebuilt. Drawing reads
// the level and the stacks only; it never changes a Core value (FR-R03G0505-010).
//
// Code failure (fail closed per part): a part the coding refuses is drawn lit with uv.x 0 on every vertex (code 0:
// stone for a spire part, the tube for a beam) and `codeReason` records why; every other part still draws lit and
// `fallbackReason` stays nil.
//
// GPU ownership is the shared drawing's (research D3): renderers belong to the context generation that made them, are
// built lazily on the first frame, after `releaseGPU()` (also run on the system's memory warning, observed from `setup`
// to `teardown`) and after a context loss; superseded renderers are retired (programs are shared per class) and the
// retire limit is the shared one.
//
// Fallback (fail closed, FR-R03G0505-011): a renderer build that throws (program expansion, compile or link; a
// buffer), a draw that throws, or the setup seam sets `fallbackReason`, releases every lit GPU object and hands drawing
// to an owned `ColorAlchemySpiresGeometryDrawing` (the R03-G05-04 Lambert drawing) set up on the same context, in the
// same frame; if that fails too it draws only the black clear. `render` does not throw in practice. A new context
// (`setup`) drops the fallback and tries the lit path again. A snapshot the cache refuses sets `sceneReason` and keeps
// the previous picture (the black clear when there is none).
#if os(iOS)
import CVisualCoreGL
import ColorAlchemySpiresCore
import ColorAlchemySpiresScene
import Foundation
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// A lit Color Alchemy Spires part's identity across snapshots: its kind and its index within the kind (internal; the
/// key of the shared lit part drawing and of the tests). A nil kind is the backdrop quad.
struct SpireLitKey: Hashable, Sendable {
    /// The part's kind; nil for the backdrop quad.
    let kind: SpirePartKind?
    /// The part's index: the cell (plinth, rock, fixed), the beam (level order), 0 for the tray and the backdrop.
    let index: Int

    /// The key of the full-screen backdrop quad.
    static let backdrop: SpireLitKey = SpireLitKey(kind: nil, index: 0)
}

/// Draws a Color Alchemy Spires level lit by a `SpireLook` through the shared OpenGL ES path with depth testing over a
/// radial backdrop, with the glass discs tinted by their kind's turn, every beam segment in its hue, held beams
/// emissive with the beat's pulse and unheld beams dim, on the main thread; falls back to the Lambert drawing when a
/// program cannot be built.
///
/// Cost per frame: one draw per part plus the backdrop quad, a clear and a blit. Rebuilds are lazy and limited to
/// changed parts; a look within the same tier, a beat or a beam state change sets uniforms only. Deterministic: the
/// same level, stacks, look, beat, camera, size and context give the same pixels; nothing reads time or randomness.
@MainActor
public final class ColorAlchemySpiresLitDrawing: RenderScene {
    /// One part's coded copy and the mesh it was made from.
    struct CodedPart {
        /// The snapshot mesh the copy was made from (the copy is reused while the part's mesh equals it).
        let source: Mesh
        /// The coded copy handed to the shared drawing (codes or part flags in uv.x).
        let mesh: Mesh
        /// Why the coding refused the part (the copy then has uv.x 0 on every vertex); nil when coded.
        let failure: String?
    }

    /// Why the Lambert drawing draws instead of the lit one; nil while the lit path draws. Set when a part program (or
    /// another lit GPU object) cannot be built, a lit draw throws or the setup seam is on; cleared by the next `setup`
    /// (a new context).
    public private(set) var fallbackReason: String?

    /// Why at least one part is drawn with code 0 (uv.x 0 on every vertex) instead of its codes, as "codes: <kind>
    /// <index>: <error>; …" in part order; nil while every part is coded. Set by every hand-over of a snapshot.
    public private(set) var codeReason: String?

    /// Why the scene cache refused the last requested snapshot (the previous picture, or the black clear, is kept);
    /// nil while the drawn snapshot is the requested one.
    public private(set) var sceneReason: String?

    /// The camera of every frame; nil frames the drawn snapshot with `ColorAlchemySpiresSceneCompiler.camera`. The
    /// Lambert fallback always uses `ColorAlchemySpiresSceneCompiler.camera`.
    public var camera: OrbitCamera?

    /// The look whose uniforms and quality tier the next frame uses.
    public private(set) var look: SpireLook

    /// The requested stacking of the level (one stack per cell, bottom to top).
    public private(set) var stacks: SpireStacks

    /// The beat of the next frame as given to `setBeat(_:)` (any integer; reduced mod `look.beatPeriod` when drawn).
    public private(set) var beat: Int = 0

    /// Whether Reduce Motion holds the drawn beat at 0.
    public private(set) var reduceMotion: Bool = false

    /// Whether the effect scene around this drawing runs with Reduce Flashing (recorded for the presentation; the
    /// drawing's own pixels do not depend on it).
    public private(set) var reduceFlashing: Bool

    /// The number of lit renderers currently built (0 … the snapshot's part count + 1, the backdrop quad included);
    /// 0 after `releaseGPU()`, `teardown` or a fallback and before the first frame. Cost: O(1).
    public var gpuParts: Int { parts.gpuParts }

    /// Test seam (internal): when true, `setup` starts the Lambert fallback as if a program had failed.
    var failSetupForTesting: Bool = false
    /// Test seam (internal): when set, building the renderer after this many builds in total throws, so the drawing
    /// takes the fallback path (forwarded to the shared drawing; the parts are built in snapshot order, the backdrop
    /// quad last).
    var failAfterBuildsForTesting: Int? {
        get { parts.failAfterBuildsForTesting }
        set { parts.failAfterBuildsForTesting = newValue }
    }
    /// Lit renderers built since creation (internal; lets the tests prove that an update rebuilds only changed parts).
    var partBuilds: Int { parts.partBuilds }
    /// Program requests that found no live program of their class since the last release (internal): at most one per
    /// class (4, the backdrop included) between two releases.
    var programBuilds: Int { parts.programBuilds }
    /// The superseded renderers held until the next release (internal; tests check the limit).
    var retiredCount: Int { parts.retiredCount }
    /// The owned Lambert drawing while falling back (internal; tests).
    private(set) var fallback: ColorAlchemySpiresGeometryDrawing?
    /// The snapshot handed to the shared drawing, or nil before the first accepted snapshot (internal; tests: masks
    /// through `ProjectedCoverage`).
    private(set) var snapshot: SpireSceneSnapshot?
    /// The beam uniforms of the drawn stacks (internal; tests).
    private(set) var beamUniforms: SpireBeamUniforms
    /// The turns of the level's tray kinds, 6 entries (internal; tests).
    let turns: [Int]
    /// The coded copies of the drawn snapshot by part key (internal; tests).
    private(set) var coded: [SpireLitKey: CodedPart] = [:]
    /// The number of coded copies made since creation (internal; tests prove that only changed parts are coded).
    private(set) var codings: Int = 0

    private let level: ColorAlchemySpiresLevel
    private var cache: SpireSceneCache
    private var beamStacks: SpireStacks
    private let parts: LitPartDrawing<SpireLitKey>
    private let memoryWarnings: MemoryWarningObserver = MemoryWarningObserver()
    private let clearScene: ClearColorScene = ClearColorScene(red: 0, green: 0, blue: 0)

    /// A lit drawing of `level` at `stacks` with `look`; `reduceFlashing` is recorded for the presentation. The beam
    /// uniforms are derived and the snapshot at the look's tier is compiled and coded now; no GPU work happens before
    /// the host's `setup` and first frame. Stacks the compiler refuses set `sceneReason` (the drawing then shows the
    /// black clear). Cost: one scene compile plus O(part vertices + beams · 6).
    public init(level: ColorAlchemySpiresLevel, stacks: SpireStacks, look: SpireLook, reduceFlashing: Bool = false) {
        self.level = level
        self.stacks = stacks
        self.look = look
        self.reduceFlashing = reduceFlashing
        self.cache = SpireSceneCache(level: level)
        self.beamUniforms = SpireBeamUniforms(level: level, stacks: stacks)
        self.beamStacks = stacks
        self.turns = SpireBeamUniforms.turns(level)
        self.parts = LitPartDrawing<SpireLitKey>(label: "color-alchemy-spires-lit") { classIndex in
            ColorAlchemySpiresShaders.programSource(classIndex: classIndex)
        }
        parts.clearColor = Vec4(0, 0, 0, 1)
        refresh()
    }

    /// Replaces the drawn stacks: requests the snapshot at the new stacks and the look's tier, derives the beam
    /// uniforms of the new stacks and hands the parts to the shared drawing; only parts whose mesh changed are coded
    /// again, and the next frame rebuilds only their renderers. No GL call is made here. Cost: one cached snapshot,
    /// O(changed part vertices + beams · 6).
    public func update(stacks: SpireStacks) {
        self.stacks = stacks
        refresh()
    }

    /// Replaces the look. Within the same quality tier only uniforms change; a new tier requests the snapshot at the
    /// new quality tier (only parts whose detail changed are coded and rebuilt). Cost: O(1), or one cached snapshot.
    public func setLook(_ look: SpireLook) {
        let tierChanged: Bool = look.tier != self.look.tier
        self.look = look
        if tierChanged { refresh() }
    }

    /// Sets the beat of the next frame (research D8): the caller's frame index modulo the beat period; any integer is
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
    func renderer(_ kind: SpirePartKind, _ index: Int) -> ShaderMeshRenderer? {
        parts.renderer(for: SpireLitKey(kind: kind, index: index))
    }

    /// The renderer currently built for the backdrop quad, or nil (internal; tests). Cost: O(1).
    var backdropRenderer: ShaderMeshRenderer? {
        parts.renderer(for: SpireLitKey.backdrop)
    }

    // MARK: Effect scene

    /// The graph an `EffectScene` holds while its effects are bypassed (a look without glow): the shared
    /// `EffectGraphDescription.passThrough`.
    public static let passThroughGraph: EffectGraphDescription = EffectGraphDescription.passThrough

    /// The effect graph of `look`: its glow setting's `graph(reduceFlashing:)` (the emissive pass, plus the shared
    /// flash limit pass with half the intensity under Reduce Flashing), or `passThroughGraph` when the look has no
    /// glow. For a look of `SpireLookTable.standard` this equals `glowGraph(tier: look.tier, reduceFlashing:)` or the
    /// pass-through graph. Cost: O(1). Deterministic.
    public static func graph(look: SpireLook, reduceFlashing: Bool) -> EffectGraphDescription {
        look.glow?.graph(reduceFlashing: reduceFlashing) ?? passThroughGraph
    }

    /// The lit drawing of `level` at `stacks` with `look` wrapped in the shared `EffectScene` with the look's glow
    /// graph (`graph(look:reduceFlashing:)`); `bypassEffects` is set when the look has no glow; the scene's own
    /// limiter stays off (the graph carries it under Reduce Flashing). The drawing is the scene's `content`.
    /// Cost: as `init`; GPU work starts at the host's `setup`.
    public static func effectScene(level: ColorAlchemySpiresLevel, stacks: SpireStacks, look: SpireLook,
                                   reduceFlashing: Bool) -> EffectScene {
        let lit: ColorAlchemySpiresLitDrawing = ColorAlchemySpiresLitDrawing(level: level, stacks: stacks, look: look,
                                                                             reduceFlashing: reduceFlashing)
        let effect: EffectScene = EffectScene(content: lit, graph: graph(look: look, reduceFlashing: reduceFlashing))
        effect.bypassEffects = look.glow == nil
        // The look's glow graph carries the flash limiter under Reduce Flashing, so the scene's own stays off.
        effect.reduceFlashing = false
        return effect
    }

    /// The lit drawing inside a scene made by `effectScene(...)`; nil for any other scene. Cost: O(1).
    public static func litDrawing(of scene: EffectScene) -> ColorAlchemySpiresLitDrawing? {
        scene.content as? ColorAlchemySpiresLitDrawing
    }

    /// Switches a scene made by `effectScene(...)` to `look` (a governor step): the drawing's look (see `setLook(_:)`),
    /// its Reduce Flashing record, the glow graph (assigned only when it changes, since an assignment rebuilds the
    /// effect renderer), `bypassEffects` and the scene's own limiter (off). Cost: O(1), or one cached snapshot on a
    /// tier change.
    public static func apply(_ look: SpireLook, reduceFlashing: Bool, to scene: EffectScene) {
        if let lit = litDrawing(of: scene) {
            lit.setLook(look)
            lit.setReduceFlashing(reduceFlashing)
        }
        let next: EffectGraphDescription = graph(look: look, reduceFlashing: reduceFlashing)
        if scene.graph != next { scene.graph = next }
        scene.bypassEffects = look.glow == nil
        scene.reduceFlashing = false
    }

    // MARK: RenderScene

    /// Drops an earlier fallback (a new context is a new attempt), asks the shared drawing to sync on the next frame
    /// and observes the memory warning; with the setup seam on it starts the fallback. The renderers are built on the
    /// first frame. Never throws in practice.
    public func setup(_ context: RenderContext) throws {
        if let fallback {
            fallback.teardown(context)
            self.fallback = nil
        }
        fallbackReason = nil
        parts.markNeedsSync()
        memoryWarnings.start { [weak self] in self?.releaseGPU() }
        if failSetupForTesting {
            startFallback("setup: forced failure (test seam)", context: context)
        }
    }

    /// Nothing depends on the size: the aspect, the backdrop centre and the half diagonal are read every frame and the
    /// owned target follows the context's size.
    public func resize(_ context: RenderContext) {
        fallback?.resize(context)
    }

    /// Draws the snapshot lit into `context.framebuffer`: the black clear, the backdrop, then spire, rock and beam
    /// parts with depth testing, then the colour blit. While falling back, or when a build or draw fails now, the
    /// Lambert drawing draws instead; with no snapshot only the black clear. Never throws in practice.
    public func render(_ context: RenderContext, frame: FrameInfo) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        if let fallback {
            try fallback.render(context, frame: frame)
            return
        }
        guard let snapshot, context.pixelWidth > 0, context.pixelHeight > 0 else {
            try clearScene.render(context, frame: frame)
            return
        }
        do {
            try parts.sync(context.resources)
            try drawLit(context, snapshot: snapshot)
        } catch {
            GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                       height: context.pixelHeight)
            startFallback("lit: \(error)", context: context)
            if let fallback {
                try fallback.render(context, frame: frame)
            } else {
                try clearScene.render(context, frame: frame)
            }
        }
    }

    /// Releases every GPU object with the context current, tears the fallback down and stops observing the memory
    /// warning.
    public func teardown(_ context: RenderContext) {
        parts.release()
        fallback?.teardown(context)
        memoryWarnings.stop()
    }

    // MARK: Codes

    /// A part's mesh with uv.x 0 on every vertex and uv.y kept (code 0: stone for a spire part, the tube for a beam).
    /// Cost: O(vertices). Deterministic.
    nonisolated static func neutral(_ mesh: Mesh) -> Mesh {
        var copy: Mesh = mesh
        copy.uvs = mesh.uvs.map { Vec2(0, $0.y) }
        return copy
    }

    /// The coded copy of `part` (research D4, D5) by the shared per-part rule `SpireDiscCodes.codedMesh` with `sides`
    /// tube sides, so that it equals `SpireDiscCodes.codedParts`; a refused part gets `neutral(_:)` and its failure
    /// text. Cost: O(part vertices). Deterministic.
    nonisolated static func code(_ part: SpireScenePart, level: ColorAlchemySpiresLevel, stacks: SpireStacks,
                                 sides: Int) -> CodedPart {
        do throws(SpireLookError) {
            let mesh: Mesh = try SpireDiscCodes.codedMesh(part, level: level, stacks: stacks, sides: sides)
            return CodedPart(source: part.mesh, mesh: mesh, failure: nil)
        } catch {
            return CodedPart(source: part.mesh, mesh: neutral(part.mesh), failure: "\(error)")
        }
    }

    /// The backdrop centre `u_centre` in framebuffer pixels: the bounding-sphere centre `centre` projected by
    /// `viewProjection` into a `width` × `height` framebuffer (origin bottom left, as `gl_FragCoord`); the frame's
    /// centre when the point lies at or behind the eye (clip w ≤ 1e-9). Cost: O(1). Deterministic.
    nonisolated static func backdropCentre(_ centre: Vec3, viewProjection: Mat4, width: Int,
                                           height: Int) -> SIMD2<Float> {
        let clip: Vec4 = viewProjection * Vec4(centre, 1)
        guard clip.w > 1e-9 else { return SIMD2<Float>(Float(width) / 2, Float(height) / 2) }
        let x: Double = (clip.x / clip.w * 0.5 + 0.5) * Double(width)
        let y: Double = (clip.y / clip.w * 0.5 + 0.5) * Double(height)
        return SIMD2<Float>(Float(x), Float(y))
    }

    /// Half the diagonal of a `width` × `height` framebuffer in pixels, `u_halfDiagonal`. Cost: O(1). Deterministic.
    nonisolated static func halfDiagonal(width: Int, height: Int) -> Float {
        Float(0.5 * (Double(width) * Double(width) + Double(height) * Double(height)).squareRoot())
    }

    // MARK: Snapshots

    /// Brings the handed snapshot to the requested stacks and the look's tier; a refusal sets `sceneReason` and keeps
    /// the previous picture.
    private func refresh() {
        let next: SpireSceneSnapshot
        do {
            next = try cache.snapshot(stacks: stacks, tier: look.tier)
        } catch {
            sceneReason = "scene: \(error)"
            return
        }
        sceneReason = nil
        hand(next)
    }

    /// Test seam: hands `snapshot` as if the cache had produced it (codes its parts, records `codeReason`); a later
    /// change of stacks or tier asks the cache again. Cost: as one hand-over. No GL call.
    func useSnapshotForTesting(_ snapshot: SpireSceneSnapshot) {
        sceneReason = nil
        hand(snapshot)
    }

    /// Derives the beam uniforms of the snapshot's stacks (when they changed), codes the parts whose mesh changed,
    /// hands the coded parts in scene order and the backdrop quad last to the shared drawing, records `codeReason` and
    /// updates the fallback. No GL call.
    private func hand(_ snapshot: SpireSceneSnapshot) {
        if snapshot.stacks != beamStacks {
            beamUniforms = SpireBeamUniforms(level: level, stacks: snapshot.stacks)
            beamStacks = snapshot.stacks
        }
        let rows: [SpireSceneDetail] = SpireSceneDetail.table
        let row: Int = min(max(snapshot.detailTier, 0), rows.count - 1)
        let sides: Int = rows[row].tubeSides
        var list: [LitPart<SpireLitKey>] = []
        var next: [SpireLitKey: CodedPart] = [:]
        var failures: [String] = []
        list.reserveCapacity(snapshot.parts.count + 1)
        for part in snapshot.parts {
            let key: SpireLitKey = SpireLitKey(kind: part.kind, index: part.index)
            let entry: CodedPart
            if let kept = coded[key], kept.source == part.mesh {
                entry = kept
            } else {
                entry = Self.code(part, level: level, stacks: snapshot.stacks, sides: sides)
                codings += 1
            }
            next[key] = entry
            if let failure = entry.failure { failures.append("\(part.kind.rawValue) \(part.index): \(failure)") }
            list.append(LitPart(key: key, mesh: entry.mesh,
                                programClass: ColorAlchemySpiresShaders.program(of: part.kind)))
        }
        list.append(LitPart(key: SpireLitKey.backdrop, mesh: ColorAlchemySpiresShaders.backdropMesh,
                            programClass: ColorAlchemySpiresShaders.backdropProgram))
        coded = next
        codeReason = failures.isEmpty ? nil : "codes: " + failures.joined(separator: "; ")
        self.snapshot = snapshot
        parts.update(list)
        fallback?.update(snapshot)
    }

    // MARK: Private

    /// Records `reason`, releases every lit GPU object and sets up the owned Lambert drawing on `context`; when its
    /// setup throws or there is no snapshot, no fallback is kept and `render` draws the black clear.
    private func startFallback(_ reason: String, context: RenderContext) {
        parts.release()
        let unlit: ColorAlchemySpiresGeometryDrawing? = snapshot.map { ColorAlchemySpiresGeometryDrawing(snapshot: $0) }
        (fallback, fallbackReason) = UnlitFallback.start(unlit, reason: reason, context: context)
    }

    /// Draws the backdrop and every part through the shared drawing in the program order with the per-draw uniforms:
    /// look on every draw; the backdrop with depth writes off, its centre and half diagonal; parts with depth writes
    /// on, camera and beat; spire parts the turns; beam parts their beam's hues, target, cells and held state.
    private func drawLit(_ context: RenderContext, snapshot: SpireSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let camera: OrbitCamera = self.camera ?? ColorAlchemySpiresSceneCompiler.camera(snapshot)
        let aspect: Double = Double(width) / Double(height)
        let viewProjection: Mat4 = camera.projection(aspect: aspect) * camera.view()
        let mvp: [Float] = viewProjection.floats
        let eye: Vec3 = camera.eye
        let eyeFloats: SIMD3<Float> = SIMD3<Float>(Float(eye.x), Float(eye.y), Float(eye.z))
        let centre: SIMD2<Float> = Self.backdropCentre(snapshot.boundsCentre, viewProjection: viewProjection,
                                                       width: width, height: height)
        let halfDiagonal: Float = Self.halfDiagonal(width: width, height: height)
        let look: SpireLook = self.look
        let beat: Int = drawnBeat()
        let turns: [Int] = self.turns
        let beams: [SpireBeamUniform] = beamUniforms.beams
        try parts.draw(context: context, order: ColorAlchemySpiresShaders.programOrder) { key, classIndex, program in
            ColorAlchemySpiresShaders.setLookUniforms(program, look: look)
            if classIndex == ColorAlchemySpiresShaders.backdropProgram {
                // Behind every part: depth tested against the clear, never written (the shared draw restores the mask).
                vcglDepthMask(GLboolean(GL_FALSE))
                ColorAlchemySpiresShaders.setBackdropFrame(program, centre: centre, halfDiagonal: halfDiagonal)
                return
            }
            vcglDepthMask(GLboolean(GL_TRUE))
            ColorAlchemySpiresShaders.setCamera(program, mvp: mvp, eye: eyeFloats)
            ColorAlchemySpiresShaders.setBeat(program, beat: beat, look: look)
            if classIndex == ColorAlchemySpiresShaders.spireProgram {
                ColorAlchemySpiresShaders.setTurns(program, turns: turns)
            } else if classIndex == ColorAlchemySpiresShaders.beamProgram {
                let beam: SpireBeamUniform? = key.kind == .beam && beams.indices.contains(key.index)
                    ? beams[key.index] : nil
                ColorAlchemySpiresShaders.setBeam(program, beam: beam)
            }
        }
    }
}
#endif
