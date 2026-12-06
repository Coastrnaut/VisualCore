// HarmonicHelixLitDrawing — feature R03-G01-05 T-R03G0105-009 (agent C) (FR-R03G0105-001, 004, 010, 011; research D1,
// D2, D3; plan §Context lifecycle; contracts/look.md). Draws one `HelixSceneSnapshot` lit: one `ShaderMeshRenderer`
// per part with its class's program (`HarmonicHelixShaders`: spiral, ring, matte), into an owned render target with a
// 24-bit depth buffer (the window surface and the effect scene target carry none) cleared black with depth 1, opaque,
// depth test LESS, in the order matte (volumes, markers), spirals, rings; the colour is then blitted (nearest) to
// `context.framebuffer`, as `DepthMeshPass` does. The camera is the given one, or `HelixSceneFraming.camera` of the
// snapshot when none is given. `HarmonicHelixPresentation.scene` wraps the drawing in the shared `EffectScene` with
// the look's glow graph (T-R03G0105-009).
//
// GPU ownership mirrors `HarmonicHelixGeometryDrawing` (R03-G01-04): renderers belong to the context generation that
// made them; they are built lazily on the first frame, after `releaseGPU()` (also run on the system's memory warning,
// observed from `setup` to `teardown`) and after a context loss (old objects are only forgotten). `update(snapshot:)`
// keeps the snapshot; the next frame rebuilds only the parts, keyed by (kind, index), whose mesh changed. `setLook(_:)`
// changes uniforms only.
//
// Shared programs (research D3): the registry caches programs by source, so every renderer of a class holds the same
// program and `ShaderMeshRenderer.release()` deletes it for all of them. A superseded renderer is therefore retired,
// not released; retired renderers are released together with all others at the next `releaseGPU()` or `teardown`,
// and once more than `HarmonicHelixGeometryDrawing.retiredLimit` (16) are held the next frame releases everything and
// rebuilds every part.
//
// Fallback (fail closed): a renderer build that throws (program expansion, compile or link; a buffer) or a draw that
// throws sets `fallbackReason`, releases every lit GPU object and hands drawing to an owned
// `HarmonicHelixGeometryDrawing` (the R03-G01-04 unlit drawing) in the same frame; that drawing owns its own objects
// and, if it fails too, draws only the black clear. `render` does not throw. A new context (`setup`) drops the
// fallback and tries the lit path again. Drawing never mutates a Core value.
//
// R03-G01-06 T-R03G0106-018 (agent C) (research D7; contracts/interaction.md): `setHighlight(spiral:factor:)` stores
// the selected spiral and its rim factor; every part draw writes `u_highlight` (the factor on that spiral's parts,
// 1 elsewhere) where the program keeps the uniform. It is a uniform only: nothing is rebuilt, `partBuilds` does not
// change, and with no highlight every draw writes 1, which leaves the R03-G01-05 picture unchanged. The unlit fallback
// draws no highlight.
//
// R03-G01-07 T-R03G0107-013 (agent C) (FR-R03G0107-007, 009; research D2, D3, D8; contracts/guide.md):
// - `setClues(level:on:)` stores the level and the clue switch. Every part draw writes the four clue uniforms
//   (`HarmonicHelixShaders.setClue`): spiral part s and every ring part i with `level.rings[i].spiral == s` draw
//   `HelixClueSet.clue(spiral: s)` with cell `HelixClueSet.cell(for: level)`; volumes, markers, a ring whose index the
//   level does not carry, and every part while the switch is off or no level is set draw no clue (`u_clueOn = 0`).
//   The switch and the level are forwarded to the unlit fallback as `setClueLightness(_:level:)` (research D3).
// - `setCelebration(factor:)` stores the celebration glow (research D8, amended at analyze): every spiral part draws
//   `u_highlight = max(selection factor, celebration factor)`, so a celebration never dims a selection and a factor of
//   1 restores the R03-G01-06 values exactly.
// Both are uniforms only: nothing is rebuilt, `partBuilds` does not change and no GL call is made when they are set.
//
// R03-G05-05 T-R03G0505-032 (CLAUDE.md rule 13): `passThroughGraph` is the shared `EffectGraphDescription.passThrough`
// (the same value: one `copy` pass "copy" from the scene to "out", version `currentVersion`). The rest of the shared
// glow wiring (`EffectScene.glowWrapped`, `glowGraph`, `applyGlow`) is not adopted: a `HelixGlow` is not a
// `GlowSetting`, its graph has no flash-limit pass under Reduce Flashing, and this presentation forwards
// `reduceFlashing` to the scene's own limiter, whereas the shared wiring keeps that limiter off. The camera preamble
// stays too (T-R03G0505-033): the vertex stage takes `u_model`, `u_view` and `u_projection` separately, not one
// `u_mvp`, and the light uniforms have other names and packing (`u_keyLight`, `u_specular` vec2), so
// `LitProgramUniforms.frame`, `setCamera` and `setLight` would change the GL calls and the shader pins.
//
// The shared lit lifecycle — feature R03-G06-06 T-R03G0606-040 (CLAUDE.md rule 13): the part table that this file
// held privately (renderers, retired renderers, the depth target, sync, release, the fallback hand-over, the memory
// warning) is the shared `LitPartDrawing<PartKey>` inside a `LitDrawingLifecycle`, and the drawing is a
// `LitPartRenderScene`, so `setup`, `resize`, `render`, `teardown`, `fallbackReason`, `fallback`, `gpuParts` and
// `partBuilds` come from that protocol's extension. The steps and GL calls are the former ones: the part class is the
// program class (`HelixPartClass.rawValue`), the programs are the same vertex stage and pre-expanded fragments
// (`LitProgramSource.expanded`), the target is the same RGBA8 + depth target labelled "harmonic-helix-lit" cleared
// black with depth 1, the retire limit is the same 16, and the lit draw skips the shared draw's own sync
// (`syncFirst: false`) so the retired limit is checked once per frame as before. `failProgramForTesting` sets the
// shared refusal seam with the former text "program build refused by the test seam"; the lifecycle's setup seam
// (`failSetupForTesting`, off) and build seam (`failAfterBuildsForTesting`, nil) are new and unused by default. The
// presentation's glow wiring stays (see above).
#if os(iOS)
import CVisualCoreGL
import Foundation
import HarmonicHelixCore
import HarmonicHelixScene
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// Draws a Harmonic Helix scene snapshot lit by a `HelixLook` through the shared OpenGL ES path with depth testing,
/// on the main thread; falls back to the unlit drawing when a program cannot be built.
///
/// Cost per frame: one draw per part plus a clear and a blit. Rebuilds are lazy and limited to changed parts; a look
/// change sets uniforms only. Deterministic: the same snapshot, look, camera, size and context give the same pixels.
@MainActor
public final class HarmonicHelixLitDrawing: LitPartRenderScene {
    /// A lit part's identity across snapshots: its kind and its index within the kind (the shared drawing's key; the
    /// same identity as `HarmonicHelixGeometryDrawing.PartKey`).
    struct PartKey: Hashable, Sendable {
        /// The part's kind.
        let kind: HelixPartKind
        /// The part's index within its kind.
        let index: Int
    }

    /// The camera of every frame; nil frames the snapshot with `HelixSceneFraming.camera` (the stills' camera). The
    /// unlit fallback always uses `HelixSceneFraming.camera`.
    public var camera: OrbitCamera?

    /// The look whose uniforms the next frame uses.
    public private(set) var look: HelixLook

    /// The highlighted spiral index (internal; tests): parts of kind spiral with this index, nil for none; set by
    /// `setHighlight(spiral:factor:)`.
    private(set) var highlightedSpiral: Int?

    /// The rim factor of the highlighted spiral (internal; tests), 1 … 1.5 (1 while nothing is highlighted).
    private(set) var highlightFactor: Double = 1

    /// The celebration glow factor of every spiral part (internal; tests), 1 … 2 (1 while nothing is celebrated); set
    /// by `setCelebration(factor:)`.
    private(set) var celebrationFactor: Double = 1

    /// The level whose ring owners and clue cell the clue drawing uses (internal; tests); set by
    /// `setClues(level:on:)`.
    private(set) var clueLevel: HarmonicHelixLevel?

    /// Whether parts draw their clues (internal; tests); set by `setClues(level:on:)`.
    private(set) var cluesOn: Bool = false

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam (internal): when true, every renderer build throws "program build refused by the test seam" as if
    /// program creation had failed, so the drawing takes the fallback path (the shared drawing's
    /// `refuseBuildsForTesting`).
    var failProgramForTesting: Bool {
        get { parts.refuseBuildsForTesting != nil }
        set { parts.refuseBuildsForTesting = newValue ? "program build refused by the test seam" : nil }
    }
    #endif

    /// The shared lit lifecycle (`LitPartRenderScene`): `fallbackReason`, the unlit `fallback`, `gpuParts` (0 …
    /// the snapshot's part count; 0 after `releaseGPU()`, `teardown` or a fallback and before the first frame) and
    /// `partBuilds` (lit part renderers built since creation). Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<HarmonicHelixGeometryDrawing> { life }

    private var snapshot: HelixSceneSnapshot
    /// The snapshot's parts by key: the role a part draw reads (the last part of a repeated key, whose renderer the
    /// shared drawing keeps).
    private var partsByKey: [PartKey: HelixScenePart] = [:]
    private let parts: LitPartDrawing<PartKey>
    /// The shared lit drawing lifecycle: setup, render with the unlit fallback, teardown (`litLifecycle`).
    private let life: LitDrawingLifecycle<PartKey, HarmonicHelixGeometryDrawing>

    /// The draw order of the part classes: matte (volumes, markers), spirals, rings.
    static let classOrder: [HelixPartClass] = [.matte, .spiral, .ring]

    /// `classOrder` as the shared drawing's program classes (`HelixPartClass.rawValue`).
    private static let programOrder: [Int] = classOrder.map { (partClass: HelixPartClass) -> Int in
        partClass.rawValue
    }

    /// The program of class `classIndex` (a `HelixPartClass.rawValue`): the shared vertex stage and the class's
    /// fragment with its VisualCore includes expanded, under the former stage names. Cost: O(text). Deterministic.
    private nonisolated static func programSource(classIndex: Int) -> LitProgramSource {
        let partClass: HelixPartClass = HelixPartClass(rawValue: classIndex) ?? .matte
        return LitProgramSource.expanded(vertex: HarmonicHelixShaders.vertex,
                                         fragment: HarmonicHelixShaders.fragment(partClass: partClass),
                                         vertexName: HarmonicHelixShaders.vertexName,
                                         fragmentName: HarmonicHelixShaders.fragmentName(partClass: partClass))
    }

    /// A lit drawing of `snapshot` with `look` through `camera` (nil: `HelixSceneFraming.camera` of each snapshot);
    /// no GPU work happens before the host's `setup` and first frame. Cost: O(1).
    public init(snapshot: HelixSceneSnapshot, look: HelixLook, camera: OrbitCamera? = nil) {
        self.snapshot = snapshot
        self.look = look
        self.camera = camera
        self.parts = LitPartDrawing<PartKey>(label: "harmonic-helix-lit") { (classIndex: Int) -> LitProgramSource in
            HarmonicHelixLitDrawing.programSource(classIndex: classIndex)
        }
        self.life = LitDrawingLifecycle<PartKey, HarmonicHelixGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        hand(snapshot)
    }

    /// Replaces the snapshot; the next frame rebuilds only the parts whose mesh changed (and retires parts that no
    /// longer exist). No GL call is made here. Cost: O(1) now; the next frame compares each part's mesh with the
    /// uploaded one (O(vertices)).
    public func update(snapshot: HelixSceneSnapshot) {
        self.snapshot = snapshot
        hand(snapshot)
        fallback?.update(snapshot)
    }

    /// Hands the snapshot's parts, keyed by (kind, index), to the shared drawing in snapshot order with their class's
    /// program class, and keeps them by key for the part draws. No GL call. Cost: O(parts).
    private func hand(_ snapshot: HelixSceneSnapshot) {
        var list: [LitPart<PartKey>] = []
        var byKey: [PartKey: HelixScenePart] = [:]
        list.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let key: PartKey = PartKey(kind: part.kind, index: part.index)
            byKey[key] = part
            list.append(LitPart(key: key, mesh: part.mesh,
                                programClass: HarmonicHelixShaders.partClass(part.kind).rawValue))
        }
        partsByKey = byKey
        parts.update(list)
    }

    /// Replaces the look; the next frame sets its uniforms. Nothing is rebuilt (tier switches are uniforms, research
    /// D2). Cost: O(1).
    public func setLook(_ look: HelixLook) {
        self.look = look
    }

    /// Highlights the spiral parts with index `spiral` (nil: none) with rim factor `factor` from the next frame on
    /// (research D7: `HelixInputSettings.highlightRim` on the selected spiral). A uniform only: nothing is rebuilt and
    /// no GL call is made here.
    ///
    /// Range: `factor` is clamped to 1 … 1.5; a non-finite factor, or `spiral` nil, gives 1 (no highlight). An index
    /// that no spiral part carries highlights nothing. Cost: O(1). Deterministic.
    public func setHighlight(spiral: Int?, factor: Double) {
        guard let spiral, factor.isFinite else {
            highlightedSpiral = nil
            highlightFactor = 1
            return
        }
        highlightedSpiral = spiral
        highlightFactor = min(max(factor, 1), 1.5)
    }

    /// The `u_highlight` value of a part draw: for a spiral part, the larger of the selection factor
    /// (`highlightFactor` when its index is `highlightedSpiral`, else 1) and `celebrationFactor`; 1 for every other
    /// part. With no selection and no celebration it is 1 everywhere. Cost: O(1). Deterministic.
    func highlight(kind: HelixPartKind, index: Int) -> Double {
        guard kind == .spiral else { return 1 }
        let selection: Double = (highlightedSpiral == index) ? highlightFactor : 1
        return max(selection, celebrationFactor)
    }

    /// Turns the colour-independent clues on or off for `level` from the next frame on (research D2): spiral s and
    /// its rings draw `HelixClueSet.clue(spiral: s)` at cell `HelixClueSet.cell(for: level)`; volumes and markers
    /// never draw one. A uniform only: nothing is rebuilt and no GL call is made here. The unlit fallback gets the same
    /// switch as its lightness clue (`HarmonicHelixGeometryDrawing.setClueLightness(_:level:)`, research D3).
    ///
    /// Range: `level` nil, or `on` false, draws no clue on any part (fail closed); the level should be the one the
    /// snapshot was compiled from, and a ring index it does not carry draws no clue. Cost: O(1). Deterministic.
    public func setClues(level: HarmonicHelixLevel?, on: Bool) {
        clueLevel = level
        cluesOn = on
        fallback?.setClueLightness(on, level: level)
    }

    /// Sets the celebration glow of every spiral part from the next frame on (research D8): each spiral part writes
    /// `u_highlight = max(selection factor, factor)`, which multiplies its emission as the selection highlight does;
    /// `HelixCelebration.glowFactor(t:reduced:)` supplies the factor frame by frame. A uniform only: nothing is
    /// rebuilt and no GL call is made here. The unlit fallback draws no celebration.
    ///
    /// Range: `factor` is clamped to 1 … 2 (the normal curve peaks at 1.6); a non-finite factor gives 1, and 1
    /// restores the R03-G01-06 picture. Cost: O(1). Deterministic.
    public func setCelebration(factor: Double) {
        celebrationFactor = factor.isFinite ? min(max(factor, 1), 2) : 1
    }

    /// The clue of a part draw and its cell (research D2): spiral part s → `HelixClueSet.clue(spiral: s)`; ring part i
    /// → the clue of `clueLevel.rings[i].spiral`; volumes, markers, an unknown ring index and every part while
    /// `cluesOn` is false or `clueLevel` is nil → nil. The cell is `HelixClueSet.cell(for: clueLevel)` (0 without a
    /// level). Cost: O(1). Deterministic.
    func clue(kind: HelixPartKind, index: Int) -> (clue: HelixClue?, cell: Double) {
        guard cluesOn, let level = clueLevel else { return (nil, 0) }
        let cell: Double = HelixClueSet.cell(for: level)
        switch kind {
        case .spiral:
            return (HelixClueSet.clue(spiral: index), cell)
        case .ring:
            guard level.rings.indices.contains(index) else { return (nil, cell) }
            return (HelixClueSet.clue(spiral: level.rings[index].spiral), cell)
        case .volume, .marker:
            return (nil, cell)
        }
    }

    /// Releases every GPU object the drawing holds (part renderers, retired renderers, the depth target, and the
    /// fallback's objects); the next frame rebuilds them from the CPU snapshot. Objects of an ended context generation
    /// are only forgotten. Also run on the system's memory warning between `setup` and `teardown`. Idempotent.
    /// Cost: O(parts).
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
    }

    // MARK: RenderScene

    /// What a lit frame draws (`LitPartRenderScene`): the snapshot. The `RenderScene` methods come from
    /// `LitPartRenderScene`: `setup` records nothing but drops an earlier fallback and observes the memory warning;
    /// `render` draws the black clear, then matte, spirals and rings with depth testing, then the colour blit, or the
    /// unlit drawing while falling back or when a build or draw fails now; `teardown` releases everything and stops
    /// observing. Cost: O(1).
    public var litContent: HelixSceneSnapshot? { snapshot }

    /// The unlit drawing of the snapshot with the clue lightness switch that the shared lifecycle sets up when the lit
    /// path fails (`LitPartRenderScene`). Cost: O(1).
    public func unlitDrawing() -> HarmonicHelixGeometryDrawing? {
        let unlit: HarmonicHelixGeometryDrawing = HarmonicHelixGeometryDrawing(snapshot: snapshot)
        unlit.setClueLightness(cluesOn, level: clueLevel)
        return unlit
    }

    // MARK: Private

    /// Draws every part through the shared drawing into its owned depth target cleared black with depth 1, opaque
    /// with depth test LESS in the class order, and blits the colour to `context.framebuffer`; depth state,
    /// framebuffer binding and viewport are restored even when a draw throws. The shared drawing's own sync is
    /// skipped (`syncFirst: false`): the lifecycle synced the parts for this frame. Called by the shared lifecycle
    /// (`LitPartRenderScene`).
    /// - Throws: what the target allocation or a part draw throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content snapshot: HelixSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let camera: OrbitCamera = self.camera ?? HelixSceneFraming.camera(snapshot)
        let aspect: Double = Double(width) / Double(height)
        let model: [Float] = Mat4.identity.floats
        let view: [Float] = camera.view().floats
        let projection: [Float] = camera.projection(aspect: aspect).floats
        let eye: Vec3 = camera.eye
        let eyeFloats: SIMD3<Float> = SIMD3<Float>(Float(eye.x), Float(eye.y), Float(eye.z))
        let look: HelixLook = self.look
        let byKey: [PartKey: HelixScenePart] = partsByKey
        try parts.draw(context: context, order: Self.programOrder, syncFirst: false) { key, _, p in
            guard let part = byKey[key] else { return }
            let role: SIMD3<Double> = part.role.linear
            let highlight: Double = self.highlight(kind: part.kind, index: part.index)
            let partClue: (clue: HelixClue?, cell: Double) = self.clue(kind: part.kind, index: part.index)
            p.set(HarmonicHelixShaders.modelUniform, matrix4: model)
            p.set(HarmonicHelixShaders.viewUniform, matrix4: view)
            p.set(HarmonicHelixShaders.projectionUniform, matrix4: projection)
            p.set(HarmonicHelixShaders.eyeUniform, eyeFloats)
            HarmonicHelixShaders.setRole(p, role: role)
            HarmonicHelixShaders.setLookUniforms(p, look: look)
            HarmonicHelixShaders.setHighlight(p, factor: highlight)
            HarmonicHelixShaders.setClue(p, clue: partClue.clue, cell: partClue.cell)
        }
    }
}

/// Builds the presented Harmonic Helix scene: the lit drawing wrapped in the shared `EffectScene` with the look's glow
/// (T-R03G0105-009; contracts/look.md).
@MainActor
public enum HarmonicHelixPresentation {
    /// The graph an `EffectScene` holds while its effects are bypassed (a look without glow): the shared
    /// `EffectGraphDescription.passThrough`, one `copy` pass from "scene" to "out" (T-R03G0505-032). It is valid, so
    /// un-bypassing never runs an invalid graph; it is never run while bypassed. Cost: O(1). Deterministic.
    public static let passThroughGraph: EffectGraphDescription = EffectGraphDescription.passThrough

    /// The lit drawing of `snapshot` with `look` through `camera` (nil: `HelixSceneFraming.camera`), wrapped in the
    /// shared `EffectScene` with `look.glowGraph(reduceFlashing:)` (or `passThroughGraph` when the look has no glow);
    /// `bypassEffects` is set when the look has no glow and `reduceFlashing` is forwarded. The drawing is the scene's
    /// `content` (see `litDrawing(of:)`). Cost: O(1); GPU work starts at the host's `setup`.
    public static func scene(snapshot: HelixSceneSnapshot, look: HelixLook, camera: OrbitCamera? = nil,
                             reduceFlashing: Bool) -> EffectScene {
        let lit: HarmonicHelixLitDrawing = HarmonicHelixLitDrawing(snapshot: snapshot, look: look, camera: camera)
        let effect: EffectScene = EffectScene(content: lit,
                                              graph: look.glowGraph(reduceFlashing: reduceFlashing) ?? passThroughGraph)
        effect.bypassEffects = look.glow == nil
        effect.reduceFlashing = reduceFlashing
        return effect
    }

    /// The lit drawing inside a scene made by `scene(snapshot:look:camera:reduceFlashing:)`; nil for any other scene.
    public static func litDrawing(of scene: EffectScene) -> HarmonicHelixLitDrawing? {
        scene.content as? HarmonicHelixLitDrawing
    }

    /// Switches a scene made by `scene(snapshot:look:camera:reduceFlashing:)` to `look` (a tier step): the drawing's
    /// uniforms, the glow graph (assigned only when it changes, since an assignment rebuilds the effect renderer),
    /// `bypassEffects` and `reduceFlashing`. Nothing else is rebuilt. Cost: O(1).
    public static func apply(_ look: HelixLook, reduceFlashing: Bool, to scene: EffectScene) {
        litDrawing(of: scene)?.setLook(look)
        let graph: EffectGraphDescription = look.glowGraph(reduceFlashing: reduceFlashing) ?? passThroughGraph
        if scene.graph != graph { scene.graph = graph }
        scene.bypassEffects = look.glow == nil
        scene.reduceFlashing = reduceFlashing
    }
}
#endif
