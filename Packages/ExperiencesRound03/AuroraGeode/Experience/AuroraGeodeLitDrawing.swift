// AuroraGeodeLitDrawing — feature R03-G23-05 T-R03G2305-009, -015, -022, -027, -032, -037 (agent D) (FR-R03G2305-001,
// 004 … 008, 010, 011; contracts/shaders.md §Lit drawing). Draws one Aurora Geode level lit, at one setting or between
// two, through the shared keyed lit part drawing `LitPartDrawing`: a renderer per part with its kind's program
// (`AuroraGeodeShaders`), in the order backdrop (depth writes off), ground, crystal, panes, lattice, target, sources,
// fans, marks, verdict, curtains. The curtains are the one translucent class; the states of that class are the shared
// drawing's. The camera is the level camera, or the one the caller set; the backdrop is centred on its target.
//
// Snapshots and steps: the drawing owns R03-G23-04's `AuroraGeodeSceneCache`. A step moves two snapshots' parts by
// uniforms only (`AuroraGeodeStateUniforms`): marks and curtains are one union of both auroras, and a light that
// changes has its source and its fan twice, of which a frame draws one. The part list is the same for every frame
// within a step, so nothing is coded and no renderer is built, and frame i of an undo equals frame N − i. The end
// frames draw the resting snapshot. Everything that is no step cuts to the snapshot the step was going to.
//
// Curtain order: far to near for the eye of the frame, computed in `drawLit` (the camera and the aspect move the eye
// without a new union); the part list is handed over again only when the order changed.
//
// Codes and fail-closed paths: a part whose codes are refused is drawn uncoded and unmoved, writes its state "none" in
// its own draw, and is listed in `codeReason`. Curtains without codes are drawn opaque at the stray luminance without
// bars. A refused setting keeps the picture and sets `sceneReason`. A program or buffer that cannot be built starts
// the flat drawing of R03-G23-04, owned by the shared lifecycle.
//
// Threading: main actor, GL with the context current. Nothing here reads or writes a play. After `releaseGPU()` (also
// the memory warning) or a context loss only the snapshots remain, from which the next frame rebuilds. Time never
// enters: the caller gives the frame of a step and the beat.
#if os(iOS)
import AuroraGeodeCore
import AuroraGeodeScene
import CVisualCoreGL
import Foundation
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// The identity of a lit part across snapshots (internal; the key of the shared drawing, of the coded copies and of the
/// tests).
///
/// Range: a draw kind, its light for a source or fan, and its snapshot; `kind` nil is the backdrop quad. Cost: O(1).
/// Deterministic.
struct AuroraGeodeLitKey: Hashable, Sendable {
    /// The part's draw kind; nil for the backdrop quad.
    let kind: AuroraGeodeDrawKind?
    /// The light of a source or fan, else 0.
    let index: Int
    /// False only for a source, fan or verdict of the older snapshot that the newer one shows differently.
    let newer: Bool
    /// The backdrop quad's key.
    static let backdrop: AuroraGeodeLitKey = AuroraGeodeLitKey(kind: nil, index: 0, newer: true)
}

/// Draws one level lit; the flat drawing of R03-G23-04 is its fallback.
///
/// Range: one level per drawing. Cost per frame: at most 17 draws. Deterministic: equal inputs and size give equal
/// pixels on one runtime.
@MainActor
public final class AuroraGeodeLitDrawing: LitPartRenderScene {
    /// A coded copy of a part's mesh, or the uncoded copy and its failure.
    typealias CodedPart = CodedPartCache<AuroraGeodeLitKey>.Entry

    /// One snapshot part to draw under its own key.
    private struct PartSource {
        let part: AuroraGeodeScenePart
        let kind: AuroraGeodeDrawKind
        let detailTier: Int
        let newer: Bool
        var key: AuroraGeodeLitKey { AuroraGeodeLitKey(kind: kind, index: part.index, newer: newer) }
        var label: String { "\(part.kind.rawValue) \(part.index)" + (newer ? "" : " of the older setting") }
    }

    /// A step as it was asked for; its frames differ in `frame` only.
    private struct Request: Equatable {
        let from: AuroraGeodeSetting
        let to: AuroraGeodeSetting
        let length: Int
        let undo: Bool
        /// The setting the step runs to.
        var goal: AuroraGeodeSetting { undo ? from : to }
    }

    /// Why parts were drawn without codes, as "codes: <part>: <error>; …" over every failing part, or nil. Range: any
    /// text. Cost: O(1). Deterministic.
    public private(set) var codeReason: String?
    /// Why the last request kept the previous picture, or nil. Range: any text. Cost: O(1). Deterministic.
    public private(set) var sceneReason: String?

    /// The drawn look (internal; tests).
    private(set) var look: AuroraGeodeLook
    /// The level's palette, fixed at `init` (internal; tests).
    let palette: AuroraGeodePalette
    /// The level's variety, fixed at `init` (internal; tests).
    let variety: AuroraGeodeVariety
    /// The states the next frame writes (internal; tests).
    private(set) var states: AuroraGeodeStateUniforms
    /// The keys drawn without codes (internal; tests).
    private(set) var uncoded: Set<AuroraGeodeLitKey> = []
    /// The curtains far to near as handed over (internal; tests).
    private(set) var curtainOrder: [AuroraGeodeLane] = []
    /// The wrapping effect scene's Reduce Flashing as last recorded (internal; tests).
    private(set) var reduceFlashing: Bool

    private let level: AuroraGeodeLevel
    private let cache: AuroraGeodeSceneCache
    /// The snapshot at p = 0; equal to `newer` at rest.
    private var older: AuroraGeodeSceneSnapshot
    /// The snapshot at p = 1, or the resting one.
    private var newer: AuroraGeodeSceneSnapshot
    /// The step between them; nil at rest.
    private var step: AuroraGeodeStep?
    /// The running step's request; kept on its end frames, which draw a resting snapshot.
    private var running: Request?
    /// Whether the cache made the drawn snapshots; false only after the test seam.
    private var isCached: Bool = true
    private var beat: Int = 0
    private var camera: OrbitCamera?
    private var showsVerdict: Bool = true
    private var reduceMotion: Bool = false

    private var codedParts: CodedPartCache<AuroraGeodeLitKey> = CodedPartCache<AuroraGeodeLitKey>()
    /// Every part but the curtains, as handed over.
    private var otherParts: [LitPart<AuroraGeodeLitKey>] = []
    /// The curtains in lane order, or their uncoded copy; nil when none could be made.
    private var curtains: Mesh?
    /// Whether the parts were dropped by `releaseGPU` and must be made again before the next frame.
    private var needsParts: Bool = false
    /// The eye of the last frame, for the order of a hand-over between frames.
    private var eye: Vec3
    private let parts: LitPartDrawing<AuroraGeodeLitKey>
    private let life: LitDrawingLifecycle<AuroraGeodeLitKey, AuroraGeodeGeometryDrawing>

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam: kinds a frame leaves out. Default: none.
    var hiddenKindsForTesting: Set<AuroraGeodeDrawKind> = []
    /// Test seam: the draws of the last lit frame, the backdrop counted.
    private(set) var drawCountForTesting: Int = 0
    /// Test seam: the kind whose codes are refused; its parts are coded again at once.
    var refusedCodesForTesting: AuroraGeodeDrawKind? {
        didSet {
            codedParts = CodedPartCache<AuroraGeodeLitKey>()
            hand()
        }
    }
    #endif

    /// The drawing at rest on `setting`, seen by the level camera with its verdict; the snapshot is compiled and coded
    /// now, GPU work starts at the host's `setup`. A later refusal sets `sceneReason`.
    ///
    /// Range: a board of the level. Cost: one snapshot. Deterministic.
    /// - Throws: what the scene cache throws for the first snapshot.
    public init(level: AuroraGeodeLevel, setting: AuroraGeodeSetting, look: AuroraGeodeLook,
                palette: AuroraGeodePalette, variety: AuroraGeodeVariety,
                reduceFlashing: Bool = false) throws(AuroraGeodeSceneError) {
        let cache: AuroraGeodeSceneCache = AuroraGeodeSceneCache(level: level)
        let first: AuroraGeodeSceneSnapshot = try cache.snapshot(setting: setting, tier: look.tier)
        self.level = level
        self.cache = cache
        self.look = look
        self.palette = palette
        self.variety = variety
        self.reduceFlashing = reduceFlashing
        self.older = first
        self.newer = first
        self.states = AuroraGeodeStateUniforms(older: first, newer: first, level: level, step: nil,
                                               showsVerdict: true)
        self.eye = AuroraGeodeStep.levelCamera(level).eye
        self.parts = LitPartDrawing<AuroraGeodeLitKey>(label: "aurora-geode-lit") { (index: Int) in
            AuroraGeodeShaders.programSource(classIndex: index)
        }
        self.life = LitDrawingLifecycle<AuroraGeodeLitKey, AuroraGeodeGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        parts.translucentClasses = [AuroraGeodeProgram.curtain.rawValue]
        hand()
    }

    // MARK: Requests

    /// Cuts to `setting`; a refused one ends a running step at its goal, else keeps the picture, and sets
    /// `sceneReason`. No GL call. Range: any. Cost: at most one snapshot. Deterministic.
    public func update(setting: AuroraGeodeSetting) {
        rest(on: setting, keeping: nil)
    }

    /// Shows frame `frame` of the step between an older and a newer setting. `from` is the older and `to` the newer
    /// one whichever way the step runs; `undo` runs the frames backward. `length` nil takes the look's step length.
    ///
    /// A length of 0 … 19, a frame outside 0 … length, Reduce Motion or snapshots that do not match cut to `to`, or to
    /// `from` with `undo`. A refused setting is handled as by `update`. No GL call; within a step only uniforms change.
    /// Range: any. Cost: at most two snapshots, once per step. Deterministic.
    public func setStep(from: AuroraGeodeSetting, to: AuroraGeodeSetting, frame: Int, length: Int? = nil, undo: Bool) {
        let frames: Int = length ?? look.stepLength(variety: variety)
        let request: Request = Request(from: from, to: to, length: frames, undo: undo)
        guard !reduceMotion, let step = AuroraGeodeStep(frame: frame, length: frames, undo: undo) else {
            rest(on: request.goal, keeping: nil)
            return
        }
        if let end = step.blend.restingTick {
            rest(on: end == 0 ? from : to, keeping: request)
            return
        }
        do {
            let first: AuroraGeodeSceneSnapshot = try snapshot(from)
            let second: AuroraGeodeSceneSnapshot = try snapshot(to)
            guard Self.match(first, second) else {
                rest(on: request.goal, keeping: nil)
                return
            }
            sceneReason = nil
            running = request
            show(first, second, step: step)
        } catch {
            refuse(error, unless: request)
        }
    }

    /// Another look: the uniforms follow it, and another tier takes its snapshots again and keeps the frame. A refused
    /// tier keeps the drawn snapshots and sets `sceneReason`. No GL call. Range: any checked look. Cost: at most two
    /// snapshots. Deterministic.
    public func setLook(_ look: AuroraGeodeLook) {
        let sameTier: Bool = look.tier == newer.tier
        self.look = look
        guard !sameTier else { return }
        do {
            let second: AuroraGeodeSceneSnapshot = try snapshot(newer.setting)
            let first: AuroraGeodeSceneSnapshot = step == nil ? second : try snapshot(older.setting)
            sceneReason = nil
            if step != nil, let goal = running?.goal, !Self.match(first, second) {
                running = nil
                let end: AuroraGeodeSceneSnapshot = first.setting == goal ? first : second
                show(end, end, step: nil)
            } else {
                show(first, second, step: step)
            }
        } catch {
            sceneReason = "scene: \(error)"
        }
    }

    /// The frame index of the beat, reduced modulo the variety's beat period when drawn. A uniform only. Range: any
    /// integer. Cost: O(1). Deterministic.
    public func setBeat(_ frameIndex: Int) { beat = frameIndex }

    /// The camera of the next frames; nil is the level camera, which is the same for every setting. One with an eye
    /// that is not finite is drawn as nil. Range: any. Cost: O(1). Deterministic.
    public func setCamera(_ camera: OrbitCamera?) { self.camera = camera }

    /// Whether ring, frame or plate is drawn (default true); the named mark is dark only with its plate. Range: either
    /// value. Cost: O(records). Deterministic.
    public func setShowsVerdict(_ on: Bool) {
        showsVerdict = on
        states = currentStates()
    }

    /// Reduce Motion: cuts steps, a running one at once to its goal, and holds the beat at 0. Range: either value.
    /// Cost: at most one cached snapshot. Deterministic.
    public func setReduceMotion(_ on: Bool) {
        reduceMotion = on
        if on, let running { rest(on: running.goal, keeping: nil) }
    }

    /// Reduce Flashing: the shared flash rule of the glow (half its strength and the flash limit); recorded here only,
    /// the drawing's own pixels do not depend on it. Range: either value. Cost: O(1). Deterministic.
    public func setReduceFlashing(_ on: Bool) { reduceFlashing = on }

    /// Releases every GPU object of the drawing and its fallback, and the coded copies; the next frame makes them again
    /// from the snapshots. Idempotent. Range: any state. Cost: O(parts). Deterministic.
    public func releaseGPU() {
        parts.release()
        parts.update([])
        codedParts = CodedPartCache<AuroraGeodeLitKey>()
        otherParts = []
        curtains = nil
        needsParts = true
        fallback?.releaseGPU()
    }

    // MARK: Lit scene

    /// The shared lifecycle, without its internal key type. Range: one per drawing. Cost: O(1). Deterministic.
    public var litLifecycle: any LitLifecycleControl<AuroraGeodeGeometryDrawing> { life }

    /// The resting snapshot, or the one a step is going to. Range: never nil. Cost: O(1). Deterministic.
    public var litContent: AuroraGeodeSceneSnapshot? { content }

    /// The flat drawing of `litContent`. Range: never nil. Cost: O(parts). Deterministic.
    public func unlitDrawing() -> AuroraGeodeGeometryDrawing? {
        AuroraGeodeGeometryDrawing(snapshot: content)
    }

    /// One lit frame; called by the shared lifecycle. Range: a frame of at least 1 × 1 pixel. Cost: at most 17 draws,
    /// and one hand-over when the curtain order changed. Deterministic.
    /// - Throws: what the shared drawing throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content: AuroraGeodeSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let camera: OrbitCamera = self.drawnCamera(aspect: Double(width) / Double(height))
        let frame: LitCameraFrame = LitProgramUniforms.frame(camera, width: width, height: height)
        let centre: SIMD2<Float> = RadialBackdropFrame.centre(camera.target, viewProjection: frame.viewProjection,
                                                              width: width, height: height)
        let half: Float = RadialBackdropFrame.halfDiagonal(width: width, height: height)
        eye = camera.eye
        if needsParts {
            hand()
        } else {
            let order: [AuroraGeodeLane] = AuroraGeodePartCodes.order(curtainOrder, level: level, eye: eye)
            if order != curtainOrder { handCurtains(order) }
        }
        let values: AuroraGeodeFrameValues = AuroraGeodeFrameValues(states: states, look: look, palette: palette,
                                                                    variety: variety, beat: drawnBeat())
        let uncoded: Set<AuroraGeodeLitKey> = self.uncoded
        // Opacity belongs to the class, so curtains without codes leave the translucent classes for this frame.
        let opaque: Bool = uncoded.contains(AuroraGeodeLitKey(kind: .curtains, index: 0, newer: true))
        parts.translucentClasses = opaque ? [] : [AuroraGeodeProgram.curtain.rawValue]
        #if DEBUG || VISUALCORE_AUTOMATION
        drawCountForTesting = 0
        #endif
        try parts.draw(context: context, order: drawOrder()) { key, _, program in
            #if DEBUG || VISUALCORE_AUTOMATION
            self.drawCountForTesting += 1
            #endif
            guard let kind = key.kind else {
                vcglDepthMask(GLboolean(GL_FALSE))
                AuroraGeodeShaders.setBackdrop(program, look: values.look, palette: values.palette, centre: centre,
                                               halfDiagonal: half)
                return
            }
            vcglDepthMask(GLboolean(GL_TRUE))
            LitProgramUniforms.setCamera(program, mvp: frame.mvp, eye: frame.eye)
            AuroraGeodeShaders.setPart(program, kind: kind, index: key.index, coded: !uncoded.contains(key),
                                       values: values)
        }
    }

    /// The drawing of the same inputs inside `EffectScene.glowWrapped` with `glow(of:)`. Range: as `init`. Cost: as
    /// `init`. Deterministic.
    /// - Throws: what `init` throws.
    public static func effectScene(level: AuroraGeodeLevel, setting: AuroraGeodeSetting, look: AuroraGeodeLook,
                                   palette: AuroraGeodePalette, variety: AuroraGeodeVariety,
                                   reduceFlashing: Bool) throws(AuroraGeodeSceneError) -> EffectScene {
        let lit: AuroraGeodeLitDrawing = try AuroraGeodeLitDrawing(level: level, setting: setting, look: look,
                                                                   palette: palette, variety: variety,
                                                                   reduceFlashing: reduceFlashing)
        return EffectScene.glowWrapped(content: lit, glow: glow(of: look), reduceFlashing: reduceFlashing)
    }

    // MARK: Internals

    /// The beat a frame draws: 0 under Reduce Motion, else the frame index reduced into 0 … period − 1. Cost: O(1).
    /// Deterministic.
    func drawnBeat() -> Int {
        reduceMotion ? 0 : TravellingWave.reducedBeat(beat, period: look.beatPeriod(variety: variety))
    }

    /// The camera a frame draws with: the caller's when its eye is finite, else the level camera. Cost: O(1).
    /// Deterministic.
    func drawnCamera(aspect: Double) -> OrbitCamera {
        if let camera, camera.eye.x.isFinite, camera.eye.y.isFinite, camera.eye.z.isFinite { return camera }
        return AuroraGeodeStep.levelCamera(level, aspect: aspect)
    }

    /// The program classes of the next frame in draw order: one source and one fan per light, the drawn verdict when
    /// it shows something. Cost: O(lights). Deterministic.
    func drawOrder() -> [Int] {
        typealias Shaders = AuroraGeodeShaders
        var kinds: [(kind: AuroraGeodeDrawKind, index: Int, newer: Bool)] = []
        for kind in [AuroraGeodeDrawKind.ground, .crystal, .panes, .lattice, .target] { kinds.append((kind, 0, true)) }
        for kind in [AuroraGeodeDrawKind.source, .fan] {
            for (index, pose) in states.poses.enumerated() { kinds.append((kind, index, pose.newer)) }
        }
        kinds.append((.marks, 0, true))
        if states.verdict.kind != .none {
            let sameText: Bool = older.verdict == newer.verdict
            kinds.append((.verdict, 0, sameText || step?.showsNewer ?? true))
        }
        kinds.append((.curtains, 0, true))
        #if DEBUG || VISUALCORE_AUTOMATION
        let hidden: Set<AuroraGeodeDrawKind> = hiddenKindsForTesting
        kinds.removeAll { hidden.contains($0.kind) }
        #endif
        return [AuroraGeodeProgram.backdrop.rawValue]
            + kinds.map { Shaders.programClass($0.kind, index: $0.index, newer: $0.newer) }
    }

    /// The renderer built for a part, or nil (tests prove which renderers a request keeps). Cost: O(1).
    func renderer(_ kind: AuroraGeodeDrawKind, _ index: Int = 0, newer: Bool = true) -> ShaderMeshRenderer? {
        parts.renderer(for: AuroraGeodeLitKey(kind: kind, index: index, newer: newer))
    }

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam: draws `snapshot` of this level at rest in place of a compiled one; the next request replaces it. No
    /// GL call. Cost: one coding pass.
    func useSnapshotForTesting(_ snapshot: AuroraGeodeSceneSnapshot) {
        sceneReason = nil
        running = nil
        older = snapshot
        newer = snapshot
        step = nil
        states = currentStates()
        hand()
        isCached = false
    }
    #endif

    /// The snapshot a fallback draws: the goal of a running step, else the resting one.
    private var content: AuroraGeodeSceneSnapshot {
        step != nil && running?.undo == true ? older : newer
    }

    /// Rests on `setting`; `request` is the step whose end frame this is, nil for a cut.
    private func rest(on setting: AuroraGeodeSetting, keeping request: Request?) {
        do {
            let end: AuroraGeodeSceneSnapshot = try snapshot(setting)
            sceneReason = nil
            running = request
            show(end, end, step: nil)
        } catch {
            refuse(error, unless: request)
        }
    }

    /// Records a refusal. A step other than `request` that was running ends at its goal; else the picture stays.
    private func refuse(_ error: any Error, unless request: Request?) {
        if let ended = running, ended != request, let goal = try? snapshot(ended.goal) {
            running = nil
            show(goal, goal, step: nil)
        }
        sceneReason = "scene: \(error)"
    }

    /// The snapshot of `setting` at the look's tier: a drawn one when it is the wanted one, else the cache's.
    /// - Throws: `AuroraGeodeSceneError` from the cache.
    private func snapshot(_ setting: AuroraGeodeSetting) throws(AuroraGeodeSceneError) -> AuroraGeodeSceneSnapshot {
        if isCached {
            for drawn in [newer, older] where drawn.setting == setting && drawn.tier == look.tier { return drawn }
        }
        return try cache.snapshot(setting: setting, tier: look.tier)
    }

    /// Whether a step can run between two snapshots: one level, tier and detail row.
    private static func match(_ a: AuroraGeodeSceneSnapshot, _ b: AuroraGeodeSceneSnapshot) -> Bool {
        a.fingerprint == b.fingerprint && a.tier == b.tier && a.detailTier == b.detailTier
    }

    /// Whether `a` and `b` are the same snapshot of this drawing's cache.
    private static func isSame(_ a: AuroraGeodeSceneSnapshot, _ b: AuroraGeodeSceneSnapshot) -> Bool {
        a.setting == b.setting && a.tier == b.tier
    }

    /// Draws `first` and `second` at `step`. Parts are handed over only when a snapshot changed.
    private func show(_ first: AuroraGeodeSceneSnapshot, _ second: AuroraGeodeSceneSnapshot, step: AuroraGeodeStep?) {
        let isDrawn: Bool = isCached && Self.isSame(first, older) && Self.isSame(second, newer)
        older = first
        newer = second
        self.step = step
        isCached = true
        states = currentStates()
        if !isDrawn { hand() }
    }

    /// The states of the drawn snapshots at the drawn step.
    private func currentStates() -> AuroraGeodeStateUniforms {
        AuroraGeodeStateUniforms(older: older, newer: newer, level: level, step: step, showsVerdict: showsVerdict)
    }

    // MARK: Parts

    /// Makes the parts of the drawn snapshots: the coded copies of those whose mesh changed, the union of both auroras,
    /// the backdrop quad, the uncoded keys and their reason; then hands them over with the curtains far to near, and
    /// updates a running fallback.
    private func hand() {
        let pass: CodedPartCache<AuroraGeodeLitKey>.Pass = codeParts()
        let sources: [PartSource] = self.sources()
        uncoded = []
        needsParts = false
        otherParts = []
        otherParts.reserveCapacity(sources.count + 2)
        for (source, entry) in zip(sources, pass.entries) {
            if entry.failure != nil { uncoded.insert(source.key) }
            append(source.key, mesh: entry.mesh)
        }
        var reasons: [String] = pass.failureReason.map { [$0] } ?? []
        let lanes: [AuroraGeodeLane] = handAurora(&reasons)
        otherParts.append(LitPart(key: .backdrop, mesh: AuroraGeodeShaders.backdropMesh,
                                  programClass: AuroraGeodeProgram.backdrop.rawValue))
        codeReason = reasons.isEmpty ? nil : reasons.joined(separator: "; ")
        handCurtains(AuroraGeodePartCodes.order(lanes, level: level, eye: eye))
        fallback?.update(content)
    }

    /// Hands the parts over with the curtains in the order `lanes`. Uncoded curtains have no lanes and keep their mesh.
    private func handCurtains(_ lanes: [AuroraGeodeLane]) {
        curtainOrder = lanes
        var list: [LitPart<AuroraGeodeLitKey>] = otherParts
        if let curtains {
            let mesh: Mesh = lanes.isEmpty ? curtains : AuroraGeodePartCodes.ordered(curtains, lanes: lanes)
            list.append(LitPart(key: AuroraGeodeLitKey(kind: .curtains, index: 0, newer: true), mesh: mesh,
                                programClass: AuroraGeodeShaders.programClass(.curtains)))
        }
        parts.update(list)
    }

    /// Makes marks and curtains of the union of both auroras and returns its lanes. Refused codes give uncoded curtains
    /// without lanes: of the union when only the seam refuses, else the whole auroras of the snapshot a step goes to,
    /// whose marks cannot be told apart then.
    private func handAurora(_ reasons: inout [String]) -> [AuroraGeodeLane] {
        let key: AuroraGeodeLitKey = AuroraGeodeLitKey(kind: .curtains, index: 0, newer: true)
        do {
            let union: (marks: Mesh, curtains: Mesh, lanes: [AuroraGeodeLane]) =
                try AuroraGeodePartCodes.aurora(older: older, newer: newer)
            let marks: AuroraGeodeLitKey = AuroraGeodeLitKey(kind: .marks, index: 0, newer: true)
            if isRefused(.marks) {
                uncoded.insert(marks)
                reasons.append(Self.refusal(.marks))
            }
            append(marks, mesh: isRefused(.marks) ? VertexCode.uncoded(union.marks) : union.marks)
            guard isRefused(.curtains) else {
                curtains = union.curtains
                return union.lanes
            }
            curtains = VertexCode.uncoded(union.curtains)
            reasons.append(Self.refusal(.curtains))
        } catch {
            let whole: [Mesh] = content.parts.filter { $0.kind == .aurora }.map { $0.mesh }
            curtains = (try? Mesh.merged(whole)).map { VertexCode.uncoded($0) }
            reasons.append("codes: aurora: \(error)")
        }
        uncoded.insert(key)
        return []
    }

    /// One pass of the coded copies over `sources()`.
    private func codeParts() -> CodedPartCache<AuroraGeodeLitKey>.Pass {
        let refused: Set<AuroraGeodeDrawKind> = Set(AuroraGeodeDrawKind.allCases.filter { isRefused($0) })
        return codedParts.code(
            sources(), key: { (source: PartSource) in source.key },
            source: { (source: PartSource) in source.part.mesh },
            label: { (source: PartSource) in source.label },
            coding: { (source: PartSource) in Self.code(source, isRefused: refused.contains(source.kind)) })
    }

    /// The coded copy of `source`, or the copy with code 0 everywhere and the failure's text. Never throws. Cost:
    /// O(part vertices). Deterministic.
    private static func code(_ source: PartSource, isRefused: Bool) -> CodedPart {
        let mesh: Mesh = source.part.mesh
        guard !isRefused else {
            return CodedPart(source: mesh, mesh: VertexCode.uncoded(mesh), failure: "refused (test seam)")
        }
        do {
            return CodedPart(source: mesh, mesh: try AuroraGeodePartCodes.coded(source.part,
                                                                                detailTier: source.detailTier),
                             failure: nil)
        } catch {
            return CodedPart(source: mesh, mesh: VertexCode.uncoded(mesh), failure: "\(error)")
        }
    }

    /// The snapshot parts to draw but the auroras: every part of the newer snapshot, then the lights with their fans
    /// and the verdict that the older one shows differently. Cost: O(parts). Deterministic.
    private func sources() -> [PartSource] {
        var sources: [PartSource] = []
        for part in newer.parts {
            guard let kind = Self.drawKind(part.kind) else { continue }
            sources.append(PartSource(part: part, kind: kind, detailTier: newer.detailTier, newer: true))
        }
        guard step != nil else { return sources }
        var changed: Set<Int> = []
        for (from, to) in zip(older.sources, newer.sources) where from != to { changed.insert(from.index) }
        for part in older.parts {
            guard let kind = Self.drawKind(part.kind) else { continue }
            let differs: Bool
            switch kind {
            case .source, .fan: differs = changed.contains(part.index)
            case .verdict: differs = older.verdict != newer.verdict
            case .ground, .crystal, .panes, .lattice, .target, .marks, .curtains: differs = false
            }
            guard differs else { continue }
            sources.append(PartSource(part: part, kind: kind, detailTier: older.detailTier, newer: false))
        }
        return sources
    }

    /// The draw kind of a scene part; nil for an aurora, which becomes marks and curtains.
    private static func drawKind(_ kind: AuroraGeodeScenePartKind) -> AuroraGeodeDrawKind? {
        switch kind {
        case .ground: return .ground
        case .crystal: return .crystal
        case .panes: return .panes
        case .lattice: return .lattice
        case .target: return .target
        case .source: return .source
        case .fan: return .fan
        case .verdict: return .verdict
        case .aurora: return nil
        }
    }

    /// Adds the part `key` with `mesh` and its program class to the parts to hand over.
    private func append(_ key: AuroraGeodeLitKey, mesh: Mesh) {
        guard let kind = key.kind else { return }
        otherParts.append(LitPart(key: key, mesh: mesh,
                                  programClass: AuroraGeodeShaders.programClass(kind, index: key.index,
                                                                                newer: key.newer)))
    }

    /// Whether the test seam refuses the codes of `kind`; false in a release build.
    private func isRefused(_ kind: AuroraGeodeDrawKind) -> Bool {
        #if DEBUG || VISUALCORE_AUTOMATION
        return refusedCodesForTesting == kind
        #else
        return false
        #endif
    }

    /// The reason text of a seam refusal of marks or curtains.
    private static func refusal(_ kind: AuroraGeodeDrawKind) -> String { "codes: \(kind): refused (test seam)" }
}

extension AuroraGeodeLitDrawing: GlowLitScene {
    /// The look's own glow (nil at tier 3), never scaled by a variety. Range: any look. Cost: O(1). Deterministic.
    public static func glow(of look: AuroraGeodeLook) -> GlowSetting? { look.glow }
}
#endif
