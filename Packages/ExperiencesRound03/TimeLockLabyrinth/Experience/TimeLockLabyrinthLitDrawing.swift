// TimeLockLabyrinthLitDrawing — feature R03-G20-05 T-R03G2005-016, -020, -024, -028, -032 (agent D) (FR-R03G2005-001 …
// 008, 010, 011; contracts/look.md; research D4 … D7; constitution I, III). Draws one Time-Lock Labyrinth level at one
// tick, or between two adjacent ticks, through the shared keyed lit part drawing `LitPartDrawing`: a renderer per part
// with its kind's program (`TimeLockLabyrinthShaders`) and the backdrop quad, in the order backdrop (depth writes off),
// board, route, doors, dials, echoes, bodies, cursor, verdict, panes. The panes are the one translucent class; they are
// handed over far to near by their gate cells, and the blend, cull and depth states are the shared drawing's.
// The camera is `TimeLockLabyrinthSceneCompiler.camera` of the drawn snapshot; the bed's corner is its farthest point
// at every tick, so it does not move during a step (research D5).
//
// Snapshots and steps: the drawing owns R03-G20-04's `LabyrinthSceneCache`. A step from tick a to a + 1 draws the
// snapshot of a and moves it by uniforms only (`LabyrinthStateUniforms` at the `LabyrinthPresent` of the shared
// `TickBlend`); the snapshot of a + 1 supplies the pane of a door that is still open at a. The part list is the same
// for every frame of the step, so nothing is coded and no renderer is built within it, and frame i of a step forward
// equals frame N − i of the step back. The end frames rest on their tick's own snapshot. Everything that has no blend
// cuts to the requested end tick.
//
// Doors: a coded door is split into its frame (piece 0) and its pane (piece 1). `CodedPartCache` keeps one source mesh
// per key, so the doors of the two snapshots have two keys there: (door, k, 0) is the lower one, (door, k, 1) the upper
// one, which is coded only while a step runs, the lower door has no pane and the upper one has.
//
// Codes and fail-closed paths (reason code r3-g20.look): a part whose codes are refused is drawn uncoded, whole and
// unmoved, in its own draw only (`uncoded`, `codeReason`). A snapshot the cache refuses keeps the drawn picture
// (`sceneReason`). A program, buffer or draw that fails starts the flat drawing of R03-G20-04 with the lower snapshot
// (`fallbackReason`). A look out of range never arrives here, because `LabyrinthLook.init` throws. The drawing only
// reads snapshots, so no frame changes a play.
//
// Thread affinity: `@MainActor`. Every GL object is made, used and released inside the `RenderScene` callbacks of the
// render host with the context current; look, codes and states are pure values. GPU ownership is the shared
// lifecycle's: `releaseGPU()` (also the memory warning) and a context loss leave only Swift values, from which the next
// frame rebuilds. Time never enters: the caller gives the frame of a step and the beat.
#if os(iOS)
import CVisualCoreGL
import Foundation
import TimeLockLabyrinthCore
import TimeLockLabyrinthScene
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// The identity of a lit part across snapshots (internal; the key of the shared drawing, of the coded copies and of the
/// tests).
///
/// Range: a part's kind, index and piece; `kind` nil is the backdrop quad. Cost: O(1). Deterministic.
struct LabyrinthLitKey: Hashable, Sendable {
    /// The part's kind; nil for the backdrop quad.
    let kind: LabyrinthPartKind?
    /// The part's index: the gate of a door or dial, the sentinel of a sweep or sentinel, else 0.
    let index: Int
    /// 1 for a door's pane, 0 for everything else; among the coded copies 1 is the upper snapshot's door.
    let piece: Int
    /// The backdrop quad's key.
    static let backdrop: LabyrinthLitKey = LabyrinthLitKey(kind: nil, index: 0, piece: 0)
}

/// Draws a Time-Lock Labyrinth snapshot lit (backdrop, nine part programs, the shared glow), on the main actor; falls
/// back to the flat drawing of R03-G20-04 when a program or buffer cannot be built.
///
/// Range: one level per drawing. Cost per frame: one draw per part and pane plus the backdrop. Deterministic: equal
/// inputs and size give equal pixels on one runtime.
@MainActor
public final class TimeLockLabyrinthLitDrawing: LitPartRenderScene {
    /// A coded copy of a part's mesh, or the uncoded copy and its failure.
    typealias CodedPart = CodedPartCache<LabyrinthLitKey>.Entry

    /// One part to code: a part of the lower snapshot (piece 0) or a door of the upper one (piece 1).
    private struct PartSource {
        let part: LabyrinthScenePart
        let snapshot: LabyrinthSceneSnapshot
        let piece: Int
        var key: LabyrinthLitKey { LabyrinthLitKey(kind: part.kind, index: part.index, piece: piece) }
        var label: String { "\(part.kind.rawValue) \(part.index)" + (piece == 1 ? " of the next tick" : "") }
    }

    /// The fewest frames of a step that is not cut (`LabyrinthLook.transitionFrames` is 0 or at least this).
    private static let shortestStep: Int = 16

    /// Why a part is drawn without codes, as "codes: <kind> <index>: <error>; …" over every refused part in part order,
    /// or nil. Cost: O(1).
    public private(set) var codeReason: String?
    /// Why the last request was refused and the previous picture kept, or nil. Cost: O(1).
    public private(set) var sceneReason: String?

    /// The drawn look (internal; tests).
    private(set) var look: LabyrinthLook
    /// The level's palette, fixed at `init` (internal; tests).
    let palette: LabyrinthPalette
    /// The level's variety, fixed at `init` (internal; tests).
    let variety: LabyrinthVariety
    /// The present that was asked for last and accepted (internal; tests).
    private(set) var present: LabyrinthPresent
    /// The states the next frame writes (internal; tests).
    private(set) var states: LabyrinthStateUniforms
    /// The keys of the coded copies that were refused (internal; tests).
    private(set) var uncoded: Set<LabyrinthLitKey> = []
    /// The gates whose pane is handed over, far to near (internal; tests).
    private(set) var paneOrder: [Int] = []
    /// The wrapping effect scene's Reduce Flashing as last recorded (internal; tests).
    private(set) var reduceFlashing: Bool
    /// The coded copies of the drawn snapshots by part key (internal; tests).
    var coded: [LabyrinthLitKey: CodedPart] { codedParts.entries }
    /// The coded copies made since creation (internal; a frame within a step adds none).
    var codings: Int { codedParts.codings }

    private let level: TimeLockLabyrinthLevel
    private var patterns: LabyrinthPatterns
    /// The drawn snapshot: the resting tick's, or the lower one of the running step.
    private var lower: LabyrinthSceneSnapshot
    /// The snapshot of the tick after `lower`; present only while a step runs.
    private var upper: LabyrinthSceneSnapshot?
    /// Whether the cache made `lower`; false only after the test seam, so the next request asks the cache.
    private var lowerIsCached: Bool = true
    /// The tick on which the running step was asked to end; the drawn tick at rest.
    private var end: Int
    private var beat: Int = 0
    private var reduceMotion: Bool = false
    private let cache: LabyrinthSceneCache
    private var codedParts: CodedPartCache<LabyrinthLitKey> = CodedPartCache<LabyrinthLitKey>()
    private let parts: LitPartDrawing<LabyrinthLitKey>
    private let life: LitDrawingLifecycle<LabyrinthLitKey, TimeLockLabyrinthGeometryDrawing>

    /// The drawing at rest on `tick`; the snapshot is compiled and coded now, GPU work starts at the host's `setup`.
    ///
    /// Range: a board of the level and a tick 0 … horizon. Cost: one snapshot. Deterministic.
    /// - Throws: `TimeLockLabyrinthSceneError` from the cache.
    public init(level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns, tick: Int, look: LabyrinthLook,
                palette: LabyrinthPalette, variety: LabyrinthVariety,
                reduceFlashing: Bool = false) throws(TimeLockLabyrinthSceneError) {
        let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: level)
        let first: LabyrinthSceneSnapshot = try cache.snapshot(patterns: patterns, tick: tick, tier: look.tier)
        let rest: LabyrinthPresent = LabyrinthPresent(tick: tick)
        self.level = level
        self.patterns = patterns
        self.look = look
        self.palette = palette
        self.variety = variety
        self.reduceFlashing = reduceFlashing
        self.cache = cache
        self.lower = first
        self.upper = nil
        self.end = tick
        self.present = rest
        self.states = LabyrinthStateUniforms(lower: first, upper: nil, level: level, present: rest, look: look)
        self.parts = LitPartDrawing<LabyrinthLitKey>(label: "time-lock-labyrinth-lit") { (index: Int) in
            TimeLockLabyrinthShaders.programSource(classIndex: index)
        }
        self.life = LitDrawingLifecycle<LabyrinthLitKey, TimeLockLabyrinthGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        parts.translucentClasses = [LabyrinthProgram.pane.rawValue]
        hand(first, upper: nil)
    }

    // MARK: Requests

    /// Cuts to `tick` of `patterns`; a refusal keeps the picture and sets `sceneReason`. No GL call. Range: any. Cost:
    /// at most one snapshot. Deterministic.
    public func update(patterns: LabyrinthPatterns, tick: Int) {
        rest(on: tick, patterns: patterns)
    }

    /// Frame `frame` of the step from `start` to `end`; cuts to `end` when the ticks are not adjacent, the frame is
    /// outside 0 … N, N is 0 or 1 … 15, or Reduce Motion is on. `length` nil takes the look's N. A refused tick keeps
    /// the picture and sets `sceneReason`. No GL call; within a step only uniforms change. Range: any. Cost: at most
    /// one new snapshot per step. Deterministic.
    public func setTransition(from start: Int, to end: Int, frame: Int, length: Int? = nil) {
        let frames: Int = length ?? look.transitionLength(variety: variety)
        guard !reduceMotion, frames >= Self.shortestStep,
              let blend = TickBlend(from: start, to: end, frame: frame, length: frames) else {
            rest(on: end, patterns: patterns)
            return
        }
        show(LabyrinthPresent(blend: blend), patterns: patterns, end: end)
    }

    /// Another tier's look (a governor step), or other values of the same tier: the states follow it, and a new tier
    /// asks the cache for its detail row. No GL call. Range: any checked look. Cost: at most two snapshots.
    /// Deterministic.
    public func setLook(_ look: LabyrinthLook) {
        self.look = look
        if look.tier == lower.tier {
            states = LabyrinthStateUniforms(lower: lower, upper: upper, level: level, present: present, look: look)
        } else {
            show(present, patterns: patterns, end: end)
        }
    }

    /// The frame index of the beat, reduced modulo the variety's beat period when drawn. A uniform only. Range: any
    /// integer. Cost: O(1). Deterministic.
    public func setBeat(_ frameIndex: Int) { beat = frameIndex }

    /// Reduce Motion: steps cut and the beat is held at 0; a running step is cut to its requested end at once. Range:
    /// either value. Cost: O(1), or one cached snapshot. Deterministic.
    public func setReduceMotion(_ on: Bool) {
        reduceMotion = on
        if on, present.share != 0 { rest(on: end, patterns: patterns) }
    }

    /// Reduce Flashing: halves the glow of the wrapping effect scene and adds the flash limit; recorded here only, the
    /// drawing's own pixels do not depend on it. Range: either value. Cost: O(1). Deterministic.
    public func setReduceFlashing(_ on: Bool) { reduceFlashing = on }

    /// Releases every GPU object of the drawing and its fallback; the next frame rebuilds them from CPU state.
    /// Idempotent. Cost: O(parts). Deterministic.
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
    }

    // MARK: Lit scene

    /// The shared lit lifecycle (`LitPartRenderScene`). Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<TimeLockLabyrinthGeometryDrawing> { life }

    /// What a lit frame draws (`LitPartRenderScene`): the snapshot of the resting or lower tick. Cost: O(1).
    public var litContent: LabyrinthSceneSnapshot? { lower }

    /// The flat drawing of the same snapshot, unmoved, for the lifecycle's fallback. Cost: O(parts). Deterministic.
    public func unlitDrawing() -> TimeLockLabyrinthGeometryDrawing? {
        TimeLockLabyrinthGeometryDrawing(snapshot: lower)
    }

    /// Draws the backdrop, every part and the panes in the program order; called by the shared lifecycle. Cost: one
    /// draw per part and pane plus the backdrop. Deterministic.
    /// - Throws: what the shared drawing throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content snapshot: LabyrinthSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let frame: LitCameraFrame = LitProgramUniforms.frame(TimeLockLabyrinthSceneCompiler.camera(snapshot),
                                                             width: width, height: height)
        let centre: SIMD2<Float> = RadialBackdropFrame.centre(snapshot.boundsCentre,
                                                              viewProjection: frame.viewProjection, width: width,
                                                              height: height)
        let half: Float = RadialBackdropFrame.halfDiagonal(width: width, height: height)
        let look: LabyrinthLook = self.look, palette: LabyrinthPalette = self.palette
        let variety: LabyrinthVariety = self.variety, states: LabyrinthStateUniforms = self.states
        let uncoded: Set<LabyrinthLitKey> = self.uncoded, drawn: Int = drawnBeat()
        try parts.draw(context: context, order: TimeLockLabyrinthShaders.programOrder) { key, _, program in
            guard let kind = key.kind else {
                vcglDepthMask(GLboolean(GL_FALSE))
                TimeLockLabyrinthShaders.setBackdrop(program, look: look, palette: palette, centre: centre,
                                                     halfDiagonal: half)
                return
            }
            vcglDepthMask(GLboolean(GL_TRUE))
            let isCoded: Bool = !uncoded.contains(key)
            TimeLockLabyrinthShaders.setLookUniforms(program, look: look, palette: palette, variety: variety)
            LitProgramUniforms.setCamera(program, mvp: frame.mvp, eye: frame.eye)
            if key.piece == 1 {
                TimeLockLabyrinthShaders.setPane(program, states: states, gate: key.index)
            } else {
                TimeLockLabyrinthShaders.setStates(program, states: states, kind: kind, index: key.index,
                                                   coded: isCoded)
            }
            TimeLockLabyrinthShaders.setBeat(program, states: states, look: look, variety: variety, kind: kind,
                                             index: key.index, coded: isCoded, beat: drawn)
        }
    }

    /// The drawing inside `EffectScene.glowWrapped` with `glow(of:)`. Range: as `init`. Cost: as `init`. Deterministic.
    /// - Throws: what `init` throws.
    public static func effectScene(level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns, tick: Int,
                                   look: LabyrinthLook, palette: LabyrinthPalette, variety: LabyrinthVariety,
                                   reduceFlashing: Bool) throws(TimeLockLabyrinthSceneError) -> EffectScene {
        let lit: TimeLockLabyrinthLitDrawing = try TimeLockLabyrinthLitDrawing(
            level: level, patterns: patterns, tick: tick, look: look, palette: palette, variety: variety,
            reduceFlashing: reduceFlashing)
        return EffectScene.glowWrapped(content: lit, glow: glow(of: look), reduceFlashing: reduceFlashing)
    }

    // MARK: Internals

    /// The beat a frame draws: 0 under Reduce Motion, else the frame index reduced into 0 … period − 1 of the
    /// variety's beat period. Cost: O(1). Deterministic.
    func drawnBeat() -> Int {
        reduceMotion ? 0 : TravellingWave.reducedBeat(beat, period: look.beatPeriod(variety: variety))
    }

    /// The renderer built for part (`kind`, `index`), or for a door's pane with `piece` 1; nil when none is built
    /// (tests prove which renderers a request keeps). Cost: O(1).
    func renderer(_ kind: LabyrinthPartKind, _ index: Int, piece: Int = 0) -> ShaderMeshRenderer? {
        parts.renderer(for: LabyrinthLitKey(kind: kind, index: index, piece: piece))
    }

    /// The coded copy of `part` (its own mesh for a kind without codes), or, when the codes are refused, the copy with
    /// code 0 everywhere and the failure's text. Never throws. Cost: O(part vertices). Deterministic.
    nonisolated static func code(_ part: LabyrinthScenePart, snapshot: LabyrinthSceneSnapshot,
                                 level: TimeLockLabyrinthLevel) -> CodedPart {
        do {
            let mesh: Mesh = try LabyrinthPartCodes.coded(part, snapshot: snapshot, level: level) ?? part.mesh
            return CodedPart(source: part.mesh, mesh: mesh, failure: nil)
        } catch {
            return CodedPart(source: part.mesh, mesh: VertexCode.uncoded(part.mesh), failure: "\(error)")
        }
    }

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam: draws `snapshot` in place of the resting tick's own, coded as any other; the next `update` or step
    /// replaces it. No GL call. Cost: one coding pass.
    func useSnapshotForTesting(_ snapshot: LabyrinthSceneSnapshot) {
        sceneReason = nil
        lowerIsCached = false
        end = snapshot.tick
        present = LabyrinthPresent(tick: snapshot.tick)
        hand(snapshot, upper: nil)
    }
    #endif

    /// Shows `tick` of `patterns` at rest.
    private func rest(on tick: Int, patterns: LabyrinthPatterns) {
        show(LabyrinthPresent(tick: tick), patterns: patterns, end: tick)
    }

    /// Shows `next` of `patterns` at the look's tier. Snapshots already drawn are kept (every frame within a step), the
    /// others come from the cache. A refusal sets `sceneReason` and changes nothing else; two snapshots of a step that
    /// do not match cut to `end`.
    private func show(_ next: LabyrinthPresent, patterns: LabyrinthPatterns, end: Int) {
        let steps: Bool = next.share != 0
        let wanted: LabyrinthSceneSnapshot
        var following: LabyrinthSceneSnapshot?
        do {
            wanted = try snapshot(patterns: patterns, tick: next.tick)
            if steps { following = try snapshot(patterns: patterns, tick: next.tick + 1) }
        } catch {
            sceneReason = "scene: \(error)"
            return
        }
        if let following, !Self.match(wanted, following) {
            rest(on: end, patterns: patterns)
            return
        }
        let isDrawn: Bool = lowerIsCached && Self.isSame(lower, wanted) && Self.isSame(upper, following)
        sceneReason = nil
        self.patterns = patterns
        self.end = end
        present = next
        if isDrawn {
            states = LabyrinthStateUniforms(lower: lower, upper: upper, level: level, present: next, look: look)
        } else {
            lowerIsCached = true
            hand(wanted, upper: following)
        }
    }

    /// The snapshot of `tick` at the look's tier: one of the two drawn ones when it is the wanted one, else the
    /// cache's.
    /// - Throws: `TimeLockLabyrinthSceneError` from the cache.
    private func snapshot(patterns: LabyrinthPatterns,
                          tick: Int) throws(TimeLockLabyrinthSceneError) -> LabyrinthSceneSnapshot {
        if lowerIsCached, patterns == self.patterns {
            if lower.tick == tick, lower.tier == look.tier { return lower }
            if let upper, upper.tick == tick, upper.tier == look.tier { return upper }
        }
        return try cache.snapshot(patterns: patterns, tick: tick, tier: look.tier)
    }

    /// Whether two snapshots of this drawing's cache are the same one: a level is fixed per drawing, so patterns, tick
    /// and tier name it.
    private static func isSame(_ a: LabyrinthSceneSnapshot?, _ b: LabyrinthSceneSnapshot?) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        return a.tick == b.tick && a.tier == b.tier && a.patterns == b.patterns
    }

    /// Whether `b` can follow `a` in a step: the same level, patterns, tier and detail row, one tick later.
    private static func match(_ a: LabyrinthSceneSnapshot, _ b: LabyrinthSceneSnapshot) -> Bool {
        a.levelFingerprint == b.levelFingerprint && a.patterns == b.patterns && a.tier == b.tier
            && a.detailTier == b.detailTier && a.tick + 1 == b.tick
    }

    /// Takes the snapshots over: their states at `present`, the coded copies of the parts whose mesh changed, the
    /// refused keys and their reason, the parts, the panes far to near and the backdrop quad for the shared drawing,
    /// and the running fallback.
    private func hand(_ lower: LabyrinthSceneSnapshot, upper: LabyrinthSceneSnapshot?) {
        states = LabyrinthStateUniforms(lower: lower, upper: upper, level: level, present: present, look: look)
        let level: TimeLockLabyrinthLevel = self.level
        let sources: [PartSource] = self.sources(lower, upper: upper)
        let pass: CodedPartCache<LabyrinthLitKey>.Pass = codedParts.code(
            sources, key: { (source: PartSource) in source.key }, source: { (source: PartSource) in source.part.mesh },
            label: { (source: PartSource) in source.label },
            coding: { (source: PartSource) in Self.code(source.part, snapshot: source.snapshot, level: level) })
        var list: [LitPart<LabyrinthLitKey>] = []
        list.reserveCapacity(sources.count + TimeLockLabyrinthLevel.maxGates + 1)
        var panes: [Int: Mesh] = [:]
        uncoded = []
        for (source, entry) in zip(sources, pass.entries) {
            var mesh: Mesh = entry.mesh
            if entry.failure != nil {
                uncoded.insert(source.key)
            } else if source.part.kind == .door {
                let pieces: (frame: Mesh, pane: Mesh?) = LabyrinthPartCodes.doorPieces(entry.mesh)
                mesh = pieces.frame
                if let pane = pieces.pane { panes[source.part.index] = pane }
            }
            // The upper snapshot's door gives its pane only.
            if source.piece == 0 {
                list.append(LitPart(key: source.key, mesh: mesh,
                                    programClass: LabyrinthProgram(kind: source.part.kind).rawValue))
            }
        }
        // A door drawn whole and unmoved takes no pane from the next tick.
        for key in uncoded where key.kind == .door && key.piece == 0 { panes[key.index] = nil }
        paneOrder = farToNear(lower).filter { panes[$0] != nil }
        for gate in paneOrder {
            guard let mesh = panes[gate] else { continue }
            list.append(LitPart(key: LabyrinthLitKey(kind: .door, index: gate, piece: 1), mesh: mesh,
                                programClass: LabyrinthProgram.pane.rawValue))
        }
        list.append(LitPart(key: .backdrop, mesh: TimeLockLabyrinthShaders.backdropMesh,
                            programClass: TimeLockLabyrinthShaders.backdropProgram))
        codeReason = pass.failureReason
        self.lower = lower
        self.upper = upper
        parts.update(list)
        fallback?.update(lower)
    }

    /// The parts to code: every part of `lower`, then the doors of `upper` whose gate is open at the lower tick and has
    /// a pane at the upper one. Cost: O(parts). Deterministic.
    private func sources(_ lower: LabyrinthSceneSnapshot, upper: LabyrinthSceneSnapshot?) -> [PartSource] {
        var sources: [PartSource] = []
        sources.reserveCapacity(lower.parts.count + TimeLockLabyrinthLevel.maxGates)
        for part in lower.parts { sources.append(PartSource(part: part, snapshot: lower, piece: 0)) }
        guard let upper else { return sources }
        for part in upper.parts where part.kind == .door && states.hasPane(part.index) {
            guard lower.patterns.isOpen(part.index, atTick: lower.tick, loop: level.loop) else { continue }
            sources.append(PartSource(part: part, snapshot: upper, piece: 1))
        }
        return sources
    }

    /// The gates far to near by their cells' distance from the authored eye, ties by gate index
    /// (`SphereFraming.farToNear`). Cost: O(gates log gates). Deterministic.
    private func farToNear(_ snapshot: LabyrinthSceneSnapshot) -> [Int] {
        var cells: [Vec3] = []
        for cell in states.centres.prefix(level.gateCount) { cells.append(Vec3(cell.x, 0, cell.y)) }
        return SphereFraming.farToNear(cells, eye: TimeLockLabyrinthSceneCompiler.camera(snapshot).eye)
    }
}

extension TimeLockLabyrinthLitDrawing: GlowLitScene {
    /// The tier's glow (nil at tier 3), never scaled by a variety. Range: any look. Cost: O(1). Deterministic.
    public static func glow(of look: LabyrinthLook) -> GlowSetting? { look.glow }
}
#endif
