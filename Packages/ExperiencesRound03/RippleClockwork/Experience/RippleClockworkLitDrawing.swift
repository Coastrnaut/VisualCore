// RippleClockworkLitDrawing — feature R03-G02-05 T-R03G0205-017 (agent D) (FR-R03G0205-001, 003, 005, 006, 010, 011;
// research D1, D2, D3, D9; plan §Context lifecycle; contracts/look.md). Draws one `ClockSceneSnapshot` and its ripple
// sheet lit: one `ShaderMeshRenderer` per part with its class's program (`RippleClockworkShaders`: path, particle,
// node, ring, matte) plus one for the sheet (class sheet), into an owned render target with a 24-bit depth buffer (the
// window surface and the effect scene target carry none) cleared black with depth 1, opaque, depth test LESS, in the
// order matte (volumes), sheet, path, nodes, rings (gears), particle; the colour is then blitted (nearest) to
// `context.framebuffer`, as `DepthMeshPass` does. The camera is the given one, or `ClockSceneFraming.camera` of the
// snapshot when none is given. `effectScene(...)` and `RippleClockworkPresentation.scene(...)` wrap the drawing in the
// shared `EffectScene` with the tier's glow graph.
//
// GPU ownership mirrors `RippleClockworkGeometryDrawing` (R03-G02-04) and Harmonic Helix's lit drawing (R03-G01-05):
// renderers belong to the context generation that made them; they are built lazily on the first frame, after
// `releaseGPU()` (also run on the system's memory warning, observed from `setup` to `teardown`) and after a context
// loss (old objects are only forgotten). `update(snapshot:sheet:)` keeps the snapshot and the sheet; the next frame
// rebuilds only the parts, keyed by (kind, index), whose mesh changed, and the sheet only when its mesh changed. A
// tick therefore rebuilds the gear rings, the particle and the sheet; path, nodes and volumes stay. `setLook(_:)`
// changes uniforms only (a tier's sheet grid arrives as a new sheet through `update`).
//
// Shared programs (research D2): the registry caches programs by source, so every renderer of a class holds the same
// program and `ShaderMeshRenderer.release()` deletes it for all of them. A superseded renderer is therefore retired,
// not released; retired renderers are released together with all others at the next `releaseGPU()` or `teardown`,
// and once more than `PartMeshDrawing.retiredLimit` (16, the shared limit) are held the next frame releases everything
// and rebuilds every part.
//
// Fallback (fail closed): a part renderer build that throws (program expansion, compile or link; a buffer), a draw
// that throws, or the setup seam sets `fallbackReason`, releases every lit GPU object and hands drawing to an owned
// `RippleClockworkGeometryDrawing` (the R03-G02-04 unlit drawing, no sheet) in the same frame; that drawing owns its
// own objects and, if it fails too, draws only the black clear. `render` does not throw. A new context (`setup`) drops
// the fallback and tries the lit path again. The sheet fails alone: a sheet the caller could not build (nil, with the
// reason passed in) or a sheet renderer build that throws leaves the sheet out with `sheetReason` set, and every part
// still draws lit. Drawing never mutates a Core value.
//
// The selection highlight — feature R03-G02-06 T-R03G0206-022 (agent E) (spec clarification 3; research D7;
// contracts/interaction.md): `setHighlight(gear:gain:)` stores the selected gear and its gain; every part draw writes
// `u_highlight` (the gain on that gear's ring part, 0 on every other part, since all rings share one program). A
// uniform only: no renderer or program is rebuilt, and with no highlight every draw writes 0, which leaves the
// R03-G02-05 picture bit-identical. The unlit fallback draws no highlight.
//
// Clues and celebration — feature R03-G02-07 T-R03G0207-019 (agent G) (FR-R03G0207-009, 010; US4; research D5;
// contracts/guide.md §iOS), as Harmonic Helix's R03-G01-07 lit drawing:
// - `setClues(level:on:)` stores the level and the clue switch. Every part draw writes the four clue uniforms
//   (`RippleClockworkShaders.setClue`) with `ClockClueSet.clue(kind:index:level:)` of the part (nodes by order,
//   capsules, the gear driven by each dial); the path, the particle, gears without a dial, an index the level does
//   not carry, the sheet, and every part while the switch is off or no level is set draw no clue (`u_clueOn = 0`).
//   The switch and the level are forwarded to the unlit fallback as `setClueLightness(_:level:)`.
// - `setCelebration(factor:)` stores the solve celebration glow (`GuideCelebration.glowFactor(t:reduced:)`). The
//   node class has no emission factor uniform (`u_highlight` is read by the ring class only), so the factor scales
//   the node class's emissive core gain `u_core` at draw time (`RippleClockworkShaders.setCelebration`): node parts
//   draw `nodeCore · factor`, still under the node luminance cap, so the glow pass sees the nodes brighten. Adding a
//   uniform to the node class instead would change the node expression; the core gain keeps it, and at factor 1 the
//   written value is the R03-G02-06 one exactly.
// Both are uniforms only: nothing is rebuilt, `partBuilds` does not change and no GL call is made when they are set.
//
// The shared part drawing — feature R03-G03-04 T-R03G0304-017 (agent F) (FR-R03G0304-011; US5; contracts/scene.md
// §PartMeshDrawing): the unlit fallback (`RippleClockworkGeometryDrawing`) now draws through the shared
// `PartMeshDrawing<PartKey>`, and the retired limit here is that type's `retiredLimit` (16). The lit part table stays
// in this file: its renderers are `ShaderMeshRenderer`s with one program per part class and uniforms set per draw,
// while `PartMeshDrawing` holds the fixed-program `MeshRenderer` drawn by `DepthMeshPass`, so it cannot hold them.
// Every member, counter and seam (`gpuParts`, `partBuilds`, `rendererBuilds`, `programBuilds`, the seams) is unchanged.
//
// The shared glow wiring and camera — feature R03-G05-05 T-R03G0505-032, 033 (CLAUDE.md rule 13): `effectScene(...)`,
// `RippleClockworkPresentation.graph(look:reduceFlashing:)` and `apply(_:reduceFlashing:to:)` forward to
// `EffectScene.glowWrapped`, `EffectScene.glowGraph` and `EffectScene.applyGlow` with the look's `ClockGlow.setting`
// (for every `ClockLookTable.standard` look the graph equals the former `ClockLookTable.glowGraph(tier:)` one), and the
// camera preamble and uniforms of `drawLit` are `LitProgramUniforms.frame` and `LitProgramUniforms.setCamera` (the
// same matrix, floats and eye; `u_mvp` and `u_eye` are active in every class's program, so `setIfPresent` makes the
// same GL calls as `set`).
//
// Shared presentation glue — feature R03-G06-06 T-R03G0606-040 (CLAUDE.md rule 13): the drawing is a `GlowLitScene`
// (its glow is `look.glow?.setting`), so `RippleClockworkPresentation.litDrawing(of:)` and
// `apply(_:reduceFlashing:to:)` forward to that protocol's extension (the same `setLook`, `setReduceFlashing` and
// `applyGlow` calls). The part table and lifecycle stay in this file rather than move onto `LitPartDrawing` and
// `LitDrawingLifecycle`: the ripple sheet fails alone (a sheet build that throws only sets `sheetReason` and every
// part still draws lit, where a shared-drawing build that throws starts the unlit fallback), and the counters split
// parts from the sheet (`partBuilds` and the seam `failAfterBuildsForTesting` count part builds only, `sheetBuilds`
// and `rendererBuilds` add the sheet, `gpuParts` leaves it out), so the shared types would change the sheet's failure
// path, PROBE counts and reason texts.
#if os(iOS)
import CVisualCoreGL
import Foundation
import RippleClockworkCore
import RippleClockworkScene
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// Draws a Ripple Clockwork scene snapshot and its ripple sheet lit by a `ClockLook` through the shared OpenGL ES path
/// with depth testing, on the main thread; falls back to the unlit drawing when a program cannot be built.
///
/// Cost per frame: one draw per part plus the sheet, a clear and a blit. Rebuilds are lazy and limited to changed
/// parts; a look change sets uniforms only. Deterministic: the same snapshot, sheet, look, camera, size and context
/// give the same pixels.
@MainActor
public final class RippleClockworkLitDrawing: RenderScene {
    typealias PartKey = RippleClockworkGeometryDrawing.PartKey

    /// The failure injected by the test seams.
    struct InjectedFailure: Error, CustomStringConvertible {
        let description: String
    }

    /// Why the unlit drawing draws instead of the lit one; nil while the lit path draws. Set when a part program (or
    /// another lit GPU object) cannot be built, a lit draw throws or the setup seam is on; cleared by the next `setup`
    /// (a new context).
    public private(set) var fallbackReason: String?

    /// Why the ripple sheet is left out; nil while it draws (or while no sheet was asked for). The reason the caller
    /// passed with a nil sheet (a `ClockRippleSheet.build` refusal), else the reason its renderer could not be built.
    /// Every other part still draws lit.
    public var sheetReason: String? { providedSheetReason ?? sheetBuildReason }

    /// The camera of every frame; nil frames the snapshot with `ClockSceneFraming.camera` (the stills' camera). The
    /// unlit fallback always uses `ClockSceneFraming.camera`.
    public var camera: OrbitCamera?

    /// The look whose uniforms the next frame uses.
    public private(set) var look: ClockLook

    /// Whether the effect scene around this drawing runs with Reduce Flashing (recorded for the presentation; the
    /// drawing's own pixels do not depend on it).
    public private(set) var reduceFlashing: Bool

    /// The number of lit part renderers currently built (0 … the snapshot's part count; the sheet not included); 0
    /// after `releaseGPU()`, `teardown` or a fallback and before the first frame.
    public var gpuParts: Int { renderers.count }

    /// Whether a sheet renderer is currently built.
    public var gpuSheet: Bool { sheetRenderer != nil }

    /// The highlighted gear index (internal; tests): the gear part with this index draws the highlight; nil for none.
    /// Set by `setHighlight(gear:gain:)`.
    var highlightedGear: Int? { selectionHighlight.key }

    /// The highlight gain of the highlighted gear's ring (internal; tests), 0 … 1 (0 while nothing is highlighted).
    var highlightGain: Double { selectionHighlight.strength }

    /// The selected gear and its strength (R03-G05-06 T-009: the shared `SelectionHighlight` rule).
    private var selectionHighlight: SelectionHighlight<Int> = .init()

    /// The celebration glow factor of every node part (internal; tests), 1 … 2 (1 while nothing is celebrated); set
    /// by `setCelebration(factor:)`.
    private(set) var celebrationFactor: Double = 1

    /// The level whose clues the clue drawing uses (internal; tests); set by `setClues(level:on:)`.
    private(set) var clueLevel: RippleClockworkLevel?

    /// Whether parts draw their clues (internal; tests); set by `setClues(level:on:)`.
    private(set) var cluesOn: Bool = false

    /// Test seam (internal): when true, `setup` starts the unlit fallback as if a program had failed.
    var failSetupForTesting: Bool = false
    /// Test seam (internal): when set, building the part renderer after this many part builds in total throws, so the
    /// drawing takes the fallback path.
    var failAfterBuildsForTesting: Int?
    /// Test seam (internal): when true, building the sheet renderer throws, so the sheet is left out.
    var failSheetForTesting: Bool = false
    /// Lit part renderers built since creation (internal; lets the tests prove that an update rebuilds only changed
    /// parts).
    private(set) var partBuilds: Int = 0
    /// Sheet renderers built since creation (internal).
    private(set) var sheetBuilds: Int = 0
    /// Every renderer built since creation, parts and sheet (internal).
    var rendererBuilds: Int { partBuilds + sheetBuilds }
    /// Program requests that found no live program of their class since the last release (internal): at most one per
    /// class (6) between two releases, so a tier change or a tick never adds one.
    private(set) var programBuilds: Int = 0
    /// The owned unlit drawing while falling back (internal; tests).
    private(set) var fallback: RippleClockworkGeometryDrawing?
    /// The superseded renderers held until the next release (internal; tests check the limit).
    var retiredCount: Int { retired.count }

    private var snapshot: ClockSceneSnapshot
    private var sheet: ClockRippleSheet?
    private var providedSheetReason: String?
    private var sheetBuildReason: String?
    private var renderers: [PartKey: ShaderMeshRenderer] = [:]
    private var sheetRenderer: ShaderMeshRenderer?
    private var retired: [ShaderMeshRenderer] = []
    private var builtClasses: Set<Int> = []
    private var target: RenderTarget?
    private var registry: ResourceRegistry?
    private var builtGeneration: Int?
    private var needsSync: Bool = true
    private let memoryWarnings: MemoryWarningObserver = MemoryWarningObserver()
    private let clearScene: ClearColorScene = ClearColorScene(red: 0, green: 0, blue: 0)

    /// A lit drawing of `snapshot` with `sheet` (nil: no sheet; `sheetReason` says why, when the caller's build was
    /// refused) and `look`; `reduceFlashing` is recorded for the presentation. No GPU work happens before the host's
    /// `setup` and first frame. Cost: O(1).
    public init(snapshot: ClockSceneSnapshot, sheet: ClockRippleSheet?, look: ClockLook, reduceFlashing: Bool = false,
                sheetReason: String? = nil) {
        self.snapshot = snapshot
        self.sheet = sheet
        self.providedSheetReason = sheet == nil ? sheetReason : nil
        self.look = look
        self.reduceFlashing = reduceFlashing
    }

    /// Replaces the snapshot and the sheet (nil: no sheet; `sheetReason` records the caller's refusal); the next frame
    /// rebuilds only the parts whose mesh changed (retiring parts that no longer exist) and the sheet when its mesh
    /// changed. No GL call is made here. Cost: O(1) now; the next frame compares each mesh with the uploaded one
    /// (O(vertices)).
    public func update(snapshot: ClockSceneSnapshot, sheet: ClockRippleSheet?, sheetReason: String? = nil) {
        self.snapshot = snapshot
        self.sheet = sheet
        providedSheetReason = sheet == nil ? sheetReason : nil
        sheetBuildReason = nil
        needsSync = true
        fallback?.update(snapshot)
    }

    /// Replaces the look; the next frame sets its uniforms. Nothing is rebuilt (tier switches are uniforms, research
    /// D2). Cost: O(1).
    public func setLook(_ look: ClockLook) {
        self.look = look
    }

    /// Highlights the ring of gear `gear` (nil: none) with gain `gain` from the next frame on (research D7:
    /// `RippleClockworkInputSettings.highlightGain` on the selected gear). A uniform only: nothing is rebuilt and no
    /// GL call is made here; the unlit fallback draws no highlight.
    ///
    /// Range: `gain` is clamped to 0 … 1; a non-finite or non-positive gain, or `gear` nil, highlights nothing (the
    /// R03-G02-05 picture). An index that no gear part carries highlights nothing. Cost: O(1). Deterministic.
    public func setHighlight(gear: Int?, gain: Double) {
        // R03-G05-06 T-009: SelectionHighlight.strength(_:) clamps the gain.
        selectionHighlight.set(gear, gain: gain)
    }

    /// The `u_highlight` value of a part draw: `highlightGain` for the gear part whose index is `highlightedGear`, 0
    /// for every other part. Cost: O(1). Deterministic.
    func highlight(kind: ClockPartKind, index: Int) -> Double {
        guard kind == .gear, let highlightedGear, highlightedGear == index else { return 0 }
        return highlightGain
    }

    /// Turns the colour-independent clues on or off for `level` from the next frame on (research D5): each node,
    /// capsule and dial-driven gear draws `ClockClueSet.clue(kind:index:level:)` at that lookup's cell; the path, the
    /// particle, the sheet and gears without a dial never draw one. A uniform only: nothing is rebuilt and no GL call
    /// is made here. The unlit fallback gets the same switch as its lightness clue
    /// (`RippleClockworkGeometryDrawing.setClueLightness(_:level:)`).
    ///
    /// Range: `level` nil, or `on` false, draws no clue on any part (fail closed); the level should be the one the
    /// snapshot was compiled from, and an index the level does not carry draws no clue. Off gives the R03-G02-06
    /// picture bit for bit. Cost: O(1). Deterministic.
    public func setClues(level: RippleClockworkLevel?, on: Bool) {
        clueLevel = level
        cluesOn = on
        fallback?.setClueLightness(on, level: level)
    }

    /// Sets the solve celebration glow of every node part from the next frame on: each node part draws its core gain
    /// `nodeCore · factor` (see the file header); `GuideCelebration.glowFactor(t:reduced:)` supplies the factor frame
    /// by frame. A uniform only: nothing is rebuilt and no GL call is made here. The unlit fallback draws no
    /// celebration.
    ///
    /// Range: `factor` is clamped to 1 … 2 (the normal curve peaks at 1.6); a non-finite factor gives 1, and 1
    /// restores the R03-G02-06 picture. Cost: O(1). Deterministic.
    public func setCelebration(factor: Double) {
        celebrationFactor = factor.isFinite ? min(max(factor, 1), 2) : 1
    }

    /// The clue of a part draw and its cell (research D5): `ClockClueSet.clue(kind:index:level:)` of the part while
    /// `cluesOn` and `clueLevel` is set; nil (cell 0) otherwise and for every part the lookup gives none.
    /// Cost: O(1). Deterministic.
    func clue(kind: ClockPartKind, index: Int) -> (clue: ClockClue?, cell: Double) {
        guard cluesOn, let level = clueLevel,
              let found = ClockClueSet.clue(kind: kind, index: index, level: level) else { return (nil, 0) }
        return (found.clue, found.cell)
    }

    /// The celebration factor of a part draw: `celebrationFactor` for node parts, 1 for every other part.
    /// Cost: O(1). Deterministic.
    func celebration(kind: ClockPartKind) -> Double {
        kind == .node ? celebrationFactor : 1
    }

    /// Records the Reduce Flashing setting of the wrapping effect scene. Nothing is rebuilt. Cost: O(1).
    public func setReduceFlashing(_ reduceFlashing: Bool) {
        self.reduceFlashing = reduceFlashing
    }

    /// Releases every GPU object the drawing holds (part, sheet and retired renderers, the depth target, and the
    /// fallback's objects); the next frame rebuilds them from the CPU state. Objects of an ended context generation
    /// are only forgotten. Also run on the system's memory warning between `setup` and `teardown`. Idempotent.
    /// Cost: O(parts).
    public func releaseGPU() {
        releaseLit()
        fallback?.releaseGPU()
    }

    /// The lit drawing of `snapshot`, `sheet` and `look` wrapped in the shared `EffectScene` with the look's glow
    /// graph (`EffectScene.glowWrapped`, T-R03G0505-032: `RippleClockworkPresentation.graph(look:reduceFlashing:)`,
    /// the pass-through when the look has none); `bypassEffects` is set when the look has no glow; the scene's own
    /// limiter stays off (the graph carries it). The drawing is the scene's `content`.
    /// Cost: O(1); GPU work starts at the host's `setup`.
    public static func effectScene(snapshot: ClockSceneSnapshot, sheet: ClockRippleSheet?, look: ClockLook,
                                   reduceFlashing: Bool, sheetReason: String? = nil) -> EffectScene {
        let lit: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: snapshot, sheet: sheet, look: look,
                                                                       reduceFlashing: reduceFlashing,
                                                                       sheetReason: sheetReason)
        // T-R03G0505-032: the tier's glow graph carries the flash limiter under Reduce Flashing, so the shared wrapper
        // keeps the scene's own limiter off.
        return EffectScene.glowWrapped(content: lit, glow: look.glow?.setting, reduceFlashing: reduceFlashing)
    }

    // MARK: RenderScene

    /// Records the registry, drops an earlier fallback (a new context is a new attempt) and observes the memory
    /// warning; with the setup seam on it starts the fallback. The renderers are built on the first frame. Never
    /// throws in practice.
    public func setup(_ context: RenderContext) throws {
        registry = context.resources
        if let fallback {
            fallback.teardown(context)
            self.fallback = nil
        }
        fallbackReason = nil
        needsSync = true
        memoryWarnings.start { [weak self] in self?.releaseGPU() }
        if failSetupForTesting {
            try startFallback("setup: forced failure (test seam)", context: context)
        }
    }

    /// Nothing depends on the size: the aspect is read every frame and the depth target follows the context's size.
    public func resize(_ context: RenderContext) {
        fallback?.resize(context)
    }

    /// Draws the snapshot lit into `context.framebuffer`: the black clear, then matte, sheet, path, nodes, rings and
    /// particle with depth testing, then the colour blit. While falling back, or when a part build or draw fails now,
    /// the unlit drawing draws instead. Never throws in practice.
    public func render(_ context: RenderContext, frame: FrameInfo) throws {
        registry = context.resources
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        if let fallback {
            try fallback.render(context, frame: frame)
            return
        }
        guard context.pixelWidth > 0, context.pixelHeight > 0 else {
            try clearScene.render(context, frame: frame)
            return
        }
        do {
            try syncRenderers(context.resources)
            try drawLit(context)
        } catch {
            GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                       height: context.pixelHeight)
            try startFallback("lit: \(error)", context: context)
            try fallback?.render(context, frame: frame)
        }
    }

    /// Releases every GPU object with the context current, tears the fallback down and stops observing the memory
    /// warning.
    public func teardown(_ context: RenderContext) {
        registry = context.resources
        releaseLit()
        fallback?.teardown(context)
        memoryWarnings.stop()
    }

    // MARK: Private

    /// Records `reason`, releases every lit GPU object and sets up the owned unlit drawing on `context`.
    private func startFallback(_ reason: String, context: RenderContext) throws {
        fallbackReason = reason
        releaseLit()
        let unlit: RippleClockworkGeometryDrawing = RippleClockworkGeometryDrawing(snapshot: snapshot)
        unlit.setClueLightness(cluesOn, level: clueLevel)
        try unlit.setup(context)
        fallback = unlit
    }

    /// Releases (current generation) or forgets (ended generation) every lit renderer and the depth target.
    private func releaseLit() {
        if let registry, let builtGeneration, registry.generation == builtGeneration {
            for renderer in renderers.values { renderer.release() }
            sheetRenderer?.release()
            for renderer in retired { renderer.release() }
        }
        if let registry, let target, target.handle.generation == registry.generation {
            registry.release(target)
        }
        forgetLit()
    }

    /// Forgets every lit object without a GL call (their context generation has ended, or they were just released).
    private func forgetLit() {
        renderers = [:]
        sheetRenderer = nil
        retired = []
        builtClasses = []
        target = nil
        builtGeneration = nil
        needsSync = true
    }

    /// A renderer of `mesh` with `partClass`'s program; counts a program build the first time a class is requested
    /// since the last release.
    private func makeRenderer(_ mesh: Mesh, partClass: ClockPartClass,
                              registry: ResourceRegistry) throws -> ShaderMeshRenderer {
        let made: ShaderMeshRenderer = try ShaderMeshRenderer(
            mesh: mesh, vertex: RippleClockworkShaders.vertex,
            fragment: RippleClockworkShaders.expandedFragment(partClass: partClass), registry: registry,
            vertexName: RippleClockworkShaders.vertexName,
            fragmentName: RippleClockworkShaders.fragmentName(partClass: partClass))
        if builtClasses.insert(RippleClockworkShaders.classIndex(partClass)).inserted { programBuilds += 1 }
        return made
    }

    /// Brings the renderers in line with the snapshot and the sheet for `registry`'s generation: objects of an ended
    /// generation are forgotten; too many retired renderers release everything; then every part without a renderer,
    /// or whose renderer holds a different mesh, gets a new one with its class's program (the old one is retired), and
    /// renderers of vanished parts are retired. A part build that throws leaves the built renderers held, so the
    /// fallback releases them. The sheet is synced last; its failure only leaves the sheet out.
    private func syncRenderers(_ registry: ResourceRegistry) throws {
        if let builtGeneration, builtGeneration != registry.generation {
            forgetLit()
        }
        if retired.count > PartMeshDrawing<PartKey>.retiredLimit {
            releaseLit()
        }
        guard needsSync else { return }
        builtGeneration = registry.generation
        var present: Set<PartKey> = []
        for part in snapshot.parts {
            let key: PartKey = PartKey(kind: part.kind, index: part.index)
            present.insert(key)
            if let built = renderers[key], built.mesh == part.mesh { continue }
            if let limit = failAfterBuildsForTesting, partBuilds >= limit {
                throw InjectedFailure(description: "renderer build \(partBuilds + 1) refused by the test seam")
            }
            let made: ShaderMeshRenderer = try makeRenderer(
                part.mesh, partClass: RippleClockworkShaders.partClass(part.kind), registry: registry)
            partBuilds += 1
            if let old = renderers[key] { retired.append(old) }
            renderers[key] = made
        }
        for key in Array(renderers.keys) where !present.contains(key) {
            if let old = renderers.removeValue(forKey: key) { retired.append(old) }
        }
        syncSheet(registry)
        needsSync = false
    }

    /// Builds the sheet renderer when the sheet's mesh differs from the uploaded one (retiring the old one), retires it
    /// when there is no sheet, and on a build failure leaves the sheet out with `sheetBuildReason`.
    private func syncSheet(_ registry: ResourceRegistry) {
        guard let sheet else {
            if let old = sheetRenderer { retired.append(old) }
            sheetRenderer = nil
            return
        }
        if let built = sheetRenderer, built.mesh == sheet.mesh { return }
        if let old = sheetRenderer { retired.append(old) }
        sheetRenderer = nil
        do {
            if failSheetForTesting {
                throw InjectedFailure(description: "sheet build refused by the test seam")
            }
            sheetRenderer = try makeRenderer(sheet.mesh, partClass: .sheet, registry: registry)
            sheetBuilds += 1
            sheetBuildReason = nil
        } catch {
            sheetBuildReason = "sheet: \(error)"
        }
    }

    /// The depth target at `width` × `height`, rebuilt when missing, resized or from another generation.
    private func ensureTarget(_ registry: ResourceRegistry, width: Int, height: Int) throws -> RenderTarget {
        if let target, target.width == width, target.height == height,
           target.handle.generation == registry.generation {
            return target
        }
        if let target, target.handle.generation == registry.generation { registry.release(target) }
        target = nil
        let made: RenderTarget = try registry.makeRenderTarget(width: width, height: height, depth: true,
                                                               label: "ripple-clockwork-lit")
        target = made
        return made
    }

    /// Clears the owned depth target black with depth 1, draws every part and the sheet opaque with depth test LESS in
    /// the class order, and blits the colour to `context.framebuffer`; depth state, framebuffer binding and viewport
    /// are restored even when a draw throws.
    private func drawLit(_ context: RenderContext) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let registry: ResourceRegistry = context.resources
        let target: RenderTarget = try ensureTarget(registry, width: width, height: height)
        defer {
            vcglDisable(GLenum(GL_DEPTH_TEST))
            vcglDepthMask(GLboolean(GL_TRUE))
            vcglBindFramebuffer(GLenum(GL_FRAMEBUFFER), context.framebuffer)
            vcglViewport(0, 0, GLsizei(width), GLsizei(height))
        }
        target.bind()
        vcglViewport(0, 0, GLsizei(width), GLsizei(height))
        vcglDisable(GLenum(GL_BLEND))
        vcglDisable(GLenum(GL_SCISSOR_TEST))
        vcglDepthMask(GLboolean(GL_TRUE))
        vcglClearColor(0, 0, 0, 1)
        vcglClearDepthf(1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT))
        vcglDepthFunc(GLenum(GL_LESS))

        let camera: OrbitCamera = self.camera ?? ClockSceneFraming.camera(snapshot)
        let frame: LitCameraFrame = LitProgramUniforms.frame(camera, width: width, height: height)
        let look: ClockLook = self.look

        func draw(_ renderer: ShaderMeshRenderer, partClass: ClockPartClass, role: SIMD3<Double>,
                  highlight: Double, celebration: Double, clue: (clue: ClockClue?, cell: Double)) throws {
            try renderer.draw(blend: .opaque, cullBackFaces: false, depthTest: true) { (p: ShaderProgram) in
                LitProgramUniforms.setCamera(p, mvp: frame.mvp, eye: frame.eye)
                RippleClockworkShaders.setRole(p, role: role)
                RippleClockworkShaders.setLookUniforms(p, look: look, partClass: partClass)
                RippleClockworkShaders.setHighlight(p, gain: highlight)
                RippleClockworkShaders.setCelebration(p, look: look, partClass: partClass, factor: celebration)
                RippleClockworkShaders.setClue(p, clue: clue.clue, cell: clue.cell)
            }
        }

        for partClass in RippleClockworkShaders.classOrder {
            if partClass == .sheet {
                if let sheetRenderer {
                    try draw(sheetRenderer, partClass: .sheet, role: .zero, highlight: 0, celebration: 1,
                             clue: (nil, 0))
                }
                continue
            }
            for part in snapshot.parts where RippleClockworkShaders.partClass(part.kind) == partClass {
                guard let renderer = renderers[PartKey(kind: part.kind, index: part.index)] else { continue }
                try draw(renderer, partClass: partClass, role: part.role.linear,
                         highlight: self.highlight(kind: part.kind, index: part.index),
                         celebration: self.celebration(kind: part.kind),
                         clue: self.clue(kind: part.kind, index: part.index))
            }
        }
        vcglDisable(GLenum(GL_DEPTH_TEST))
        vcglBindFramebuffer(GLenum(GL_READ_FRAMEBUFFER), target.handle.name)
        vcglBindFramebuffer(GLenum(GL_DRAW_FRAMEBUFFER), context.framebuffer)
        vcglBlitFramebuffer(0, 0, GLint(width), GLint(height), 0, 0, GLint(width), GLint(height),
                            GLbitfield(GL_COLOR_BUFFER_BIT), GLenum(GL_NEAREST))
    }
}

/// Builds the presented Ripple Clockwork scene: the lit drawing wrapped in the shared `EffectScene` with the tier's
/// glow (T-R03G0205-017; contracts/look.md). The presenter that drives it arrives with a later feature.
@MainActor
public enum RippleClockworkPresentation {
    /// The graph an `EffectScene` holds while its effects are bypassed (a tier without glow): the shared
    /// `EffectGraphDescription.passThrough` (one `copy` pass from "scene" to "out", T-R03G0205-030).
    public static let passThroughGraph: EffectGraphDescription = EffectGraphDescription.passThrough

    /// The effect graph of `look`: `EffectScene.glowGraph(look.glow?.setting, reduceFlashing:)` (T-R03G0505-032), the
    /// glow's graph (for a `ClockLookTable.standard` look, `ClockLookTable.standard.glowGraph(tier: look.tier,
    /// reduceFlashing:)`), or `passThroughGraph` when the look has no glow. Cost: O(1). Deterministic.
    public static func graph(look: ClockLook, reduceFlashing: Bool) -> EffectGraphDescription {
        EffectScene.glowGraph(look.glow?.setting, reduceFlashing: reduceFlashing)
    }

    /// The lit drawing of `snapshot` and `sheet` with the look of quality `tier` (`ClockLookTable.standard`), wrapped
    /// in the shared `EffectScene` with that tier's glow (see `RippleClockworkLitDrawing.effectScene`); `sheetReason`
    /// records why a nil sheet could not be built. Cost: O(1); GPU work starts at the host's `setup`.
    ///
    /// - Throws: `ClockLookError.tier` (reason code `r3-g02.look`) for a tier outside 0 … 3.
    public static func scene(snapshot: ClockSceneSnapshot, sheet: ClockRippleSheet?, tier: Int, reduceFlashing: Bool,
                             sheetReason: String? = nil) throws(ClockLookError) -> EffectScene {
        let look: ClockLook = try ClockLookTable.standard.tier(tier)
        return RippleClockworkLitDrawing.effectScene(snapshot: snapshot, sheet: sheet, look: look,
                                                     reduceFlashing: reduceFlashing, sheetReason: sheetReason)
    }

    /// The lit drawing inside a scene made by `scene(...)` or `RippleClockworkLitDrawing.effectScene(...)`; nil for
    /// any other scene.
    public static func litDrawing(of scene: EffectScene) -> RippleClockworkLitDrawing? {
        RippleClockworkLitDrawing.litDrawing(of: scene)
    }

    /// Switches a scene made by `scene(...)` to quality `tier` (a governor step): the drawing's look uniforms, the glow
    /// graph (assigned only when it changes, since an assignment rebuilds the effect renderer), `bypassEffects` and
    /// `reduceFlashing` (`EffectScene.applyGlow`, T-R03G0505-032). Nothing else is rebuilt; the tier's sheet grid
    /// arrives through `litDrawing(of:)?.update(snapshot:sheet:)`. Cost: O(1).
    ///
    /// - Throws: `ClockLookError.tier` for a tier outside 0 … 3; the scene is then unchanged.
    public static func apply(tier: Int, reduceFlashing: Bool, to scene: EffectScene) throws(ClockLookError) {
        let look: ClockLook = try ClockLookTable.standard.tier(tier)
        apply(look, reduceFlashing: reduceFlashing, to: scene)
    }

    /// Switches a scene made by `scene(...)` to `look` (see `apply(tier:reduceFlashing:to:)`; the shared
    /// `GlowLitScene.apply(_:reduceFlashing:to:)`). Cost: O(1).
    public static func apply(_ look: ClockLook, reduceFlashing: Bool, to scene: EffectScene) {
        RippleClockworkLitDrawing.apply(look, reduceFlashing: reduceFlashing, to: scene)
    }
}

extension RippleClockworkLitDrawing: GlowLitScene {
    /// The shared glow setting of `look`: `look.glow?.setting` (`GlowLitScene`: `litDrawing(of:)` and
    /// `apply(_:reduceFlashing:to:)`, a governor step: the drawing's look, its Reduce Flashing record, the glow graph
    /// assigned only when it changes, `bypassEffects` and the scene's own limiter off). Cost: O(1).
    public static func glow(of look: ClockLook) -> GlowSetting? {
        look.glow?.setting
    }
}
#endif
