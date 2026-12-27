// PendulumTimeglassLitDrawing — feature R03-G19-05 T-R03G1905-013, -017, -021, -025, -029 (agent D) (FR-R03G1905-004 …
// 007, 009 … 011; contracts/look.md; research D2, D4, D6, D7; constitution I, III). Draws one Pendulum Timeglass level
// at one tick, or between two adjacent ticks, through the shared keyed lit part drawing `LitPartDrawing`: a renderer
// per part with its kind's program (`PendulumTimeglassShaders`) and the backdrop quad, in the order backdrop (depth
// writes off), machinery, dials, echoes, marks, pendulums, cursor, verdict. Every part is opaque and depth tested.
// The camera is `PendulumTimeglassSceneCompiler.camera` of the drawn snapshot; the bed and the beam enclose every other
// part, so it is the same at every tick and does not move during a step (research D4).
//
// Snapshots and steps: the drawing owns R03-G19-04's `TimeglassSceneCache`. During a step it draws the snapshot of the
// lower tick and moves it by uniforms only (`TimeglassStateUniforms` at the `TimeglassPresent` of the shared
// `TickBlend`), so no mesh is coded and no renderer is built within a step, and frame i of a step forward equals
// frame N − i of the step back. Everything that has no blend cuts to the requested end tick.
//
// Codes and fail-closed paths (reason code r3-g19.look): a part whose codes are refused is drawn uncoded, in its own
// draw only (`uncoded`, `codeReason`). A snapshot the cache refuses keeps the drawn picture (`sceneReason`). A program,
// buffer or draw that fails starts the flat drawing of R03-G19-04 with the drawn snapshot, undeformed
// (`fallbackReason`). A look out of range never arrives here, because `TimeglassLook.init` throws. The drawing only
// reads snapshots, so no frame changes the play state.
//
// Thread affinity: `@MainActor`. Every GL object is made, used and released inside the `RenderScene` callbacks of the
// render host with the context current; look, codes and states are pure values. GPU ownership is the shared
// lifecycle's: `releaseGPU()` (also the memory warning) and a context loss leave only Swift values, from which the next
// frame rebuilds. Time never enters: the caller gives the frame of a step and the beat.
#if os(iOS)
import CVisualCoreGL
import Foundation
import PendulumTimeglassCore
import PendulumTimeglassScene
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// The identity of a lit part across snapshots (internal; the key of the shared drawing and of the tests).
///
/// Range: a part's kind and index; `kind` nil is the backdrop quad. Cost: O(1). Deterministic.
struct TimeglassLitKey: Hashable, Sendable {
    /// The part's kind; nil for the backdrop quad.
    let kind: TimeglassPartKind?
    /// The part's index: the pendulum for dial, echoes and pendulum parts, else 0.
    let index: Int
    /// The backdrop quad's key.
    static let backdrop: TimeglassLitKey = TimeglassLitKey(kind: nil, index: 0)
}

/// Draws a Pendulum Timeglass snapshot lit (backdrop, seven part programs, the shared glow), on the main actor; falls
/// back to the flat drawing of R03-G19-04 when a program or buffer cannot be built.
///
/// Range: one level per drawing. Cost per frame: one draw per part plus the backdrop. Deterministic: equal inputs and
/// size give equal pixels on one runtime.
@MainActor
public final class PendulumTimeglassLitDrawing: LitPartRenderScene {
    /// A coded copy of a part's mesh, or the uncoded copy and its failure.
    typealias CodedPart = CodedPartCache<TimeglassLitKey>.Entry

    /// The parts drawn uncoded and why, as "codes: <kind> <index>: <error>; …" in part order; nil when every part is
    /// coded. Cost: O(1).
    public private(set) var codeReason: String?
    /// Why the last request kept the previous picture (the cache refused it); nil otherwise. Cost: O(1).
    public private(set) var sceneReason: String?

    /// The drawn look (internal; tests).
    private(set) var look: TimeglassLook
    /// The level's palette, fixed at `init` (internal; tests).
    let palette: TimeglassPalette
    /// The level's variety, fixed at `init` (internal; tests).
    let variety: TimeglassVariety
    /// The present that was asked for last and accepted (internal; tests).
    private(set) var present: TimeglassPresent
    /// The states the next frame writes (internal; tests).
    private(set) var states: TimeglassStateUniforms
    /// The keys of the parts drawn uncoded (internal; tests).
    private(set) var uncoded: Set<TimeglassLitKey> = []
    /// The wrapping effect scene's Reduce Flashing as last recorded (internal; tests).
    private(set) var reduceFlashing: Bool
    /// The coded copies of the drawn snapshot by part key (internal; tests).
    var coded: [TimeglassLitKey: CodedPart] { codedParts.entries }
    /// The coded copies made since creation (internal; a step within one snapshot adds none).
    var codings: Int { codedParts.codings }

    private let level: PendulumTimeglassLevel
    private var schedule: TimeglassSchedule
    private var snapshot: TimeglassSceneSnapshot
    /// Whether the cache made `snapshot`; false only after the test seam, so the next request asks the cache.
    private var snapshotIsCached: Bool = true
    /// The tick on which the running step was asked to end; the drawn tick at rest.
    private var end: Int
    private var beat: Int = 0
    private var reduceMotion: Bool = false
    private let cache: TimeglassSceneCache
    private var codedParts: CodedPartCache<TimeglassLitKey> = CodedPartCache<TimeglassLitKey>()
    private let parts: LitPartDrawing<TimeglassLitKey>
    private let life: LitDrawingLifecycle<TimeglassLitKey, PendulumTimeglassGeometryDrawing>

    /// A drawing at rest on `tick`; the snapshot is compiled and coded now, GPU work starts at the host's `setup`.
    ///
    /// Range: a board of the level and a tick 0 … horizon. Cost: one scene compile. Deterministic.
    /// - Throws: the cache's `PendulumTimeglassSceneError` for a refused first snapshot.
    public init(level: PendulumTimeglassLevel, schedule: TimeglassSchedule, tick: Int, look: TimeglassLook,
                palette: TimeglassPalette, variety: TimeglassVariety,
                reduceFlashing: Bool = false) throws(PendulumTimeglassSceneError) {
        let cache: TimeglassSceneCache = TimeglassSceneCache(level: level)
        let first: TimeglassSceneSnapshot = try cache.snapshot(schedule: schedule, tick: tick, tier: look.tier)
        let rest: TimeglassPresent = TimeglassPresent(tick: tick)
        self.level = level
        self.schedule = schedule
        self.look = look
        self.palette = palette
        self.variety = variety
        self.reduceFlashing = reduceFlashing
        self.cache = cache
        self.snapshot = first
        self.end = tick
        self.present = rest
        self.states = TimeglassStateUniforms(snapshot: first, level: level, present: rest)
        self.parts = LitPartDrawing<TimeglassLitKey>(label: "pendulum-timeglass-lit") { (index: Int) in
            PendulumTimeglassShaders.programSource(classIndex: index)
        }
        self.life = LitDrawingLifecycle<TimeglassLitKey, PendulumTimeglassGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        hand(first)
    }

    // MARK: Requests

    /// Another schedule or tick, at rest (a cut). A refusal sets `sceneReason` and keeps the picture. No GL call.
    /// Range: any. Cost: one cached snapshot. Deterministic.
    public func update(schedule: TimeglassSchedule, tick: Int) {
        show(TimeglassPresent(tick: tick), schedule: schedule, end: tick)
    }

    /// Frame `frame` of `length` of the step between adjacent ticks; `length` nil takes the look's length for the
    /// variety. Non-adjacent ticks, a bad frame, length 0 or Reduce Motion cut to `end`. Within a step only uniforms
    /// change. No GL call. Range: any. Cost: O(records). Deterministic.
    public func setTransition(from start: Int, to end: Int, frame: Int, length: Int? = nil) {
        let frames: Int = length ?? look.transitionLength(variety: variety)
        guard !reduceMotion, let blend = TickBlend(from: start, to: end, frame: frame, length: frames) else {
            show(TimeglassPresent(tick: end), schedule: schedule, end: end)
            return
        }
        show(TimeglassPresent(blend: blend), schedule: schedule, end: end)
    }

    /// Replaces the look (a governor step); a new tier asks the cache for its detail row. No GL call. Range: any
    /// checked look. Cost: O(1) or one cached snapshot. Deterministic.
    public func setLook(_ look: TimeglassLook) {
        self.look = look
        if look.tier != snapshot.tier { show(present, schedule: schedule, end: end) }
    }

    /// The frame index of the next frame, reduced modulo the variety's beat period when drawn. A uniform only. Range:
    /// any integer. Cost: O(1). Deterministic.
    public func setBeat(_ frameIndex: Int) { beat = frameIndex }

    /// While on, the drawn beat is 0 and a step is cut to its requested end at once. Range: either value. Cost: O(1)
    /// or one cached snapshot. Deterministic.
    public func setReduceMotion(_ on: Bool) {
        reduceMotion = on
        if on, present.share != 0 { show(TimeglassPresent(tick: end), schedule: schedule, end: end) }
    }

    /// Records the wrapping effect scene's Reduce Flashing: its glow intensity is halved and the shared flash limit
    /// appended. The beat keeps running; the drawing's own pixels do not depend on it. Range: either value. Cost: O(1).
    /// Deterministic.
    public func setReduceFlashing(_ on: Bool) { reduceFlashing = on }

    /// Releases every GPU object of the drawing and its fallback; the next frame rebuilds from CPU state. Idempotent.
    /// Cost: O(parts). Deterministic.
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
    }

    // MARK: Lit scene

    /// The shared lit lifecycle (`LitPartRenderScene`). Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<PendulumTimeglassGeometryDrawing> { life }

    /// What a lit frame draws (`LitPartRenderScene`): the snapshot of the lower tick. Cost: O(1).
    public var litContent: TimeglassSceneSnapshot? { snapshot }

    /// The flat drawing of the same snapshot, undeformed, for the lifecycle's fallback. Cost: O(parts). Deterministic.
    public func unlitDrawing() -> PendulumTimeglassGeometryDrawing? {
        PendulumTimeglassGeometryDrawing(snapshot: snapshot)
    }

    /// Draws the backdrop and every part in the program order; called by the shared lifecycle. Cost: one draw per part
    /// plus the backdrop. Deterministic.
    /// - Throws: what the shared drawing throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content snapshot: TimeglassSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let frame: LitCameraFrame = LitProgramUniforms.frame(PendulumTimeglassSceneCompiler.camera(snapshot),
                                                             width: width, height: height)
        let centre: SIMD2<Float> = RadialBackdropFrame.centre(snapshot.boundsCentre,
                                                              viewProjection: frame.viewProjection, width: width,
                                                              height: height)
        let half: Float = RadialBackdropFrame.halfDiagonal(width: width, height: height)
        let look: TimeglassLook = self.look, palette: TimeglassPalette = self.palette
        let variety: TimeglassVariety = self.variety, states: TimeglassStateUniforms = self.states
        let uncoded: Set<TimeglassLitKey> = self.uncoded, drawn: Int = drawnBeat()
        try parts.draw(context: context, order: PendulumTimeglassShaders.programOrder) { key, _, program in
            guard let kind = key.kind else {
                vcglDepthMask(GLboolean(GL_FALSE))
                PendulumTimeglassShaders.setBackdrop(program, look: look, palette: palette, centre: centre,
                                                     halfDiagonal: half)
                return
            }
            vcglDepthMask(GLboolean(GL_TRUE))
            PendulumTimeglassShaders.setLookUniforms(program, look: look, palette: palette, variety: variety)
            LitProgramUniforms.setCamera(program, mvp: frame.mvp, eye: frame.eye)
            PendulumTimeglassShaders.setStates(program, states: states, kind: kind, index: key.index,
                                               coded: !uncoded.contains(key))
            PendulumTimeglassShaders.setBeat(program, states: states, index: key.index, beat: drawn)
        }
    }

    /// The drawing inside a glow-wrapping effect scene (`EffectScene.glowWrapped` with `glow(of:)`). Range: as `init`.
    /// Cost: as `init`. Deterministic.
    /// - Throws: what `init` throws.
    public static func effectScene(level: PendulumTimeglassLevel, schedule: TimeglassSchedule, tick: Int,
                                   look: TimeglassLook, palette: TimeglassPalette, variety: TimeglassVariety,
                                   reduceFlashing: Bool) throws(PendulumTimeglassSceneError) -> EffectScene {
        let lit: PendulumTimeglassLitDrawing = try PendulumTimeglassLitDrawing(
            level: level, schedule: schedule, tick: tick, look: look, palette: palette, variety: variety,
            reduceFlashing: reduceFlashing)
        return EffectScene.glowWrapped(content: lit, glow: glow(of: look), reduceFlashing: reduceFlashing)
    }

    // MARK: Internals

    /// The beat a frame draws: 0 under Reduce Motion, else the frame index reduced into 0 … period − 1 of the
    /// variety's beat period. Cost: O(1). Deterministic.
    func drawnBeat() -> Int {
        reduceMotion ? 0 : TravellingWave.reducedBeat(beat, period: look.beatPeriod(variety: variety))
    }

    /// The renderer built for part (`kind`, `index`), or nil (tests prove which renderers a request keeps). Cost: O(1).
    func renderer(_ kind: TimeglassPartKind, _ index: Int) -> ShaderMeshRenderer? {
        parts.renderer(for: TimeglassLitKey(kind: kind, index: index))
    }

    /// The coded copy of `part` (its own mesh for a kind without codes), or, when the codes are refused, the copy with
    /// code 0 everywhere and the failure's text. Never throws. Cost: O(part vertices). Deterministic.
    nonisolated static func code(_ part: TimeglassScenePart, snapshot: TimeglassSceneSnapshot,
                                 level: PendulumTimeglassLevel) -> CodedPart {
        do {
            let mesh: Mesh = try TimeglassPartCodes.coded(part, snapshot: snapshot, level: level) ?? part.mesh
            return CodedPart(source: part.mesh, mesh: mesh, failure: nil)
        } catch {
            return CodedPart(source: part.mesh, mesh: VertexCode.uncoded(part.mesh), failure: "\(error)")
        }
    }

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam: draws `snapshot` at rest on its tick as if the cache had made it; the next request, or a look of
    /// another tier, asks the cache again. No GL call. Cost: as one new snapshot.
    func useSnapshotForTesting(_ snapshot: TimeglassSceneSnapshot) {
        sceneReason = nil
        snapshotIsCached = false
        end = snapshot.tick
        present = TimeglassPresent(tick: snapshot.tick)
        hand(snapshot)
    }
    #endif

    /// Shows `next` of `schedule` at the look's tier. The drawn snapshot is kept when it is the wanted one (every frame
    /// within a step), else the cache is asked. A refusal sets `sceneReason` and changes nothing else.
    private func show(_ next: TimeglassPresent, schedule: TimeglassSchedule, end: Int) {
        let isDrawn: Bool = snapshotIsCached && snapshot.tick == next.tick && snapshot.tier == look.tier
            && self.schedule == schedule
        var wanted: TimeglassSceneSnapshot = snapshot
        if !isDrawn {
            do {
                wanted = try cache.snapshot(schedule: schedule, tick: next.tick, tier: look.tier)
            } catch {
                sceneReason = "scene: \(error)"
                return
            }
        }
        sceneReason = nil
        self.schedule = schedule
        self.end = end
        present = next
        if isDrawn {
            states = TimeglassStateUniforms(snapshot: snapshot, level: level, present: next)
        } else {
            snapshotIsCached = true
            hand(wanted)
        }
    }

    /// Takes `snapshot` over: its states at `present`, the coded copies of the parts whose mesh changed, the uncoded
    /// keys and their reason, the parts and the backdrop quad for the shared drawing, and the running fallback.
    private func hand(_ snapshot: TimeglassSceneSnapshot) {
        states = TimeglassStateUniforms(snapshot: snapshot, level: level, present: present)
        let level: PendulumTimeglassLevel = self.level
        let pass: CodedPartCache<TimeglassLitKey>.Pass = codedParts.code(
            snapshot.parts,
            key: { (part: TimeglassScenePart) in TimeglassLitKey(kind: part.kind, index: part.index) },
            source: { (part: TimeglassScenePart) in part.mesh },
            label: { (part: TimeglassScenePart) in "\(part.kind.rawValue) \(part.index)" },
            coding: { (part: TimeglassScenePart) in Self.code(part, snapshot: snapshot, level: level) })
        var list: [LitPart<TimeglassLitKey>] = []
        list.reserveCapacity(snapshot.parts.count + 1)
        uncoded = []
        for (part, entry) in zip(snapshot.parts, pass.entries) {
            let key: TimeglassLitKey = TimeglassLitKey(kind: part.kind, index: part.index)
            if entry.failure != nil { uncoded.insert(key) }
            list.append(LitPart(key: key, mesh: entry.mesh, programClass: TimeglassProgram(kind: part.kind).rawValue))
        }
        list.append(LitPart(key: .backdrop, mesh: PendulumTimeglassShaders.backdropMesh,
                            programClass: PendulumTimeglassShaders.backdropProgram))
        codeReason = pass.failureReason
        self.snapshot = snapshot
        parts.update(list)
        fallback?.update(snapshot)
    }
}

extension PendulumTimeglassLitDrawing: GlowLitScene {
    /// The tier's glow (nil at tier 3), never scaled by a variety. Range: any look. Cost: O(1). Deterministic.
    public static func glow(of look: TimeglassLook) -> GlowSetting? { look.glow }
}
#endif
