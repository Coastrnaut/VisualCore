// PhaseGardenLitDrawing — feature R03-G21-05 T-R03G2105-009, -013, -017, -021, -025 (agent C) (FR-R03G2105-001 … 008,
// 010, 011; contracts/shaders.md §Drawing, contracts/motion.md; research D4 … D6; constitution I, III). Draws one Phase
// Garden level at one tick, or between two adjacent ticks, through the shared keyed lit part drawing `LitPartDrawing`:
// one renderer per drawn part with its kind's program (`PhaseGardenShaders`) and the backdrop quad, in the order
// backdrop (depth writes off), ground, loop, pollen, plants, corollas, trails, cursor, verdict, petals. The petals are
// the one translucent class; blend, cull and depth states are the shared drawing's.
//
// Flowers: a coded flower is drawn as plant, corolla and petals (`BloomPartCodes.split`). The petal parts are handed
// over far to near by their heads, and inside a head the triangles stand in petal blocks far to near. Both orders are
// taken when the part list is handed over, at a new snapshot or camera; a part is rebuilt only when its permutation
// changed.
//
// Snapshots and steps: the drawing owns R03-G21-04's `BloomSceneCache`. A step from tick a to a + 1 draws the snapshot
// of a and moves it by uniforms only (`BloomStateUniforms` at the `BloomPresent` of the shared `TickBlend`); the
// snapshot of a + 1 supplies the corolla of a flower that has none at a. That corolla is in the list for the whole
// step, so nothing is coded and no renderer is built within it, and frame i of a step forward equals frame N − i of the
// step back. The end frames rest on their tick's own snapshot. Everything that has no blend cuts to the requested end
// tick.
//
// Codes and fail-closed paths (reason code r3-g21.look): a part whose codes are refused is drawn whole, opaque,
// uncoded and unmoved, in its own draw only (`uncoded`, `codeReason`); a flower counts as refused when either snapshot
// of the step refuses it. A request the cache refuses keeps the drawn picture (`sceneReason`). A program, buffer or
// draw that fails starts the flat drawing of R03-G21-04 with the lower snapshot (`fallbackReason`). A look out of range
// never arrives here, because `BloomLook.init` throws. The drawing only reads snapshots, so no frame changes a play.
//
// Thread affinity: `@MainActor`. Every GL object is made, used and released inside the `RenderScene` callbacks of the
// render host with the context current; look, codes and states are pure values. GPU ownership is the shared
// lifecycle's: `releaseGPU()` (also the memory warning) and a context loss leave only Swift values, from which the next
// frame rebuilds. Time never enters: the caller gives the frame of a step and the beat.
#if os(iOS)
import CVisualCoreGL
import PhaseGardenCore
import PhaseGardenScene
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// The identity of a drawn part across snapshots (internal; the key of the shared drawing and of the tests).
///
/// Range: `kind` nil is the backdrop quad; `index` is the flower of a plant, corolla, petals or trail, else 0. Cost:
/// O(1). Deterministic.
struct PhaseGardenDrawKey: Hashable, Sendable {
    /// The drawn kind; nil for the backdrop quad.
    let kind: BloomDrawKind?
    /// The flower, or 0.
    let index: Int
    /// The backdrop quad's key.
    static let backdrop: PhaseGardenDrawKey = PhaseGardenDrawKey(kind: nil, index: 0)
}

/// Draws a Phase Garden snapshot lit (backdrop, nine part programs, the shared glow), on the main actor; falls back to
/// the flat drawing of R03-G21-04 when a program or buffer cannot be built.
///
/// Range: one level per drawing. Cost per frame: one draw per part, at most 22. Deterministic: equal inputs and size
/// give equal pixels on one runtime.
@MainActor
public final class PhaseGardenLitDrawing: LitPartRenderScene {
    /// The identity of a coded copy: a flower's copy belongs to its tick, so the end of a step reuses what the step
    /// coded; every other part keeps one copy over all ticks.
    private struct CodeKey: Hashable, Sendable {
        let part: BloomPartKey
        let tick: Int
    }

    /// One part to code, of the lower snapshot or a flower of the upper one.
    private struct PartSource {
        let part: BloomScenePart
        let snapshot: BloomSceneSnapshot
        let isUpper: Bool
        var key: CodeKey {
            CodeKey(part: BloomPartKey(kind: part.kind, index: part.index),
                    tick: part.kind == .flower ? snapshot.tick : 0)
        }
    }

    /// The petals of one coded flower: the coded mesh they are cut from and their present order.
    private struct Head {
        let flower: Int
        let coded: Mesh
        var order: [Int]
        var petals: Mesh
    }

    /// Why parts are drawn without codes, as "codes: <kind> <index>: <failure>; …" over every refusal in part order, or
    /// nil. Range: any text. Cost: O(1). Deterministic.
    public private(set) var codeReason: String?
    /// Why the last request was refused and the previous picture kept, as "scene: <error>", or nil. Range: any text.
    /// Cost: O(1). Deterministic.
    public private(set) var sceneReason: String?

    /// The camera of every lit frame; nil, the default, is `PhaseGardenSceneCompiler.camera` of the drawn snapshot. A
    /// new camera orders the petals again and rebuilds only a petal part whose order changed. The flat fallback keeps
    /// the authored camera. No GL call. Range: any camera. Cost: O(petals log petals), and O(vertices) per changed
    /// head. Deterministic.
    public var camera: OrbitCamera? {
        didSet { reorder() }
    }

    /// The drawn look (internal; tests).
    private(set) var look: BloomLook
    /// The level's palette, fixed at `init` (internal; tests).
    let palette: BloomPalette
    /// The level's variety, fixed at `init` (internal; tests).
    let variety: BloomVariety
    /// The present that was asked for last and accepted (internal; tests).
    private(set) var present: BloomPresent
    /// The states the next frame writes (internal; tests).
    private(set) var states: BloomStateUniforms
    /// The keys of the parts drawn without codes; a refused flower is its plant (internal; tests).
    private(set) var uncoded: Set<PhaseGardenDrawKey> = []
    /// The flowers whose petals are handed over, far to near (internal; tests).
    private(set) var headOrder: [Int] = []
    /// The wrapping effect scene's Reduce Flashing as last recorded (internal; tests).
    private(set) var reduceFlashing: Bool
    /// The coded copies made since creation (internal; a frame within a step adds none).
    var codings: Int { codedParts.codings }

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam (internal; debug and automation builds only): the program order of the next frames; without 5 no petal
    /// is drawn. Nil, the default, is the drawing's own order. Cost: O(1). Deterministic.
    var drawOrderForTesting: [Int]?
    #endif

    private let level: PhaseGardenLevel
    private var gusts: GustLoop
    /// The drawn snapshot: the resting tick's, or the lower one of the running step.
    private var lower: BloomSceneSnapshot
    /// The snapshot of the tick after `lower`; present only while a step runs.
    private var upper: BloomSceneSnapshot?
    /// Whether the cache made `lower`; false only after the test seam, so the next request asks the cache.
    private var lowerIsCached: Bool = true
    /// The tick on which the running step was asked to end; the drawn tick at rest.
    private var end: Int
    private var beat: Int = 0
    private var reduceMotion: Bool = false
    /// The drawn parts without the petals.
    private var opaque: [LitPart<PhaseGardenDrawKey>] = []
    /// The petals of every coded flower, by flower.
    private var heads: [Head] = []
    private let cache: BloomSceneCache
    private var codedParts: CodedPartCache<CodeKey> = CodedPartCache<CodeKey>()
    private let parts: LitPartDrawing<PhaseGardenDrawKey>
    private let life: LitDrawingLifecycle<PhaseGardenDrawKey, PhaseGardenGeometryDrawing>

    /// The drawing at rest on `tick`; the snapshot is compiled and coded now, GPU work starts at the host's `setup`.
    ///
    /// Range: a board of the level and a tick 0 … horizon. Cost: one snapshot. Deterministic.
    /// - Throws: `PhaseGardenSceneError` from the cache.
    public init(level: PhaseGardenLevel, gusts: GustLoop, tick: Int, look: BloomLook, palette: BloomPalette,
                variety: BloomVariety, reduceFlashing: Bool = false) throws(PhaseGardenSceneError) {
        let cache: BloomSceneCache = BloomSceneCache(level: level)
        let first: BloomSceneSnapshot = try cache.snapshot(gusts: gusts, tick: tick, tier: look.tier)
        let rest: BloomPresent = BloomPresent(tick: tick)
        self.level = level
        self.gusts = gusts
        self.look = look
        self.palette = palette
        self.variety = variety
        self.reduceFlashing = reduceFlashing
        self.cache = cache
        self.lower = first
        self.upper = nil
        self.end = tick
        self.present = rest
        self.states = BloomStateUniforms(lower: first, upper: nil, level: level, present: rest, look: look)
        self.parts = LitPartDrawing<PhaseGardenDrawKey>(label: "phase-garden-lit") { (index: Int) in
            PhaseGardenShaders.programSource(classIndex: index)
        }
        self.life = LitDrawingLifecycle<PhaseGardenDrawKey, PhaseGardenGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        parts.translucentClasses = [BloomDrawKind.petals.rawValue]
        hand(first, upper: nil)
    }

    // MARK: Requests

    /// Cuts to `tick` of `gusts`; a refusal keeps the picture and sets `sceneReason`. No GL call. Range: any. Cost: at
    /// most one snapshot. Deterministic.
    public func update(gusts: GustLoop, tick: Int) {
        rest(on: tick, gusts: gusts)
    }

    /// Frame `frame` of the step from tick `start` to tick `end`; cuts to `end` when the ticks are not adjacent, the
    /// frame is outside 0 … N, N is 0 or Reduce Motion is on. `length` nil takes the look's N for the variety. A
    /// refused tick keeps the picture and sets `sceneReason`. No GL call; within a step only uniforms change. Range:
    /// any. Cost: at most one new snapshot per step. Deterministic.
    public func setStep(from start: Int, to end: Int, frame: Int, length: Int? = nil) {
        let frames: Int = length ?? look.stepLength(variety: variety)
        guard !reduceMotion, let blend = TickBlend(from: start, to: end, frame: frame, length: frames) else {
            rest(on: end, gusts: gusts)
            return
        }
        show(BloomPresent(blend: blend), gusts: gusts, end: end)
    }

    /// Another tier's look (a governor step), or other values of the same tier: the states follow it, and a new tier
    /// asks the cache for its detail row. No GL call. Range: any checked look. Cost: at most two snapshots.
    /// Deterministic.
    public func setLook(_ look: BloomLook) {
        self.look = look
        if look.tier == lower.tier {
            states = BloomStateUniforms(lower: lower, upper: upper, level: level, present: present, look: look)
        } else {
            show(present, gusts: gusts, end: end)
        }
    }

    /// The frame index of the beat, reduced modulo the variety's beat period when drawn. A uniform only. Range: any
    /// integer. Cost: O(1). Deterministic.
    public func setBeat(_ frameIndex: Int) { beat = frameIndex }

    /// Reduce Motion: steps cut and the beat is held at 0; a running step is cut to its requested end at once. Range:
    /// either value. Cost: O(1), or one cached snapshot. Deterministic.
    public func setReduceMotion(_ on: Bool) {
        reduceMotion = on
        if on, present.share != 0 { rest(on: end, gusts: gusts) }
    }

    /// Reduce Flashing: halves the glow of the wrapping effect scene and adds the flash limit; recorded here only, the
    /// drawing's own pixels do not depend on it. Range: either value. Cost: O(1). Deterministic.
    public func setReduceFlashing(_ on: Bool) { reduceFlashing = on }

    /// Releases every GPU object of the drawing and its fallback; the next frame rebuilds them from CPU state.
    /// Idempotent. Range: any state. Cost: O(parts). Deterministic.
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
    }

    // MARK: Lit scene

    /// The shared lit lifecycle (`LitPartRenderScene`). Range: one instance. Cost: O(1). Deterministic.
    public var litLifecycle: any LitLifecycleControl<PhaseGardenGeometryDrawing> { life }

    /// What a lit frame draws (`LitPartRenderScene`): the snapshot of the resting or lower tick. Range: never nil.
    /// Cost: O(1). Deterministic.
    public var litContent: BloomSceneSnapshot? { lower }

    /// The flat drawing of the same snapshot, unmoved, for the lifecycle's fallback. Range: never nil. Cost: O(parts).
    /// Deterministic.
    public func unlitDrawing() -> PhaseGardenGeometryDrawing? {
        PhaseGardenGeometryDrawing(snapshot: lower)
    }

    /// Draws the backdrop, the opaque parts and the petals in the program order; called by the shared lifecycle.
    /// Range: any size above 0. Cost: one draw per part. Deterministic.
    /// - Throws: what the shared drawing throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content snapshot: BloomSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let view: LitCameraFrame = LitProgramUniforms.frame(camera ?? PhaseGardenSceneCompiler.camera(snapshot),
                                                            width: width, height: height)
        let centre: SIMD2<Float> = RadialBackdropFrame.centre(snapshot.boundsCentre,
                                                              viewProjection: view.viewProjection, width: width,
                                                              height: height)
        let half: Float = RadialBackdropFrame.halfDiagonal(width: width, height: height)
        let frame: PhaseGardenFrame = PhaseGardenFrame(look: look, palette: palette, variety: variety, states: states,
                                                       beat: drawnBeat())
        let uncoded: Set<PhaseGardenDrawKey> = self.uncoded
        try parts.draw(context: context, order: drawOrder) { key, _, program in
            guard let kind = key.kind else {
                vcglDepthMask(GLboolean(GL_FALSE))
                PhaseGardenShaders.setBackdrop(program, frame: frame, centre: centre, halfDiagonal: half)
                return
            }
            vcglDepthMask(GLboolean(GL_TRUE))
            LitProgramUniforms.setCamera(program, mvp: view.mvp, eye: view.eye)
            PhaseGardenShaders.setPart(program, frame: frame, kind: kind, index: key.index,
                                       coded: !uncoded.contains(key))
        }
    }

    /// The drawing inside `EffectScene.glowWrapped` with `glow(of:)`. Range: as `init`. Cost: as `init`. Deterministic.
    /// - Throws: what `init` throws.
    public static func effectScene(level: PhaseGardenLevel, gusts: GustLoop, tick: Int, look: BloomLook,
                                   palette: BloomPalette, variety: BloomVariety,
                                   reduceFlashing: Bool) throws(PhaseGardenSceneError) -> EffectScene {
        let lit: PhaseGardenLitDrawing = try PhaseGardenLitDrawing(level: level, gusts: gusts, tick: tick, look: look,
                                                                   palette: palette, variety: variety,
                                                                   reduceFlashing: reduceFlashing)
        return EffectScene.glowWrapped(content: lit, glow: glow(of: look), reduceFlashing: reduceFlashing)
    }

    // MARK: Internals

    /// The beat a frame draws: 0 under Reduce Motion, else the frame index reduced into 0 … period − 1 of the
    /// variety's beat period. Cost: O(1). Deterministic.
    func drawnBeat() -> Int {
        reduceMotion ? 0 : TravellingWave.reducedBeat(beat, period: look.beatPeriod(variety: variety))
    }

    /// The renderer built for the drawn part (`kind`, `index`), or nil when none is built (tests prove which renderers
    /// a request keeps). Cost: O(1).
    func renderer(_ kind: BloomDrawKind, _ index: Int) -> ShaderMeshRenderer? {
        parts.renderer(for: PhaseGardenDrawKey(kind: kind, index: index))
    }

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam (internal; debug and automation builds only): draws `snapshot` at rest as if the cache had made it,
    /// coded as any other; the next request replaces it. No GL call. Cost: one coding pass. Deterministic.
    func useSnapshotForTesting(_ snapshot: BloomSceneSnapshot) {
        sceneReason = nil
        lowerIsCached = false
        end = snapshot.tick
        present = BloomPresent(tick: snapshot.tick)
        hand(snapshot, upper: nil)
    }
    #endif

    /// The program order of a frame: the shaders' own, or the test seam's.
    private var drawOrder: [Int] {
        #if DEBUG || VISUALCORE_AUTOMATION
        if let order = drawOrderForTesting { return order }
        #endif
        return PhaseGardenShaders.programOrder
    }

    /// The eye the petals are ordered for: the camera's, or the authored one's of the drawn snapshot.
    private var eye: Vec3 { (camera ?? PhaseGardenSceneCompiler.camera(lower)).eye }

    /// Shows `tick` of `gusts` at rest.
    private func rest(on tick: Int, gusts: GustLoop) {
        show(BloomPresent(tick: tick), gusts: gusts, end: tick)
    }

    /// Shows `next` of `gusts` at the look's tier. Snapshots already drawn are kept (every frame within a step), the
    /// others come from the cache. A refusal sets `sceneReason` and changes nothing else; two snapshots of a step that
    /// do not join cut to `end`.
    private func show(_ next: BloomPresent, gusts: GustLoop, end: Int) {
        let wanted: BloomSceneSnapshot
        var following: BloomSceneSnapshot?
        do {
            wanted = try snapshot(gusts: gusts, tick: next.tick)
            if next.share != 0 { following = try snapshot(gusts: gusts, tick: next.tick + 1) }
        } catch {
            sceneReason = "scene: \(error)"
            return
        }
        if let following, !BloomPartCodes.joins(wanted, following) {
            rest(on: end, gusts: gusts)
            return
        }
        let isDrawn: Bool = lowerIsCached && Self.isSame(lower, wanted) && Self.isSame(upper, following)
        sceneReason = nil
        self.gusts = gusts
        self.end = end
        present = next
        if isDrawn {
            states = BloomStateUniforms(lower: lower, upper: upper, level: level, present: next, look: look)
        } else {
            lowerIsCached = true
            hand(wanted, upper: following)
        }
    }

    /// The snapshot of `tick` at the look's tier: one of the two drawn ones when it is the wanted one, else the
    /// cache's.
    /// - Throws: `PhaseGardenSceneError` from the cache.
    private func snapshot(gusts: GustLoop, tick: Int) throws(PhaseGardenSceneError) -> BloomSceneSnapshot {
        if lowerIsCached, gusts == self.gusts {
            if lower.tick == tick, lower.tier == look.tier { return lower }
            if let upper, upper.tick == tick, upper.tier == look.tier { return upper }
        }
        return try cache.snapshot(gusts: gusts, tick: tick, tier: look.tier)
    }

    /// Whether two snapshots of this drawing's cache are the same one: a level is fixed per drawing, so gusts, tick and
    /// tier name it.
    private static func isSame(_ a: BloomSceneSnapshot?, _ b: BloomSceneSnapshot?) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        return a.tick == b.tick && a.tier == b.tier && a.gusts == b.gusts
    }

    /// Takes the snapshots over: their states at `present`, the coded copies of the parts whose mesh changed, the
    /// refused keys and their reason, the drawn parts for the shared drawing, and the running fallback.
    private func hand(_ lower: BloomSceneSnapshot, upper: BloomSceneSnapshot?) {
        self.lower = lower
        self.upper = upper
        states = BloomStateUniforms(lower: lower, upper: upper, level: level, present: present, look: look)
        let level: PhaseGardenLevel = self.level
        var sources: [PartSource] = []
        for part in lower.parts { sources.append(PartSource(part: part, snapshot: lower, isUpper: false)) }
        if let upper {
            for part in upper.parts where part.kind == .flower {
                sources.append(PartSource(part: part, snapshot: upper, isUpper: true))
            }
        }
        let pass: CodedPartCache<CodeKey>.Pass = codedParts.code(
            sources, key: { (source: PartSource) in source.key }, source: { (source: PartSource) in source.part.mesh },
            label: { (source: PartSource) in "\(source.part.kind.rawValue) \(source.part.index)" },
            coding: { (source: PartSource) in Self.code(source.part, snapshot: source.snapshot, level: level) })
        codeReason = pass.failureReason
        uncoded = []
        var next: [Int: Mesh] = [:]
        for (source, entry) in zip(sources, pass.entries) {
            if entry.failure != nil {
                uncoded.insert(PhaseGardenDrawKey(kind: Self.drawKind(source.part.kind), index: source.part.index))
            } else if source.isUpper {
                next[source.part.index] = entry.mesh
            }
        }
        opaque = []
        heads = []
        let eye: Vec3 = self.eye
        for (source, entry) in zip(sources, pass.entries) where !source.isUpper {
            let key: PhaseGardenDrawKey = PhaseGardenDrawKey(kind: Self.drawKind(source.part.kind),
                                                             index: source.part.index)
            if source.part.kind != .flower {
                add(key, entry.mesh)
            } else if uncoded.contains(key) {
                add(key, VertexCode.uncoded(source.part.mesh))
            } else {
                addFlower(source.part.index, coded: entry.mesh, next: next[source.part.index], eye: eye)
            }
        }
        headOrder = BloomPartCodes.headOrder(flowers: level.flowerCount, eye: eye)
        handParts()
        fallback?.update(lower)
    }

    /// The coded copy of `part` (its own mesh for a kind without codes), or, when the codes are refused, the copy with
    /// code 0 everywhere and the failure's text. Never throws. Cost: O(part vertices). Deterministic.
    private nonisolated static func code(_ part: BloomScenePart, snapshot: BloomSceneSnapshot,
                                         level: PhaseGardenLevel) -> CodedPartCache<CodeKey>.Entry {
        do {
            let mesh: Mesh = try BloomPartCodes.coded(part, snapshot: snapshot, level: level) ?? part.mesh
            return CodedPartCache<CodeKey>.Entry(source: part.mesh, mesh: mesh, failure: nil)
        } catch {
            return CodedPartCache<CodeKey>.Entry(source: part.mesh, mesh: VertexCode.uncoded(part.mesh),
                                                 failure: "\(error)")
        }
    }

    /// The drawn kind of a scene part; a flower's is its plant, which stands for the whole flower when it is refused.
    private static func drawKind(_ kind: BloomPartKind) -> BloomDrawKind {
        switch kind {
        case .ground: return .ground
        case .loop: return .loop
        case .pollen: return .pollen
        case .flower: return .plant
        case .trail: return .trail
        case .cursor: return .cursor
        case .verdict: return .verdict
        }
    }

    /// Appends an opaque part of its key's program.
    private func add(_ key: PhaseGardenDrawKey, _ mesh: Mesh) {
        opaque.append(LitPart(key: key, mesh: mesh,
                              programClass: key.kind?.rawValue ?? PhaseGardenShaders.backdropProgram))
    }

    /// Appends the plant and the corolla of the coded flower `flower` and keeps its petals; the corolla is the flower's
    /// own, else the one of `next`, the same flower one tick later.
    private func addFlower(_ flower: Int, coded: Mesh, next: Mesh?, eye: Vec3) {
        let order: [Int] = petalOrder(flower, eye: eye)
        let pieces: (plant: Mesh, corolla: Mesh?, petals: Mesh) = BloomPartCodes.split(coded, order: order)
        add(PhaseGardenDrawKey(kind: .plant, index: flower), pieces.plant)
        if let corolla = pieces.corolla ?? next.flatMap({ BloomPartCodes.split($0, order: order).corolla }) {
            add(PhaseGardenDrawKey(kind: .corolla, index: flower), corolla)
        }
        heads.append(Head(flower: flower, coded: coded, order: order, petals: pieces.petals))
    }

    /// The petals of `flower` far to near from `eye`.
    private func petalOrder(_ flower: Int, eye: Vec3) -> [Int] {
        BloomPartCodes.petalOrder(flower: flower, of: level.flowerCount, period: level.periods[flower], eye: eye)
    }

    /// Takes both orders again for a new camera and hands the parts over only when one of them changed.
    private func reorder() {
        let eye: Vec3 = self.eye
        let flowers: [Int] = BloomPartCodes.headOrder(flowers: level.flowerCount, eye: eye)
        var isChanged: Bool = flowers != headOrder
        headOrder = flowers
        for slot in heads.indices {
            let order: [Int] = petalOrder(heads[slot].flower, eye: eye)
            guard order != heads[slot].order else { continue }
            heads[slot].order = order
            heads[slot].petals = BloomPartCodes.split(heads[slot].coded, order: order).petals
            isChanged = true
        }
        if isChanged { handParts() }
    }

    /// Hands the shared drawing the opaque parts, the petals far to near by their heads, and the backdrop quad.
    private func handParts() {
        var list: [LitPart<PhaseGardenDrawKey>] = opaque
        for flower in headOrder {
            for head in heads where head.flower == flower {
                list.append(LitPart(key: PhaseGardenDrawKey(kind: .petals, index: flower), mesh: head.petals,
                                    programClass: BloomDrawKind.petals.rawValue))
            }
        }
        list.append(LitPart(key: .backdrop, mesh: PhaseGardenShaders.backdropMesh,
                            programClass: PhaseGardenShaders.backdropProgram))
        parts.update(list)
    }
}

extension PhaseGardenLitDrawing: GlowLitScene {
    /// The tier's glow (nil at tier 3), never scaled by a variety. Range: any look. Cost: O(1). Deterministic.
    public static func glow(of look: BloomLook) -> GlowSetting? { look.glow }
}
#endif
