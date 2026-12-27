// MoireObservatoryLitDrawing — feature R03-G22-05 T-R03G2205-009, -013, -021, -025, -030 (agent C) (FR-R03G2205-003,
// 006 … 011; contracts/shaders.md §Lit drawing; research D5, D7; constitution I, III). Draws one Moire Observatory
// level at one setting, or between two settings that differ in one dial of one layer, through the shared keyed lit part
// drawing `LitPartDrawing`: a renderer per part with its kind's program (`MoireObservatoryShaders`), in the order
// backdrop (depth writes off), board, frame, marks, field, dials, stars, tally, verdict, then the gratings, a
// translucent class, far to near.
//
// Snapshots and changes: the drawing owns R03-G22-04's `MoireSceneCache`. During a change it draws the snapshot of the
// setting asked for, with the stars, the verdict and the changed grating once per setting: side 0 from the upper, side
// 1 from the lower one (`MoireChange`). The lower stars hold only those that the upper setting lacks. The parts are
// handed over at the first frame of a change; every further frame derives only the part states (`MoirePartState`), so
// it codes no mesh and builds no renderer. The last frame hands over the new snapshot alone. Whatever has no change
// cuts to the setting asked for.
//
// Codes and fail-closed paths (reason code r3-g22.look): a part whose codes are refused is drawn whole and uncoded, in
// its own draw only (`codeReason`). A setting the cache refuses keeps the drawn picture (`sceneReason`). A program,
// buffer or draw that fails starts the flat drawing of R03-G22-04 with the setting asked for (`fallbackReason`). A look
// out of range never arrives here, because `MoireLook.init` throws. No frame changes the play state.
//
// Thread affinity: `@MainActor`. Every GL object is made, used and released inside the `RenderScene` callbacks of the
// render host with the context current; look, codes and states are pure values. GPU ownership is the shared
// lifecycle's: `releaseGPU()` (also the memory warning) and a context loss leave only Swift values, from which the next
// frame rebuilds. Time never enters: the caller gives the frame of a change and the beat.
#if os(iOS)
import CVisualCoreGL
import Foundation
import MoireObservatoryCore
import MoireObservatoryScene
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// The identity of a lit part across snapshots (internal; the key of the shared drawing and of the tests).
///
/// Range: a part's kind, its index and its side; `kind` nil is the backdrop quad. Cost: O(1). Deterministic.
struct MoireDrawKey: Hashable, Sendable {
    /// The part's kind; nil for the backdrop quad.
    let kind: MoirePartKind?
    /// The part's index: the layer of a grating or dial, else 0.
    let index: Int
    /// 0 for a part drawn once or from the upper setting of a change, 1 from the lower one.
    let side: Int
    /// The backdrop quad's key.
    static let backdrop: MoireDrawKey = MoireDrawKey(kind: nil, index: 0, side: 0)
}

/// Draws a Moire Observatory setting lit (backdrop, nine part programs, the shared glow), on the main actor; falls back
/// to the flat drawing of R03-G22-04 when a program or buffer cannot be built.
///
/// Range: one level per drawing. Cost per frame: one draw per part plus the backdrop, at most 16 at rest and 19 in a
/// change. Deterministic: equal inputs and size give equal pixels on one runtime.
@MainActor
public final class MoireObservatoryLitDrawing: LitPartRenderScene {
    /// What a coded copy depends on beside the mesh: the kept stars change the codes of an unchanged stars mesh.
    private struct CodeKey: Hashable, Sendable {
        let key: MoireDrawKey
        let kept: Set<MoirePoint>
        let refused: Bool
    }

    /// One part to draw: its key, where it comes from and which setting of a change it stands for.
    private struct Source {
        let key: MoireDrawKey
        let part: MoireScenePart
        let snapshot: MoireSceneSnapshot
        let side: MoireSide
    }

    /// A running change: its pair of settings with their snapshots and the shares of the drawn frame.
    private struct Running {
        let change: MoireChange
        let lower: MoireSceneSnapshot
        let upper: MoireSceneSnapshot
        var step: MoireChangeFrame
    }

    /// The parts drawn uncoded and why, as "codes: <kind> <index>: <error>; …" in part order; nil when every part is
    /// coded. Cost: O(1). Deterministic.
    public private(set) var codeReason: String?
    /// Why the last request kept the previous picture (the cache refused a setting); nil otherwise. Cost: O(1).
    /// Deterministic.
    public private(set) var sceneReason: String?
    /// The camera of every frame; nil, the default, is the authored camera for the view's aspect. A new camera orders
    /// the gratings again only when the eye crosses their planes, and it rebuilds nothing. It never reaches the flat
    /// fallback. Range: any camera. Cost: O(layers). Deterministic.
    public var camera: OrbitCamera? {
        didSet {
            if gratingOrder() != slots { publish() }
        }
    }

    /// The drawn look (internal; tests).
    private(set) var look: MoireLook
    /// The level's palette, fixed at `init` (internal; tests).
    let palette: MoirePalette
    /// The level's variety, fixed at `init` (internal; tests).
    let variety: MoireVariety
    /// The states the next frame writes, by part (internal; tests).
    private(set) var states: [MoireDrawKey: MoirePartState] = [:]
    /// The wrapping effect scene's Reduce Flashing as last recorded (internal; tests).
    private(set) var reduceFlashing: Bool
    /// The coded copies made since creation (internal; the frames within a change add none).
    var codings: Int { codedParts.codings }
    /// The gratings in drawing order, far to near (internal; tests).
    private(set) var slots: [MoireGratingSlot] = []

    private let level: MoireObservatoryLevel
    /// The snapshot of the setting asked for last and accepted: the end of a running change.
    private var target: MoireSceneSnapshot
    /// The snapshot the last accepted change started from, so that its further frames ask the cache for nothing.
    private var origin: MoireSceneSnapshot
    private var running: Running?
    private var beat: Int = 0
    private var reduceMotion: Bool = false
    private var increasedContrast: Bool = false
    /// The kind whose codes the next hand-over refuses; set by the test seam only.
    private var refusedKind: MoirePartKind?
    /// The setting whose dials, field and tally are drawn instead of the asked one's; set by the test seam only.
    private var settledSetting: MoireSetting?
    /// The parts of the last hand-over, the uncoded ones among them, and their meshes for the shared drawing.
    private var sources: [Source] = []
    private var uncoded: Set<MoireDrawKey> = []
    private var opaqueParts: [LitPart<MoireDrawKey>] = []
    private var gratingParts: [MoireDrawKey: LitPart<MoireDrawKey>] = [:]
    private let cache: MoireSceneCache
    private var codedParts: CodedPartCache<CodeKey> = CodedPartCache<CodeKey>()
    private let parts: LitPartDrawing<MoireDrawKey>
    private let life: LitDrawingLifecycle<MoireDrawKey, MoireObservatoryGeometryDrawing>

    /// A drawing at rest on `setting`; the snapshot is compiled and coded now, GPU work starts at the host's `setup`.
    ///
    /// Range: a board of the level. Cost: one scene compile. Deterministic.
    /// - Throws: the cache's `MoireObservatorySceneError` for a refused first snapshot.
    public init(level: MoireObservatoryLevel, setting: MoireSetting, look: MoireLook, palette: MoirePalette,
                variety: MoireVariety, reduceFlashing: Bool = false) throws(MoireObservatorySceneError) {
        let cache: MoireSceneCache = MoireSceneCache(level: level)
        let first: MoireSceneSnapshot = try cache.snapshot(setting, tier: look.tier)
        self.level = level
        self.look = look
        self.palette = palette
        self.variety = variety
        self.reduceFlashing = reduceFlashing
        self.cache = cache
        self.target = first
        self.origin = first
        self.parts = LitPartDrawing<MoireDrawKey>(label: "moire-observatory-lit") { (index: Int) in
            MoireObservatoryShaders.programSource(classIndex: index)
        }
        self.life = LitDrawingLifecycle<MoireDrawKey, MoireObservatoryGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        parts.translucentClasses = MoireProgram.translucent
        hand()
    }

    // MARK: Requests

    /// Another setting, at rest (a cut). A refusal sets `sceneReason` and keeps the picture. No GL call. Range: any.
    /// Cost: one cached snapshot. Deterministic.
    public func update(_ setting: MoireSetting) {
        guard let next = snapshot(setting) else { return }
        sceneReason = nil
        rest(next)
    }

    /// Frame `frame` of `length` of the edit from one setting to another; `length` nil takes the look's length for the
    /// variety. Settings that differ in anything but one dial of one layer, a bad frame, a length outside 18 … 60, two
    /// detail rows or Reduce Motion cut to `to`; the last frame is `to` at rest. A setting the cache refuses, at either
    /// end, sets `sceneReason` and keeps the picture. Within a change only uniforms change. No GL call. Range: any.
    /// Cost: O(records); the first frame codes the changed parts. Deterministic.
    public func setChange(from: MoireSetting, to: MoireSetting, frame: Int, length: Int? = nil) {
        guard let start = snapshot(from), let end = snapshot(to) else { return }
        sceneReason = nil
        origin = start
        let frames: Int = length ?? look.changeLength(variety: variety)
        guard !reduceMotion, frame < frames, start.tier == end.tier, start.detailTier == end.detailTier,
              let change = MoireChange(level: level, from: from, to: to),
              let step = change.frame(frame, of: frames, look: look) else {
            rest(end)
            return
        }
        let isDrawn: Bool = running?.change == change && target.tier == end.tier && refusedKind == nil
        target = end
        running = Running(change: change, lower: change.forward ? start : end, upper: change.forward ? end : start,
                          step: step)
        if isDrawn { refreshStates() } else { hand() }
    }

    /// Replaces the look (a governor step); a new tier ends a running change on its `to` and asks the cache for its
    /// detail row. No GL call. Range: any checked look. Cost: O(1) or one cached snapshot. Deterministic.
    public func setLook(_ look: MoireLook) {
        self.look = look
        guard look.tier != target.tier else { return }
        guard let next = snapshot(target.setting) else {
            rest(target)
            return
        }
        sceneReason = nil
        rest(next)
    }

    /// The frame index of the next frame, reduced modulo the variety's beat period when drawn. A uniform only. Range:
    /// any integer. Cost: O(1). Deterministic.
    public func setBeat(_ frameIndex: Int) { beat = frameIndex }

    /// While on, the drawn beat is 0 and a change is cut to its `to` at once. No GL call. Range: either value. Cost:
    /// O(1) or one hand-over. Deterministic.
    public func setReduceMotion(_ on: Bool) {
        reduceMotion = on
        if on, running != nil { rest(target) }
    }

    /// Records the wrapping effect scene's Reduce Flashing: its glow intensity is halved and the shared flash limit
    /// appended. The beat keeps running; the drawing's own pixels do not depend on it. Range: either value. Cost: O(1).
    /// Deterministic.
    public func setReduceFlashing(_ on: Bool) { reduceFlashing = on }

    /// While on, the look's values for increased contrast and a black backdrop are drawn. Uniforms only. Range: either
    /// value. Cost: O(1). Deterministic.
    public func setIncreasedContrast(_ on: Bool) { increasedContrast = on }

    /// Releases every GPU object of the drawing and its fallback; the next frame rebuilds from CPU state. Idempotent.
    /// Cost: O(parts). Deterministic.
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
    }

    // MARK: Lit scene

    /// The shared lit lifecycle (`LitPartRenderScene`). Cost: O(1). Deterministic.
    public var litLifecycle: any LitLifecycleControl<MoireObservatoryGeometryDrawing> { life }

    /// What a lit frame draws (`LitPartRenderScene`): the snapshot of the setting asked for. Cost: O(1). Deterministic.
    public var litContent: MoireSceneSnapshot? { target }

    /// The flat drawing of the setting asked for, with its own camera, for the lifecycle's fallback. Cost: O(parts).
    /// Deterministic.
    public func unlitDrawing() -> MoireObservatoryGeometryDrawing? {
        MoireObservatoryGeometryDrawing(snapshot: target)
    }

    /// Draws the backdrop and every part in the program order; called by the shared lifecycle. Range: any size above 0.
    /// Cost: one draw per part plus the backdrop. Deterministic.
    /// - Throws: what the shared drawing throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content: MoireSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let view: MoireView = camera.map { MoireView(camera: $0, width: width, height: height) }
            ?? MoireView(snapshot: content, width: width, height: height)
        let frame: LitCameraFrame = LitProgramUniforms.frame(view.camera, width: width, height: height)
        let centre: SIMD2<Float> = RadialBackdropFrame.centre(content.boundsCentre,
                                                              viewProjection: frame.viewProjection, width: width,
                                                              height: height)
        let half: Float = RadialBackdropFrame.halfDiagonal(width: width, height: height)
        let look: MoireLook = self.look, palette: MoirePalette = self.palette, variety: MoireVariety = self.variety
        let contrast: Bool = increasedContrast, drawn: Int = drawnBeat()
        let levels: MoireLevels = look.levels(increasedContrast: contrast)
        let states: [MoireDrawKey: MoirePartState] = self.states
        try parts.draw(context: context, order: MoireObservatoryShaders.programOrder) { key, _, program in
            guard let state = states[key] else {
                vcglDepthMask(GLboolean(GL_FALSE))
                MoireObservatoryShaders.setBackdrop(program, look: look, palette: palette, increasedContrast: contrast,
                                                    centre: centre, halfDiagonal: half)
                return
            }
            // The shared drawing switches the writes off again for a translucent class.
            vcglDepthMask(GLboolean(GL_TRUE))
            LitProgramUniforms.setCamera(program, mvp: frame.mvp, eye: frame.eye)
            MoireObservatoryShaders.setLook(program, look: look, levels: levels, palette: palette, variety: variety,
                                            state: state)
            MoireObservatoryShaders.setState(program, state: state, view: view)
            MoireObservatoryShaders.setBeat(program, look: look, levels: levels, variety: variety, state: state,
                                            beat: drawn)
        }
    }

    /// The drawing inside a glow-wrapping effect scene (`EffectScene.glowWrapped` with `glow(of:)`). Range: as `init`.
    /// Cost: as `init`. Deterministic.
    /// - Throws: what `init` throws.
    public static func effectScene(level: MoireObservatoryLevel, setting: MoireSetting, look: MoireLook,
                                   palette: MoirePalette, variety: MoireVariety,
                                   reduceFlashing: Bool) throws(MoireObservatorySceneError) -> EffectScene {
        let lit: MoireObservatoryLitDrawing = try MoireObservatoryLitDrawing(
            level: level, setting: setting, look: look, palette: palette, variety: variety,
            reduceFlashing: reduceFlashing)
        return EffectScene.glowWrapped(content: lit, glow: glow(of: look), reduceFlashing: reduceFlashing)
    }

    // MARK: Internals

    /// The beat a frame draws: 0 under Reduce Motion, else the frame index reduced into 0 … period − 1 of the
    /// variety's beat period. Cost: O(1). Deterministic.
    func drawnBeat() -> Int {
        reduceMotion ? 0 : TravellingWave.reducedBeat(beat, period: look.beatPeriod(variety: variety))
    }

    /// The renderer built for the part (`kind`, `index`, `side`), or nil (tests prove which renderers a request keeps).
    /// Cost: O(1). Deterministic.
    func renderer(_ kind: MoirePartKind, _ index: Int, side: Int = 0) -> ShaderMeshRenderer? {
        parts.renderer(for: MoireDrawKey(kind: kind, index: index, side: side))
    }

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam: draws dials, field and tally of `setting` instead of the asked one's (R4), now and in every later
    /// hand-over; nil draws the real ones again. A setting the cache refuses changes nothing. No GL call. Cost: one
    /// cached snapshot and one hand-over. Deterministic.
    func useSettledPartsForTesting(_ setting: MoireSetting?) {
        settledSetting = setting
        hand()
    }

    /// Test seam: the next hand-over codes no part of `kind`, once; nil takes an unused refusal back. The next request
    /// hands over even when it asks for the drawn setting. No GL call. Cost: O(1). Deterministic.
    func refuseCodesForTesting(_ kind: MoirePartKind?) { refusedKind = kind }
    #endif

    /// The snapshot of `setting` at the look's tier: a held one, else the cache's; nil with `sceneReason` set when the
    /// cache refuses it.
    private func snapshot(_ setting: MoireSetting) -> MoireSceneSnapshot? {
        for held in [target, origin] where held.setting == setting && held.tier == look.tier { return held }
        do {
            return try cache.snapshot(setting, tier: look.tier)
        } catch {
            sceneReason = "scene: \(error)"
            return nil
        }
    }

    /// Ends a change and draws `snapshot` alone; nothing is handed over when it is already drawn at rest.
    private func rest(_ snapshot: MoireSceneSnapshot) {
        let isDrawn: Bool = running == nil && refusedKind == nil && target.setting == snapshot.setting
            && target.tier == snapshot.tier
        running = nil
        target = snapshot
        if !isDrawn { hand() }
    }

    /// The parts of the next hand-over in scene order: those of the setting asked for, but in a change the stars, the
    /// verdict and the changed grating of the upper and of the lower setting.
    private func collected() -> [Source] {
        var settled: MoireSceneSnapshot = target
        if let settledSetting, let other = try? cache.snapshot(settledSetting, tier: target.tier) { settled = other }
        var list: [Source] = []
        func add(_ snapshot: MoireSceneSnapshot, _ side: MoireSide, where isWanted: (MoireScenePart) -> Bool) {
            for part in snapshot.parts where isWanted(part) {
                let key: MoireDrawKey = MoireDrawKey(kind: part.kind, index: part.index, side: side == .lower ? 1 : 0)
                list.append(Source(key: key, part: part, snapshot: snapshot, side: side))
            }
        }
        let changing: (MoireScenePart) -> Bool = { [running] (part: MoireScenePart) -> Bool in
            guard let running else { return false }
            return part.kind == .stars || part.kind == .verdict
                || (part.kind == .grating && part.index == running.change.layer)
        }
        let settles: (MoireScenePart) -> Bool = { $0.kind == .dial || $0.kind == .field || $0.kind == .tally }
        add(target, .single) { !settles($0) && !changing($0) }
        add(settled, .single, where: settles)
        if let running {
            add(running.upper, .upper, where: changing)
            add(running.lower, .lower) { changing($0) && !($0.kind == .verdict && running.change.sameVerdict) }
        }
        return list
    }

    /// Hands the wanted parts over: the coded copies of those whose mesh or kept stars changed, the uncoded keys and
    /// their reason, the states, the parts for the shared drawing and the running fallback.
    private func hand() {
        let level: MoireObservatoryLevel = self.level
        let refused: MoirePartKind? = refusedKind
        refusedKind = nil
        sources = collected()
        let kept: Set<MoirePoint> = MoirePartCodes.kept(level: level, lower: running?.change.lower ?? target.setting,
                                                        upper: running?.change.upper ?? target.setting)
        let pass: CodedPartCache<CodeKey>.Pass = codedParts.code(
            sources,
            key: { (source: Source) -> CodeKey in
                CodeKey(key: source.key, kept: source.part.kind == .stars ? kept : [],
                        refused: source.part.kind == refused)
            },
            source: { (source: Source) -> Mesh in source.part.mesh },
            label: { (source: Source) -> String in "\(source.part.kind.rawValue) \(source.part.index)" },
            coding: { (source: Source) -> CodedPartCache<CodeKey>.Entry in
                Self.code(source, level: level, kept: kept, isRefused: source.part.kind == refused)
            })
        codeReason = pass.failureReason
        uncoded = []
        opaqueParts = []
        gratingParts = [:]
        for (source, entry) in zip(sources, pass.entries) {
            if entry.failure != nil { uncoded.insert(source.key) }
            // The lower setting may have no star that the upper one lacks.
            if entry.mesh.indices.isEmpty { continue }
            let part: LitPart<MoireDrawKey> = LitPart(key: source.key, mesh: entry.mesh,
                                                      programClass: MoireProgram(kind: source.part.kind).rawValue)
            if source.part.kind == .grating {
                gratingParts[source.key] = part
            } else {
                opaqueParts.append(part)
            }
        }
        refreshStates()
        publish()
        fallback?.update(target)
    }

    /// The coded copy of a part (its own mesh for a kind without codes; of the lower stars only the changing ones), or,
    /// when the codes are refused, the whole part with code 0 everywhere and the failure's text. Never throws.
    private static func code(_ source: Source, level: MoireObservatoryLevel, kept: Set<MoirePoint>,
                             isRefused: Bool) -> CodedPartCache<CodeKey>.Entry {
        let part: MoireScenePart = source.part
        var failure: String = "refused by the test seam"
        if !isRefused {
            do {
                let mesh: Mesh = try MoirePartCodes.coded(part, snapshot: source.snapshot, level: level, kept: kept)
                let isLowerStars: Bool = part.kind == .stars && source.side == .lower
                return CodedPartCache<CodeKey>.Entry(
                    source: part.mesh, mesh: isLowerStars ? MoirePartCodes.changingStars(mesh) : mesh, failure: nil)
            } catch {
                failure = "\(error)"
            }
        }
        return CodedPartCache<CodeKey>.Entry(source: part.mesh, mesh: VertexCode.uncoded(part.mesh), failure: failure)
    }

    /// The state of every handed part at the drawn frame of the running change, neutral at rest. No mesh is touched.
    private func refreshStates() {
        var next: [MoireDrawKey: MoirePartState] = [:]
        next.reserveCapacity(sources.count)
        for source in sources {
            next[source.key] = MoirePartState(part: source.part, snapshot: source.snapshot, level: level,
                                              side: source.side, change: running?.change, frame: running?.step,
                                              coded: !uncoded.contains(source.key))
        }
        states = next
    }

    /// The gratings far to near for the camera's eye. The authored eye stands before every plane at each aspect, so its
    /// order needs no view size.
    private func gratingOrder() -> [MoireGratingSlot] {
        let view: OrbitCamera = camera ?? MoireObservatorySceneCompiler.camera(target)
        return MoirePartCodes.gratingOrder(level: level, eye: view.eye, change: running?.change)
    }

    /// Gives the shared drawing the opaque parts, the gratings far to near and the backdrop quad.
    private func publish() {
        slots = gratingOrder()
        var list: [LitPart<MoireDrawKey>] = opaqueParts
        list.reserveCapacity(opaqueParts.count + slots.count + 1)
        for slot in slots {
            let key: MoireDrawKey = MoireDrawKey(kind: .grating, index: slot.layer, side: slot.side == .lower ? 1 : 0)
            if let part = gratingParts[key] { list.append(part) }
        }
        list.append(LitPart(key: .backdrop, mesh: MoireObservatoryShaders.backdropMesh,
                            programClass: MoireObservatoryShaders.backdropProgram))
        parts.update(list)
    }
}

extension MoireObservatoryLitDrawing: GlowLitScene {
    /// The tier's glow (nil at tier 3), never scaled by a variety. Range: any look. Cost: O(1). Deterministic.
    public static func glow(of look: MoireLook) -> GlowSetting? { look.glow }
}
#endif
